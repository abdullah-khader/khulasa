// ========================================
// Configuration
// ========================================

const allowedOrigins = new Set([
  "http://localhost:5000",
  "https://khulasa-rsti.onrender.com"
]);

const MAX_FILE_SIZE = 20 * 1024 * 1024;

const ALLOWED_FILE_TYPES = {
  pdf: "application/pdf",
  doc: "application/msword",
  docx: "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
  jpg: "image/jpeg",
  jpeg: "image/jpeg",
  png: "image/png"
};





// ========================================
// Authentication
// ========================================

async function authenticateUser(request, env) {
  const authorization = request.headers.get("Authorization");

  if (!authorization || !/^Bearer \S+$/i.test(authorization)) {
    return Response.json(
      { error: "Missing access token" },
      { status: 401 }
    );
  }

  try {
    const response = await fetch(
      new URL("/auth/v1/user", env.SUPABASE_URL),
      {
        method: "GET",
        headers: {
          apikey: env.SUPABASE_PUBLISHABLE_KEY,
          Authorization: authorization
        }
      }
    );

    if (response.status === 401 || response.status === 403) {
      return Response.json(
        { error: "Authentication failed" },
        { status: 401 }
      );
    }

    if (!response.ok) {
      return Response.json(
        { error: "Authentication service unavailable" },
        { status: 502 }
      );
    }

    const user = await response.json();

    if (!user.id || user.is_anonymous !== false) {
      return Response.json(
        { error: "Registered account required" },
        { status: 403 }
      );
    }

    return user;

  } catch (error) {
    console.error("Authentication error:", error);

    return Response.json(
      { error: "Could not connect to Supabase" },
      { status: 502 }
    );
  }
}


// ========================================
// File Signature Validation
// ========================================

function isValidFile(bytes, fileType) {
  const data = new Uint8Array(bytes);

  function startsWith(signature) {
    return signature.every(
      (value, index) => data[index] === value
    );
  }

  switch (fileType) {
    case "pdf":
      return startsWith([
        0x25, 0x50, 0x44, 0x46, 0x2D
      ]);

    case "jpg":
    case "jpeg":
      return startsWith([
        0xFF, 0xD8, 0xFF
      ]);

    case "png":
      return startsWith([
        0x89, 0x50, 0x4E, 0x47,
        0x0D, 0x0A, 0x1A, 0x0A
      ]);

    case "doc":
      return startsWith([
        0xD0, 0xCF, 0x11, 0xE0,
        0xA1, 0xB1, 0x1A, 0xE1
      ]);

    case "docx":
      return startsWith([
        0x50, 0x4B, 0x03, 0x04
      ]);

    default:
      return false;
  }
}


// ========================================
// Upload Rate Limiting
// ========================================

async function checkUploadLimit(env, user) {
  const { success } = await env.UPLOAD_LIMITER.limit({
    key: user.id
  });

  if (!success) {
    return Response.json(
      {
        error: "UPLOAD_RATE_LIMIT",
        message: "تجاوزت عدد محاولات الرفع المسموحة، حاول بعد دقيقة."
      },
      {
        status: 429,
        headers: {
          "Retry-After": "60"
        }
      }
    );
  }

  return null;
}


// ========================================
// Upload File
// ========================================

async function uploadFile(request, env, user) {
  const limitResponse = await checkUploadLimit(env, user);

  if (limitResponse) {
    return limitResponse;
  }

  const url = new URL(request.url);

  const fileType = url.searchParams.get("type");

  // Validate file extension

  if (!Object.hasOwn(ALLOWED_FILE_TYPES, fileType)) {
    return Response.json(
      { error: "Unsupported file type" },
      { status: 415 }
    );
  }

  // Validate MIME type

  const contentType = request.headers.get("Content-Type");

  if (contentType !== ALLOWED_FILE_TYPES[fileType]) {
    return Response.json(
      { error: "Invalid content type" },
      { status: 415 }
    );
  }

  // Validate file size

  const fileSize = Number(
    request.headers.get("Content-Length")
  );

  if (!Number.isSafeInteger(fileSize) || fileSize <= 0) {
    return Response.json(
      { error: "Invalid file size" },
      { status: 400 }
    );
  }

  if (fileSize > MAX_FILE_SIZE) {
    return Response.json(
      { error: "File exceeds 20 MB" },
      { status: 413 }
    );
  }

  // Read file content

  const fileBytes = await request.arrayBuffer();

  if (fileBytes.byteLength !== fileSize) {
    return Response.json(
      { error: "File size mismatch" },
      { status: 400 }
    );
  }

  // Validate file signature

  if (!isValidFile(fileBytes, fileType)) {
    return Response.json(
      { error: "Invalid file content" },
      { status: 415 }
    );
  }

  // Generate unique file path

  const fileId = crypto.randomUUID();

  const filePath = `${user.id}/r2-${fileId}.${fileType}`;

  // Upload file to R2

  await env.FILES.put(filePath, fileBytes, {
    httpMetadata: {
      contentType: contentType
    }
  });

  return Response.json(
    {
      uploaded: true,
      filePath: filePath,
      fileType: fileType
    },
    { status: 201 }
  );
}


// ========================================
// Download and Preview File
// ========================================

async function downloadFile(request, env) {
  const url = new URL(request.url);

  const filePath = url.searchParams.get("path");

  const forceDownload =
    url.searchParams.get("download") === "true";

  if (!filePath) {
    return Response.json(
      { error: "Missing file path" },
      { status: 400 }
    );
  }

  // Get published note from Supabase

  const endpoint = new URL(
    "/rest/v1/notes",
    env.SUPABASE_URL
  );

  endpoint.searchParams.set(
    "select",
    "file_path,title,file_type"
  );

  endpoint.searchParams.set(
    "file_path",
    `eq.${filePath}`
  );

  endpoint.searchParams.set(
    "status",
    "eq.published"
  );

  endpoint.searchParams.set("limit", "1");

  const result = await fetch(endpoint, {
    method: "GET",
    headers: {
      apikey: env.SUPABASE_PUBLISHABLE_KEY,
      Accept: "application/json"
    }
  });

  if (!result.ok) {
    console.error(
      "Supabase download query failed:",
      result.status
    );

    return Response.json(
      { error: "Database unavailable" },
      { status: 502 }
    );
  }

  const notes = await result.json();

  if (
    !Array.isArray(notes) ||
    notes.length === 0 ||
    notes[0].file_path !== filePath
  ) {
    return Response.json(
      { error: "Note not found" },
      { status: 404 }
    );
  }

  const note = notes[0];

  // Get file from R2

  const file = await env.FILES.get(filePath);

  if (!file) {
    return Response.json(
      { error: "File not found" },
      { status: 404 }
    );
  }

  // Detect file type

  const fileType = String(
    note.file_type || filePath.split(".").pop()
  ).toLowerCase();

  if (!Object.hasOwn(ALLOWED_FILE_TYPES, fileType)) {
    return Response.json(
      { error: "Unsupported file type" },
      { status: 415 }
    );
  }

  const contentType = ALLOWED_FILE_TYPES[fileType];

  // Prepare Arabic and English file names

  const safeTitle = String(note.title || "Khulasa")
    .replace(/[\\/:*?"<>|\x00-\x1F]/g, "_")
    .trim();

  const fileName = `${safeTitle || "Khulasa"}.${fileType}`;

  const encodedFileName = encodeURIComponent(fileName)
    .replace(/['()*]/g, char =>
      "%" + char.charCodeAt(0).toString(16).toUpperCase()
    );

  // Determine preview or download

  const previewTypes = [
    "pdf",
    "jpg",
    "jpeg",
    "png"
  ];

  const disposition =
    forceDownload || !previewTypes.includes(fileType)
      ? "attachment"
      : "inline";

  // Prepare response headers

  const headers = new Headers();

  headers.set(
    "Content-Type",
    contentType
  );

  headers.set(
    "Content-Disposition",
    `${disposition}; filename="khulasa.${fileType}"; filename*=UTF-8''${encodedFileName}`
  );

  headers.set(
    "X-Content-Type-Options",
    "nosniff"
  );

  headers.set(
    "Cache-Control",
    "private, no-store"
  );

  return new Response(file.body, {
    status: 200,
    headers: headers
  });
}


// ========================================
// Delete File
// ========================================

async function deleteFile(request, env, user) {
  const url = new URL(request.url);

  const filePath = url.searchParams.get("path");

  if (!filePath) {
    return Response.json(
      { error: "Missing file path" },
      { status: 400 }
    );
  }

  // Verify file ownership

  const parts = filePath.split("/");

  if (
    parts.length !== 2 ||
    parts[0] !== user.id ||
    !/^r2-[0-9a-f-]{36}\.(pdf|doc|docx|jpg|jpeg|png)$/.test(parts[1])
  ) {
    return Response.json(
      { error: "Forbidden" },
      { status: 403 }
    );
  }

  // Delete file from R2

  await env.FILES.delete(filePath);

  return Response.json({
    deleted: true
  });
}


// ========================================
// Storage Cleanup - Inspection
// ========================================

async function inspectStorage(env) {
  const gracePeriod = 60 * 60 * 1000;
  

  const now = Date.now();

  let cursor;

  let totalFiles = 0;
  let linkedFiles = 0;
  let orphanFiles = 0;
  let skippedFiles = 0;
  let deletedFiles = 0;

  if (!env.SUPABASE_SECRET_KEY?.startsWith("sb_secret_")) {
    throw new Error("Missing Supabase secret key");
  }

  const notePattern =
    /^[0-9a-f-]{36}\/r2-[0-9a-f-]{36}\.(pdf|doc|docx|jpg|jpeg|png)$/i;

  do {
    const result = await env.FILES.list({
      limit: 25,
      cursor: cursor
    });

    totalFiles += result.objects.length;

    const files = result.objects.filter(file => {
      const fileAge = now - file.uploaded.getTime();

      return (
        notePattern.test(file.key) &&
        fileAge >= gracePeriod
      );
    });

    skippedFiles += result.objects.length - files.length;

    if (files.length > 0) {
      const paths = files.map(file => file.key);

      const endpoint = new URL(
        "/rest/v1/notes",
        env.SUPABASE_URL
      );

      endpoint.searchParams.set(
        "select",
        "file_path"
      );

      endpoint.searchParams.set(
        "file_path",
        `in.(${paths.join(",")})`
      );

      const response = await fetch(endpoint, {
        method: "GET",
        headers: {
          apikey: env.SUPABASE_SECRET_KEY,
          Accept: "application/json"
        },
        redirect: "error"
      });

      if (!response.ok) {
        throw new Error(
          `Database check failed: ${response.status}`
        );
      }

      const notes = await response.json();

      if (
        !Array.isArray(notes) ||
        notes.some(note => typeof note.file_path !== "string")
      ) {
        throw new Error("Invalid database response");
      }

      const linkedPaths = new Set(
        notes.map(note => note.file_path)
      );

      for (const file of files) {
        if (linkedPaths.has(file.key)) {
          linkedFiles++;
          continue;
        }

        orphanFiles++;

        console.log("Orphan file detected:", file.key);


const current = await env.FILES.head(file.key);

if (
  !current ||
  current.version !== file.version ||
  Date.now() - current.uploaded.getTime() < gracePeriod
) {
  continue;
}

const verifyUrl = new URL("/rest/v1/notes", env.SUPABASE_URL);

verifyUrl.searchParams.set("select", "file_path");
verifyUrl.searchParams.set("file_path", `eq.${file.key}`);

const verifyResponse = await fetch(verifyUrl, {
  headers: {
    apikey: env.SUPABASE_SECRET_KEY,
    Accept: "application/json"
  },
  redirect: "error"
});

if (verifyResponse.status !== 200) {
  throw new Error("Final database check failed");
}

const rows = await verifyResponse.json();

if (!Array.isArray(rows) || rows.length !== 0) {
  continue;
}

await env.FILES.delete(file.key);

deletedFiles++;

console.log("Orphan file deleted:", file.key);
      }
    }

    cursor = result.truncated
      ? result.cursor
      : undefined;

  } while (cursor);

  console.log("===== Storage Inspection =====");
  console.log("Total files:", totalFiles);
  console.log("Linked files:", linkedFiles);
  console.log("Orphan files:", orphanFiles);
  console.log("Skipped files:", skippedFiles);
  console.log("Deleted files:", deletedFiles);
}


// ========================================
// Main Worker
// ========================================

export default {

  // Scheduled storage inspection

  async scheduled(controller, env, ctx) {
    ctx.waitUntil(inspectStorage(env));
  },

 async fetch(request, env) {
  const url = new URL(request.url);

  // CORS configuration

  const origin = request.headers.get("Origin");

  const corsHeaders = {
    Vary: "Origin"
  };

  if (allowedOrigins.has(origin)) {
    corsHeaders["Access-Control-Allow-Origin"] = origin;

    corsHeaders["Access-Control-Allow-Methods"] =
      "GET, POST, DELETE, OPTIONS";

    corsHeaders["Access-Control-Allow-Headers"] =
      "Authorization, Content-Type";
  }

  function withCors(response) {
    const result = new Response(response.body, response);

    for (const [key, value] of Object.entries(corsHeaders)) {
      result.headers.set(key, value);
    }

    return result;
  }

    // CORS preflight

    if (request.method === "OPTIONS") {
      return new Response(null, {
        status: 204,
        headers: corsHeaders
      });
    }

    // Health check

    if (url.pathname === "/health") {
      return withCors(
        Response.json({
          status: "ok",
          storageBound: Boolean(env.FILES),
          supabaseConfigured: Boolean(
            env.SUPABASE_URL &&
            env.SUPABASE_PUBLISHABLE_KEY
          )
        })
      );
    }

    // Authentication check

    if (
      url.pathname === "/auth/me" &&
      request.method === "GET"
    ) {
      const user = await authenticateUser(request, env);

      if (user instanceof Response) {
        return withCors(user);
      }

      return withCors(
        Response.json({
          authenticated: true,
          userId: user.id
        })
      );
    }

    // Upload file

    if (
      url.pathname === "/files" &&
      request.method === "POST"
    ) {
      const user = await authenticateUser(request, env);

      if (user instanceof Response) {
        return withCors(user);
      }

      try {
        return withCors(
          await uploadFile(request, env, user)
        );

      } catch (error) {
        console.error("Upload error:", error);

        return withCors(
          Response.json(
            { error: "Upload failed" },
            { status: 500 }
          )
        );
      }
    }

    // Download or preview file

    if (
      url.pathname === "/files" &&
      request.method === "GET"
    ) {
      try {
        return withCors(
          await downloadFile(request, env)
        );

      } catch (error) {
        console.error("Download error:", error);

        return withCors(
          Response.json(
            { error: "Download failed" },
            { status: 500 }
          )
        );
      }
    }

    // Delete file

    if (
      url.pathname === "/files" &&
      request.method === "DELETE"
    ) {
      const user = await authenticateUser(request, env);

      if (user instanceof Response) {
        return withCors(user);
      }

      try {
        return withCors(
          await deleteFile(request, env, user)
        );

      } catch (error) {
        console.error("Delete error:", error);

        return withCors(
          Response.json(
            { error: "Delete failed" },
            { status: 500 }
          )
        );
      }
    }

    // Unknown route

    return withCors(
      new Response("Not Found", {
        status: 404
      })
    );
  }
};
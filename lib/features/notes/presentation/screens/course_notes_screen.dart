import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../authentication/presentation/controllers/auth_controller.dart';
import '../../domain/entities/study_note.dart';
import '../../domain/repositories/note_repository.dart';
import '../widgets/note_interactions_dialog.dart';

class CourseNotesScreen extends StatefulWidget {
  final String courseId;
  final String courseName;
  final AuthController authController;
  final NoteRepository noteRepository;

  const CourseNotesScreen({
    super.key,
    required this.courseId,
    required this.courseName,
    required this.authController,
    required this.noteRepository,
  });

  @override
  State<CourseNotesScreen> createState() => _CourseNotesScreenState();
}

class _CourseNotesScreenState extends State<CourseNotesScreen> {
  late Future<List<StudyNote>> _notesFuture;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();

    _notesFuture = widget.noteRepository.getNotes(widget.courseId);
  }

  void _refresh() {
    setState(() {
      _notesFuture = widget.noteRepository.getNotes(widget.courseId);
    });
  }

  Future<void> _publish() async {
    if (!widget.authController.hasSession) {
      context.push('/login');
      return;
    }

    final published = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _PublishNoteDialog(
        courseId: widget.courseId,
        noteRepository: widget.noteRepository,
      ),
    );

    if (!mounted) return;

    if (published == true) {
      _refresh();

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('تم نشر الملخص بنجاح')));
    }
  }

  Future<void> _launchFile(Uri uri) async {
    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_blank',
      );

      if (!opened) {
        throw StateError('Unable to open file');
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('تعذر فتح الملف')));
    }
  }

  void _openNote(StudyNote note) {
    final urlFuture = widget.noteRepository.getFileUrl(note.filePath);

    showDialog<void>(
      context: context,
      builder: (context) {
        return FutureBuilder<String>(
          future: urlFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const AlertDialog(
                content: SizedBox(
                  height: 80,
                  child: Center(child: CircularProgressIndicator()),
                ),
              );
            }

            if (snapshot.hasError || !snapshot.hasData) {
              return AlertDialog(
                title: const Text('تعذر تحميل الملف'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('إغلاق'),
                  ),
                ],
              );
            }

            final openUri = Uri.parse(snapshot.data!);

            final downloadUri = openUri.replace(
              queryParameters: {
                ...openUri.queryParameters,
                'download': 'summary.${note.fileType}',
              },
            );

            return AlertDialog(
              title: Text(note.title),
              content: Text(note.description),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('إغلاق'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _launchFile(openUri),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('فتح'),
                ),
                FilledButton.icon(
                  onPressed: () => _launchFile(downloadUri),
                  icon: const Icon(Icons.download_outlined),
                  label: const Text('تحميل'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _editNote(StudyNote note) async {
    final updated = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          _EditNoteDialog(note: note, noteRepository: widget.noteRepository),
    );

    if (!mounted) return;

    if (updated == true) {
      _refresh();

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('تم تعديل الملخص بنجاح')));
    }
  }

  Future<void> _deleteNote(StudyNote note) async {
    if (_isDeleting) return;

    setState(() {
      _isDeleting = true;
    });

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('حذف الملخص'),
          content: const Text(
            'هل أنت متأكد من حذف هذا الملخص؟ '
            'لا يمكن التراجع عن العملية.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('حذف'),
            ),
          ],
        ),
      );

      if (!mounted || confirmed != true) return;

      final fileDeleted = await widget.noteRepository.deleteNote(note.id);

      if (!mounted) return;

      _refresh();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            fileDeleted
                ? 'تم حذف الملخص بنجاح'
                : 'تم حذف الملخص، لكن تعذر تأكيد حذف الملف من التخزين',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('تعذر إكمال عملية الحذف')));
    } finally {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
    }
  }

  Future<void> _showInteractions(StudyNote note) async {
    final openFile = await showDialog<bool>(
      context: context,
      builder: (context) => NoteInteractionsDialog(
        note: note,
        noteRepository: widget.noteRepository,
        onRatingChanged: () {
          if (mounted) {
            _refresh();
          }
        },
      ),
    );

    if (!mounted) return;

    if (openFile == true) {
      _openNote(note);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.courseName)),

      floatingActionButton: ListenableBuilder(
        listenable: widget.authController,
        builder: (context, child) {
          final auth = widget.authController;

          return FloatingActionButton.extended(
            onPressed: auth.isLoading ? null : _publish,
            icon: Icon(auth.hasSession ? Icons.add : Icons.login),
            label: Text(auth.hasSession ? 'نشر ملخص' : 'سجّل الدخول للنشر'),
          );
        },
      ),

      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: FutureBuilder<List<StudyNote>>(
                future: _notesFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('تعذر تحميل الملخصات'),
                          const SizedBox(height: AppSpacing.md),
                          OutlinedButton(
                            onPressed: _refresh,
                            child: const Text('إعادة المحاولة'),
                          ),
                        ],
                      ),
                    );
                  }

                  final notes = snapshot.data ?? const <StudyNote>[];

                  if (notes.isEmpty) {
                    return const Center(
                      child: Text(
                        'لا توجد ملخصات لهذا المقرر حتى الآن',
                        textAlign: TextAlign.center,
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.only(bottom: 100),
                    itemCount: notes.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final note = notes[index];

                      return Card(
                        child: ListTile(
                          leading: const Icon(Icons.description_outlined),
                          title: Text(note.title),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                note.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),

                              const SizedBox(height: AppSpacing.xs),

                              Text(note.fileType.toUpperCase()),

                              Row(
                                children: [
                                  const Icon(
                                    Icons.star,
                                    color: Colors.amber,
                                    size: 18,
                                  ),

                                  const SizedBox(width: AppSpacing.xs),

                                  Text(
                                    note.ratingCount == 0
                                        ? 'لا توجد تقييمات'
                                        : '${note.averageRating.toStringAsFixed(1)} '
                                              '(${note.ratingCount})',
                                  ),
                                ],
                              ),
                            ],
                          ),

                          trailing: ListenableBuilder(
                            listenable: widget.authController,
                            builder: (context, child) {
                              final isOwner =
                                  widget.authController.hasSession &&
                                  widget.noteRepository.currentUserId ==
                                      note.authorId;

                              if (!isOwner) {
                                return const Icon(Icons.chevron_left);
                              }

                              return PopupMenuButton<String>(
                                enabled: !_isDeleting,
                                tooltip: 'خيارات الملخص',
                                onSelected: (value) {
                                  if (value == 'edit') {
                                    _editNote(note);
                                  } else if (value == 'delete') {
                                    _deleteNote(note);
                                  }
                                },
                                itemBuilder: (context) => const [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Text('تعديل الملخص'),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text('حذف الملخص'),
                                  ),
                                ],
                              );
                            },
                          ),

                          onTap: () => _showInteractions(note),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PublishNoteDialog extends StatefulWidget {
  final String courseId;
  final NoteRepository noteRepository;

  const _PublishNoteDialog({
    required this.courseId,
    required this.noteRepository,
  });

  @override
  State<_PublishNoteDialog> createState() => _PublishNoteDialogState();
}

class _PublishNoteDialogState extends State<_PublishNoteDialog> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  XFile? _file;
  String? _fileType;
  String? _error;

  bool _isLoading = false;

  static const _maxFileSize = 20 * 1024 * 1024;

  static const _allowedExtensions = [
    'pdf',
    'doc',
    'docx',
    'jpg',
    'jpeg',
    'png',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();

    super.dispose();
  }

  Future<void> _pickFile() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'Study notes',
            extensions: _allowedExtensions,
            uniformTypeIdentifiers: [
              'com.adobe.pdf',
              'com.microsoft.word.doc',
              'org.openxmlformats.wordprocessingml.document',
              'public.jpeg',
              'public.png',
            ],
          ),
        ],
      );

      if (file == null || !mounted) return;

      final extension = file.name.split('.').last.toLowerCase();

      final size = await file.length();

      if (!mounted) return;

      if (!_allowedExtensions.contains(extension)) {
        setState(() {
          _error = 'صيغة الملف غير مدعومة';
        });
        return;
      }

      if (size <= 0 || size > _maxFileSize) {
        setState(() {
          _error = 'يجب ألا يكون الملف فارغًا أو أكبر من 20 MB';
        });
        return;
      }

      setState(() {
        _file = file;
        _fileType = extension;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error = 'تعذر اختيار الملف';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _submit() async {
    if (_isLoading) return;

    if (_formKey.currentState?.validate() != true) return;

    final file = _file;
    final fileType = _fileType;

    if (file == null || fileType == null) {
      setState(() {
        _error = 'يرجى اختيار ملف الملخص';
      });
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final bytes = await file.readAsBytes();

      await widget.noteRepository.publishNote(
        courseId: widget.courseId,
        title: _titleController.text,
        description: _descriptionController.text,
        fileType: fileType,
        bytes: bytes,
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (error) {
      debugPrint('Publish note error: $error');
      if (!mounted) return;

      setState(() {
        _error = 'تعذر نشر الملخص، يرجى المحاولة مرة أخرى';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isLoading,
      child: AlertDialog(
        title: const Text('نشر ملخص'),

        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _titleController,
                    enabled: !_isLoading,
                    maxLength: 100,
                    decoration: const InputDecoration(
                      labelText: 'عنوان الملخص',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'يرجى إدخال عنوان الملخص';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: AppSpacing.md),

                  TextFormField(
                    controller: _descriptionController,
                    enabled: !_isLoading,
                    maxLength: 300,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'وصف الملخص'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'يرجى إدخال وصف الملخص';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: AppSpacing.md),

                  OutlinedButton.icon(
                    onPressed: _isLoading ? null : _pickFile,
                    icon: const Icon(Icons.attach_file),
                    label: const Text('اختيار ملف'),
                  ),

                  if (_file != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      _file!.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],

                  const SizedBox(height: AppSpacing.sm),

                  const Text(
                    'PDF, Word, JPG, PNG — 20 MB',
                    textAlign: TextAlign.center,
                  ),

                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),

        actions: [
          TextButton(
            onPressed: _isLoading ? null : () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),

          FilledButton(
            onPressed: _isLoading ? null : _submit,
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('نشر'),
          ),
        ],
      ),
    );
  }
}

class _EditNoteDialog extends StatefulWidget {
  final StudyNote note;
  final NoteRepository noteRepository;

  const _EditNoteDialog({required this.note, required this.noteRepository});

  @override
  State<_EditNoteDialog> createState() => _EditNoteDialogState();
}

class _EditNoteDialogState extends State<_EditNoteDialog> {
  final _formKey = GlobalKey<FormState>();

  late String _title;
  late String _description;

  bool _isLoading = false;
  String? _error;

  Future<void> _save() async {
    if (_isLoading) return;

    final form = _formKey.currentState;

    if (form == null || !form.validate()) return;

    form.save();

    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      await widget.noteRepository.updateNote(
        noteId: widget.note.id,
        title: _title,
        description: _description,
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error = 'تعذر تعديل الملخص';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isLoading,
      child: AlertDialog(
        title: const Text('تعديل الملخص'),

        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    initialValue: widget.note.title,
                    enabled: !_isLoading,
                    maxLength: 100,
                    decoration: const InputDecoration(
                      labelText: 'عنوان الملخص',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'يرجى إدخال عنوان الملخص';
                      }

                      return null;
                    },
                    onSaved: (value) {
                      _title = value!.trim();
                    },
                  ),

                  const SizedBox(height: AppSpacing.md),

                  TextFormField(
                    initialValue: widget.note.description,
                    enabled: !_isLoading,
                    maxLength: 300,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'وصف الملخص'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'يرجى إدخال وصف الملخص';
                      }

                      return null;
                    },
                    onSaved: (value) {
                      _description = value!.trim();
                    },
                  ),

                  if (_error != null)
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),

        actions: [
          TextButton(
            onPressed: _isLoading ? null : () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),

          FilledButton(
            onPressed: _isLoading ? null : _save,
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('حفظ التعديلات'),
          ),
        ],
      ),
    );
  }
}

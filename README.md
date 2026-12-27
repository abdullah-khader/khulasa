# خُلاصة | KHULASA

Khulasa is a web application that helps university students
share and find study notes in one place.

## Features

- Create an account and log in.
- Reset your password.
- Browse and search for courses.
- Upload, edit, and delete study notes.
- View and download notes.
- Rate and comment on notes.
- Save notes to favorites.
- Edit your personal profile.
- Switch between light and dark mode.
- Use the website on mobile and desktop.

## Technologies

- Flutter and Dart
- Supabase
- PostgreSQL
- Git and GitHub

## How to Run

1. Install Flutter.
2. Clone this repository.
3. Run `flutter pub get`.
4. Create `supabase.dev.json` in the project folder:

```json
{
  "SUPABASE_URL": "YOUR_PROJECT_URL",
  "SUPABASE_PUBLISHABLE_KEY": "YOUR_PUBLISHABLE_KEY"
}
```

5. Set up the database using the files in `database/sql/`.
6. Configure Supabase authentication, email, and storage.
7. Run the following command:

```bash
flutter run -d chrome --dart-define-from-file=supabase.dev.json
```

## Security

The project uses Supabase Authentication, Row Level Security
(RLS), and private storage to protect user data and files.

## Future Improvements

- Add more courses.
- Add English language support.
- Add an admin dashboard.
- Add download statistics.

## Team

- Abdullah Khader
- Hattan Saud Alzahrani
- Baraa Bandar Khani
- Faisal Basil Al Zahrani

## Live Website

https://khulasa-rsti.onrender.com/
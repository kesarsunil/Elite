# College Management System

A Flutter application with Firebase integration for managing HOD, Faculty, and Student accounts.

## Features

### 🎯 Three User Roles

1. **HOD (Head of Department)**
   - Login with credentials: `99230041026@gmail.com` / `123456`
   - Add Faculty members with email and password
   - Add Students with email and password
   - View all Faculty and Students
   - Delete Faculty and Students

2. **Faculty**
   - Login with credentials created by HOD
   - View personal dashboard
   - Access to faculty features (courses, students, assignments)

3. **Students**
   - Login with credentials created by HOD
   - View personal dashboard
   - Access to student features (courses, assignments, attendance, grades)

## Setup Instructions

### Prerequisites

- Flutter SDK installed
- Firebase project configured
- Internet connection for Firebase

### Installation

1. **Install Dependencies**

   ```bash
   flutter pub get
   ```

2. **Run the App**

   ```bash
   # For Windows
   flutter run -d windows

   # For Android
   flutter run -d android

   # For iOS
   flutter run -d ios

   # For Web
   flutter run -d chrome
   ```

## Usage Flow

### HOD Login

1. Select "Head of Department" from the main screen
2. Enter email: `99230041026@gmail.com`
3. Enter password: `123456`
4. Access HOD Dashboard

### Adding Faculty

1. Login as HOD
2. Click on "Faculty" tab (bottom navigation)
3. Click "Add Faculty" button
4. Enter Faculty details:
   - Name
   - Email
   - Password
5. Click "Add"
6. Faculty can now login with these credentials

### Adding Students

1. Login as HOD
2. Click on "Students" tab (bottom navigation)
3. Click "Add Student" button
4. Enter Student details:
   - Name
   - Email
   - Password
5. Click "Add"
6. Student can now login with these credentials

### Faculty Login

1. Select "Faculty" from the main screen
2. Enter email and password (provided by HOD)
3. Access Faculty Dashboard

### Student Login

1. Select "Student" from the main screen
2. Enter email and password (provided by HOD)
3. Access Student Dashboard

## Firebase Collections

The app uses the following Firestore collections:

### `faculty` Collection

```json
{
  "name": "Faculty Name",
  "email": "faculty@example.com",
  "password": "password123",
  "createdAt": "2026-01-30T..."
}
```

### `students` Collection

```json
{
  "name": "Student Name",
  "email": "student@example.com",
  "password": "password123",
  "createdAt": "2026-01-30T..."
}
```

## Project Structure

```
lib/
├── main.dart                          # Main app entry point
├── firebase_options.dart              # Firebase configuration
├── services/
│   ├── auth_service.dart             # Authentication logic
│   └── firebase_service.dart         # General Firebase operations
└── screens/
    ├── login_selection_page.dart     # Main login selection screen
    ├── hod_login_page.dart           # HOD login screen
    ├── hod_dashboard.dart            # HOD dashboard with add/view/delete
    ├── faculty_login_page.dart       # Faculty login screen
    ├── faculty_page.dart             # Faculty dashboard
    ├── student_login_page.dart       # Student login screen
    └── student_page.dart             # Student dashboard
```

## Security Note

⚠️ **Important**: This app stores passwords in plain text in Firestore. This is for demonstration purposes only. In a production app, you should:

1. Use Firebase Authentication instead of storing passwords
2. Never store plain text passwords
3. Implement proper authentication and authorization
4. Add password hashing if you must store passwords
5. Add email verification
6. Add password reset functionality

## Default Credentials

**HOD Account** (Hardcoded):

- Email: `99230041026@gmail.com`
- Password: `123456`

**Faculty & Students**: Created by HOD through the dashboard

## Troubleshooting

### Firebase Connection Issues

- Ensure Firebase is properly configured
- Check internet connection
- Verify `firebase_options.dart` is correctly generated

### Login Issues

- Faculty/Students must be added by HOD first
- Check email and password are correct
- Ensure Firebase Firestore has proper read/write rules

### Build Issues

```bash
# Clean and rebuild
flutter clean
flutter pub get
flutter run
```

## Firebase Rules (Development)

For testing, use these Firestore rules:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if true;
    }
  }
}
```

⚠️ **Warning**: These rules allow unrestricted access. Update for production!

## Future Enhancements

- [ ] Implement proper Firebase Authentication
- [ ] Add course management
- [ ] Add assignment submission
- [ ] Add attendance tracking
- [ ] Add grade management
- [ ] Add notifications
- [ ] Add profile editing
- [ ] Add password reset
- [ ] Add role-based permissions
- [ ] Add data validation

## Support

For issues or questions, please check:

1. Flutter SDK version compatibility
2. Firebase project configuration
3. Internet connectivity
4. Firestore rules

---

**Built with Flutter 💙 and Firebase 🔥**

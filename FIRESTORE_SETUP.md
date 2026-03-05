# 🔥 FIRESTORE SETUP INSTRUCTIONS

## IMPORTANT: Configure Firestore Rules

Your app cannot write to Firestore because of security rules. Follow these steps:

### Step 1: Go to Firebase Console

1. Open your browser and go to: https://console.firebase.google.com
2. Select your project: **fatt-3b2a1**

### Step 2: Configure Firestore Database Rules

1. Click on **"Firestore Database"** in the left sidebar
2. Click on the **"Rules"** tab at the top
3. Replace the existing rules with this (for development):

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

4. Click **"Publish"** button

### ⚠️ Important Notes:

**These rules allow anyone to read/write to your database!**

- This is ONLY for development/testing
- For production, use proper authentication rules like:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Faculty collection
    match /faculty/{document} {
      allow read: if true;
      allow write: if true; // In production, add proper auth checks
    }

    // Students collection
    match /students/{document} {
      allow read: if true;
      allow write: if true; // In production, add proper auth checks
    }
  }
}
```

### Step 3: Verify Setup

1. After publishing the rules, restart your Flutter app
2. Login as HOD (99230041026@gmail.com / 123456)
3. Add a Faculty or Student
4. Go back to Firebase Console → Firestore Database → Data tab
5. You should see `faculty` or `students` collections appear!

### Troubleshooting

If data still doesn't appear:

1. **Check terminal/debug console** for error messages
2. **Verify internet connection** - Firestore needs internet
3. **Check Firebase project** - Make sure you're in the correct project
4. **Clear app data** and restart

### Alternative: Test Mode

When creating Firestore, if asked, select **"Start in test mode"** - this gives you 30 days of open access.

---

## Quick Visual Guide:

```
Firebase Console
    ↓
Firestore Database (left sidebar)
    ↓
Rules (top tab)
    ↓
Replace rules with the code above
    ↓
Click "Publish"
    ↓
Restart your app
    ↓
✅ Data should now save!
```

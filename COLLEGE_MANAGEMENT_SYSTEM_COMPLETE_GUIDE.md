# College Attendance & Management System (FATT) — Master Manual

> 📌 **Download Your Ready PDF Document:**  
> The complete, formatted PDF manual is generated and ready to download/print at:  
> [`College_Management_System_Complete_Guide.pdf`](file:///c:/Users/KESAR/Desktop/fatt/College_Management_System_Complete_Guide.pdf)  
> Also viewable in your browser at:  
> [`College_Management_System_Complete_Guide.html`](file:///c:/Users/KESAR/Desktop/fatt/College_Management_System_Complete_Guide.html)

---

## 📑 Master Contents
1. [Project Executive Summary & Technology Stack](#1-project-executive-summary--technology-stack)
2. [Complete Package Directory from pubspec.yaml (Versions & Roles)](#2-complete-package-directory-from-pubspecyaml)
3. [Firebase Cloud Architecture & Firestore Collections Structure](#3-firebase-cloud-architecture--firestore-collections-structure)
4. [Visual System Flowcharts & Process Block Diagrams](#4-visual-system-flowcharts--process-block-diagrams)
5. [Step-by-Step Terminal Commands Reference Guide](#5-step-by-step-terminal-commands-reference-guide)
6. [Connecting Your Phone via USB & Viewing Everything Live](#6-connecting-your-phone-via-usb--viewing-everything-live)
7. [How to Update the Application (Cloud Data vs App Binary)](#7-how-to-update-the-application)
8. [How to Install and Set Up on Another Laptop (Fresh Machine Walkthrough)](#8-how-to-install-and-set-up-on-another-laptop)
9. [Codebase Directory Structure & File Map](#9-codebase-directory-structure--file-map)
10. [Administrative Instructions: Who to Add & Configuration (No Code)](#10-administrative-instructions-who-to-add--configuration)
11. [PDF Document Handling & Verification Operations](#11-pdf-document-handling--verification-operations)
12. [Default System Credentials & Diagnostic Checklist](#12-default-system-credentials--diagnostic-checklist)

---

## 1. Project Executive Summary & Technology Stack

The **College Attendance & Management Portal** (`fatt`) is an enterprise-grade academic administration mobile and desktop application. It automates period-wise student attendance verification, real-time push notifications, leave sanction workflows (Medical/On-Duty), academic grievance resolution, class schedules, and SOS emergency alerts.

| Technology Layer | Tool / Engine | Exact Role in Project |
| :--- | :--- | :--- |
| **Core Language** | **Dart (SDK ^3.9.0)** | Primary object-oriented language for client-side state, models, and async services. |
| **App Framework** | **Flutter SDK** | Cross-platform reactive UI engine compiling to native ARM64 Android APK, Windows Desktop, & Web. |
| **Cloud Database** | **Google Cloud Firestore** | NoSQL document database providing real-time data synchronization across all devices. |
| **Push Notifications** | **Firebase Cloud Messaging (FCM)** | Sends automated present/absent notices and SOS alerts to phones even when app is closed. |
| **Local Notifications** | **Flutter Local Notifications** | Immediate on-device notification tray popups, sound triggers, and lock-screen alerts. |
| **Emergency Sensing** | **Accelerometer Sensor (Shake)** | Detects 3 rapid phone shakes to trigger instant SOS alarm to Student Affairs. |
| **Document Handling** | **FilePicker & URL Launcher** | Allows students to attach medical/OD PDF files and enables faculty to view/download them. |
| **Build Tools** | **Gradle 8+ / Android SDK / ADB** | Android packaging, USB debugging bridge, APK compilation, and device logcat streaming. |

---

## 2. Complete Package Directory from pubspec.yaml

All dependencies declared in [`pubspec.yaml`](file:///c:/Users/KESAR/Desktop/fatt/pubspec.yaml) with exact versions and operational purposes:

| Package Name | Version | Category | Exact Role & Functionality in Codebase |
| :--- | :--- | :--- | :--- |
| **flutter** | `SDK` | Core Framework | Material Design UI system, animation controllers, responsive layouts. |
| **cupertino_icons** | `^1.0.8` | Icon Assets | iOS-styled icon assets complementing standard Material Design icons. |
| **firebase_core** | `^3.8.0` | Firebase Foundation | Initializes Firebase connection across Android, Windows, and Chrome via options. |
| **cloud_firestore** | `^5.6.0` | NoSQL Database | Stores schedules, attendance records, users, leave requests, jobs, and complaints. |
| **firebase_messaging** | `^15.1.4` | Push Service | Receives background notifications from Firebase server when app is suspended/closed. |
| **flutter_local_notifications** | `^18.0.1` | Notification Tray | Presents customized heads-up banners, vibration, and lockscreen attendance alerts. |
| **intl** | `^0.19.0` | Formatting | Provides standard timestamp formatting (e.g., EEEE for day-of-week, yyyy-MM-dd). |
| **http** | `^1.2.0` | Networking | Handles REST API communications and FCM HTTP v1 push payload requests. |
| **url_launcher** | `^6.3.0` | File / Web Launch | Launches attached student PDF proofs into native PDF reader apps or web browser. |
| **image_picker** | `^1.1.2` | Camera / Gallery | Captures photo evidence for student complaints and base64 compression. |
| **shared_preferences** | `^2.3.3` | Local Storage | Persists offline login tokens, user email, and last notification timestamps. |
| **file_picker** | `^13.1.0` | File System | Enables students to browse and attach PDF medical certificates and OD approval letters. |
| **shake** | `^3.0.0` | Sensors / SOS | Listens to hardware accelerometer; triggers emergency SOS after 3 rapid shakes. |
| **connectivity_plus** | `^7.3.1` | Network Status | Detects active Wi-Fi / cellular connections; shows offline badges during network loss. |
| **flutter_lints** | `^5.0.0` | Code Quality | Dev dependency enforcing strict Dart syntax, safety guidelines, and style rules. |

---

## 3. Firebase Cloud Architecture & Firestore Collections Structure

All application data resides in **Google Cloud Firestore**. The system employs 10 structured collections with real-time listeners for instant synchronization:

| Collection Name | Key Document Fields | Operational Purpose & Relationship |
| :--- | :--- | :--- |
| **faculty** | `name`, `email`, `password`, `createdAt` | Faculty login credentials. Created exclusively by HOD in Admin Portal. |
| **students** | `name`, `email`, `password`, `createdAt` | Student registry. Created by HOD; automatically populates all class rosters. |
| **schedules** | `facultyEmail`, `facultyName`, `className`, `dayOfWeek`, `startTime`, `endTime`, `timeSlot` | Time slots assigned by HOD. Filtered by faculty email and today's day of week. |
| **attendance** | `facultyEmail`, `facultyName`, `subject`, `date`, `timeSlot`, `students: [{email, name, present}]` | Period attendance record. Automatically updates student attendance percentages. |
| **queries** | `studentEmail`, `studentName`, `facultyEmail`, `facultyName`, `queryText`, `status`, `createdAt` | Discrepancy tickets submitted by students. Status: Pending (🟡) or Resolved (🟢). |
| **leave_requests** | `studentEmail`, `studentName`, `type (medical/onduty)`, `absentClasses`, `reason`, `proofUrl`, `status` | Leave applications with attached PDF proof. Reviewed & approved by faculty. |
| **jobs** | `title`, `company`, `description`, `createdAt` | Career and placement opportunities published by HOD for all students. |
| **credit_claims** | `studentEmail`, `studentName`, `category`, `proofUrl`, `status`, `createdAt` | Academic & extracurricular credit point claims submitted for HOD review. |
| **student_affairs_complaints** | `studentEmail`, `studentName`, `category`, `subject`, `description`, `timestamp`, `status` | Grievance reports (Ragging, Hostel, Academic, SOS Emergency) for Student Affairs. |
| **pendingNotifications** | `targetRole`, `studentEmail`, `title`, `body`, `status`, `type`, `createdAt` | Asynchronous push notification queue dispatched via FCM background service. |

---

## 4. Visual System Flowcharts & Process Block Diagrams

### A. Master System Role & Navigation Flowchart
```
+---------------------------------------------------------------------------------------------------------+
|                                     LOGIN SELECTION SCREEN (main.dart)                                  |
+---------------------+-----------------------------+-------------------------------+---------------------+
                      |                             |                               |
                      v                             v                               v
         [ HOD / ADMIN PORTAL ]            [ FACULTY PORTAL ]               [ STUDENT PORTAL ]
         Default: 99230041026@gmail.com    Created by HOD in Admin          Created by HOD in Admin
         Password: 123456                  Password set by HOD              Password set by HOD
                      |                             |                               |
         +------------+------------+       +--------+--------+             +--------+--------+
         |                         |       |                 |             |                 |
         v                         v       v                 v             v                 v
    [Tab 1: Faculty]         [Tab 2: Stud] [Take Attendance] [Attendance]  [My Attendance]   [Leave Apply]
    - Add Faculty            - Add Student - Day-filtered    [History]     - % Warning (<75%)- Attach PDF
    - Assign Schedules (🕐)  - Delete User - Submit to Cloud - Edit in 24h - Session History - OD / Medical
    [Tab 3: Placements]      [Tab 4: Claim] - Dispatches FCM - View Stats  [Digital ID Card] [Shake SOS]
    - Add Job Openings       - View Claims [Student Queries] [Leave Reqs]  - Timetable       - 3x Accelerom
+---------------------------------------------------------------------------------------------------------+
```

### B. Daily Attendance Recording & Notification Pipeline
```
[ Faculty Opens 'Take Attendance' ]
                |
                v
[ Queries Firestore: schedules where facultyEmail == current AND dayOfWeek == Today ]
                |
        +-------+-------+
        |               |
  [ Has Classes ]  [ No Classes Scheduled ] ---> Display: "No classes scheduled for today. Contact HOD."
        |
        v
[ Select Class Period & Load Registered Students ]
        |
        v
[ Faculty Toggles Present (P) / Absent (A) & Clicks 'Submit Attendance' ]
        |
        v
[ Save to 'attendance' Collection + Calculate Student % in Real Time ]
        |
        +-----------------------------------+
        |                                   |
        v                                   v
  [ Student Marked Present ]          [ Student Marked Absent ]
  FCM Payload: "Attendance: Present"   FCM Payload: "Attendance: Absent"
  Body: Class, Time, Faculty Name     Body: Class, Time, Faculty Name
        |                                   |
        +-----------------+-----------------+
                          |
                          v
        [ Phones Receive Popups (Even If App Closed / Phone Locked) ]
```

---

## 5. Step-by-Step Terminal Commands Reference Guide

Execute these commands from PowerShell or Command Prompt inside the project root folder (`c:\Users\KESAR\Desktop\fatt`):

| Operation | Exact Terminal Command | Expected Action / Description |
| :--- | :--- | :--- |
| **1. Check Environment** | `flutter doctor -v` | Verifies Flutter SDK, Android Studio, Chrome, and connected toolchains. |
| **2. Fetch Packages** | `flutter pub get` | Downloads all dependencies declared in `pubspec.yaml` into project cache. |
| **3. Check Outdated** | `flutter pub outdated` | Scans pub.dev for newer versions of installed packages. |
| **4. Clean Project** | `flutter clean` | Deletes build directory and cached binaries to resolve compiler conflicts. |
| **5. List USB Devices** | `flutter devices`<br/>`adb devices` | Displays all smartphones, tablets, emulators, and desktop run targets. |
| **6. Run Live on Phone** | `flutter run -d android` | Builds debug APK, installs on connected phone, and starts hot-reload. |
| **7. Run on Windows** | `flutter run -d windows` | Compiles and launches as a high-performance native Windows desktop app. |
| **8. Run on Chrome** | `flutter run -d chrome` | Compiles web assets and launches an interactive browser session in Chrome. |
| **9. Build Release APK** | `flutter build apk --release` | Compiles standalone, optimized Android APK for production installation. |
| **10. Split ABI APKs** | `flutter build apk --split-per-abi` | Builds lightweight individual APKs for ARM64-v8a, armeabi-v7a, and x86_64. |
| **11. Install via USB** | `adb install -r build\app\outputs\flutter-apk\app-release.apk` | Pushes and installs the compiled APK directly onto your connected phone. |
| **12. View Live Logs** | `flutter logs`<br/>`adb logcat -s flutter` | Streams real-time debug print statements, FCM tokens, and error logs. |

---

## 6. Connecting Your Phone via USB & Viewing Everything Live

Follow these exact steps to connect any physical Android device to your computer:

| Step | Action on Phone / Computer | Verification & Result |
| :--- | :--- | :--- |
| **1. Developer Mode** | Open **Settings** &rarr; **About Phone** &rarr; tap **Build Number** 7 times continuously. | A toast notification displays: *"You are now a developer!"* |
| **2. USB Debugging** | Go to **Settings** &rarr; **System / Developer Options** &rarr; turn ON **USB Debugging**. | Allows your computer's ADB engine to communicate with the phone. |
| **3. Plug in Cable** | Connect the phone to your laptop using a high-quality USB data cable. | Phone displays popup: *"Allow USB Debugging from this computer?"* |
| **4. Authorize PC** | Check *"Always allow from this computer"* and tap **OK / Allow**. | The phone enters authorized debug bridge mode. |
| **5. Verify Bridge** | In laptop terminal, run: `adb devices` | Output shows your phone device serial number with status **device**. |
| **6. Install & Run** | Run: `flutter run -d android` | Compiles and launches the app directly on your phone screen. |

---

## 7. How to Update the Application

There are two categories of updates in the College Management System:
1. **Live Cloud Data Updates (Instant - No App Reinstall Required):**
   - Adding students, faculty members, class schedules, job postings, or credit claims takes effect immediately across all user devices via Firestore real-time websockets.
2. **Application Binary Updates (When Layout or Features Change):**
   - Open terminal &rarr; run `flutter clean` &rarr; run `flutter pub get`.
   - Build updated release APK: `flutter build apk --release`.
   - Install over existing app without losing data: `adb install -r build\app\outputs\flutter-apk\app-release.apk`.

---

## 8. How to Install and Set Up on Another Laptop

To set up and run this project on a brand new or secondary computer, follow these sequential steps:

1. **Install Git:** Download Git for Windows (`git-scm.com`) and run the installer.
2. **Install Flutter SDK:** Download official Flutter SDK (`docs.flutter.dev`). Extract to `C:\src\flutter`. Add `C:\src\flutter\bin` to your Windows User **PATH** environment variable.
3. **Install Android Studio:** Download Android Studio. Open SDK Manager &rarr; SDK Tools &rarr; check **Android SDK Command-line Tools**.
4. **Accept Android Licenses:** Open PowerShell on the new laptop and run:
   ```powershell
   flutter doctor --android-licenses
   ```
   Press `y` to accept all prompts.
5. **Install VS Code & Tools:** Install VS Code with the **Flutter** and **Dart** extensions.
6. **Verify Environment:** Run `flutter doctor -v` and confirm green checks for Flutter, Android Toolchain, and Chrome.
7. **Copy Project:** Copy the entire `fatt` project folder to the new laptop.
8. **Install Packages:** Open PowerShell in the project directory and run:
   ```powershell
   flutter pub get
   ```
9. **Launch Application:** Connect your phone via USB (or select Windows) and run:
   ```powershell
   flutter run -d android
   ```

---

## 9. Codebase Directory Structure & File Map

| Directory / File | Type | Architecture Role & Key File Details |
| :--- | :--- | :--- |
| **lib/main.dart** | Entry Point | Initializes Firebase, local notifications, shake sensors, and launches LoginSelectionPage. |
| **lib/screens/** | UI Screens (30) | All user screens: `hod_dashboard`, `take_attendance_page`, `student_page`, `faculty_page`, `student_affairs_page`, `apply_leave_page`, `digital_id_card_page`, `timetable_page`, etc. |
| **lib/services/** | Services (10) | Data access layer: `attendance_service`, `schedule_service`, `leave_service`, `fcm_service`, `notification_service`, `query_service`, `auth_service`, `token_service`, `sms_service`. |
| **lib/widgets/** | Components | Reusable UI widgets, interactive attendance cards, and status badge containers. |
| **assets/images/** | Static Assets | Stores `college_logo.png` (Kalasalingam Academy logo) and `dark_bg.png` backgrounds. |
| **android/app/** | Native Android | Contains `AndroidManifest.xml` (camera, storage, notification permissions) and `build.gradle`. |
| **pubspec.yaml** | Config Spec | Declares dependencies, fonts, asset paths, versions, and Flutter environment rules. |

---

## 10. Administrative Instructions: Who to Add & Configuration

All user access, permissions, and academic timetables must be established through the **Admin Portal** (No code edits needed):

| Who to Add | Where to Go in App | Required Input Fields | System Impact / Result |
| :--- | :--- | :--- | :--- |
| **Faculty Members** | HOD Dashboard &rarr; **Faculty Tab** &rarr; Click **Add Faculty** | • Full Name<br/>• Email Address<br/>• Initial Password | Creates account in Firestore. Faculty can immediately log in from main screen. |
| **Students** | HOD Dashboard &rarr; **Students Tab** &rarr; Click **Add Student** | • Full Name<br/>• Email Address<br/>• Initial Password | Enrolls student into system. Name will appear on all faculty attendance lists. |
| **Class Schedules (MANDATORY)** | HOD Dashboard &rarr; **Faculty Tab** &rarr; Click **Schedule Icon (🕐)** on faculty card | • Class Name (e.g. Math)<br/>• Day (Mon - Sat)<br/>• Time (e.g. 9:00 - 9:50 AM) | **Crucial:** Enables that faculty to take attendance on that specific weekday. |
| **Job Postings / Placements** | HOD Dashboard &rarr; **Placements Tab** &rarr; Click **Add Job Posting** | • Job Title<br/>• Company Name<br/>• Eligibility / Description | Publishes job to all students under Placement Hub for applications. |

---

## 11. PDF Document Handling & Verification Operations

| Workflow Phase | User Performing Action | Step-by-Step Operational Instructions |
| :--- | :--- | :--- |
| **1. PDF Attachment** | **Student** | 1. Student opens **"Apply Medical Leave"** or **"Apply On Duty"**.<br/>2. Under Proof Document section, taps **"Choose PDF File"**.<br/>3. System opens native phone file browser filtering exclusively for `.pdf` files.<br/>4. Student selects medical certificate or event sanction letter & submits application. |
| **2. PDF Inspection & Download** | **Faculty** | 1. Faculty opens **"Leave Requests"** from their dashboard.<br/>2. Applications with evidence display a red badge: **"Proof Document Attached"**.<br/>3. Faculty taps **"View PDF"** button.<br/>4. Phone's operating system automatically launches Google Drive Viewer, Adobe Reader, or Chrome.<br/>5. Faculty can view full document, zoom, download to phone storage, or print. |
| **3. Decision & Attendance Sync** | **Faculty** | 1. After verifying document, faculty taps **"Approve"** or **"Reject"**.<br/>2. When approved, attendance records for those missed classes are updated.<br/>3. Student is notified in real time on their **"Leave Status"** page. |

---

## 12. Default System Credentials & Diagnostic Checklist

### Credentials:
- **HOD (Super Admin):** `99230041026@gmail.com` / `123456`
- **Faculty Portal:** Set by HOD during registration (e.g., `alan@college.edu`)
- **Student Portal:** Set by HOD during registration (e.g., `sarah@student.edu`)
- **Student Affairs:** `studentaffairs@college.edu` / `123456`

### Diagnostic Checklist:
- **"No Schedule Available" in Take Attendance:** No timetable exists for **today's** day of the week for that faculty. The HOD must add a class schedule for today's weekday.
- **"Device Unauthorized" in `adb devices`:** Phone debug authorization was not accepted. Unplug & replug USB. Check phone screen and tap *"Always allow from this computer"*.
- **Unable to open attached PDF:** Install Google Drive or Adobe Acrobat Reader from Google Play Store.
- **Compilation Cache Error:** Run `flutter clean` followed by `flutter pub get`.

---
*Generated for the College Attendance & Management System (`fatt`).*

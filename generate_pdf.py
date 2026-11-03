import os
import sys
from reportlab.lib.pagesizes import letter
from reportlab.lib import colors
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.platypus import (
    SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle, PageBreak, KeepTogether, HRFlowable
)
from reportlab.pdfgen import canvas

class NumberedCanvas(canvas.Canvas):
    def __init__(self, *args, **kwargs):
        super(NumberedCanvas, self).__init__(*args, **kwargs)
        self._saved_page_states = []

    def showPage(self):
        self._saved_page_states.append(dict(self.__dict__))
        self._startPage()

    def save(self):
        num_pages = len(self._saved_page_states)
        for state in self._saved_page_states:
            self.__dict__.update(state)
            self.draw_page_decorations(num_pages)
            super(NumberedCanvas, self).showPage()
        super(NumberedCanvas, self).save()

    def draw_page_decorations(self, page_count):
        self.saveState()
        self.setFont("Helvetica-Bold", 8)
        self.setFillColor(colors.HexColor("#475569"))
        
        # Running Top Header (pages 2+)
        if self._pageNumber > 1:
            self.drawString(36, 756, "COLLEGE ATTENDANCE & MANAGEMENT SYSTEM (FATT) - COMPLETE MASTER MANUAL")
            self.drawRightString(letter[0] - 36, 756, "COMMANDS, WORKFLOWS & ARCHITECTURE")
            self.setStrokeColor(colors.HexColor("#cbd5e1"))
            self.setLineWidth(0.5)
            self.line(36, 750, letter[0] - 36, 750)

        # Running Bottom Footer (all pages)
        self.setFont("Helvetica", 8)
        page_text = f"Page {self._pageNumber} of {page_count}"
        self.drawRightString(letter[0] - 36, 24, page_text)
        self.drawString(36, 24, "CONFIDENTIAL & PROPRIETARY - ACADEMIC ADMINISTRATION PORTAL")
        self.setStrokeColor(colors.HexColor("#cbd5e1"))
        self.setLineWidth(0.5)
        self.line(36, 34, letter[0] - 36, 34)
        
        self.restoreState()

def create_manual(output_pdf_path):
    # Total width = 612. Margins = 36 left/right. Usable width = 540 pt.
    doc = SimpleDocTemplate(
        output_pdf_path,
        pagesize=letter,
        leftMargin=36,
        rightMargin=36,
        topMargin=46,
        bottomMargin=46
    )

    styles = getSampleStyleSheet()

    # Typography & Styles
    doc_title_style = ParagraphStyle(
        'DocTitle',
        parent=styles['Heading1'],
        fontName='Helvetica-Bold',
        fontSize=20,
        leading=24,
        textColor=colors.HexColor('#0f172a'),
        spaceAfter=4
    )
    
    doc_sub_style = ParagraphStyle(
        'DocSub',
        parent=styles['Normal'],
        fontName='Helvetica',
        fontSize=10,
        leading=14,
        textColor=colors.HexColor('#334155'),
        spaceAfter=10
    )

    h1_style = ParagraphStyle(
        'H1',
        parent=styles['Heading1'],
        fontName='Helvetica-Bold',
        fontSize=13,
        leading=16,
        textColor=colors.HexColor('#1e1b4b'),
        spaceBefore=12,
        spaceAfter=6,
        keepWithNext=True
    )

    h2_style = ParagraphStyle(
        'H2',
        parent=styles['Heading2'],
        fontName='Helvetica-Bold',
        fontSize=10.5,
        leading=14,
        textColor=colors.HexColor('#312e81'),
        spaceBefore=8,
        spaceAfter=4,
        keepWithNext=True
    )

    body = ParagraphStyle(
        'Body',
        parent=styles['Normal'],
        fontName='Helvetica',
        fontSize=8.5,
        leading=12,
        textColor=colors.HexColor('#1e293b'),
        spaceAfter=4
    )

    body_bold = ParagraphStyle(
        'BodyBold',
        parent=body,
        fontName='Helvetica-Bold'
    )

    bullet = ParagraphStyle(
        'Bullet',
        parent=body,
        leftIndent=12,
        firstLineIndent=-8,
        spaceAfter=2
    )

    cmd_box = ParagraphStyle(
        'CmdBox',
        parent=styles['Normal'],
        fontName='Courier-Bold',
        fontSize=8,
        leading=10.5,
        textColor=colors.HexColor('#0f172a'),
        backColor=colors.HexColor('#f1f5f9'),
        borderPadding=4,
        spaceBefore=2,
        spaceAfter=4
    )

    tbl_header = ParagraphStyle(
        'TblHdr',
        parent=body,
        fontName='Helvetica-Bold',
        fontSize=8.5,
        leading=11,
        textColor=colors.HexColor('#ffffff')
    )

    tbl_cell = ParagraphStyle(
        'TblCell',
        parent=body,
        fontSize=8,
        leading=11
    )

    tbl_cell_bold = ParagraphStyle(
        'TblCellBold',
        parent=tbl_cell,
        fontName='Helvetica-Bold'
    )

    diagram_style = ParagraphStyle(
        'Diagram',
        parent=styles['Normal'],
        fontName='Courier',
        fontSize=7.5,
        leading=9.5,
        textColor=colors.HexColor('#1e293b'),
        backColor=colors.HexColor('#f8fafc'),
        borderColor=colors.HexColor('#cbd5e1'),
        borderWidth=0.5,
        borderPadding=6,
        spaceBefore=4,
        spaceAfter=6
    )

    story = []

    # ================= PAGE 1 =================
    story.append(Paragraph("COLLEGE ATTENDANCE & MANAGEMENT SYSTEM (FATT)", doc_title_style))
    story.append(Paragraph("<b>End-to-End Technical & Operations Handbook:</b> Terminal Commands, USB Deployment, APK Packaging, Dependency Registry, Firebase Architecture, Workflows & Step-by-Step Administration", doc_sub_style))
    story.append(HRFlowable(width="100%", thickness=2, color=colors.HexColor('#4338ca'), spaceBefore=0, spaceAfter=8))

    story.append(Paragraph("1. Project Executive Summary & Core Technologies", h1_style))
    story.append(Paragraph(
        "The <b>College Attendance & Management Portal</b> (codebase: <code>fatt</code>) is an enterprise-grade academic administration mobile and desktop application. It automates period-wise student attendance verification, real-time push notifications, leave sanction workflows (Medical/On-Duty), academic grievance resolution, class schedules, and SOS emergency alerts.",
        body
    ))

    tech_summary = [
        [Paragraph("Technology Layer", tbl_header), Paragraph("Tool / Framework / Engine", tbl_header), Paragraph("Role & Application in Project", tbl_header)],
        [Paragraph("Core Language", tbl_cell_bold), Paragraph("Dart (SDK ^3.9.0)", tbl_cell), Paragraph("Primary object-oriented language for client-side state, models, and async services.", tbl_cell)],
        [Paragraph("App Framework", tbl_cell_bold), Paragraph("Flutter SDK", tbl_cell), Paragraph("Cross-platform reactive UI engine compiling to native ARM64 Android APK, Windows Desktop, & Web.", tbl_cell)],
        [Paragraph("Cloud Database", tbl_cell_bold), Paragraph("Google Cloud Firestore", tbl_cell), Paragraph("NoSQL document database providing real-time data synchronization across all devices.", tbl_cell)],
        [Paragraph("Push Notifications", tbl_cell_bold), Paragraph("Firebase Cloud Messaging (FCM)", tbl_cell), Paragraph("Sends automated present/absent notices and SOS alerts to phones even when app is closed.", tbl_cell)],
        [Paragraph("Local Notifications", tbl_cell_bold), Paragraph("Flutter Local Notifications", tbl_cell), Paragraph("Immediate on-device notification tray popups, sound triggers, and lock-screen alerts.", tbl_cell)],
        [Paragraph("Emergency Sensing", tbl_cell_bold), Paragraph("Accelerometer Sensor (Shake)", tbl_cell), Paragraph("Detects 3 rapid phone shakes to trigger instant SOS alarm to Student Affairs.", tbl_cell)],
        [Paragraph("Document Handling", tbl_cell_bold), Paragraph("FilePicker & URL Launcher", tbl_cell), Paragraph("Allows students to attach medical/OD PDF files and enables faculty to view/download them.", tbl_cell)],
        [Paragraph("Build Tools", tbl_cell_bold), Paragraph("Gradle 8+ / Android SDK / ADB", tbl_cell), Paragraph("Android packaging, USB debugging bridge, APK compilation, and device logcat streaming.", tbl_cell)],
    ]
    t_tech = Table(tech_summary, colWidths=[100, 150, 290])
    t_tech.setStyle(TableStyle([
        ('BACKGROUND', (0,0), (-1,0), colors.HexColor('#1e1b4b')),
        ('GRID', (0,0), (-1,-1), 0.5, colors.HexColor('#cbd5e1')),
        ('VALIGN', (0,0), (-1,-1), 'MIDDLE'),
        ('TOPPADDING', (0,0), (-1,-1), 3),
        ('BOTTOMPADDING', (0,0), (-1,-1), 3),
    ]))
    story.append(t_tech)
    story.append(Spacer(1, 6))

    story.append(Paragraph("2. Complete Package & Dependency Directory (pubspec.yaml)", h1_style))
    story.append(Paragraph(
        "Below is the exact package registry extracted directly from <code>pubspec.yaml</code>, detailing exact versions and functional purposes:",
        body
    ))

    packages_data = [
        [Paragraph("Package Name", tbl_header), Paragraph("Version", tbl_header), Paragraph("Category", tbl_header), Paragraph("Exact Role & Functionality in Codebase", tbl_header)],
        [Paragraph("flutter", tbl_cell_bold), Paragraph("SDK", tbl_cell), Paragraph("Core Framework", tbl_cell), Paragraph("Material Design UI system, animation controllers, responsive layouts.", tbl_cell)],
        [Paragraph("cupertino_icons", tbl_cell_bold), Paragraph("^1.0.8", tbl_cell), Paragraph("Icon Assets", tbl_cell), Paragraph("iOS-styled icon assets complementing standard Material Design icons.", tbl_cell)],
        [Paragraph("firebase_core", tbl_cell_bold), Paragraph("^3.8.0", tbl_cell), Paragraph("Firebase Foundation", tbl_cell), Paragraph("Initializes Firebase connection across Android, Windows, and Chrome via options.", tbl_cell)],
        [Paragraph("cloud_firestore", tbl_cell_bold), Paragraph("^5.6.0", tbl_cell), Paragraph("NoSQL Database", tbl_cell), Paragraph("Stores schedules, attendance records, users, leave requests, jobs, and complaints.", tbl_cell)],
        [Paragraph("firebase_messaging", tbl_cell_bold), Paragraph("^15.1.4", tbl_cell), Paragraph("Push Service", tbl_cell), Paragraph("Receives background notifications from Firebase server when app is suspended/closed.", tbl_cell)],
        [Paragraph("flutter_local_notifications", tbl_cell_bold), Paragraph("^18.0.1", tbl_cell), Paragraph("Notification Tray", tbl_cell), Paragraph("Presents customized heads-up banners, vibration, and lockscreen attendance alerts.", tbl_cell)],
        [Paragraph("intl", tbl_cell_bold), Paragraph("^0.19.0", tbl_cell), Paragraph("Formatting", tbl_cell), Paragraph("Provides standard timestamp formatting (e.g., EEEE for day-of-week, yyyy-MM-dd).", tbl_cell)],
        [Paragraph("http", tbl_cell_bold), Paragraph("^1.2.0", tbl_cell), Paragraph("Networking", tbl_cell), Paragraph("Handles REST API communications and FCM HTTP v1 push payload requests.", tbl_cell)],
        [Paragraph("url_launcher", tbl_cell_bold), Paragraph("^6.3.0", tbl_cell), Paragraph("File / Web Launch", tbl_cell), Paragraph("Launches attached student PDF proofs into native PDF reader apps or web browser.", tbl_cell)],
        [Paragraph("image_picker", tbl_cell_bold), Paragraph("^1.1.2", tbl_cell), Paragraph("Camera / Gallery", tbl_cell), Paragraph("Captures photo evidence for student complaints and base64 compression.", tbl_cell)],
        [Paragraph("shared_preferences", tbl_cell_bold), Paragraph("^2.3.3", tbl_cell), Paragraph("Local Storage", tbl_cell), Paragraph("Persists offline login tokens, user email, and last notification timestamps.", tbl_cell)],
        [Paragraph("file_picker", tbl_cell_bold), Paragraph("^13.1.0", tbl_cell), Paragraph("File System", tbl_cell), Paragraph("Enables students to browse and attach PDF medical certificates and OD approval letters.", tbl_cell)],
        [Paragraph("shake", tbl_cell_bold), Paragraph("^3.0.0", tbl_cell), Paragraph("Sensors / SOS", tbl_cell), Paragraph("Listens to hardware accelerometer; triggers emergency SOS after 3 rapid shakes.", tbl_cell)],
        [Paragraph("connectivity_plus", tbl_cell_bold), Paragraph("^7.3.1", tbl_cell), Paragraph("Network Status", tbl_cell), Paragraph("Detects active Wi-Fi / cellular connections; shows offline badges during network loss.", tbl_cell)],
        [Paragraph("flutter_lints", tbl_cell_bold), Paragraph("^5.0.0", tbl_cell), Paragraph("Code Quality", tbl_cell), Paragraph("Dev dependency enforcing strict Dart syntax, safety guidelines, and style rules.", tbl_cell)],
    ]
    t_packages = Table(packages_data, colWidths=[95, 45, 90, 310])
    t_packages.setStyle(TableStyle([
        ('BACKGROUND', (0,0), (-1,0), colors.HexColor('#312e81')),
        ('GRID', (0,0), (-1,-1), 0.5, colors.HexColor('#cbd5e1')),
        ('VALIGN', (0,0), (-1,-1), 'MIDDLE'),
        ('TOPPADDING', (0,0), (-1,-1), 2.5),
        ('BOTTOMPADDING', (0,0), (-1,-1), 2.5),
    ]))
    story.append(t_packages)

    story.append(PageBreak())

    # ================= PAGE 2 =================
    story.append(Paragraph("3. Firebase Cloud Architecture & Firestore Collections", h1_style))
    story.append(Paragraph(
        "All application data resides in <b>Google Cloud Firestore</b>. The system employs 10 structured collections with real-time listeners for instant synchronization:",
        body
    ))

    firestore_data = [
        [Paragraph("Collection Name", tbl_header), Paragraph("Key Document Fields", tbl_header), Paragraph("Operational Purpose & Relationship", tbl_header)],
        [Paragraph("faculty", tbl_cell_bold), Paragraph("name, email, password, createdAt", tbl_cell), Paragraph("Faculty login credentials. Created exclusively by HOD in Admin Portal.", tbl_cell)],
        [Paragraph("students", tbl_cell_bold), Paragraph("name, email, password, createdAt", tbl_cell), Paragraph("Student registry. Created by HOD; automatically populates all class rosters.", tbl_cell)],
        [Paragraph("schedules", tbl_cell_bold), Paragraph("facultyEmail, facultyName, className, dayOfWeek, startTime, endTime, timeSlot", tbl_cell), Paragraph("Time slots assigned by HOD. Filtered by faculty email and today's day of week.", tbl_cell)],
        [Paragraph("attendance", tbl_cell_bold), Paragraph("facultyEmail, facultyName, subject, date, timeSlot, students: [{email, name, present}]", tbl_cell), Paragraph("Period attendance record. Automatically updates student attendance percentages.", tbl_cell)],
        [Paragraph("queries", tbl_cell_bold), Paragraph("studentEmail, studentName, facultyEmail, facultyName, queryText, status, createdAt", tbl_cell), Paragraph("Discrepancy tickets submitted by students. Status: Pending (🟡) or Resolved (🟢).", tbl_cell)],
        [Paragraph("leave_requests", tbl_cell_bold), Paragraph("studentEmail, studentName, type (medical/onduty), absentClasses, reason, proofUrl, status", tbl_cell), Paragraph("Leave applications with attached PDF proof. Reviewed & approved by faculty.", tbl_cell)],
        [Paragraph("jobs", tbl_cell_bold), Paragraph("title, company, description, createdAt", tbl_cell), Paragraph("Career and placement opportunities published by HOD for all students.", tbl_cell)],
        [Paragraph("credit_claims", tbl_cell_bold), Paragraph("studentEmail, studentName, category, proofUrl, status, createdAt", tbl_cell), Paragraph("Academic & extracurricular credit point claims submitted for HOD review.", tbl_cell)],
        [Paragraph("student_affairs_complaints", tbl_cell_bold), Paragraph("studentEmail, studentName, category, subject, description, timestamp, status", tbl_cell), Paragraph("Grievance reports (Ragging, Hostel, Academic, SOS Emergency) for Student Affairs.", tbl_cell)],
        [Paragraph("pendingNotifications", tbl_cell_bold), Paragraph("targetRole, studentEmail, title, body, status, type, createdAt", tbl_cell), Paragraph("Asynchronous push notification queue dispatched via FCM background service.", tbl_cell)],
    ]
    t_firestore = Table(firestore_data, colWidths=[110, 190, 240])
    t_firestore.setStyle(TableStyle([
        ('BACKGROUND', (0,0), (-1,0), colors.HexColor('#065f46')),
        ('GRID', (0,0), (-1,-1), 0.5, colors.HexColor('#cbd5e1')),
        ('VALIGN', (0,0), (-1,-1), 'MIDDLE'),
        ('TOPPADDING', (0,0), (-1,-1), 2.5),
        ('BOTTOMPADDING', (0,0), (-1,-1), 2.5),
    ]))
    story.append(t_firestore)
    story.append(Spacer(1, 6))

    story.append(Paragraph("4. System Process Flowcharts & Architecture Block Diagrams", h1_style))
    story.append(Paragraph("<b>A. Master System Role & Navigation Flowchart:</b>", h2_style))
    
    diagram_role = (
        "+---------------------------------------------------------------------------------------------------------+\n"
        "|                                     LOGIN SELECTION SCREEN (main.dart)                                  |\n"
        "+---------------------+-----------------------------+-------------------------------+---------------------+\n"
        "                      |                             |                               |\n"
        "                      v                             v                               v\n"
        "         [ HOD / ADMIN PORTAL ]            [ FACULTY PORTAL ]               [ STUDENT PORTAL ]\n"
        "         Default: 99230041026@gmail.com    Created by HOD in Admin          Created by HOD in Admin\n"
        "         Password: 123456                  Password set by HOD              Password set by HOD\n"
        "                      |                             |                               |\n"
        "         +------------+------------+       +--------+--------+             +--------+--------+\n"
        "         |                         |       |                 |             |                 |\n"
        "         v                         v       v                 v             v                 v\n"
        "    [Tab 1: Faculty]         [Tab 2: Stud] [Take Attendance] [Attendance]  [My Attendance]   [Leave Apply]\n"
        "    - Add Faculty            - Add Student - Day-filtered    [History]     - % Warning (<75%)- Attach PDF\n"
        "    - Assign Schedules (🕐)  - Delete User - Submit to Cloud - Edit in 24h - Session History - OD / Medical\n"
        "    [Tab 3: Placements]      [Tab 4: Claim] - Dispatches FCM - View Stats  [Digital ID Card] [Shake SOS]\n"
        "    - Add Job Openings       - View Claims [Student Queries] [Leave Reqs]  - Timetable       - 3x Accelerom\n"
        "+---------------------------------------------------------------------------------------------------------+"
    )
    story.append(Paragraph(diagram_role.replace('\n', '<br/>').replace(' ', '&nbsp;'), diagram_style))

    story.append(Paragraph("<b>B. Daily Attendance Recording & Notification Pipeline:</b>", h2_style))
    diagram_att = (
        "[ Faculty Opens 'Take Attendance' ]\n"
        "                |\n"
        "                v\n"
        "[ Queries Firestore: schedules where facultyEmail == current AND dayOfWeek == Today ]\n"
        "                |\n"
        "        +-------+-------+\n"
        "        |               |\n"
        "  [ Has Classes ]  [ No Classes Scheduled ] ---> Display: 'No classes scheduled for today. Contact HOD.'\n"
        "        |\n"
        "        v\n"
        "[ Select Class Period & Load Registered Students ]\n"
        "        |\n"
        "        v\n"
        "[ Faculty Toggles Present (P) / Absent (A) & Clicks 'Submit Attendance' ]\n"
        "        |\n"
        "        v\n"
        "[ Save to 'attendance' Collection + Calculate Student % in Real Time ]\n"
        "        |\n"
        "        +-----------------------------------+\n"
        "        |                                   |\n"
        "        v                                   v\n"
        "  [ Student Marked Present ]          [ Student Marked Absent ]\n"
        "  FCM Payload: 'Attendance: Present'   FCM Payload: 'Attendance: Absent'\n"
        "  Body: Class, Time, Faculty Name     Body: Class, Time, Faculty Name\n"
        "        |                                   |\n"
        "        +-----------------+-----------------+\n"
        "                          |\n"
        "                          v\n"
        "        [ Phones Receive Popups (Even If App Closed / Phone Locked) ]"
    )
    story.append(Paragraph(diagram_att.replace('\n', '<br/>').replace(' ', '&nbsp;'), diagram_style))

    story.append(PageBreak())

    # ================= PAGE 3 =================
    story.append(Paragraph("5. Step-by-Step Terminal Commands Reference Guide", h1_style))
    story.append(Paragraph(
        "Execute these commands from PowerShell or Command Prompt inside the project root folder (<code>c:\\Users\\KESAR\\Desktop\\fatt</code>):",
        body
    ))

    cmd_table = [
        [Paragraph("Operation", tbl_header), Paragraph("Exact Terminal Command", tbl_header), Paragraph("Expected Action / Description", tbl_header)],
        [Paragraph("1. Check Environment", tbl_cell_bold), Paragraph("<code>flutter doctor -v</code>", tbl_cell), Paragraph("Verifies Flutter SDK, Android Studio, Chrome, and connected toolchains.", tbl_cell)],
        [Paragraph("2. Fetch Packages", tbl_cell_bold), Paragraph("<code>flutter pub get</code>", tbl_cell), Paragraph("Downloads all dependencies declared in pubspec.yaml into project cache.", tbl_cell)],
        [Paragraph("3. Check Outdated", tbl_cell_bold), Paragraph("<code>flutter pub outdated</code>", tbl_cell), Paragraph("Scans pub.dev for newer versions of installed packages.", tbl_cell)],
        [Paragraph("4. Clean Project", tbl_cell_bold), Paragraph("<code>flutter clean</code>", tbl_cell), Paragraph("Deletes build directory and cached binaries to resolve compiler conflicts.", tbl_cell)],
        [Paragraph("5. List USB Devices", tbl_cell_bold), Paragraph("<code>flutter devices</code><br/><code>adb devices</code>", tbl_cell), Paragraph("Displays all smartphones, tablets, emulators, and desktop run targets.", tbl_cell)],
        [Paragraph("6. Run Live on Phone", tbl_cell_bold), Paragraph("<code>flutter run -d android</code>", tbl_cell), Paragraph("Builds debug APK, installs on connected phone, and starts hot-reload.", tbl_cell)],
        [Paragraph("7. Run on Windows", tbl_cell_bold), Paragraph("<code>flutter run -d windows</code>", tbl_cell), Paragraph("Compiles and launches as a high-performance native Windows desktop app.", tbl_cell)],
        [Paragraph("8. Run on Chrome", tbl_cell_bold), Paragraph("<code>flutter run -d chrome</code>", tbl_cell), Paragraph("Compiles web assets and launches an interactive browser session in Chrome.", tbl_cell)],
        [Paragraph("9. Build Release APK", tbl_cell_bold), Paragraph("<code>flutter build apk --release</code>", tbl_cell), Paragraph("Compiles standalone, optimized Android APK for production installation.", tbl_cell)],
        [Paragraph("10. Split ABI APKs", tbl_cell_bold), Paragraph("<code>flutter build apk --split-per-abi</code>", tbl_cell), Paragraph("Builds lightweight individual APKs for ARM64-v8a, armeabi-v7a, and x86_64.", tbl_cell)],
        [Paragraph("11. Install via USB", tbl_cell_bold), Paragraph("<code>adb install -r build\\app\\outputs\\flutter-apk\\app-release.apk</code>", tbl_cell), Paragraph("Pushes and installs the compiled APK directly onto your connected phone.", tbl_cell)],
        [Paragraph("12. View Live Logs", tbl_cell_bold), Paragraph("<code>flutter logs</code><br/><code>adb logcat -s flutter</code>", tbl_cell), Paragraph("Streams real-time debug print statements, FCM tokens, and error logs.", tbl_cell)],
    ]
    t_cmd = Table(cmd_table, colWidths=[100, 190, 250])
    t_cmd.setStyle(TableStyle([
        ('BACKGROUND', (0,0), (-1,0), colors.HexColor('#1e1b4b')),
        ('GRID', (0,0), (-1,-1), 0.5, colors.HexColor('#cbd5e1')),
        ('VALIGN', (0,0), (-1,-1), 'MIDDLE'),
        ('TOPPADDING', (0,0), (-1,-1), 3),
        ('BOTTOMPADDING', (0,0), (-1,-1), 3),
    ]))
    story.append(t_cmd)
    story.append(Spacer(1, 6))

    story.append(Paragraph("6. Connecting Your Phone via USB & Viewing Everything Live", h1_style))
    story.append(Paragraph("Follow these exact steps to connect any physical Android device to your computer:", body))
    
    usb_steps = [
        [Paragraph("Step", tbl_header), Paragraph("Action on Phone / Computer", tbl_header), Paragraph("Verification & Result", tbl_header)],
        [Paragraph("1. Developer Mode", tbl_cell_bold), Paragraph("Open <b>Settings</b> &rarr; <b>About Phone</b> &rarr; tap <b>Build Number</b> 7 times continuously.", tbl_cell), Paragraph("A toast notification displays: <i>'You are now a developer!'</i>", tbl_cell)],
        [Paragraph("2. USB Debugging", tbl_cell_bold), Paragraph("Go to <b>Settings</b> &rarr; <b>System / Developer Options</b> &rarr; turn ON <b>USB Debugging</b>.", tbl_cell), Paragraph("Allows your computer's ADB engine to communicate with the phone.", tbl_cell)],
        [Paragraph("3. Plug in Cable", tbl_cell_bold), Paragraph("Connect the phone to your laptop using a high-quality USB data cable.", tbl_cell), Paragraph("Phone displays popup: <i>'Allow USB Debugging from this computer?'</i>", tbl_cell)],
        [Paragraph("4. Authorize PC", tbl_cell_bold), Paragraph("Check <i>'Always allow from this computer'</i> and tap <b>OK / Allow</b>.", tbl_cell), Paragraph("The phone enters authorized debug bridge mode.", tbl_cell)],
        [Paragraph("5. Verify Bridge", tbl_cell_bold), Paragraph("In laptop terminal, run: <code>adb devices</code>", tbl_cell), Paragraph("Output shows your phone device serial number with status <b>device</b>.", tbl_cell)],
        [Paragraph("6. Install & Run", tbl_cell_bold), Paragraph("Run: <code>flutter run -d android</code>", tbl_cell), Paragraph("Compiles and launches the app directly on your phone screen.", tbl_cell)],
    ]
    t_usb = Table(usb_steps, colWidths=[70, 270, 200])
    t_usb.setStyle(TableStyle([
        ('BACKGROUND', (0,0), (-1,0), colors.HexColor('#312e81')),
        ('GRID', (0,0), (-1,-1), 0.5, colors.HexColor('#cbd5e1')),
        ('VALIGN', (0,0), (-1,-1), 'MIDDLE'),
        ('TOPPADDING', (0,0), (-1,-1), 3),
        ('BOTTOMPADDING', (0,0), (-1,-1), 3),
    ]))
    story.append(t_usb)
    story.append(Spacer(1, 6))

    story.append(Paragraph("7. How to Update the Application", h1_style))
    story.append(Paragraph("There are two categories of updates in the College Management System:", body))
    story.append(Paragraph("<b>1. Live Cloud Data Updates (Instant - No App Reinstall Required):</b> Adding students, faculty members, class schedules, job postings, or credit claims takes effect immediately across all user devices via Firestore real-time websockets.", bullet))
    story.append(Paragraph("<b>2. Application Binary Updates (When Layout or Features Change):</b>", bullet))
    story.append(Paragraph("&nbsp;&nbsp;&nbsp;&nbsp;a) Open terminal &rarr; run <code>flutter clean</code> &rarr; run <code>flutter pub get</code>.", bullet))
    story.append(Paragraph("&nbsp;&nbsp;&nbsp;&nbsp;b) Build updated release APK: <code>flutter build apk --release</code>.", bullet))
    story.append(Paragraph("&nbsp;&nbsp;&nbsp;&nbsp;c) Install over existing app without losing data: <code>adb install -r build\\app\\outputs\\flutter-apk\\app-release.apk</code>.", bullet))

    story.append(PageBreak())

    # ================= PAGE 4 =================
    story.append(Paragraph("8. How to Install and Set Up on Another Laptop (Fresh Setup)", h1_style))
    story.append(Paragraph(
        "To set up and run this project on a brand new or secondary computer, follow these exact sequential instructions:",
        body
    ))

    laptop_steps = [
        [Paragraph("Stage", tbl_header), Paragraph("Software / Requirement", tbl_header), Paragraph("Step-by-Step Instructions & Commands", tbl_header)],
        [Paragraph("Step 1", tbl_cell_bold), Paragraph("Install Git", tbl_cell), Paragraph("Download Git for Windows (git-scm.com). Run installer with default settings.", tbl_cell)],
        [Paragraph("Step 2", tbl_cell_bold), Paragraph("Install Flutter SDK", tbl_cell), Paragraph("Download official Flutter SDK zip (docs.flutter.dev). Extract to <code>C:\\src\\flutter</code>.<br/>Add <code>C:\\src\\flutter\\bin</code> to your Windows User <b>PATH</b> environment variable.", tbl_cell)],
        [Paragraph("Step 3", tbl_cell_bold), Paragraph("Install Android Studio", tbl_cell), Paragraph("Download Android Studio. Run setup wizard &rarr; select <b>Standard Installation</b>.<br/>Open SDK Manager &rarr; SDK Tools &rarr; check <b>Android SDK Command-line Tools</b>.", tbl_cell)],
        [Paragraph("Step 4", tbl_cell_bold), Paragraph("Accept Android Licenses", tbl_cell), Paragraph("Open PowerShell on new laptop and execute:<br/><code>flutter doctor --android-licenses</code><br/>Press <code>y</code> for each prompt to accept all terms.", tbl_cell)],
        [Paragraph("Step 5", tbl_cell_bold), Paragraph("Install VS Code & Tools", tbl_cell), Paragraph("Install VS Code. Open Extensions panel (Ctrl+Shift+X) & install:<br/>1. <b>Flutter</b> extension (by Dart Code)<br/>2. <b>Dart</b> extension", tbl_cell)],
        [Paragraph("Step 6", tbl_cell_bold), Paragraph("Verify Everything", tbl_cell), Paragraph("Run: <code>flutter doctor -v</code>. Ensure green checkmarks appear for Flutter, Android Toolchain, and Chrome.", tbl_cell)],
        [Paragraph("Step 7", tbl_cell_bold), Paragraph("Transfer Project Folder", tbl_cell), Paragraph("Copy entire <code>fatt</code> project folder to new laptop (e.g., <code>C:\\Users\\YOUR_NAME\\Desktop\\fatt</code>).", tbl_cell)],
        [Paragraph("Step 8", tbl_cell_bold), Paragraph("Fetch Dependencies", tbl_cell), Paragraph("Open PowerShell in project folder on new laptop and run:<br/><code>flutter pub get</code>", tbl_cell)],
        [Paragraph("Step 9", tbl_cell_bold), Paragraph("Launch Application", tbl_cell), Paragraph("Plug in phone with USB debugging or open Windows target and run:<br/><code>flutter run -d android</code> or <code>flutter run -d windows</code>", tbl_cell)],
    ]
    t_laptop = Table(laptop_steps, colWidths=[55, 120, 365])
    t_laptop.setStyle(TableStyle([
        ('BACKGROUND', (0,0), (-1,0), colors.HexColor('#1e1b4b')),
        ('GRID', (0,0), (-1,-1), 0.5, colors.HexColor('#cbd5e1')),
        ('VALIGN', (0,0), (-1,-1), 'TOP'),
        ('TOPPADDING', (0,0), (-1,-1), 3),
        ('BOTTOMPADDING', (0,0), (-1,-1), 3),
    ]))
    story.append(t_laptop)
    story.append(Spacer(1, 6))

    story.append(Paragraph("9. Codebase Directory Structure & Inspection Guide", h1_style))
    story.append(Paragraph("Explore how files and responsibilities are arranged across the repository:", body))

    dir_map = [
        [Paragraph("Directory / File", tbl_header), Paragraph("Type", tbl_header), Paragraph("Architecture Role & Key File Details", tbl_header)],
        [Paragraph("lib/main.dart", tbl_cell_bold), Paragraph("Entry Point", tbl_cell), Paragraph("Initializes Firebase, local notifications, shake sensors, and launches LoginSelectionPage.", tbl_cell)],
        [Paragraph("lib/screens/", tbl_cell_bold), Paragraph("UI Screens (30)", tbl_cell), Paragraph("All user screens: hod_dashboard, take_attendance_page, student_page, faculty_page, student_affairs_page, apply_leave_page, digital_id_card_page, timetable_page, etc.", tbl_cell)],
        [Paragraph("lib/services/", tbl_cell_bold), Paragraph("Services (10)", tbl_cell), Paragraph("Data access layer: attendance_service, schedule_service, leave_service, fcm_service, notification_service, query_service, auth_service, token_service, sms_service.", tbl_cell)],
        [Paragraph("lib/widgets/", tbl_cell_bold), Paragraph("Components", tbl_cell), Paragraph("Reusable UI widgets, interactive attendance cards, and status badge containers.", tbl_cell)],
        [Paragraph("assets/images/", tbl_cell_bold), Paragraph("Static Assets", tbl_cell), Paragraph("Stores college_logo.png (Kalasalingam Academy logo) and dark_bg.png backgrounds.", tbl_cell)],
        [Paragraph("android/app/", tbl_cell_bold), Paragraph("Native Android", tbl_cell), Paragraph("Contains AndroidManifest.xml (camera, storage, notification permissions) and build.gradle.", tbl_cell)],
        [Paragraph("pubspec.yaml", tbl_cell_bold), Paragraph("Config Spec", tbl_cell), Paragraph("Declares dependencies, fonts, asset paths, versions, and Flutter environment rules.", tbl_cell)],
    ]
    t_dir = Table(dir_map, colWidths=[105, 85, 350])
    t_dir.setStyle(TableStyle([
        ('BACKGROUND', (0,0), (-1,0), colors.HexColor('#065f46')),
        ('GRID', (0,0), (-1,-1), 0.5, colors.HexColor('#cbd5e1')),
        ('VALIGN', (0,0), (-1,-1), 'TOP'),
        ('TOPPADDING', (0,0), (-1,-1), 3),
        ('BOTTOMPADDING', (0,0), (-1,-1), 3),
    ]))
    story.append(t_dir)

    story.append(PageBreak())

    # ================= PAGE 5 =================
    story.append(Paragraph("10. Administrative Instructions: Who to Add & Configuration", h1_style))
    story.append(Paragraph(
        "All user access, permissions, and academic timetables must be established through the <b>Admin Portal</b>. No code modifications are needed:",
        body
    ))

    admin_guide = [
        [Paragraph("Who to Add", tbl_header), Paragraph("Where to Go in App", tbl_header), Paragraph("Required Input Fields", tbl_header), Paragraph("System Impact / Result", tbl_header)],
        [
            Paragraph("<b>Faculty Members</b>", tbl_cell),
            Paragraph("HOD Dashboard &rarr; <b>Faculty Tab</b> &rarr; Click <b>Add Faculty</b>", tbl_cell),
            Paragraph("• Full Name<br/>• Email Address<br/>• Initial Password", tbl_cell),
            Paragraph("Creates account in Firestore. Faculty can immediately log in from main screen.", tbl_cell)
        ],
        [
            Paragraph("<b>Students</b>", tbl_cell),
            Paragraph("HOD Dashboard &rarr; <b>Students Tab</b> &rarr; Click <b>Add Student</b>", tbl_cell),
            Paragraph("• Full Name<br/>• Email Address<br/>• Initial Password", tbl_cell),
            Paragraph("Enrolls student into system. Name will appear on all faculty attendance lists.", tbl_cell)
        ],
        [
            Paragraph("<b>Class Schedules (MANDATORY)</b>", tbl_cell),
            Paragraph("HOD Dashboard &rarr; <b>Faculty Tab</b> &rarr; Click <b>Schedule Icon (🕐)</b> on faculty card", tbl_cell),
            Paragraph("• Class Name (e.g. Math)<br/>• Day (Mon - Sat)<br/>• Time (e.g. 9:00 - 9:50 AM)", tbl_cell),
            Paragraph("<b>Crucial:</b> Enables that faculty to take attendance on that specific weekday.", tbl_cell)
        ],
        [
            Paragraph("<b>Job Postings / Placements</b>", tbl_cell),
            Paragraph("HOD Dashboard &rarr; <b>Placements Tab</b> &rarr; Click <b>Add Job Posting</b>", tbl_cell),
            Paragraph("• Job Title<br/>• Company Name<br/>• Eligibility / Description", tbl_cell),
            Paragraph("Publishes job to all students under Placement Hub for applications.", tbl_cell)
        ],
    ]
    t_admin = Table(admin_guide, colWidths=[95, 125, 150, 170])
    t_admin.setStyle(TableStyle([
        ('BACKGROUND', (0,0), (-1,0), colors.HexColor('#1e1b4b')),
        ('GRID', (0,0), (-1,-1), 0.5, colors.HexColor('#cbd5e1')),
        ('VALIGN', (0,0), (-1,-1), 'TOP'),
        ('TOPPADDING', (0,0), (-1,-1), 3),
        ('BOTTOMPADDING', (0,0), (-1,-1), 3),
    ]))
    story.append(t_admin)
    story.append(Spacer(1, 6))

    story.append(Paragraph("11. PDF Document Handling & Verification Operations", h1_style))
    story.append(Paragraph(
        "PDF operations are integrated natively into the student leave application and faculty review workflows:",
        body
    ))

    pdf_flow = [
        [Paragraph("Workflow Phase", tbl_header), Paragraph("User Performing Action", tbl_header), Paragraph("Step-by-Step Operational Instructions", tbl_header)],
        [
            Paragraph("1. PDF Attachment", tbl_cell_bold),
            Paragraph("Student", tbl_cell),
            Paragraph(
                "1. Student opens <b>'Apply Medical Leave'</b> or <b>'Apply On Duty'</b>.<br/>"
                "2. Under Proof Document section, taps <b>'Choose PDF File'</b>.<br/>"
                "3. System opens native phone file browser filtering exclusively for <code>.pdf</code> files.<br/>"
                "4. Student selects medical certificate or event sanction letter & submits application.",
                tbl_cell
            )
        ],
        [
            Paragraph("2. PDF Inspection & Download", tbl_cell_bold),
            Paragraph("Faculty", tbl_cell),
            Paragraph(
                "1. Faculty opens <b>'Leave Requests'</b> from their dashboard.<br/>"
                "2. Applications with evidence display a red badge: <b>'Proof Document Attached'</b>.<br/>"
                "3. Faculty taps <b>'View PDF'</b> button.<br/>"
                "4. Phone's operating system automatically launches Google Drive Viewer, Adobe Reader, or Chrome.<br/>"
                "5. Faculty can view full document, zoom, download to phone storage, or print.",
                tbl_cell
            )
        ],
        [
            Paragraph("3. Decision & Attendance Sync", tbl_cell_bold),
            Paragraph("Faculty", tbl_cell),
            Paragraph(
                "1. After verifying document, faculty taps <b>'Approve'</b> or <b>'Reject'</b>.<br/>"
                "2. When approved, attendance records for those missed classes are updated.<br/>"
                "3. Student is notified in real time on their <b>'Leave Status'</b> page.",
                tbl_cell
            )
        ]
    ]
    t_pdf = Table(pdf_flow, colWidths=[90, 80, 370])
    t_pdf.setStyle(TableStyle([
        ('BACKGROUND', (0,0), (-1,0), colors.HexColor('#312e81')),
        ('GRID', (0,0), (-1,-1), 0.5, colors.HexColor('#cbd5e1')),
        ('VALIGN', (0,0), (-1,-1), 'TOP'),
        ('TOPPADDING', (0,0), (-1,-1), 3),
        ('BOTTOMPADDING', (0,0), (-1,-1), 3),
    ]))
    story.append(t_pdf)
    story.append(Spacer(1, 6))

    story.append(Paragraph("12. Default System Credentials & Diagnostic Checklist", h1_style))
    
    cred_table = [
        [Paragraph("Portal Role", tbl_header), Paragraph("Default Login Email", tbl_header), Paragraph("Password", tbl_header), Paragraph("Access Rights & Permissions", tbl_header)],
        [Paragraph("<b>HOD (Super Admin)</b>", tbl_cell), Paragraph("99230041026@gmail.com", tbl_cell), Paragraph("123456", tbl_cell), Paragraph("Master access: Add/delete faculty, students, class schedules, jobs.", tbl_cell)],
        [Paragraph("<b>Faculty Portal</b>", tbl_cell), Paragraph("Set by HOD (e.g. alan@college.edu)", tbl_cell), Paragraph("Set by HOD", tbl_cell), Paragraph("Take attendance, 24h edits, view history, approve PDF leaves.", tbl_cell)],
        [Paragraph("<b>Student Portal</b>", tbl_cell), Paragraph("Set by HOD (e.g. sarah@student.edu)", tbl_cell), Paragraph("Set by HOD", tbl_cell), Paragraph("View attendance %, submit queries, attach PDF leaves, shake SOS.", tbl_cell)],
        [Paragraph("<b>Student Affairs</b>", tbl_cell), Paragraph("studentaffairs@college.edu", tbl_cell), Paragraph("123456", tbl_cell), Paragraph("Receives student complaints, emergency shake SOS alarms, discipline.", tbl_cell)],
    ]
    t_cred = Table(cred_table, colWidths=[100, 150, 60, 230])
    t_cred.setStyle(TableStyle([
        ('BACKGROUND', (0,0), (-1,0), colors.HexColor('#065f46')),
        ('GRID', (0,0), (-1,-1), 0.5, colors.HexColor('#cbd5e1')),
        ('VALIGN', (0,0), (-1,-1), 'MIDDLE'),
        ('TOPPADDING', (0,0), (-1,-1), 3),
        ('BOTTOMPADDING', (0,0), (-1,-1), 3),
    ]))
    story.append(t_cred)
    story.append(Spacer(1, 6))

    diag_data = [
        [Paragraph("Symptom / Error", tbl_header), Paragraph("Root Cause", tbl_header), Paragraph("Resolution Command / Operational Fix", tbl_header)],
        [Paragraph("<b>'No Schedule Available'</b> in Take Attendance", tbl_cell), Paragraph("No timetable exists for TODAY's day of week for that faculty.", tbl_cell), Paragraph("HOD logs in &rarr; Faculty Tab &rarr; Schedule Icon (🕐) &rarr; Add class for today's weekday.", tbl_cell)],
        [Paragraph("<b>'Device Unauthorized'</b> in adb devices", tbl_cell), Paragraph("Phone debug authorization was not accepted.", tbl_cell), Paragraph("Unplug & replug USB. Check phone screen and tap 'Always allow from this PC'.", tbl_cell)],
        [Paragraph("<b>Unable to open attached PDF</b>", tbl_cell), Paragraph("No default PDF viewer app is installed on phone.", tbl_cell), Paragraph("Install Google Drive or Adobe Acrobat Reader from Google Play Store.", tbl_cell)],
        [Paragraph("<b>Compilation Cache Error</b>", tbl_cell), Paragraph("Stale Gradle or build artifact conflict.", tbl_cell), Paragraph("Run: <code>flutter clean</code> followed by <code>flutter pub get</code>.", tbl_cell)],
    ]
    t_diag = Table(diag_data, colWidths=[110, 180, 250])
    t_diag.setStyle(TableStyle([
        ('BACKGROUND', (0,0), (-1,0), colors.HexColor('#b45309')),
        ('GRID', (0,0), (-1,-1), 0.5, colors.HexColor('#cbd5e1')),
        ('VALIGN', (0,0), (-1,-1), 'TOP'),
        ('TOPPADDING', (0,0), (-1,-1), 3),
        ('BOTTOMPADDING', (0,0), (-1,-1), 3),
    ]))
    story.append(t_diag)

    doc.build(story, canvasmaker=NumberedCanvas)
    print("Master PDF Build Successful: " + output_pdf_path)

if __name__ == "__main__":
    target = r"c:\Users\KESAR\Desktop\fatt\College_Management_System_Complete_Guide.pdf"
    create_manual(target)

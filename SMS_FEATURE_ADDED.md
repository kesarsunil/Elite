# SMS Notification Feature Added

## Changes Made

### 1. Student Registration - Mobile Number Field Added

**File:** `lib/screens/hod_dashboard.dart`

- Added mobile number TextField in student registration dialog
- Mobile number input with +91 prefix and 10-digit validation
- Updated success message to show mobile number

### 2. Auth Service - Mobile Storage

**File:** `lib/services/auth_service.dart`

- Modified `addStudent()` method to accept mobile parameter
- Student data now includes: name, email, password, **mobile**, createdAt

### 3. SMS Service Created

**File:** `lib/services/sms_service.dart` (NEW)

- `sendSms(phoneNumber, message)` - Opens SMS app with pre-filled message
- `getApprovalMessage(studentName, date)` - Creates approval SMS
- `getRejectionMessage(studentName, date, reason)` - Creates rejection SMS
- Uses `url_launcher` package to open device SMS app

### 4. Leave Service - SMS Integration

**File:** `lib/services/leave_service.dart`

- **Approval Flow**: When leave is approved
  1. Updates leave application status
  2. Marks attendance as present with leave approved
  3. Fetches student's mobile number from Firestore
  4. Sends approval SMS notification
- **Rejection Flow**: When leave is rejected
  1. Updates leave application with rejection reason
  2. Fetches student's mobile number
  3. Sends rejection SMS with reason

### 5. Dependencies Added

**File:** `pubspec.yaml`

- Added `url_launcher: ^6.3.0` for SMS functionality

## How It Works

### Adding Students (HOD Dashboard)

1. HOD clicks "Add Student"
2. Enters: Name, Email, **Mobile Number** (10 digits), Password
3. Student data saved to Firestore with mobile number

### Leave Approval/Rejection

1. Faculty approves/rejects leave application
2. System retrieves student's mobile number from Firestore
3. Opens SMS app with pre-filled message:

**Approval Message:**

```
Dear [Student Name],

Your leave application for [Date] has been APPROVED.

- Management
```

**Rejection Message:**

```
Dear [Student Name],

Your leave application for [Date] has been REJECTED.

Reason: [Rejection Reason]

- Management
```

## Testing Steps

1. **Add New Student with Mobile Number**
   - Login as HOD
   - Add student with mobile number (e.g., 9876543210)
   - Verify student saved successfully

2. **Test SMS Approval**
   - Student applies for leave
   - Faculty approves leave
   - SMS app should open with approval message
   - Send SMS to notify student

3. **Test SMS Rejection**
   - Student applies for leave
   - Faculty rejects with reason
   - SMS app should open with rejection message
   - Send SMS to notify student

## Important Notes

1. **SMS Delivery**:
   - Opens device's default SMS app (doesn't send automatically)
   - User must click "Send" to actually send the SMS
   - Works on Android and iOS

2. **Mobile Number Format**:
   - Stored as 10 digits (e.g., 9876543210)
   - Automatically prefixed with +91 for India
   - Can be modified in `sms_service.dart` for other countries

3. **Error Handling**:
   - SMS failures don't block leave approval/rejection
   - Errors logged in console with [ERROR] prefix
   - Leave processing continues even if SMS fails

4. **Existing Students**:
   - Students added before this update won't have mobile numbers
   - They need to be re-added OR manually update Firestore documents
   - Add `mobile` field to existing student documents

## Future Enhancements

1. **Auto-Send SMS**: Use SMS gateway API (Twilio, MSG91) to send SMS automatically
2. **SMS History**: Track all sent SMS in Firestore
3. **Edit Mobile Number**: Allow editing student mobile numbers
4. **Bulk SMS**: Send announcements to all students
5. **Delivery Reports**: Track if SMS was delivered successfully

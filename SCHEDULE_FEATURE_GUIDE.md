# Class Schedule Management Feature

## Overview

HOD can now add and manage class schedules for each faculty member. Faculty will only see their scheduled classes when taking attendance.

## How to Use

### For HOD:

1. **Access Schedule Management:**
   - Login as HOD (99230041026@gmail.com / 123456)
   - Navigate to the Faculty tab
   - Click the blue **Schedule** icon (🕐) next to any faculty member

2. **Add a Class Schedule:**
   - Click the **+** floating action button
   - Fill in the form:
     - **Class Name**: e.g., "Data Structures", "Physics Lab"
     - **Day of Week**: Select from Monday to Saturday
     - **Start Time**: Choose class start time
     - **End Time**: Choose class end time
   - Click **Add Schedule**

3. **View Schedules:**
   - All schedules are grouped by day (Monday to Saturday)
   - Each schedule shows:
     - Class name
     - Time slot (e.g., "9:00 AM - 9:50 AM")

4. **Delete a Schedule:**
   - Click the red delete icon (🗑️) on any schedule
   - Confirm deletion

### For Faculty:

1. **Take Attendance:**
   - Login as faculty
   - Click **Take Attendance**
   - If HOD has added schedules for today, you'll see a dropdown with your classes
   - Each class shows:
     - Class name (e.g., "Data Structures")
     - Time slot (e.g., "9:00 AM - 9:50 AM")
2. **If No Schedule Configured:**
   - You'll see: "No classes scheduled for today. Contact HOD to add schedule."
   - The save button will be disabled until HOD adds a schedule

3. **Mark Attendance:**
   - Select the appropriate class from the dropdown
   - Mark students as present/absent
   - Click **Save Attendance**

## Important Notes

- Schedules are day-specific (Monday to Saturday)
- Faculty can only see classes scheduled for the current day
- If no schedule exists for today, faculty cannot take attendance
- Each faculty can have multiple classes per day
- Time slots are automatically formatted (e.g., "9:00 AM - 9:50 AM")

## Example Workflow

1. **HOD Setup (Monday Morning):**
   - Click schedule icon for "Dr. Smith"
   - Add schedule: "Data Structures" | Monday | 9:00 AM | 9:50 AM
   - Add schedule: "Algorithms" | Monday | 11:00 AM | 11:50 AM

2. **Faculty Usage (Monday 9:15 AM):**
   - Dr. Smith opens "Take Attendance"
   - Sees dropdown with two options:
     - "Data Structures (9:00 AM - 9:50 AM)"
     - "Algorithms (11:00 AM - 11:50 AM)"
   - Selects "Data Structures"
   - Marks attendance and saves

## Firestore Structure

**Collection**: `schedules`

**Document Structure**:

```json
{
  "facultyEmail": "faculty@example.com",
  "facultyName": "Dr. Smith",
  "className": "Data Structures",
  "dayOfWeek": "Monday",
  "startTime": "9:00 AM",
  "endTime": "9:50 AM",
  "timeSlot": "9:00 AM - 9:50 AM",
  "createdAt": "2024-01-15T10:30:00Z"
}
```

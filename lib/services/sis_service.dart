import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'notification_service.dart';

class SisAttendance {
  final String courseCode;
  final String courseName;
  final String credits;
  final int total;
  final int present;
  final int absent;
  final int onDuty;
  final int medicalLeave;
  final double percentage;
  final String detailsUrl;

  const SisAttendance({
    required this.courseCode,
    required this.courseName,
    required this.credits,
    required this.total,
    required this.present,
    required this.absent,
    required this.onDuty,
    required this.medicalLeave,
    required this.percentage,
    required this.detailsUrl,
  });

  // Effective present includes On Duty and Medical Leave in eligibility calculation
  int get effectivePresent => present + onDuty + medicalLeave;

  int get neededClasses {
    if (percentage >= 75.0 || total == 0) return 0;
    final deficit = (0.75 * total - (present + onDuty)) / 0.25;
    return deficit.ceil().clamp(0, 9999);
  }

  int get canMissClasses {
    if (percentage < 75.0 || total == 0) return 0;
    final surplus = ((present + onDuty) - 0.75 * total) / 0.75;
    return surplus.floor().clamp(0, 9999);
  }

  Map<String, dynamic> toJson() => {
        'course_code': courseCode,
        'course_name': courseName,
        'credits': credits,
        'total': total,
        'present': present,
        'absent': absent,
        'on_duty': onDuty,
        'medical_leave': medicalLeave,
        'percentage': percentage,
        'details_url': detailsUrl,
      };

  factory SisAttendance.fromJson(Map<String, dynamic> json) {
    return SisAttendance(
      courseCode: json['course_code']?.toString() ??
          json['courseCode']?.toString() ??
          '',
      courseName: json['course_name']?.toString() ??
          json['courseName']?.toString() ??
          '',
      credits: json['credits']?.toString() ?? '0',
      total: int.tryParse(json['total']?.toString() ?? '') ?? 0,
      present: int.tryParse(json['present']?.toString() ?? '') ?? 0,
      absent: int.tryParse(json['absent']?.toString() ?? '') ?? 0,
      onDuty: int.tryParse(json['on_duty']?.toString() ??
              json['onDuty']?.toString() ??
              '') ??
          0,
      medicalLeave: int.tryParse(json['medical_leave']?.toString() ??
              json['medicalLeave']?.toString() ??
              '') ??
          0,
      percentage:
          double.tryParse(json['percentage']?.toString() ?? '') ?? 0.0,
      detailsUrl: json['details_url']?.toString() ??
          json['detailsUrl']?.toString() ??
          '',
    );
  }
}

class SisAttendanceHistory {
  final String date;
  final String status;
  final String? slotName;
  final String? facultyName;

  const SisAttendanceHistory({
    required this.date,
    required this.status,
    this.slotName,
    this.facultyName,
  });

  Map<String, dynamic> toJson() => {
        'date': date,
        'status': status,
        'slotName': slotName,
        'facultyName': facultyName,
      };

  factory SisAttendanceHistory.fromJson(Map<String, dynamic> json) {
    return SisAttendanceHistory(
      date: json['date']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      slotName: json['slotName']?.toString() ?? json['slot_name']?.toString(),
      facultyName: json['facultyName']?.toString() ??
          json['faculty_name']?.toString() ??
          json['staff']?.toString() ??
          json['staff_name']?.toString() ??
          json['teacher']?.toString(),
    );
  }
}

class SisResult<T> {
  final bool isSuccess;
  final T? data;
  final String? errorMessage;

  SisResult.success(this.data)
      : isSuccess = true,
        errorMessage = null;

  SisResult.error(this.errorMessage)
      : isSuccess = false,
        data = null;
}

class SisService {
  static const String _baseUrl = 'https://sis.kalasalingam.ac.in';
  static const String _fallbackBaseUrl = 'https://student.kalasalingam.ac.in';
  String _activeBaseUrl = _baseUrl;

  final Map<String, String> _cookies = {};

  static const String _prefKeyRegNo = 'sis_saved_reg_no';
  static const String _prefKeyPassword = 'sis_saved_password';
  static const String _prefKeyAttendanceCache = 'sis_cached_attendance_data';

  static final SisService _instance = SisService._internal();
  factory SisService() => _instance;
  SisService._internal();

  HttpClient _createHttpClient() {
    final client = HttpClient();
    client.badCertificateCallback =
        (X509Certificate cert, String host, int port) => true;
    client.connectionTimeout = const Duration(seconds: 30);
    return client;
  }

  void _updateCookies(HttpHeaders headers) {
    final setCookies = headers[HttpHeaders.setCookieHeader];
    if (setCookies != null) {
      for (final raw in setCookies) {
        try {
          final cookie = Cookie.fromSetCookieValue(raw);
          _cookies[cookie.name] = cookie.value;
        } catch (_) {}
      }
    }
  }

  String _getCookieHeader() {
    return _cookies.entries.map((e) => '${e.key}=${e.value}').join('; ');
  }

  void clearSession() {
    _cookies.clear();
  }

  String _resolveSisUrl(String url) {
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    final normalized = url.startsWith('/') ? url : '/$url';
    return '$_activeBaseUrl$normalized';
  }

  /// Authenticate against SIS portal with register number and password
  Future<SisResult<void>> login(String registerNo, String password) async {
    final regNo = registerNo.trim();
    final pwd = password.trim();

    if (regNo.isEmpty || pwd.isEmpty) {
      return SisResult.error('Please enter both Register Number and Password.');
    }

    _cookies.clear();
    final client = _createHttpClient();

    try {
      String loginUrl = '$_activeBaseUrl/login';
      String html = '';
      String csrfToken = '';

      // Step 1: GET login page to obtain initial session cookies and CSRF token
      try {
        final getReq = await client.getUrl(Uri.parse(loginUrl));
        getReq.followRedirects = true;
        getReq.headers.set(
          HttpHeaders.userAgentHeader,
          'Mozilla/5.0 (Linux; Android 10) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
        );
        getReq.headers.set(
          HttpHeaders.acceptHeader,
          'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
        );

        final getRes = await getReq.close();
        _updateCookies(getRes.headers);
        html = await utf8.decodeStream(getRes);
      } catch (e) {
        // Switch to fallback URL if primary domain times out
        _activeBaseUrl =
            (_activeBaseUrl == _baseUrl) ? _fallbackBaseUrl : _baseUrl;
        loginUrl = '$_activeBaseUrl/login';

        final getReq = await client.getUrl(Uri.parse(loginUrl));
        getReq.followRedirects = true;
        getReq.headers.set(
          HttpHeaders.userAgentHeader,
          'Mozilla/5.0 (Linux; Android 10) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
        );
        final getRes = await getReq.close();
        _updateCookies(getRes.headers);
        html = await utf8.decodeStream(getRes);
      }

      // Extract CSRF Token from HTML form or meta tag
      final tokenMatch = RegExp(
            r"""name=["'](?:_token|csrf-token)["']\s+value=["']([^"']+)["']""",
            caseSensitive: false,
          ).firstMatch(html) ??
          RegExp(
            r"""name=["'](?:csrf-token|_token)["']\s+content=["']([^"']+)["']""",
            caseSensitive: false,
          ).firstMatch(html) ??
          RegExp(
            r"""<meta\s+name=["']csrf-token["']\s+content=["']([^"']+)["']""",
            caseSensitive: false,
          ).firstMatch(html);

      csrfToken = tokenMatch?.group(1) ?? '';

      // Step 2: POST credentials to login
      final postReq = await client.postUrl(Uri.parse(loginUrl));
      postReq.followRedirects = false; // Intercept redirect status and set-cookie

      postReq.headers.set(
        HttpHeaders.contentTypeHeader,
        'application/x-www-form-urlencoded',
      );
      postReq.headers.set(
        HttpHeaders.userAgentHeader,
        'Mozilla/5.0 (Linux; Android 10) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
      );
      postReq.headers.set(HttpHeaders.refererHeader, loginUrl);

      final currentCookies = _getCookieHeader();
      if (currentCookies.isNotEmpty) {
        postReq.headers.set(HttpHeaders.cookieHeader, currentCookies);
      }

      final bodyMap = <String, String>{
        'register_no': regNo,
        'password': pwd,
      };
      if (csrfToken.isNotEmpty) {
        bodyMap['_token'] = csrfToken;
      }

      final postBody = bodyMap.entries
          .map((e) =>
              '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}')
          .join('&');

      postReq.write(postBody);
      final postRes = await postReq.close();
      _updateCookies(postRes.headers);

      final statusCode = postRes.statusCode;
      final location = postRes.headers.value(HttpHeaders.locationHeader) ?? '';

      // If redirect:
      if (statusCode == 301 ||
          statusCode == 302 ||
          statusCode == 303 ||
          statusCode == 307 ||
          statusCode == 308) {
        if (location.contains('/login')) {
          return SisResult.error('Invalid register number or password.');
        }

        // Follow the redirect to finalize the authenticated session
        final redirectUri = Uri.parse(
          location.startsWith('http')
              ? location
              : '$_activeBaseUrl$location',
        );

        final followReq = await client.getUrl(redirectUri);
        followReq.followRedirects = true;
        followReq.headers.set(
          HttpHeaders.userAgentHeader,
          'Mozilla/5.0 (Linux; Android 10) AppleWebKit/537.36',
        );
        final followCookies = _getCookieHeader();
        if (followCookies.isNotEmpty) {
          followReq.headers.set(HttpHeaders.cookieHeader, followCookies);
        }
        final followRes = await followReq.close();
        _updateCookies(followRes.headers);
        await followRes.drain();

        return SisResult.success(null);
      } else {
        // 200 OK: Check response text for validation errors
        final bodyText = await utf8.decodeStream(postRes);
        final lower = bodyText.toLowerCase();
        if (lower.contains('invalid') ||
            lower.contains('incorrect') ||
            lower.contains('failed') ||
            lower.contains('name="register_no"')) {
          return SisResult.error('Invalid register number or password.');
        }

        return SisResult.success(null);
      }
    } catch (e) {
      return SisResult.error('Failed to connect to SIS portal: $e');
    } finally {
      client.close();
    }
  }

  /// Fetch attendance details for all registered courses
  Future<SisResult<List<SisAttendance>>> getAttendance() async {
    final client = _createHttpClient();
    try {
      final attendanceUrl =
          '$_activeBaseUrl/attendance-details?draw=1&start=0&length=200&search[value]=&search[regex]=false';

      final req = await client.getUrl(Uri.parse(attendanceUrl));
      req.followRedirects = true;
      req.headers.set('X-Requested-With', 'XMLHttpRequest');
      req.headers.set(
        HttpHeaders.acceptHeader,
        'application/json, text/javascript, */*; q=0.01',
      );
      req.headers.set(
        HttpHeaders.refererHeader,
        '$_activeBaseUrl/semester/attendance',
      );
      req.headers.set(
        HttpHeaders.userAgentHeader,
        'Mozilla/5.0 (Linux; Android 10) AppleWebKit/537.36',
      );

      final cookieStr = _getCookieHeader();
      if (cookieStr.isNotEmpty) {
        req.headers.set(HttpHeaders.cookieHeader, cookieStr);
      }

      final res = await req.close();
      _updateCookies(res.headers);
      final body = await utf8.decodeStream(res);

      if (res.statusCode == 302 ||
          body.contains('<!DOCTYPE html>') ||
          body.contains('/login') ||
          body.contains('name="register_no"')) {
        return SisResult.error('Session expired. Please login again.');
      }

      final jsonMap = json.decode(body) as Map<String, dynamic>;
      final dataList = jsonMap['data'] as List<dynamic>?;

      if (dataList == null) {
        return SisResult.error('No attendance data found in SIS response.');
      }

      final subjects = dataList
          .whereType<Map<String, dynamic>>()
          .map((item) => SisAttendance.fromJson(item))
          .toList();

      // Cache raw attendance JSON locally
      await _cacheAttendance(body);

      return SisResult.success(subjects);
    } catch (e) {
      // If network fails, return cached attendance if available
      final cached = await getCachedAttendance();
      if (cached.isNotEmpty) {
        return SisResult.success(cached);
      }
      return SisResult.error('Failed to fetch attendance: $e');
    } finally {
      client.close();
    }
  }

  /// Fetch date-wise attendance records for a specific subject
  Future<SisResult<List<SisAttendanceHistory>>> getSubjectAttendanceHistory(
    String detailsUrl,
  ) async {
    if (detailsUrl.trim().isEmpty) {
      return SisResult.success([]);
    }

    final client = _createHttpClient();
    try {
      final resolvedUrl = _resolveSisUrl(detailsUrl);
      final req = await client.getUrl(Uri.parse(resolvedUrl));
      req.followRedirects = true;
      req.headers.set('X-Requested-With', 'XMLHttpRequest');
      req.headers.set(
        HttpHeaders.acceptHeader,
        'application/json, text/javascript, */*; q=0.01',
      );
      req.headers.set(
        HttpHeaders.refererHeader,
        '$_activeBaseUrl/semester/attendance',
      );
      req.headers.set(
        HttpHeaders.userAgentHeader,
        'Mozilla/5.0 (Linux; Android 10) AppleWebKit/537.36',
      );

      final cookieStr = _getCookieHeader();
      if (cookieStr.isNotEmpty) {
        req.headers.set(HttpHeaders.cookieHeader, cookieStr);
      }

      final res = await req.close();
      _updateCookies(res.headers);
      final body = await utf8.decodeStream(res);

      if (body.contains('/login') || body.contains('name="register_no"')) {
        return SisResult.error('Session expired. Please login again.');
      }

      // Check if response is JSON
      try {
        final decoded = json.decode(body);
        List<dynamic> rows = [];
        if (decoded is List) {
          rows = decoded;
        } else if (decoded is Map<String, dynamic>) {
          if (decoded['data'] is List) {
            rows = decoded['data'] as List<dynamic>;
          }
        }

        if (rows.isNotEmpty) {
          final historyList = <SisAttendanceHistory>[];
          for (final row in rows) {
            if (row is Map<String, dynamic>) {
              final date = row['date'] ??
                  row['attendance_date'] ??
                  row['class_date'] ??
                  row['entry_date'] ??
                  '';
              final status = row['status'] ??
                  row['attendance_status'] ??
                  row['state'] ??
                  '';
              final slot = row['slot_name'] ??
                  row['slotName'] ??
                  row['slot'] ??
                  row['time_slot'] ??
                  row['hour'] ??
                  row['period'];
              final faculty = row['faculty_name'] ??
                  row['faculty'] ??
                  row['staff_name'] ??
                  row['staff'] ??
                  row['teacher_name'] ??
                  row['teacher'] ??
                  row['handled_by'] ??
                  row['facultyName'];

              if (date.toString().isNotEmpty && status.toString().isNotEmpty) {
                historyList.add(
                  SisAttendanceHistory(
                    date: date.toString(),
                    status: _normalizeStatus(status.toString()),
                    slotName: slot?.toString(),
                    facultyName: faculty?.toString(),
                  ),
                );
              }
            }
          }
          if (historyList.isNotEmpty) {
            return SisResult.success(historyList);
          }
        }
      } catch (_) {}

      // Fallback: parse HTML table rows
      final historyList = _extractHtmlHistory(body);
      return SisResult.success(historyList);
    } catch (e) {
      return SisResult.error('Failed to fetch subject history: $e');
    } finally {
      client.close();
    }
  }

  String _normalizeStatus(String raw) {
    final lower = raw.trim().toLowerCase();
    if (lower == 'p' || lower == 'pr' || lower.contains('present')) {
      return 'Present';
    }
    if (lower == 'a' || lower == 'ab' || lower.contains('absent')) {
      return 'Absent';
    }
    if (lower == 'od' ||
        lower == 'o' ||
        lower == 'ml' ||
        lower.contains('on duty') ||
        lower.contains('medical')) {
      return 'On Duty';
    }
    return raw.trim();
  }

  List<SisAttendanceHistory> _extractHtmlHistory(String html) {
    final results = <SisAttendanceHistory>[];
    final rowRegex = RegExp(r'<tr[^>]*>(.*?)</tr>', dotAll: true, caseSensitive: false);
    final cellRegex = RegExp(r'<t[dh][^>]*>(.*?)</t[dh]>', dotAll: true, caseSensitive: false);
    final dateRegex = RegExp(r'\b(\d{4}-\d{2}-\d{2}|\d{2}[-/.]\d{2}[-/.]\d{4})\b');

    for (final rowMatch in rowRegex.allMatches(html)) {
      final rowHtml = rowMatch.group(1) ?? '';
      final cells = cellRegex
          .allMatches(rowHtml)
          .map((m) => m.group(1)!.replaceAll(RegExp(r'<[^>]*>'), ' ').trim())
          .where((t) => t.isNotEmpty)
          .toList();

      if (cells.isEmpty) continue;

      String? date;
      String? status;
      String? slot;
      String? faculty;

      for (final cell in cells) {
        if (date == null && dateRegex.hasMatch(cell)) {
          date = dateRegex.firstMatch(cell)?.group(1);
        }
        if (status == null) {
          final lower = cell.toLowerCase();
          if (lower == 'p' || lower == 'pr' || lower.contains('present')) {
            status = 'Present';
          } else if (lower == 'a' || lower == 'ab' || lower.contains('absent')) {
            status = 'Absent';
          } else if (lower == 'od' || lower == 'ml' || lower.contains('on duty')) {
            status = 'On Duty';
          }
        }
        if (slot == null &&
            (cell.contains(':') &&
                (cell.toUpperCase().contains('AM') ||
                    cell.toUpperCase().contains('PM')) ||
                RegExp(r'\b(slot|hour|period)\s*\d+', caseSensitive: false)
                    .hasMatch(cell))) {
          slot = cell;
        }
        if (faculty == null &&
            (cell.contains('Dr.') ||
                cell.contains('Prof.') ||
                cell.contains('Mr.') ||
                cell.contains('Mrs.') ||
                cell.contains('Ms.') ||
                (cell.length > 5 &&
                    !RegExp(r'\d').hasMatch(cell) &&
                    cell != status &&
                    cell != slot &&
                    cell != date))) {
          faculty = cell;
        }
      }

      if (date != null && status != null) {
        results.add(SisAttendanceHistory(
          date: date,
          status: status,
          slotName: slot,
          facultyName: faculty,
        ));
      }
    }

    return results;
  }

  /// Login and immediately fetch attendance, caching credentials on success
  Future<SisResult<List<SisAttendance>>> loginAndFetch(
    String registerNo,
    String password,
  ) async {
    final loginRes = await login(registerNo, password);
    if (!loginRes.isSuccess) {
      return SisResult.error(loginRes.errorMessage);
    }

    await saveCredentials(registerNo, password);
    return await getAttendance();
  }

  // --- Persistence & Cache ---

  Future<void> saveCredentials(String registerNo, String password) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKeyRegNo, registerNo.trim());
      await prefs.setString(_prefKeyPassword, password.trim());
    } catch (_) {}
  }

  Future<Map<String, String?>> getSavedCredentials() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return {
        'registerNo': prefs.getString(_prefKeyRegNo),
        'password': prefs.getString(_prefKeyPassword),
      };
    } catch (_) {
      return {'registerNo': null, 'password': null};
    }
  }

  Future<void> clearSavedCredentials() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefKeyRegNo);
      await prefs.remove(_prefKeyPassword);
      await prefs.remove(_prefKeyAttendanceCache);
    } catch (_) {}
  }

  Future<void> _cacheAttendance(String rawJson) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKeyAttendanceCache, rawJson);
    } catch (_) {}
  }

  Future<List<SisAttendance>> getCachedAttendance() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefKeyAttendanceCache);
      if (raw == null || raw.isEmpty) return [];

      final jsonMap = json.decode(raw) as Map<String, dynamic>;
      final dataList = jsonMap['data'] as List<dynamic>?;
      if (dataList == null) return [];

      return dataList
          .whereType<Map<String, dynamic>>()
          .map((item) => SisAttendance.fromJson(item))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Check for newly updated attendance in SIS for this student only ([registerNo]),
  /// detect whether the student was marked Present, Absent, or On Duty,
  /// fetch the class time slot and faculty/sir name, and fire a notification.
  Future<void> checkAndNotifySisUpdates({
    required String registerNo,
    required String studentName,
    List<SisAttendance>? newAttendance,
  }) async {
    final regNo = registerNo.trim();
    if (regNo.isEmpty) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final snapshotKey = 'sis_attendance_snapshot_$regNo';
      final prevJson = prefs.getString(snapshotKey);

      List<SisAttendance> currentList = newAttendance ?? [];
      if (currentList.isEmpty) {
        final cached = await getCachedAttendance();
        currentList = cached;
      }
      if (currentList.isEmpty) return;

      if (prevJson == null || prevJson.isEmpty) {
        // Initial baseline snapshot: save for future delta comparison
        final toSave = json.encode(currentList.map((e) => e.toJson()).toList());
        await prefs.setString(snapshotKey, toSave);
        return;
      }

      final prevDecoded = json.decode(prevJson) as List<dynamic>;
      final prevList = prevDecoded
          .whereType<Map<String, dynamic>>()
          .map((m) => SisAttendance.fromJson(m))
          .toList();

      final prevMap = {for (var item in prevList) item.courseCode: item};

      for (final current in currentList) {
        final prev = prevMap[current.courseCode];
        if (prev == null) continue;

        // If total classes for this subject increased, an attendance record was added/updated
        if (current.total > prev.total) {
          final absentDiff = current.absent - prev.absent;
          final presentDiff = current.present - prev.present;
          final odDiff = current.onDuty - prev.onDuty;

          String status = 'Present';
          if (absentDiff > 0) {
            status = 'Absent';
          } else if (presentDiff > 0) {
            status = 'Present';
          } else if (odDiff > 0) {
            status = 'On Duty';
          }

          String slotTime = 'Class Session';
          String? facultyName;
          String? classDate;

          // Attempt to fetch subject date history to get exact slot and sir name
          if (current.detailsUrl.isNotEmpty) {
            try {
              final historyRes =
                  await getSubjectAttendanceHistory(current.detailsUrl);
              if (historyRes.isSuccess &&
                  historyRes.data != null &&
                  historyRes.data!.isNotEmpty) {
                final latest = historyRes.data!.first;
                if (latest.slotName != null && latest.slotName!.isNotEmpty) {
                  slotTime = latest.slotName!;
                }
                if (latest.facultyName != null &&
                    latest.facultyName!.isNotEmpty) {
                  facultyName = latest.facultyName!;
                }
                classDate = latest.date;
                if (latest.status.isNotEmpty) {
                  status = latest.status;
                }
              }
            } catch (_) {}
          }

          await NotificationService().sendSisAttendanceUpdateNotification(
            studentName: studentName,
            courseName: current.courseName,
            courseCode: current.courseCode,
            status: status,
            timeSlot: slotTime,
            facultyName: facultyName,
            date: classDate,
          );
        }
      }

      // Update stored snapshot to latest
      final toSave = json.encode(currentList.map((e) => e.toJson()).toList());
      await prefs.setString(snapshotKey, toSave);
    } catch (_) {}
  }

  /// Fire a test SIS attendance update notification for immediate verification
  Future<void> sendTestSisNotification({
    required String studentName,
    String courseName = 'Cloud Computing',
    String courseCode = '21CSE301',
    String status = 'Present',
    String timeSlot = '10:00 AM - 11:00 AM',
    String facultyName = 'Dr. S. Ramesh, AP/CSE',
  }) async {
    final now = DateTime.now();
    final dateStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    await NotificationService().sendSisAttendanceUpdateNotification(
      studentName: studentName,
      courseName: courseName,
      courseCode: courseCode,
      status: status,
      timeSlot: timeSlot,
      facultyName: facultyName,
      date: dateStr,
    );
  }

  /// Fire a test low attendance notification (< 75%) warning the student to go to that class
  Future<void> sendTestLowAttendanceNotification({
    required String studentName,
    String courseName = 'Data Structures & Algorithms',
    String courseCode = '21CSE202',
    double percentage = 68.5,
    int neededClasses = 3,
  }) async {
    await NotificationService().sendLowAttendanceWarningNotification(
      studentName: studentName,
      courseName: courseName,
      courseCode: courseCode,
      percentage: percentage,
      neededClasses: neededClasses,
      notificationId: courseCode.hashCode.abs() % 100000,
    );
  }
}

import 'package:url_launcher/url_launcher.dart';

class SmsService {
  // Send SMS using SMS app
  Future<void> sendSms(String phoneNumber, String message) async {
    try {
      print('[DEBUG] Preparing SMS to: $phoneNumber');
      print('[DEBUG] Message: $message');

      // Format phone number
      String formattedNumber = phoneNumber.replaceAll(RegExp(r'[^\d]'), '');
      if (!formattedNumber.startsWith('91')) {
        formattedNumber = '91$formattedNumber';
      }

      // Create SMS URI
      final Uri smsUri = Uri(
        scheme: 'sms',
        path: '+$formattedNumber',
        queryParameters: {'body': message},
      );

      print('[DEBUG] SMS URI: $smsUri');

      if (await canLaunchUrl(smsUri)) {
        await launchUrl(smsUri);
        print('[DEBUG] SMS app opened successfully');
      } else {
        print('[ERROR] Could not launch SMS app');
        throw Exception('Could not launch SMS app');
      }
    } catch (e) {
      print('[ERROR] Failed to send SMS: $e');
      rethrow;
    }
  }

  // Create approval message
  String getApprovalMessage(String studentName, String date) {
    return 'Dear $studentName,\n\nYour leave application for $date has been APPROVED.\n\n- Management';
  }

  // Create rejection message
  String getRejectionMessage(String studentName, String date, String reason) {
    return 'Dear $studentName,\n\nYour leave application for $date has been REJECTED.\n\nReason: $reason\n\n- Management';
  }
}

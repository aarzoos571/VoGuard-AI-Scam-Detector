import 'package:flutter/foundation.dart';

class NotificationService {
  static Future<void> init() async {}

  static Future<void> showAlert(String title, String body) async {
    debugPrint('Notification placeholder: $title - $body');
  }
}

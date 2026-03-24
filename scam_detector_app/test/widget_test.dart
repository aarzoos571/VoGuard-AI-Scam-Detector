import 'package:flutter_test/flutter_test.dart';
import 'package:scam_detector_app/call_event.dart';

void main() {
  test('parses a ringing call event payload', () {
    const event = CallEvent(
      state: CallEventState.ringing,
      phoneNumber: '+911234567890',
      isUnknownCaller: true,
    );

    expect(event.toMap()['state'], 'ringing');
    expect(event.toMap()['phoneNumber'], '+911234567890');
    expect(event.toMap()['isUnknownCaller'], true);
  });
}

enum CallEventState { ringing, offhook, idle }

class CallEvent {
  const CallEvent({
    required this.state,
    required this.phoneNumber,
    required this.isUnknownCaller,
  });

  final CallEventState state;
  final String phoneNumber;
  final bool isUnknownCaller;

  factory CallEvent.fromMap(Map<dynamic, dynamic> map) {
    return CallEvent(
      state: _parseState(map['state'] as String?),
      phoneNumber: (map['phoneNumber'] as String?)?.trim().isNotEmpty == true
          ? map['phoneNumber'] as String
          : 'Unknown Number',
      isUnknownCaller: map['isUnknownCaller'] == true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'state': state.name,
      'phoneNumber': phoneNumber,
      'isUnknownCaller': isUnknownCaller,
    };
  }

  static CallEventState _parseState(String? raw) {
    switch (raw) {
      case 'offhook':
        return CallEventState.offhook;
      case 'idle':
        return CallEventState.idle;
      case 'ringing':
      default:
        return CallEventState.ringing;
    }
  }
}

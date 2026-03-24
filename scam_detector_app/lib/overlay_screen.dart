import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

import 'call_analysis_service.dart';
import 'call_event.dart';

class OverlayScreen extends StatefulWidget {
  const OverlayScreen({super.key, this.initialEvent});

  final CallEvent? initialEvent;

  static final ValueNotifier<bool> callAnswered = ValueNotifier<bool>(false);

  static void updateForCallAnswered() {
    callAnswered.value = true;
  }

  @override
  State<OverlayScreen> createState() => _OverlayScreenState();
}

class _OverlayScreenState extends State<OverlayScreen> {
  final CallAnalysisService _analysisService = CallAnalysisService();
  StreamSubscription<dynamic>? _overlaySubscription;

  @override
  void initState() {
    super.initState();
    _applyEvent(widget.initialEvent);
    _overlaySubscription = FlutterOverlayWindow.overlayListener.listen((data) {
      if (data is String && data.isNotEmpty) {
        final parsed = jsonDecode(data) as Map<String, dynamic>;
        _applyEvent(CallEvent.fromMap(parsed));
      }
    });
  }

  void _applyEvent(CallEvent? event) {
    if (event == null) {
      return;
    }

    if (event.state == CallEventState.ringing) {
      OverlayScreen.callAnswered.value = false;
    }

    _analysisService.setCallerContext(
      phoneNumber: event.phoneNumber,
      unknownCaller: event.isUnknownCaller,
    );
  }

  Future<void> _ignore() async {
    try {
      await FlutterOverlayWindow.closeOverlay();
    } catch (_) {
      // No system overlay may be active.
    }

    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _overlaySubscription?.cancel();
    _analysisService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withOpacity(0.72),
      child: Center(
        child: AnimatedBuilder(
          animation: Listenable.merge([
            _analysisService,
            OverlayScreen.callAnswered,
          ]),
          builder: (context, _) {
            final danger = _analysisService.riskScore > 0.65;
            final borderColor = danger ? Colors.redAccent : Colors.amberAccent;

            return Container(
              width: 340,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF111111),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: borderColor, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: borderColor.withOpacity(0.2),
                    blurRadius: 28,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    danger
                        ? 'SCAM DETECTED'
                        : _analysisService.isUnknownCaller
                            ? 'POSSIBLE SCAM CALL'
                            : 'Incoming Caller',
                    style: TextStyle(
                      color: borderColor,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _analysisService.callerNumber,
                    style: const TextStyle(color: Colors.white, fontSize: 18),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    danger
                        ? 'DO NOT SHARE OTP'
                        : OverlayScreen.callAnswered.value
                            ? 'Call connected. You can record and analyze live audio.'
                            : _analysisService.statusMessage,
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  if (_analysisService.detectedPatterns.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      _analysisService.detectedPatterns.join(', '),
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _analysisService.isRecording
                              ? _analysisService.stopRecording
                              : _analysisService.startRecording,
                          child: Text(
                            _analysisService.isRecording
                                ? 'Stop Recording'
                                : 'Record Call',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _ignore,
                          child: const Text('Ignore'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _analysisService.hasAudio &&
                              !_analysisService.isAnalyzing
                          ? _analysisService.analyzeCurrentRecording
                          : null,
                      child: Text(_analysisService.isAnalyzing
                          ? 'Analyzing...'
                          : 'Send To Backend'),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

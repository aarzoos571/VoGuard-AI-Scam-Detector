import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:video_player/video_player.dart';

import 'call_analysis_service.dart';
import 'call_event.dart';
import 'call_history_screen.dart';
import 'overlay_screen.dart';

const MethodChannel _callDetectionChannel = MethodChannel('call_detection');
final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

@pragma('vm:entry-point')
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const VoGuardApp());
}

@pragma('vm:entry-point')
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: OverlayScreen(),
    ),
  );
}

class VoGuardApp extends StatefulWidget {
  const VoGuardApp({super.key});

  @override
  State<VoGuardApp> createState() => _VoGuardAppState();
}

class _VoGuardAppState extends State<VoGuardApp> {
  @override
  void initState() {
    super.initState();
    _CallEventCoordinator.instance.initialize();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigatorKey,
      home: const RecordScreen(),
    );
  }
}

class _CallEventCoordinator {
  _CallEventCoordinator._();

  static final _CallEventCoordinator instance = _CallEventCoordinator._();
  final CallAnalysisService _analysisService = CallAnalysisService();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) {
      return;
    }
    _initialized = true;

    _callDetectionChannel.setMethodCallHandler(_handleMethodCall);
    final dynamic pending =
        await _callDetectionChannel.invokeMethod('consumePendingCallEvent');
    if (pending != null) {
      await _handleCallEvent(CallEvent.fromMap(Map<dynamic, dynamic>.from(pending)));
    }
  }

  Future<dynamic> _handleMethodCall(MethodCall call) async {
    if (call.method == 'incoming_call_event') {
      await _handleCallEvent(
        CallEvent.fromMap(Map<dynamic, dynamic>.from(call.arguments as Map)),
      );
    } else if (call.method == 'call_ended_event') {
      await _handleCallEvent(
        CallEvent.fromMap(Map<dynamic, dynamic>.from(call.arguments as Map)),
      );
    } else if (call.method == 'dismiss_call_event') {
      _dismissOverlayRoute();
    }
    return null;
  }

  Future<void> _handleCallEvent(CallEvent event) async {
    if (event.state == CallEventState.idle) {
      await _handleCallEnded(event);
      _dismissOverlayRoute();
      return;
    }

    if (event.state == CallEventState.ringing) {
      _analysisService.resetCallSession();
      _analysisService.setCallerContext(
        phoneNumber: event.phoneNumber,
        unknownCaller: event.isUnknownCaller,
      );
      await _trySystemOverlay(event);
      _openOverlayRoute(event);
      return;
    }

    if (event.state == CallEventState.offhook) {
      OverlayScreen.updateForCallAnswered();
    }
  }

  Future<void> _handleCallEnded(CallEvent event) async {
    try {
      await FlutterOverlayWindow.closeOverlay();
    } catch (_) {
      // Ignore when plugin overlay is not active.
    }

    if (_analysisService.isRecording) {
      await _analysisService.stopRecording();
    }

    if (!_analysisService.hasAudio) {
      return;
    }

    final success = await _analysisService.analyzeCurrentRecording();
    if (!success) {
      await _showResultPopup(
        title: 'ANALYSIS FAILED',
        message: _analysisService.statusMessage,
      );
      return;
    }

    final riskLabel = _analysisService.riskScore > 0.65
        ? 'SCAM DETECTED'
        : _analysisService.riskLevel;

    await _showResultPopup(
      title: riskLabel,
      message:
          'Risk ${(100 * _analysisService.riskScore).toStringAsFixed(0)}%\n${_analysisService.statusMessage}',
      allowDetails: true,
    );
  }

  Future<void> _showResultPopup({
    required String title,
    required String message,
    bool allowDetails = false,
  }) async {
    final context = _navigatorKey.currentContext;
    if (context == null) {
      return;
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.black,
          title: Text(
            title,
            style: TextStyle(
              color: title.contains('SCAM') ? Colors.redAccent : Colors.greenAccent,
            ),
          ),
          content: Text(
            message,
            style: const TextStyle(color: Colors.white),
          ),
          actions: [
            if (allowDetails)
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  _openResultScreen();
                },
                child: const Text('VIEW DETAILS'),
              ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  void _openResultScreen() {
    final navigator = _navigatorKey.currentState;
    if (navigator == null) {
      return;
    }

    navigator.push(
      MaterialPageRoute(
        builder: (_) => ResultScreen(
          risk: _analysisService.riskScore,
          riskLevel: _analysisService.riskLevel,
          transcript: _analysisService.transcript,
          patterns: _analysisService.detectedPatterns,
          time: _analysisService.processingTime,
        ),
      ),
    );
  }

  Future<void> _trySystemOverlay(CallEvent event) async {
    try {
      final granted = await FlutterOverlayWindow.isPermissionGranted();
      if (!granted) {
        return;
      }

      await FlutterOverlayWindow.showOverlay(
        height: 360,
        width: 340,
        alignment: OverlayAlignment.center,
      );
      await FlutterOverlayWindow.shareData(jsonEncode(event.toMap()));
    } catch (_) {
      // The plugin overlay path is best-effort; the app route remains the fallback.
    }
  }

  void _openOverlayRoute(CallEvent event) {
    final navigator = _navigatorKey.currentState;
    if (navigator == null) {
      return;
    }

    navigator.push(
      MaterialPageRoute(
        builder: (_) => OverlayScreen(
          initialEvent: event,
        ),
        fullscreenDialog: true,
      ),
    );
  }

  void _dismissOverlayRoute() {
    final navigator = _navigatorKey.currentState;
    if (navigator == null || !navigator.canPop()) {
      return;
    }
    navigator.popUntil((route) => route.isFirst);
  }
}

class RecordScreen extends StatefulWidget {
  const RecordScreen({super.key});

  @override
  State<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends State<RecordScreen> {
  late final VideoPlayerController _videoController;
  final CallAnalysisService _analysisService = CallAnalysisService();
  bool _permissionsReady = false;

  @override
  void initState() {
    super.initState();
    _videoController = VideoPlayerController.asset('assets/matrix.mp4')
      ..initialize().then((_) {
        _videoController
          ..setLooping(true)
          ..play();
        if (mounted) {
          setState(() {});
        }
      });
    _requestPermissions();
  }

  Future<void> _requestPermissions() async {
    await Permission.microphone.request();
    await Permission.contacts.request();
    await Permission.phone.request();
    await Permission.notification.request();
    await Permission.systemAlertWindow.request();
    if (mounted) {
      setState(() {
        _permissionsReady = true;
      });
    }
  }

  Future<void> _pickRecordedAudio() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.audio);
    final path = result?.files.single.path;
    if (path == null) {
      return;
    }

    await _analysisService.attachExistingAudio(path);
  }

  Future<void> _analyzeAudio() async {
    final success = await _analysisService.analyzeCurrentRecording();
    if (!mounted || !success) {
      return;
    }
  }

  @override
  void dispose() {
    _videoController.dispose();
    _analysisService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          _videoController.value.isInitialized
              ? SizedBox.expand(
                  child: FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: _videoController.value.size.width,
                      height: _videoController.value.size.height,
                      child: VideoPlayer(_videoController),
                    ),
                  ),
                )
              : Container(color: Colors.black),
          Container(color: Colors.black.withOpacity(0.76)),
          Center(
            child: AnimatedBuilder(
              animation: _analysisService,
              builder: (context, _) {
                final status = !_permissionsReady
                    ? 'REQUESTING PERMISSIONS'
                    : _analysisService.isAnalyzing
                        ? 'ANALYZING CALL...'
                        : _analysisService.statusMessage.toUpperCase();

                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'AI Scam Call Detector',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.greenAccent,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      status,
                      style: const TextStyle(
                        fontSize: 18,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 40),
                    GestureDetector(
                      onTap: _analysisService.isRecording
                          ? _analysisService.stopRecording
                          : _analysisService.startRecording,
                      child: CircleAvatar(
                        radius: 45,
                        backgroundColor: _analysisService.isRecording
                            ? Colors.red
                            : Colors.green,
                        child: const Icon(
                          Icons.mic,
                          size: 45,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    ElevatedButton(
                      onPressed: _pickRecordedAudio,
                      child: const Text('UPLOAD RECORDED CALL'),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _analysisService.hasAudio ? _analyzeAudio : null,
                      child: const Text('ANALYZE CALL'),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const CallHistoryScreen(),
                          ),
                        );
                      },
                      child: const Text('CALL HISTORY'),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class ResultScreen extends StatefulWidget {
  final double risk;
  final String riskLevel;
  final String transcript;
  final List<String> patterns;
  final double time;

  const ResultScreen({
    super.key,
    required this.risk,
    required this.riskLevel,
    required this.transcript,
    required this.patterns,
    required this.time,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  late VideoPlayerController controller;

  @override
  void initState() {
    super.initState();

    controller = VideoPlayerController.asset('assets/matrix.mp4')
      ..initialize().then((_) {
        controller.setLooping(true);
        controller.play();
        setState(() {});
      });
  }

  Widget panel(String title, String value, Color color) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.6),
            blurRadius: 18,
            spreadRadius: 3,
          )
        ],
        color: Colors.black.withOpacity(0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              color: Colors.white,
            ),
          )
        ],
      ),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color riskColor = widget.riskLevel == 'SCAM'
        ? Colors.red
        : widget.riskLevel == 'SUSPICIOUS'
            ? Colors.orange
            : Colors.green;

    return Scaffold(
      body: Stack(
        children: [
          controller.value.isInitialized
              ? SizedBox.expand(
                  child: FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: controller.value.size.width,
                      height: controller.value.size.height,
                      child: VideoPlayer(controller),
                    ),
                  ),
                )
              : Container(color: Colors.black),
          Container(color: Colors.black.withOpacity(0.7)),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Text(
                    'SCAM ANALYSIS DASHBOARD',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Colors.greenAccent,
                    ),
                  ),
                  const SizedBox(height: 20),
                  panel('RISK LEVEL', widget.riskLevel, riskColor),
                  panel(
                    'RISK SCORE',
                    '${(widget.risk * 100).toStringAsFixed(1)}%',
                    riskColor,
                  ),
                  panel('TRANSCRIPT', widget.transcript, Colors.white),
                  panel(
                    'DETECTED PATTERNS',
                    widget.patterns.isEmpty ? 'None' : widget.patterns.join(', '),
                    Colors.orange,
                  ),
                  panel(
                    'PROCESSING TIME',
                    '${widget.time.toStringAsFixed(2)} sec',
                    Colors.blueAccent,
                  ),
                  const SizedBox(height: 40),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    child: const Text('RESET / NEW ANALYSIS'),
                  ),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'call_history_db.dart';

class CallAnalysisService extends ChangeNotifier {
  static const Duration _backendRequestTimeout = Duration(seconds: 120);

  factory CallAnalysisService({Uri? backendUri}) {
    if (backendUri != null) {
      _instance._backendUri = backendUri;
    }
    return _instance;
  }

  CallAnalysisService._internal();

  static final CallAnalysisService _instance = CallAnalysisService._internal();

  final AudioRecorder _recorder = AudioRecorder();
  Uri _backendUri = Uri.parse('http://10.209.115.125:8000/analyze');

  bool isRecording = false;
  bool isAnalyzing = false;
  bool isUnknownCaller = true;
  String callerNumber = 'Unknown Number';
  String statusMessage = 'Waiting for a call event';
  String warningTitle = 'Ready';
  String transcript = '';
  String riskLevel = 'SAFE';
  double processingTime = 0;
  double riskScore = 0;
  List<String> detectedPatterns = <String>[];
  String? _audioPath;

  bool get hasAudio => _audioPath != null && File(_audioPath!).existsSync();

  void resetCallSession() {
    isUnknownCaller = true;
    callerNumber = 'Unknown Number';
    statusMessage = 'Waiting for a call event';
    warningTitle = 'Ready';
    transcript = '';
    riskLevel = 'SAFE';
    processingTime = 0;
    riskScore = 0;
    detectedPatterns = <String>[];
    _audioPath = null;
    notifyListeners();
  }

  void setCallerContext({
    required String phoneNumber,
    required bool unknownCaller,
  }) {
    callerNumber = phoneNumber;
    isUnknownCaller = unknownCaller;
    warningTitle = unknownCaller ? 'Possible Scam Caller' : 'Incoming Call';
    statusMessage = unknownCaller
        ? 'Unknown number detected while the phone is ringing.'
        : 'Known caller detected while the phone is ringing.';
    notifyListeners();
  }

  Future<void> attachExistingAudio(String path) async {
    _audioPath = path;
    statusMessage = 'Attached existing recording for analysis.';
    notifyListeners();
  }

  Future<void> startRecording() async {
    if (isRecording) {
      return;
    }

    if (!await _recorder.hasPermission()) {
      statusMessage = 'Microphone permission is required for call recording.';
      notifyListeners();
      return;
    }

    final dir = await getApplicationDocumentsDirectory();
    _audioPath = '${dir.path}/call_${DateTime.now().millisecondsSinceEpoch}.wav';

    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 16000,
        numChannels: 1,
        bitRate: 128000,
      ),
      path: _audioPath!,
    );

    isRecording = true;
    statusMessage = 'Recording microphone audio at 16 kHz.';
    notifyListeners();
  }

  Future<void> stopRecording() async {
    if (!isRecording) {
      return;
    }

    await _recorder.stop();
    isRecording = false;
    statusMessage = 'Recording stopped. Ready to analyze audio.';
    notifyListeners();
  }

  Future<bool> analyzeCurrentRecording() async {
    if (!hasAudio) {
      statusMessage = 'No audio file is available for analysis.';
      notifyListeners();
      return false;
    }

    if (isRecording) {
      await stopRecording();
    }

    isAnalyzing = true;
    statusMessage = 'Uploading audio to the scam detection backend.';
    notifyListeners();

    try {
      final request = http.MultipartRequest('POST', _backendUri);
      request.files.add(await http.MultipartFile.fromPath('audio', _audioPath!));
      final streamed = await request.send().timeout(
        _backendRequestTimeout,
        onTimeout: () {
          throw HttpException(
            'Backend connection timed out after ${_backendRequestTimeout.inSeconds} seconds',
          );
        },
      );
      final body = await streamed.stream.bytesToString().timeout(
        _backendRequestTimeout,
        onTimeout: () {
          throw HttpException(
            'Backend response timed out after ${_backendRequestTimeout.inSeconds} seconds',
          );
        },
      );

      if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
        warningTitle = 'Backend Error';
        statusMessage = 'Backend returned HTTP ${streamed.statusCode}: $body';
        return false;
      }

      final Map<String, dynamic> data = jsonDecode(body) as Map<String, dynamic>;

      riskScore = (data['risk_score'] ?? 0).toDouble();
      riskLevel = (data['risk_level'] as String?)?.toUpperCase() ??
          _riskLevelFromScore(riskScore);
      processingTime = (data['processing_time'] ?? 0).toDouble();
      final hindiTranscript = data['hindi_transcript'] as String? ?? '';
      final englishTranscript = data['english_transcript'] as String? ?? '';
      transcript = [hindiTranscript, englishTranscript]
          .where((value) => value.trim().isNotEmpty)
          .join('\n\n');
      detectedPatterns = (data['detected_patterns'] as List<dynamic>? ?? [])
          .map((item) => item.toString())
          .toList();

      warningTitle = riskScore > 0.65 ? 'SCAM DETECTED' : riskLevel;
      statusMessage = riskScore > 0.65
          ? 'DO NOT SHARE OTP'
          : 'Risk score ${(riskScore * 100).toStringAsFixed(0)}%';

      await CallHistoryDB.insertCall(riskScore, riskLevel, transcript);
      return true;
    } catch (error) {
      warningTitle = 'Analysis Failed';
      statusMessage = 'Analysis failed: $error';
      return false;
    } finally {
      isAnalyzing = false;
      notifyListeners();
    }
  }

  static String _riskLevelFromScore(double score) {
    if (score > 0.65) {
      return 'SCAM';
    }
    if (score > 0.35) {
      return 'SUSPICIOUS';
    }
    return 'SAFE';
  }

  @override
  void dispose() {
    _recorder.dispose();
    super.dispose();
  }
}

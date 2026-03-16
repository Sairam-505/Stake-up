import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../utils/theme.dart';
import '../services/api_service.dart';

class SessionScreen extends StatefulWidget {
  final Map<String, dynamic> taskData;
  const SessionScreen({super.key, required this.taskData});

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> with WidgetsBindingObserver {
  late int _remaining;   // seconds
  late int _total;       // seconds
  Timer? _countdownTimer;
  Timer? _heartbeatTimer;

  // Face detection
  CameraController? _camCtrl;
  FaceDetector? _faceDetector;
  bool _faceOk = true;
  int _absenceSeconds = 0;
  bool _showWarning = false;
  bool _processing = false;

  bool _abandonConfirm = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _total = (widget.taskData['duration'] as int) * 60;
    _remaining = _total;
    _startCountdown();
    _initCamera();
    _startHeartbeat();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdownTimer?.cancel();
    _heartbeatTimer?.cancel();
    _camCtrl?.dispose();
    _faceDetector?.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      // App backgrounded — treat as face absent
      _absenceSeconds += 30;
      _checkAbsence();
    }
  }

  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_remaining > 0) {
        setState(() => _remaining--);
      } else {
        t.cancel();
      }
    });
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      final front = cameras.firstWhere((c) => c.lensDirection == CameraLensDirection.front, orElse: () => cameras.first);
      _camCtrl = CameraController(front, ResolutionPreset.low, enableAudio: false);
      await _camCtrl!.initialize();
      _faceDetector = FaceDetector(options: FaceDetectorOptions(performanceMode: FaceDetectorMode.fast));
      if (mounted) setState(() {});
      // Run face detection every 3 seconds
      Timer.periodic(const Duration(seconds: 3), (_) => _detectFace());
    } catch (_) {
      // Camera permission denied or not available — skip monitoring
    }
  }

  Future<void> _detectFace() async {
    if (_processing || _camCtrl == null || !_camCtrl!.value.isInitialized || _done) return;
    _processing = true;
    try {
      final file = await _camCtrl!.takePicture();
      final inputImage = InputImage.fromFilePath(file.path);
      final faces = await _faceDetector!.processImage(inputImage);
      final detected = faces.isNotEmpty;
      if (mounted) {
        setState(() {
          _faceOk = detected;
          if (!detected) {
            _absenceSeconds += 3;
          } else {
            _absenceSeconds = 0;
            _showWarning = false;
          }
        });
        _checkAbsence();
      }
    } catch (_) {}
    _processing = false;
  }

  void _checkAbsence() {
    if (_absenceSeconds >= 60 && !_done) {
      _failSession(reason: 'No face detected for 60 seconds');
    } else if (_absenceSeconds >= 30) {
      setState(() => _showWarning = true);
    }
  }

  void _startHeartbeat() {
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 30), (_) async {
      final sessionId = widget.taskData['sessionId'];
      if (sessionId == null) return;
      try {
        final res = await context.read<ApiService>().sendHeartbeat(sessionId, faceDetected: _faceOk);
        if (res['action'] == 'fail') _failSession(reason: 'Session failed by server');
      } catch (_) {}
    });
  }

  Future<void> _completeSession() async {
    setState(() => _done = true);
    _countdownTimer?.cancel();
    try {
      await context.read<ApiService>().completeTask(widget.taskData['taskId']);
    } catch (_) {}
    if (mounted) Navigator.pushReplacementNamed(context, '/session_success', arguments: widget.taskData);
    // Fallback: pop with success result
    if (mounted) Navigator.pop(context, {'result': 'success', ...widget.taskData});
  }

  Future<void> _failSession({String reason = 'Abandoned'}) async {
    setState(() { _done = true; _abandonConfirm = false; });
    _countdownTimer?.cancel();
    try {
      await context.read<ApiService>().failTask(widget.taskData['taskId']);
    } catch (_) {}
    if (mounted) {
      _showResultSheet(success: false);
    }
  }

  void _showResultSheet({required bool success}) {
    final stake = widget.taskData['stake'] as int;
    final comm = (stake * 0.15).round();
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(success ? '🎉' : '😔', style: const TextStyle(fontSize: 56)),
          const SizedBox(height: 16),
          Text(success ? 'Task Complete!' : 'Task Abandoned', style: GoogleFonts.dmSans(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          Text(success ? 'Full refund + ${stake} reward points!' : 'Commission: ₹$comm deducted. ₹${stake - comm} to wallet.', textAlign: TextAlign.center, style: GoogleFonts.dmSans(fontSize: 14, color: AppColors.textSecondary)),
          const SizedBox(height: 28),
          SizedBox(width: double.infinity, child: ElevatedButton(
            onPressed: () { Navigator.pop(context); Navigator.pushReplacementNamed(context, '/home'); },
            child: const Text('Back to Home'),
          )),
        ]),
      ),
    );
  }

  String _formatTime(int secs) {
    final m = secs ~/ 60, s = secs % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  double get _progress => _total > 0 ? (_total - _remaining) / _total : 0;
  bool get _canComplete => _remaining == 0 || _remaining <= (_total * 0.1).round();

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async { setState(() => _abandonConfirm = true); return false; },
      child: Scaffold(
        backgroundColor: AppColors.bg,
        body: SafeArea(child: Padding(
          padding: const EdgeInsets.all(kDefaultPadding),
          child: Column(children: [
            _buildHeader(),
            const SizedBox(height: 28),
            _buildTimer(),
            const SizedBox(height: 16),
            _buildStakeBadge(),
            const SizedBox(height: 24),
            _buildCameraWidget(),
            if (_showWarning) ...[const SizedBox(height: 16), _buildWarning()],
            const Spacer(),
            if (_abandonConfirm) _buildConfirmRow() else _buildActionRow(),
            const SizedBox(height: 16),
          ]),
        )),
      ),
    );
  }

  Widget _buildHeader() => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Active Session', style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.textSecondary)),
      const SizedBox(height: 2),
      SizedBox(width: 220, child: Text(widget.taskData['taskName'] ?? '', style: GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary), overflow: TextOverflow.ellipsis)),
    ]),
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: const Color(0xFF1A3A1A), borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.green.withOpacity(0.27))),
      child: Row(children: [
        _PulseDot(color: _faceOk ? AppColors.green : AppColors.red),
        const SizedBox(width: 6),
        Text('AI On', style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.green)),
      ]),
    ),
  ]);

  Widget _buildTimer() {
    return SizedBox(
      width: 220, height: 220,
      child: Stack(alignment: Alignment.center, children: [
        SizedBox.expand(child: CircularProgressIndicator(
          value: _progress,
          strokeWidth: 10,
          backgroundColor: AppColors.blueDim,
          color: _remaining < 60 ? AppColors.red : AppColors.blue,
          strokeCap: StrokeCap.round,
        )),
        Column(mainAxisSize: MainAxisSize.min, children: [
          Text(_formatTime(_remaining), style: GoogleFonts.dmMono(fontSize: 44, fontWeight: FontWeight.w700, color: AppColors.textPrimary, letterSpacing: -2)),
          Text('remaining', style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.textSecondary)),
        ]),
      ]),
    );
  }

  Widget _buildStakeBadge() => RichText(text: TextSpan(
    children: [
      TextSpan(text: '₹', style: GoogleFonts.dmSans(fontSize: 14, color: AppColors.textSecondary)),
      TextSpan(text: '${widget.taskData['stake']}', style: GoogleFonts.dmSans(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.amber)),
      TextSpan(text: ' at stake', style: GoogleFonts.dmSans(fontSize: 14, color: AppColors.textSecondary)),
    ],
  ));

  Widget _buildCameraWidget() {
    return Column(children: [
      Container(
        width: 80, height: 80,
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _faceOk ? AppColors.green : AppColors.red, width: 2),
        ),
        clipBehavior: Clip.hardEdge,
        child: _camCtrl?.value.isInitialized == true
            ? CameraPreview(_camCtrl!)
            : Icon(Icons.face_retouching_natural, color: _faceOk ? AppColors.green : AppColors.red, size: 36),
      ),
      const SizedBox(height: 6),
      Text('Webcam monitoring active', style: GoogleFonts.dmSans(fontSize: 11, color: AppColors.textSecondary)),
    ]);
  }

  Widget _buildWarning() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: const Color(0xFF3A1A0A), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.amber.withOpacity(0.4))),
    child: Column(children: [
      Text('⚠️ Are you still there?', style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.amber)),
      const SizedBox(height: 4),
      Text('Session will be marked failed if no face is detected for 60 seconds total', textAlign: TextAlign.center, style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.textSecondary)),
    ]),
  );

  Widget _buildActionRow() => Row(children: [
    Expanded(child: OutlinedButton(
      onPressed: () => setState(() => _abandonConfirm = true),
      style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.border), foregroundColor: AppColors.textSecondary, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
      child: Text('Abandon', style: GoogleFonts.dmSans(fontWeight: FontWeight.w600)),
    )),
    const SizedBox(width: 12),
    Expanded(flex: 2, child: ElevatedButton(
      onPressed: _canComplete ? _completeSession : null,
      style: ElevatedButton.styleFrom(backgroundColor: _canComplete ? AppColors.green : AppColors.textDim, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
      child: Text(_canComplete ? '✓ Complete Task' : 'Complete Task (keep going...)', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 14)),
    )),
  ]);

  Widget _buildConfirmRow() => Column(children: [
    Text('Are you sure you want to quit?', style: GoogleFonts.dmSans(fontSize: 14, color: AppColors.textSecondary)),
    const SizedBox(height: 12),
    Row(children: [
      Expanded(child: OutlinedButton(
        onPressed: () => setState(() => _abandonConfirm = false),
        style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.border), foregroundColor: AppColors.textPrimary, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
        child: Text('Keep Going', style: GoogleFonts.dmSans(fontWeight: FontWeight.w600)),
      )),
      const SizedBox(width: 12),
      Expanded(child: ElevatedButton(
        onPressed: () => _failSession(),
        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3A0A0A), foregroundColor: AppColors.red, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.red, width: 0.5))),
        child: Text('Confirm Quit', style: GoogleFonts.dmSans(fontWeight: FontWeight.w600)),
      )),
    ]),
  ]);
}

class _PulseDot extends StatefulWidget {
  final Color color;
  const _PulseDot({required this.color});

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat(reverse: true);
    _anim = Tween(begin: 1.0, end: 0.3).animate(_ctrl);
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _anim,
    child: Container(width: 8, height: 8, decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle)),
  );
}

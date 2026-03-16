import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../utils/theme.dart';
import '../services/api_service.dart';

class CreateTaskScreen extends StatefulWidget {
  const CreateTaskScreen({super.key});

  @override
  State<CreateTaskScreen> createState() => _CreateTaskScreenState();
}

class _CreateTaskScreenState extends State<CreateTaskScreen> {
  final _taskCtrl = TextEditingController();
  int _duration = 25;
  int _stake = 100;
  String _method = 'webcam';
  bool _paying = false;
  String? _error;
  late Razorpay _razorpay;
  String? _pendingTaskId;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onPaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _onPaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _onExternalWallet);
  }

  @override
  void dispose() {
    _razorpay.clear();
    _taskCtrl.dispose();
    super.dispose();
  }

  Future<void> _stakeAndStart() async {
    if (_taskCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Please enter a task name');
      return;
    }
    setState(() { _paying = true; _error = null; });
    try {
      final api = context.read<ApiService>();
      // 1. Create task in backend
      final taskRes = await api.createTask(
        name: _taskCtrl.text.trim(),
        durationMinutes: _duration,
        stakeAmount: _stake,
        verificationMethod: _method,
      );
      _pendingTaskId = taskRes['task']['_id'];

      // 2. Create Razorpay order
      final orderRes = await api.createOrder(_pendingTaskId!);

      // 3. Open Razorpay checkout
      final options = {
        'key': orderRes['keyId'],
        'amount': orderRes['amount'],
        'currency': 'INR',
        'order_id': orderRes['orderId'],
        'name': 'StakeUp',
        'description': 'Stake for: ${_taskCtrl.text.trim()}',
        'prefill': {'contact': '', 'email': ''},
        'theme': {'color': '#4A90E2'},
      };
      _razorpay.open(options);
    } catch (e) {
      setState(() { _paying = false; _error = e.toString(); });
    }
  }

  Future<void> _onPaymentSuccess(PaymentSuccessResponse response) async {
    try {
      final api = context.read<ApiService>();
      await api.verifyPayment(
        orderId: response.orderId!,
        paymentId: response.paymentId!,
        signature: response.signature!,
        taskId: _pendingTaskId!,
      );
      await api.startTask(_pendingTaskId!);

      if (mounted) {
        Navigator.pushReplacementNamed(context, '/session', arguments: {
          'taskId': _pendingTaskId,
          'taskName': _taskCtrl.text.trim(),
          'duration': _duration,
          'stake': _stake,
          'method': _method,
        });
      }
    } catch (e) {
      setState(() { _paying = false; _error = 'Payment verified but failed to start session: $e'; });
    }
  }

  void _onPaymentError(PaymentFailureResponse response) {
    setState(() { _paying = false; _error = 'Payment failed: ${response.message}'; });
  }

  void _onExternalWallet(ExternalWalletResponse response) {
    setState(() { _paying = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        title: Text('New Commitment', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700)),
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18), onPressed: () => Navigator.pop(context)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(kDefaultPadding),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _label("What's your task?"),
          TextField(controller: _taskCtrl, style: const TextStyle(color: AppColors.textPrimary, fontSize: 15), decoration: const InputDecoration(hintText: 'e.g. Complete Chapter 5 notes'), onChanged: (_) => setState(() {})),
          const SizedBox(height: 24),
          _label('Time Limit'),
          Row(children: [25, 45, 60, 90].map((d) => Expanded(child: Padding(
            padding: EdgeInsets.only(right: d == 90 ? 0 : 8),
            child: _selectBtn(d == 60 ? '1h' : d < 60 ? '${d}m' : '${d ~/ 60}h', _duration == d, () => setState(() => _duration = d)),
          ))).toList()),
          const SizedBox(height: 24),
          _label('Stake Amount'),
          Wrap(spacing: 8, runSpacing: 8, children: [20, 50, 100, 200, 500].map((s) =>
            _selectBtn('₹$s', _stake == s, () => setState(() => _stake = s)),
          ).toList()),
          const SizedBox(height: 24),
          _label('Verification Method'),
          Row(children: [
            {'id': 'webcam', 'icon': '📷', 'label': 'Webcam'},
            {'id': 'screen', 'icon': '🖥', 'label': 'Screen'},
            {'id': 'partner', 'icon': '🤝', 'label': 'Partner'},
          ].map((m) => Expanded(child: Padding(
            padding: EdgeInsets.only(right: m['id'] == 'partner' ? 0 : 8),
            child: GestureDetector(
              onTap: () => setState(() => _method = m['id']!),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: _method == m['id'] ? AppColors.blueDim : AppColors.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _method == m['id'] ? AppColors.blue : AppColors.border),
                ),
                child: Column(children: [
                  Text(m['icon']!, style: const TextStyle(fontSize: 20)),
                  const SizedBox(height: 4),
                  Text(m['label']!, style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: _method == m['id'] ? AppColors.blue : AppColors.textSecondary)),
                ]),
              ),
            ),
          ))).toList()),
          const SizedBox(height: 24),
          _buildSummary(),
          if (_error != null) ...[const SizedBox(height: 12), Text(_error!, style: const TextStyle(color: AppColors.red, fontSize: 13))],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: (_taskCtrl.text.trim().isEmpty || _paying) ? null : _stakeAndStart,
              style: ElevatedButton.styleFrom(backgroundColor: (_taskCtrl.text.trim().isEmpty || _paying) ? AppColors.textDim : AppColors.blue),
              child: _paying
                  ? const Row(mainAxisAlignment: MainAxisAlignment.center, children: [SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)), SizedBox(width: 10), Text('Processing Razorpay...')])
                  : Text('Stake ₹$_stake & Start', style: GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(height: 32),
        ]),
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(text, style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.textSecondary)),
  );

  Widget _selectBtn(String label, bool active, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: active ? AppColors.blue : AppColors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: active ? AppColors.blue : AppColors.border),
      ),
      alignment: Alignment.center,
      child: Text(label, style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w600, color: active ? Colors.white : AppColors.textSecondary)),
    ),
  );

  Widget _buildSummary() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: AppColors.blueDim, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.blue.withOpacity(0.27))),
    child: Column(children: [
      _summaryRow('Task:', _taskCtrl.text.trim().isEmpty ? '—' : _taskCtrl.text.trim(), AppColors.blue),
      _summaryRow('Duration:', '$_duration min', AppColors.textPrimary),
      _summaryRow('Stake:', '₹$_stake', AppColors.amber),
      _summaryRow('On completion:', '₹$_stake refund + $_stake pts', AppColors.green),
    ]),
  );

  Widget _summaryRow(String k, String v, Color vc) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(k, style: GoogleFonts.dmSans(fontSize: 14, color: AppColors.textSecondary)),
      Text(v, style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w600, color: vc)),
    ]),
  );
}

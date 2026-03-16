import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pinput/pinput.dart';
import 'package:provider/provider.dart';
import '../utils/theme.dart';
import '../services/api_service.dart';

enum OnboardingStep { phone, otp, profile }

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  OnboardingStep _step = OnboardingStep.phone;

  final _phoneCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _collegeCtrl = TextEditingController();
  final _upiCtrl = TextEditingController();

  String? _verificationId;
  bool _loading = false;
  String? _error;

  Future<void> _sendOtp() async {
    setState(() { _loading = true; _error = null; });
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: '+91${_phoneCtrl.text.trim()}',
        verificationCompleted: (credential) async {
          await FirebaseAuth.instance.signInWithCredential(credential);
          await _onVerified();
        },
        verificationFailed: (e) {
          setState(() { _error = e.message; _loading = false; });
        },
        codeSent: (verificationId, _) {
          setState(() { _verificationId = verificationId; _step = OnboardingStep.otp; _loading = false; });
        },
        codeAutoRetrievalTimeout: (_) {},
      );
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Future<void> _verifyOtp(String otp) async {
    setState(() { _loading = true; _error = null; });
    try {
      final credential = PhoneAuthProvider.credential(verificationId: _verificationId!, smsCode: otp);
      await FirebaseAuth.instance.signInWithCredential(credential);
      setState(() { _step = OnboardingStep.profile; _loading = false; });
    } catch (e) {
      setState(() { _error = 'Invalid OTP. Please try again.'; _loading = false; });
    }
  }

  Future<void> _onVerified() async {
    setState(() { _step = OnboardingStep.profile; _loading = false; });
  }

  Future<void> _saveProfile() async {
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Please enter your name');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final api = context.read<ApiService>();
      final user = FirebaseAuth.instance.currentUser!;
      final token = await user.getIdToken();
      await api.verifyOtp(token!, name: _nameCtrl.text.trim(), college: _collegeCtrl.text.trim(), upiId: _upiCtrl.text.trim());
      if (mounted) Navigator.pushReplacementNamed(context, '/home');
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(kDefaultPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 40),
              Row(children: [
                Container(width: 40, height: 40, decoration: BoxDecoration(color: AppColors.blue, borderRadius: BorderRadius.circular(11)), child: const Icon(Icons.bolt_rounded, color: Colors.white, size: 22)),
                const SizedBox(width: 10),
                Text('StakeUp', style: GoogleFonts.dmSans(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              ]),
              const SizedBox(height: 48),
              if (_step == OnboardingStep.phone) _buildPhoneStep(),
              if (_step == OnboardingStep.otp) _buildOtpStep(),
              if (_step == OnboardingStep.profile) _buildProfileStep(),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(_error!, style: const TextStyle(color: AppColors.red, fontSize: 13)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhoneStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Enter your\nphone number', style: GoogleFonts.dmSans(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.textPrimary, height: 1.2)),
      const SizedBox(height: 8),
      Text('We\'ll send a one-time password', style: GoogleFonts.dmSans(fontSize: 15, color: AppColors.textSecondary)),
      const SizedBox(height: 32),
      TextField(
        controller: _phoneCtrl,
        keyboardType: TextInputType.phone,
        style: const TextStyle(color: AppColors.textPrimary, fontSize: 18),
        decoration: const InputDecoration(prefixText: '+91  ', hintText: '9876543210'),
      ),
      const SizedBox(height: 24),
      SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _loading ? null : _sendOtp,
          child: _loading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Send OTP'),
        ),
      ),
    ],
  );

  Widget _buildOtpStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Enter OTP', style: GoogleFonts.dmSans(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
      const SizedBox(height: 8),
      Text('Sent to +91 ${_phoneCtrl.text}', style: GoogleFonts.dmSans(fontSize: 15, color: AppColors.textSecondary)),
      const SizedBox(height: 40),
      Pinput(
        length: 6,
        onCompleted: _verifyOtp,
        defaultPinTheme: PinTheme(
          width: 52, height: 56,
          textStyle: GoogleFonts.dmMono(fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
          decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
        ),
        focusedPinTheme: PinTheme(
          width: 52, height: 56,
          textStyle: GoogleFonts.dmMono(fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
          decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.blue, width: 1.5)),
        ),
      ),
      if (_loading) ...[const SizedBox(height: 24), const Center(child: CircularProgressIndicator(color: AppColors.blue))],
    ],
  );

  Widget _buildProfileStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Set up your\nprofile', style: GoogleFonts.dmSans(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.textPrimary, height: 1.2)),
      const SizedBox(height: 8),
      Text('Almost there!', style: GoogleFonts.dmSans(fontSize: 15, color: AppColors.textSecondary)),
      const SizedBox(height: 32),
      TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Full Name'), style: const TextStyle(color: AppColors.textPrimary)),
      const SizedBox(height: 16),
      TextField(controller: _collegeCtrl, decoration: const InputDecoration(labelText: 'College (optional)'), style: const TextStyle(color: AppColors.textPrimary)),
      const SizedBox(height: 16),
      TextField(controller: _upiCtrl, decoration: const InputDecoration(labelText: 'UPI ID (optional)', hintText: 'name@upi'), style: const TextStyle(color: AppColors.textPrimary)),
      const SizedBox(height: 28),
      SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _loading ? null : _saveProfile,
          child: _loading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text("Let's Go 🔥"),
        ),
      ),
    ],
  );
}

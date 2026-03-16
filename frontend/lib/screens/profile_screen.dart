import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../utils/theme.dart';
import '../services/api_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _user;
  bool _loading = true;
  final _nameCtrl = TextEditingController();
  final _collegeCtrl = TextEditingController();
  final _upiCtrl = TextEditingController();
  bool _saving = false;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final api = context.read<ApiService>();
      final res = await api.getMe();
      if (mounted) {
        setState(() {
          _user = res['user'];
          _nameCtrl.text = _user?['name'] ?? '';
          _collegeCtrl.text = _user?['college'] ?? '';
          _upiCtrl.text = _user?['upiId'] ?? '';
          _loading = false;
        });
      }
    } catch (_) { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await context.read<ApiService>().updateProfile({'name': _nameCtrl.text.trim(), 'college': _collegeCtrl.text.trim(), 'upiId': _upiCtrl.text.trim()});
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated'), backgroundColor: AppColors.green));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: AppColors.red));
    }
    setState(() => _saving = false);
  }

  void _signOut() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) Navigator.pushReplacementNamed(context, '/onboarding');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        title: Text('Profile', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700)),
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18), onPressed: () => Navigator.pop(context)),
        actions: [
          IconButton(icon: const Icon(Icons.logout_rounded, color: AppColors.red), onPressed: _signOut),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.blue))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(kDefaultPadding),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Center(child: Column(children: [
                  CircleAvatar(radius: 40, backgroundColor: AppColors.blueDim, child: Text((_user?['name'] ?? 'U')[0].toUpperCase(), style: GoogleFonts.dmSans(fontSize: 32, fontWeight: FontWeight.w700, color: AppColors.blue))),
                  const SizedBox(height: 12),
                  Text(_user?['name'] ?? '', style: GoogleFonts.dmSans(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  Text(_user?['phone'] ?? '', style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.textSecondary)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.border)),
                    child: Text('${(_user?['tier'] ?? 'bronze').toString().capitalize()} tier • ${_user?['rewardPoints'] ?? 0} pts', style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.textSecondary)),
                  ),
                ])),
                const SizedBox(height: 32),
                Text('Edit Profile', style: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                const SizedBox(height: 16),
                TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Full Name'), style: const TextStyle(color: AppColors.textPrimary)),
                const SizedBox(height: 14),
                TextField(controller: _collegeCtrl, decoration: const InputDecoration(labelText: 'College'), style: const TextStyle(color: AppColors.textPrimary)),
                const SizedBox(height: 14),
                TextField(controller: _upiCtrl, decoration: const InputDecoration(labelText: 'UPI ID', hintText: 'name@upi'), style: const TextStyle(color: AppColors.textPrimary)),
                const SizedBox(height: 24),
                SizedBox(width: double.infinity, child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Save Changes'),
                )),
              ]),
            ),
    );
  }
}

extension StringExt on String {
  String capitalize() => isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';
}

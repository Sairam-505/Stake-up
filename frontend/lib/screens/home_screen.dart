import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../utils/theme.dart';
import '../services/api_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? _wallet;
  List<dynamic> _tasks = [];
  bool _loading = true;
  int _navIndex = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final api = context.read<ApiService>();
      final wallet = await api.getWalletBalance();
      final tasks = await api.getTasks();
      if (mounted) setState(() { _wallet = wallet; _tasks = tasks; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: AppColors.blue))
            : RefreshIndicator(color: AppColors.blue, onRefresh: _load, child: _buildBody()),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBody() {
    return ListView(
      padding: const EdgeInsets.all(kDefaultPadding),
      children: [
        _buildHeader(),
        const SizedBox(height: 16),
        _buildBalanceCard(),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => Navigator.pushNamed(context, '/create').then((_) => _load()),
            child: const Text('+ Start a New Commitment'),
          ),
        ),
        const SizedBox(height: 16),
        _buildQuickStats(),
        const SizedBox(height: 20),
        Text('Recent Tasks', style: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        const SizedBox(height: 12),
        ..._tasks.map(_buildTaskRow),
        if (_tasks.isEmpty)
          Center(child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text('No tasks yet.\nStart your first commitment! 🔥', textAlign: TextAlign.center, style: GoogleFonts.dmSans(color: AppColors.textSecondary, fontSize: 14)),
          )),
      ],
    );
  }

  Widget _buildHeader() {
    final streak = _wallet?['streak'] ?? 0;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Good evening,', style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.textSecondary)),
          Text('Hey there 👋', style: GoogleFonts.dmSans(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        ]),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.border)),
          child: Row(children: [
            const Text('🔥', style: TextStyle(fontSize: 14)),
            const SizedBox(width: 6),
            Text('Day $streak', style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          ]),
        ),
      ],
    );
  }

  Widget _buildBalanceCard() {
    final balance = _wallet?['balance'] ?? 0;
    final points = _wallet?['rewardPoints'] ?? 0;
    final tier = _wallet?['tier'] ?? 'bronze';
    final progress = ((points % 2000) / 2000).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.blueDim, borderRadius: BorderRadius.circular(kCardRadius), border: Border.all(color: AppColors.blue.withOpacity(0.26))),
      child: Column(
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Wallet Balance', style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(height: 4),
              Text('₹$balance', style: GoogleFonts.dmSans(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            ]),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('Reward Points', style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(height: 4),
              Text('$points', style: GoogleFonts.dmSans(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.blue)),
            ]),
          ]),
          const SizedBox(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('🥉 ${tier[0].toUpperCase()}${tier.substring(1)}', style: GoogleFonts.dmSans(fontSize: 11, color: AppColors.textSecondary)),
            Text('Next tier', style: GoogleFonts.dmSans(fontSize: 11, color: AppColors.textSecondary)),
          ]),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: progress, backgroundColor: AppColors.border, color: AppColors.blue, minHeight: 6),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStats() {
    final completed = _tasks.where((t) => t['status'] == 'completed').length;
    final total = _tasks.length;
    final successRate = total > 0 ? ((completed / total) * 100).round() : 0;

    return Row(children: [
      for (final item in [['$completed', 'Completed'], ['$successRate%', 'Success Rate'], ['₹0', 'Total Saved']])
        Expanded(child: Container(
          margin: EdgeInsets.only(right: item[0] == '₹0' ? 0 : 10),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
          child: Column(children: [
            Text(item[0], style: GoogleFonts.dmSans(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            const SizedBox(height: 3),
            Text(item[1], style: GoogleFonts.dmSans(fontSize: 11, color: AppColors.textSecondary)),
          ]),
        )),
    ]);
  }

  Widget _buildTaskRow(dynamic task) {
    final status = task['status'] as String;
    final statusConfig = {
      'completed': (AppColors.green, '✓ Completed'),
      'failed': (AppColors.red, '✗ Failed'),
      'active': (AppColors.amber, '⏳ Active'),
      'pending': (AppColors.textSecondary, '· Pending'),
      'abandoned': (AppColors.red, '✗ Abandoned'),
    };
    final (color, label) = statusConfig[status] ?? (AppColors.textSecondary, status);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(task['name'] ?? '', style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary), overflow: TextOverflow.ellipsis),
          const SizedBox(height: 3),
          Text('₹${task['stakeAmount']} • ${task['durationMinutes']} min', style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.textSecondary)),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: color.withOpacity(0.13), borderRadius: BorderRadius.circular(20), border: Border.all(color: color.withOpacity(0.3))),
          child: Text(label, style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
        ),
      ]),
    );
  }

  Widget _buildBottomNav() {
    return BottomNavigationBar(
      currentIndex: _navIndex,
      backgroundColor: AppColors.surface,
      selectedItemColor: AppColors.blue,
      unselectedItemColor: AppColors.textDim,
      type: BottomNavigationBarType.fixed,
      onTap: (i) {
        setState(() => _navIndex = i);
        if (i == 1) Navigator.pushNamed(context, '/create').then((_) => _load());
        if (i == 2) Navigator.pushNamed(context, '/wallet');
        if (i == 3) Navigator.pushNamed(context, '/profile');
      },
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: 'Home'),
        BottomNavigationBarItem(icon: Icon(Icons.add_circle_outline), activeIcon: Icon(Icons.add_circle), label: 'New'),
        BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet_outlined), activeIcon: Icon(Icons.account_balance_wallet), label: 'Wallet'),
        BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Profile'),
      ],
    );
  }
}

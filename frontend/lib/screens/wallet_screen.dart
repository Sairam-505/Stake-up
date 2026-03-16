import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../utils/theme.dart';
import '../services/api_service.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  Map<String, dynamic>? _wallet;
  List<dynamic> _txs = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final api = context.read<ApiService>();
      final wallet = await api.getWalletBalance();
      final txs = await api.getTransactions();
      if (mounted) setState(() { _wallet = wallet; _txs = txs; _loading = false; });
    } catch (_) { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _withdraw() async {
    final balance = (_wallet?['balance'] ?? 0) as num;
    if (balance < 50) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Minimum withdrawal is ₹50'), backgroundColor: AppColors.red));
      return;
    }
    showDialog(context: context, builder: (_) => AlertDialog(
      backgroundColor: AppColors.card,
      title: Text('Withdraw to UPI', style: GoogleFonts.dmSans(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
      content: Text('Withdraw ₹$balance to your UPI?', style: GoogleFonts.dmSans(color: AppColors.textSecondary)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel', style: TextStyle(color: AppColors.textSecondary))),
        ElevatedButton(
          onPressed: () async {
            Navigator.pop(context);
            try {
              await context.read<ApiService>().withdraw(balance.toInt());
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Withdrawal initiated!'), backgroundColor: AppColors.green));
              _load();
            } catch (e) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: AppColors.red));
            }
          },
          child: const Text('Confirm'),
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        title: Text('Wallet & Rewards', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700)),
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18), onPressed: () => Navigator.pop(context)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.blue))
          : RefreshIndicator(color: AppColors.blue, onRefresh: _load, child: _buildBody()),
    );
  }

  Widget _buildBody() => ListView(
    padding: const EdgeInsets.all(kDefaultPadding),
    children: [
      _buildBalanceCard(),
      const SizedBox(height: 20),
      Text('Reward Tiers', style: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
      const SizedBox(height: 12),
      _buildTiers(),
      const SizedBox(height: 20),
      Text('Transactions', style: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
      const SizedBox(height: 12),
      if (_txs.isEmpty)
        Center(child: Padding(padding: const EdgeInsets.all(32), child: Text('No transactions yet', style: GoogleFonts.dmSans(color: AppColors.textSecondary))))
      else
        ..._txs.map(_buildTxRow),
    ],
  );

  Widget _buildBalanceCard() {
    final balance = _wallet?['balance'] ?? 0;
    final points = _wallet?['rewardPoints'] ?? 0;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.blueDim, borderRadius: BorderRadius.circular(kCardRadius), border: Border.all(color: AppColors.blue.withOpacity(0.26))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Available Balance', style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.textSecondary)),
        const SizedBox(height: 4),
        Text('₹$balance', style: GoogleFonts.dmSans(fontSize: 36, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        const SizedBox(height: 4),
        Text('$points reward points', style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.blue)),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: _withdraw,
            style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.blue), foregroundColor: AppColors.blue, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            child: Text('Withdraw to UPI', style: GoogleFonts.dmSans(fontWeight: FontWeight.w600)),
          ),
        ),
      ]),
    );
  }

  Widget _buildTiers() => Row(children: [
    for (final t in [
      {'name': 'Bronze', 'range': '0–500', 'icon': '🥉', 'color': const Color(0xFFCD7F32)},
      {'name': 'Silver', 'range': '500–2000', 'icon': '🥈', 'color': const Color(0xFFC0C0C0)},
      {'name': 'Gold', 'range': '2000+', 'icon': '🥇', 'color': AppColors.gold},
    ])
      Expanded(child: Padding(
        padding: EdgeInsets.only(right: t['name'] == 'Gold' ? 0 : 8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            color: (_wallet?['tier'] == (t['name'] as String).toLowerCase()) ? (t['color'] as Color).withOpacity(0.13) : AppColors.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: (_wallet?['tier'] == (t['name'] as String).toLowerCase()) ? t['color'] as Color : AppColors.border),
          ),
          child: Column(children: [
            Text(t['icon'] as String, style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 5),
            Text(t['name'] as String, style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w700, color: t['color'] as Color)),
            const SizedBox(height: 2),
            Text(t['range'] as String, style: GoogleFonts.dmSans(fontSize: 11, color: AppColors.textSecondary)),
            if (_wallet?['tier'] == (t['name'] as String).toLowerCase()) ...[
              const SizedBox(height: 4),
              Text('Current', style: GoogleFonts.dmSans(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.green)),
            ],
          ]),
        ),
      )),
  ]);

  Widget _buildTxRow(dynamic tx) {
    final type = tx['type'] as String;
    final amount = tx['amount'] as num;
    final isCredit = type == 'refund' || type == 'reward_credit';
    final color = isCredit ? AppColors.green : (type == 'commission' ? AppColors.amber : AppColors.red);
    final sign = isCredit ? '+' : '-';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tx['description'] ?? type, style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textPrimary), overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(tx['createdAt']?.toString().substring(0, 10) ?? '', style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.textSecondary)),
        ])),
        Text('$sign₹$amount', style: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w700, color: color)),
      ]),
    );
  }
}

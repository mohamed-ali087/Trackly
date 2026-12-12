import 'package:flutter/material.dart';

import '../../models/transaction_model.dart';
import '../../services/database_service.dart';
import '../../utils/user_friendly_error.dart';

class SavingsScreen extends StatefulWidget {
  const SavingsScreen({super.key});

  @override
  State<SavingsScreen> createState() => _SavingsScreenState();
}

class _SavingsScreenState extends State<SavingsScreen> {
  static const Color _bgColor = Color(0xFFFCF7F9);
  static const Color _plumDark = Color(0xFF3A0D2C);
  static const Color _plumDeep = Color(0xFF5A153E);
  static const Color _plumMid = Color(0xFF6B1D4C);
  static const Color _mutedText = Color(0xFF7D6372);
  static const Color _goldAccent = Color(0xFFC6A24B);
  static const Color _borderSoft = Color(0xFFF3E6EF);
  static const Color _rosePill = Color(0xFFF9ECF5);
  static const Color _roseChip = Color(0xFFF6D3EA);
  static const Color _dangerRed = Color(0xFFD9383A);

  double _totalSavings = 0.0;
  double _monthlyAdded = 0.0;
  List<TransactionModel> _activities = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSavings();
  }

  Future<void> _loadSavings() async {
    setState(() => _isLoading = true);
    try {
      final summary = await DatabaseService.getSavingsSummary();
      if (mounted) {
        setState(() {
          _totalSavings = (summary['total'] as num?)?.toDouble() ?? 0.0;
          _monthlyAdded = (summary['monthlyAdded'] as num?)?.toDouble() ?? 0.0;
          _activities = (summary['history'] as List<TransactionModel>?) ?? [];
          _isLoading = false;
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            userFriendlyErrorMessage(
              error,
              fallback: 'Could not load savings. Please try again.',
            ),
          ),
        ),
      );
    }
  }

  String _formatMoney(double value) {
    final isWhole = value == value.roundToDouble();
    final raw = isWhole ? value.toStringAsFixed(0) : value.toStringAsFixed(2);
    final parts = raw.split('.');
    final intPart = parts[0].replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
    return isWhole ? '$intPart.00' : '$intPart.${parts[1]}';
  }

  Future<void> _addSavingsAmount(
    double amount, {
    String source = 'Quick Stash',
  }) async {
    if (amount <= 0) return;
    try {
      await DatabaseService.addSavingsTransaction(
        amount: amount,
        isDeposit: true,
        note: source,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Successfully added ${amount.toStringAsFixed(2)} EGP to Savings!',
          ),
        ),
      );
      _loadSavings();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            userFriendlyErrorMessage(
              error,
              fallback: 'Could not update savings. Please try again.',
            ),
          ),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Future<void> _withdrawSavingsAmount(double amount, {String? note}) async {
    if (amount <= 0 || amount > _totalSavings) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Amount exceeds current savings balance')),
      );
      return;
    }
    try {
      await DatabaseService.addSavingsTransaction(
        amount: amount,
        isDeposit: false,
        note: note ?? 'Withdrawal',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Withdrawn ${amount.toStringAsFixed(2)} EGP to wallet!',
          ),
        ),
      );
      _loadSavings();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            userFriendlyErrorMessage(
              error,
              fallback: 'Could not withdraw savings. Please try again.',
            ),
          ),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Future<void> _openAmountDialog({required bool isDeposit}) async {
    final controller = TextEditingController();
    final noteController = TextEditingController();
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          isDeposit ? 'Add to Savings' : 'Withdraw to Balance',
          style: const TextStyle(
            color: _plumDark,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Enter amount in EGP',
                suffixText: 'EGP',
                filled: true,
                fillColor: _bgColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _borderSoft),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              maxLength: 100,
              decoration: InputDecoration(
                hintText: 'Note (optional)',
                counterText: '',
                prefixIcon: const Icon(
                  Icons.sticky_note_2_outlined,
                  size: 19,
                  color: _mutedText,
                ),
                filled: true,
                fillColor: _bgColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _borderSoft),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: _mutedText)),
          ),
          ElevatedButton(
            onPressed: () {
              final val = double.tryParse(controller.text.trim());
              Navigator.pop(ctx, val);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _plumDeep,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(isDeposit ? 'Add' : 'Withdraw'),
          ),
        ],
      ),
    );

    if (result != null && result > 0) {
      final note = noteController.text.trim();
      if (isDeposit) {
        _addSavingsAmount(result, source: note.isEmpty ? 'Custom Stash' : note);
      } else {
        _withdrawSavingsAmount(result, note: note.isEmpty ? null : note);
      }
    }
  }

  Widget _buildBrandHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _borderSoft)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _rosePill,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.savings_rounded,
              size: 20,
              color: _plumDeep,
            ),
          ),
          const SizedBox(width: 10),
          const Text(
            'TRACKLY',
            style: TextStyle(
              color: _plumDark,
              fontSize: 16,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _goldAccent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _goldAccent.withValues(alpha: 0.3)),
            ),
            child: const Row(
              children: [
                Icon(Icons.star_rounded, size: 14, color: _goldAccent),
                SizedBox(width: 4),
                Text(
                  'Savings Vault',
                  style: TextStyle(
                    color: _goldAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScreenSubBar(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            }
          },
          icon: const Icon(Icons.arrow_back_rounded, color: _plumDark),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
        const SizedBox(width: 12),
        const Text(
          'Savings & Stash',
          style: TextStyle(
            color: _plumDark,
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
      ],
    );
  }

  Widget _buildBalanceHeroCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_plumDark, _plumDeep, _plumMid],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _plumDeep.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Saved Balance',
                style: TextStyle(
                  color: Color(0xFFE8D4E3),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: const [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 13,
                      color: _goldAccent,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Live Vault',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                _formatMoney(_totalSavings),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(width: 6),
              const Text(
                'EGP',
                style: TextStyle(
                  color: _goldAccent,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.trending_up_rounded,
                  size: 18,
                  color: Color(0xFF4CAF50),
                ),
                const SizedBox(width: 8),
                Text(
                  'This Month: +${_formatMoney(_monthlyAdded)} EGP',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtonsRow() {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _openAmountDialog(isDeposit: true),
            icon: const Icon(Icons.add_rounded, size: 20),
            label: const Text('Add Funds'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _plumDeep,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _openAmountDialog(isDeposit: false),
            icon: const Icon(Icons.north_east_rounded, size: 18),
            label: const Text('Withdraw'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _plumDark,
              backgroundColor: Colors.white,
              side: const BorderSide(color: _borderSoft, width: 1.2),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickStashSection() {
    final amounts = [100.0, 500.0, 1000.0, 2500.0];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Quick Stash',
                style: TextStyle(
                  color: _plumDark,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _roseChip,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Instant',
                  style: TextStyle(
                    color: _plumDeep,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: amounts.map((amt) {
              final label = '+${amt.toStringAsFixed(0)}';
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: InkWell(
                    onTap: () => _addSavingsAmount(amt, source: 'Quick Stash'),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: _rosePill,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _borderSoft),
                      ),
                      child: Center(
                        child: Text(
                          label,
                          style: const TextStyle(
                            color: _plumDeep,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildActivitiesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Savings Activity',
          style: TextStyle(
            color: _plumDark,
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 10),
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_activities.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _borderSoft),
            ),
            child: const Column(
              children: [
                Icon(Icons.savings_outlined, size: 40, color: _mutedText),
                SizedBox(height: 8),
                Text(
                  'No savings activity recorded yet',
                  style: TextStyle(
                    color: _mutedText,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _borderSoft),
              boxShadow: [
                BoxShadow(
                  color: _plumDark.withValues(alpha: 0.03),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: List.generate(_activities.length, (index) {
                final act = _activities[index];
                final isPositive = act.txType == 'savings_deposit';
                final isLast = index == _activities.length - 1;
                final amountColor = isPositive ? _plumMid : _dangerRed;

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 13,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: isPositive
                                  ? _rosePill
                                  : const Color(0xFFFDECEA),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isPositive
                                  ? Icons.savings_outlined
                                  : Icons.account_balance_wallet_outlined,
                              size: 20,
                              color: isPositive ? _plumDeep : _dangerRed,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  act.note ??
                                      (isPositive
                                          ? 'Savings Stash'
                                          : 'Savings Withdrawal'),
                                  style: const TextStyle(
                                    color: _plumDark,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${act.occurredAt.day}/${act.occurredAt.month}/${act.occurredAt.year}',
                                  style: const TextStyle(
                                    color: _mutedText,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${isPositive ? '+' : '-'}${_formatMoney(act.amount)} EGP',
                            style: TextStyle(
                              color: amountColor,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isLast)
                      const Divider(
                        height: 1,
                        thickness: 1,
                        indent: 72,
                        endIndent: 16,
                        color: _borderSoft,
                      ),
                  ],
                );
              }),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildBrandHeader(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadSavings,
                color: _plumMid,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildScreenSubBar(context),
                      const SizedBox(height: 16),
                      _buildBalanceHeroCard(),
                      const SizedBox(height: 14),
                      _buildActionButtonsRow(),
                      const SizedBox(height: 14),
                      _buildQuickStashSection(),
                      const SizedBox(height: 20),
                      _buildActivitiesSection(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

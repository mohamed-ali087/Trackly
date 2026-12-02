import 'package:flutter/material.dart';
import '../../models/debt_model.dart';
import '../../services/database_service.dart';

enum _DebtTabFilter { all, unpaid, personal, paid }

class DebtsBillsScreen extends StatefulWidget {
  const DebtsBillsScreen({super.key});

  @override
  State<DebtsBillsScreen> createState() => _DebtsBillsScreenState();
}

class _DebtsBillsScreenState extends State<DebtsBillsScreen> {
  static const Color _bgColor = Color(0xFFFCF7F9);
  static const Color _plumDark = Color(0xFF3A0D2C);
  static const Color _plumDeep = Color(0xFF5A153E);
  static const Color _plumMid = Color(0xFF6B1D4C);
  static const Color _mutedText = Color(0xFF7D6372);
  static const Color _borderSoft = Color(0xFFF3E6EF);
  static const Color _rosePill = Color(0xFFF9ECF5);
  static const Color _amberTint = Color(0xFFFBF0DC);
  static const Color _amberIcon = Color(0xFFD29B2B);
  static const Color _dangerSoft = Color(0xFFFFECEC);
  static const Color _dangerText = Color(0xFFD9383A);

  _DebtTabFilter _selectedTab = _DebtTabFilter.unpaid;
  List<DebtModel> _dbDebts = [];
  bool _isLoadingDebts = true;

  @override
  void initState() {
    super.initState();
    _fetchDebts();
  }

  Future<void> _fetchDebts() async {
    setState(() => _isLoadingDebts = true);
    try {
      final debts = await DatabaseService.getDebts();
      if (mounted) {
        setState(() {
          _dbDebts = debts;
          _isLoadingDebts = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingDebts = false);
    }
  }

  String _formatWhole(double value) {
    final s = value.toStringAsFixed(0);
    return s.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
  }

  double get _unpaidTotal => _dbDebts
      .where((d) => d.status != 'settled')
      .fold(0.0, (sum, item) => sum + item.remainingAmount);

  int get _unpaidCount => _dbDebts.where((d) => d.status != 'settled').length;

  int get _paidCount => _dbDebts.where((d) => d.status == 'settled').length;

  List<DebtModel> get _visibleDebts {
    switch (_selectedTab) {
      case _DebtTabFilter.all:
        return _dbDebts;
      case _DebtTabFilter.unpaid:
        return _dbDebts.where((d) => d.status != 'settled').toList();
      case _DebtTabFilter.personal:
        return _dbDebts.where((d) => d.counterpartyContactId != null || d.counterpartyUserId != null).toList();
      case _DebtTabFilter.paid:
        return _dbDebts.where((d) => d.status == 'settled').toList();
    }
  }

  Future<void> _settleDebt(DebtModel debt) async {
    try {
      await DatabaseService.settleDebt(
        debtId: debt.debtId,
        amount: debt.remainingAmount,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Debt "${debt.counterpartyName ?? debt.note ?? 'Debt'}" marked as settled!')),
      );
      _fetchDebts();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to settle debt: ${e.toString()}'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Future<void> _openAddBillDialog() async {
    final titleController = TextEditingController();
    final amountController = TextEditingController();
    final counterpartyController = TextEditingController();
    String direction = 'i_owe'; // 'i_owe' or 'owed_to_me'
    DateTime? selectedDueDate;

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text(
              'Add Debt or Bill',
              style: TextStyle(
                color: _plumDark,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: counterpartyController,
                    decoration: InputDecoration(
                      hintText: 'Person / Biller Name (e.g. Karim, Electricity)',
                      filled: true,
                      fillColor: _bgColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: _borderSoft),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: amountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      hintText: 'Amount in EGP',
                      suffixText: 'EGP',
                      filled: true,
                      fillColor: _bgColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: _borderSoft),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: titleController,
                    decoration: InputDecoration(
                      hintText: 'Note / Title (optional)',
                      filled: true,
                      fillColor: _bgColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: _borderSoft),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: direction,
                    decoration: InputDecoration(
                      labelText: 'Direction',
                      filled: true,
                      fillColor: _bgColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: _borderSoft),
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'i_owe', child: Text('I Owe (Expense/Borrow)')),
                      DropdownMenuItem(value: 'owed_to_me', child: Text('Owed To Me (Lend)')),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => direction = v);
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel', style: TextStyle(color: _mutedText)),
              ),
              ElevatedButton(
                onPressed: () async {
                  final counterparty = counterpartyController.text.trim();
                  final amount = double.tryParse(amountController.text.trim()) ?? 0.0;
                  if (counterparty.isEmpty || amount <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please enter valid name and amount')),
                    );
                    return;
                  }
                  final messenger = ScaffoldMessenger.of(context);
                  Navigator.pop(ctx, true);
                  try {
                    await DatabaseService.createDebt(
                      counterpartyName: counterparty,
                      direction: direction,
                      amount: amount,
                      dueDate: selectedDueDate,
                      note: titleController.text.trim().isNotEmpty ? titleController.text.trim() : null,
                    );
                    _fetchDebts();
                  } catch (e) {
                    messenger.showSnackBar(
                      SnackBar(content: Text('Error adding debt: ${e.toString()}'), backgroundColor: Colors.red.shade700),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _plumDeep,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Save Debt'),
              ),
            ],
          );
        },
      ),
    );

    if (created == true) {
      _fetchDebts();
    }
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: _borderSoft),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              }
            },
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: _plumDark,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          const SizedBox(width: 12),
          const Text(
            'Debts & Bills',
            style: TextStyle(
              color: _plumDark,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: _openAddBillDialog,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add Bill'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _plumDeep,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryHeroCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_plumDark, _plumDeep, _plumMid],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _plumDeep.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 6),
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
                'Total Unpaid Debts & Bills',
                style: TextStyle(
                  color: Color(0xFFE8D4E3),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _dangerSoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$_unpaidCount Unpaid',
                  style: const TextStyle(
                    color: _dangerText,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${_formatWhole(_unpaidTotal)} EGP',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$_paidCount Settled',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_dbDebts.length} Total Records',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterTabs() {
    final tabs = [
      MapEntry(_DebtTabFilter.unpaid, 'Unpaid ($_unpaidCount)'),
      MapEntry(_DebtTabFilter.all, 'All (${_dbDebts.length})'),
      MapEntry(_DebtTabFilter.personal, 'Personal (${_dbDebts.length})'),
      MapEntry(_DebtTabFilter.paid, 'Paid ($_paidCount)'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: tabs.map((entry) {
          final isSelected = _selectedTab == entry.key;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(entry.value),
              selected: isSelected,
              onSelected: (_) => setState(() => _selectedTab = entry.key),
              selectedColor: _plumDeep,
              backgroundColor: Colors.white,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : _mutedText,
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
              side: BorderSide(
                color: isSelected ? _plumDeep : _borderSoft,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              showCheckmark: false,
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDebtsListSection() {
    final list = _visibleDebts;

    if (_isLoadingDebts) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (list.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _borderSoft),
        ),
        child: const Column(
          children: [
            Icon(Icons.check_circle_outline_rounded, size: 40, color: _mutedText),
            SizedBox(height: 8),
            Text(
              'No debts or bills in this view',
              style: TextStyle(
                color: _mutedText,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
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
        children: List.generate(list.length, (index) {
          final debt = list[index];
          final isPaid = debt.status == 'settled';
          final title = debt.counterpartyName ?? debt.note ?? 'Debt / Bill';
          final directionText = debt.direction == 'i_owe' ? 'I Owe' : 'Owed to Me';
          final isLast = index == list.length - 1;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: debt.direction == 'i_owe' ? _rosePill : const Color(0xFFE7F6EE),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        debt.direction == 'i_owe' ? Icons.receipt_long_outlined : Icons.handshake_outlined,
                        size: 22,
                        color: debt.direction == 'i_owe' ? _plumMid : const Color(0xFF1E8E54),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  title,
                                  style: TextStyle(
                                    color: _plumDark,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    decoration: isPaid ? TextDecoration.lineThrough : null,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: isPaid ? _amberTint : _rosePill,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  isPaid ? 'Settled' : directionText,
                                  style: TextStyle(
                                    color: isPaid ? _amberIcon : _plumMid,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            debt.dueDate != null
                                ? 'Due: ${debt.dueDate!.day}/${debt.dueDate!.month}/${debt.dueDate!.year}'
                                : (debt.note ?? 'No note'),
                            style: const TextStyle(
                              color: _mutedText,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${_formatWhole(debt.remainingAmount)} EGP',
                          style: TextStyle(
                            color: isPaid ? _mutedText : (debt.direction == 'i_owe' ? _dangerText : _plumDark),
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (!isPaid)
                          InkWell(
                            onTap: () => _settleDebt(debt),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: _rosePill,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'Mark Paid',
                                style: TextStyle(
                                  color: _plumDeep,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _amberTint,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Paid ✓',
                              style: TextStyle(
                                color: _amberIcon,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _fetchDebts,
                color: _plumMid,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSummaryHeroCard(),
                      const SizedBox(height: 16),
                      _buildFilterTabs(),
                      const SizedBox(height: 16),
                      _buildDebtsListSection(),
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

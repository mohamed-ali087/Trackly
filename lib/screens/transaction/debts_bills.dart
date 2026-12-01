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
  static const Color _roseChip = Color(0xFFF6D3EA);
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

  final List<_BillEntry> _bills = [
    const _BillEntry(
      id: '1',
      title: 'Electricity',
      subtitle: 'Due Nov 28 • Utilities',
      amount: 650,
      badgeText: '4d left',
      badgeBg: _dangerSoft,
      badgeTextColor: _dangerText,
      icon: Icons.bolt_rounded,
      iconBg: _rosePill,
      iconColor: _plumMid,
      isPaid: false,
      isUrgent: true,
    ),
    const _BillEntry(
      id: '2',
      title: 'Car Installment',
      subtitle: 'Due in 12 days • Dec 06',
      amount: 3200,
      icon: Icons.directions_car_outlined,
      iconBg: _rosePill,
      iconColor: _plumMid,
      isPaid: false,
    ),
    const _BillEntry(
      id: '3',
      title: 'Gym Club',
      subtitle: 'Due in 18 days • Dec 12',
      amount: 450,
      badgeText: 'Fitness',
      badgeBg: _rosePill,
      badgeTextColor: _plumMid,
      icon: Icons.fitness_center_rounded,
      iconBg: _roseChip,
      iconColor: _plumMid,
      isPaid: false,
    ),
    const _BillEntry(
      id: '4',
      title: 'Home Fiber',
      subtitle: 'Paid • Nov 15',
      amount: 400,
      badgeText: 'Settled',
      badgeBg: _amberTint,
      badgeTextColor: _amberIcon,
      icon: Icons.wifi_rounded,
      iconBg: _rosePill,
      iconColor: _mutedText,
      isPaid: true,
    ),
  ];

  final List<_PersonalDebtEntry> _personalDebts = [
    const _PersonalDebtEntry(
      initial: 'K',
      title: 'Owed to Karim',
      subtitle: 'Agreed: Settling next week',
      amount: 1500,
      tag: 'Borrowing',
    ),
  ];

  String _formatWhole(int value) {
    final s = value.toString();
    return s.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
  }

  int get _unpaidTotal => _bills
      .where((b) => !b.isPaid)
      .fold(0, (sum, item) => sum + item.amount);

  int get _unpaidCount => _bills.where((b) => !b.isPaid).length;

  int get _paidCount => _bills.where((b) => b.isPaid).length;

  List<_BillEntry> get _visibleBills {
    switch (_selectedTab) {
      case _DebtTabFilter.all:
      case _DebtTabFilter.unpaid:
        return _bills;
      case _DebtTabFilter.personal:
        return const [];
      case _DebtTabFilter.paid:
        return _bills.where((b) => b.isPaid).toList();
    }
  }

  bool get _showPersonalSection {
    return _selectedTab == _DebtTabFilter.all ||
        _selectedTab == _DebtTabFilter.unpaid ||
        _selectedTab == _DebtTabFilter.personal;
  }

  void _toggleBillPaid(String id) {
    setState(() {
      final idx = _bills.indexWhere((b) => b.id == id);
      if (idx != -1) {
        final current = _bills[idx];
        final nextPaid = !current.isPaid;
        _bills[idx] = current.copyWith(
          isPaid: nextPaid,
          subtitle: nextPaid ? 'Paid • Today' : 'Due Nov 28 • Utilities',
          badgeText: nextPaid ? 'Settled' : '4d left',
          badgeBg: nextPaid ? _amberTint : _dangerSoft,
          badgeTextColor: nextPaid ? _amberIcon : _dangerText,
        );
      }
    });
  }

  Future<void> _openAddBillDialog() async {
    final titleController = TextEditingController();
    final amountController = TextEditingController();
    final subtitleController = TextEditingController(
      text: 'Due next week • Bills',
    );

    final created = await showDialog<_BillEntry>(
      context: context,
      builder: (ctx) => AlertDialog(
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
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: InputDecoration(
                hintText: 'Title (e.g. Water Bill)',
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
              keyboardType: TextInputType.number,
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
              controller: subtitleController,
              decoration: InputDecoration(
                hintText: 'Due date & category',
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
              final title = titleController.text.trim();
              final amount = int.tryParse(amountController.text.trim()) ?? 0;
              if (title.isEmpty || amount <= 0) return;
              Navigator.pop(
                ctx,
                _BillEntry(
                  id: DateTime.now().microsecondsSinceEpoch.toString(),
                  title: title,
                  subtitle: subtitleController.text.trim().isEmpty
                      ? 'Upcoming bill'
                      : subtitleController.text.trim(),
                  amount: amount,
                  icon: Icons.receipt_long_outlined,
                  iconBg: _rosePill,
                  iconColor: _plumMid,
                  isPaid: false,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _plumDeep,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Add Bill'),
          ),
        ],
      ),
    );

    if (created != null) {
      setState(() {
        _bills.insert(0, created);
      });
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
                  '${_personalDebts.length} Personal IOUs',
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
      MapEntry(_DebtTabFilter.all, 'All (${_bills.length})'),
      MapEntry(_DebtTabFilter.personal, 'Personal (${_personalDebts.length})'),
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

  Widget _buildBillsSection() {
    final list = _visibleBills;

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
              'No bills in this view',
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
          final bill = list[index];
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
                        color: bill.iconBg,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        bill.icon,
                        size: 22,
                        color: bill.iconColor,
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
                                  bill.title,
                                  style: TextStyle(
                                    color: _plumDark,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    decoration: bill.isPaid
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (bill.badgeText != null) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: bill.badgeBg ?? _rosePill,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    bill.badgeText!,
                                    style: TextStyle(
                                      color: bill.badgeTextColor ?? _plumMid,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            bill.subtitle,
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
                          '${_formatWhole(bill.amount)} EGP',
                          style: TextStyle(
                            color: bill.isPaid ? _mutedText : _plumDark,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        InkWell(
                          onTap: () => _toggleBillPaid(bill.id),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: bill.isPaid ? _amberTint : _rosePill,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              bill.isPaid ? 'Paid ✓' : 'Mark Paid',
                              style: TextStyle(
                                color: bill.isPaid ? _amberIcon : _plumDeep,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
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

  Widget _buildPersonalDebtsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Personal Debts & IOUs',
          style: TextStyle(
            color: _plumDark,
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 10),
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
            children: List.generate(_personalDebts.length, (index) {
              final debt = _personalDebts[index];
              final isLast = index == _personalDebts.length - 1;

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 21,
                          backgroundColor: _roseChip,
                          child: Text(
                            debt.initial,
                            style: const TextStyle(
                              color: _plumDark,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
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
                                      debt.title,
                                      style: const TextStyle(
                                        color: _plumDark,
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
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
                                      color: _rosePill,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      debt.tag,
                                      style: const TextStyle(
                                        color: _plumMid,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                debt.subtitle,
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
                          '${_formatWhole(debt.amount)} EGP',
                          style: const TextStyle(
                            color: _dangerText,
                            fontSize: 14.5,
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
            _buildHeader(context),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSummaryHeroCard(),
                    const SizedBox(height: 16),
                    _buildFilterTabs(),
                    const SizedBox(height: 16),
                    _buildBillsSection(),
                    if (_showPersonalSection && _personalDebts.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      _buildPersonalDebtsSection(),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BillEntry {
  final String id;
  final String title;
  final String subtitle;
  final int amount;
  final String? badgeText;
  final Color? badgeBg;
  final Color? badgeTextColor;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final bool isPaid;
  final bool isUrgent;

  const _BillEntry({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.amount,
    this.badgeText,
    this.badgeBg,
    this.badgeTextColor,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.isPaid,
    this.isUrgent = false,
  });

  _BillEntry copyWith({
    String? id,
    String? title,
    String? subtitle,
    int? amount,
    String? badgeText,
    Color? badgeBg,
    Color? badgeTextColor,
    IconData? icon,
    Color? iconBg,
    Color? iconColor,
    bool? isPaid,
    bool? isUrgent,
  }) {
    return _BillEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      amount: amount ?? this.amount,
      badgeText: badgeText ?? this.badgeText,
      badgeBg: badgeBg ?? this.badgeBg,
      badgeTextColor: badgeTextColor ?? this.badgeTextColor,
      icon: icon ?? this.icon,
      iconBg: iconBg ?? this.iconBg,
      iconColor: iconColor ?? this.iconColor,
      isPaid: isPaid ?? this.isPaid,
      isUrgent: isUrgent ?? this.isUrgent,
    );
  }
}

class _PersonalDebtEntry {
  final String initial;
  final String title;
  final String subtitle;
  final int amount;
  final String tag;

  const _PersonalDebtEntry({
    required this.initial,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.tag,
  });
}

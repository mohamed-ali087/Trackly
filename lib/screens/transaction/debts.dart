import 'package:flutter/material.dart';

import '../../models/debt_model.dart';
import '../../services/database_service.dart';
import '../../utils/user_friendly_error.dart';

enum _DebtDirection { borrow, lend }

enum _CounterpartyType { person, institute }

enum _DebtFilterTab { all, borrow, lend, settled }

class DebtsScreen extends StatefulWidget {
  final int initialBalance;
  final void Function(
    int delta, {
    required String label,
    required String category,
  })?
  onBalanceChange;

  const DebtsScreen({
    super.key,
    this.initialBalance = 14320,
    this.onBalanceChange,
  });

  @override
  State<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends State<DebtsScreen> {
  static const Color _bgColor = Color(0xFFFCF7FA);
  static const Color _plumDark = Color(0xFF3A0D2C);
  static const Color _plumDeep = Color(0xFF5A153E);
  static const Color _plumMid = Color(0xFF6A1B4D);
  static const Color _mutedText = Color(0xFF7D6B77);
  static const Color _borderSoft = Color(0xFFF3E6EF);
  static const Color _rosePill = Color(0xFFF9ECF5);
  static const Color _roseChip = Color(0xFFF6D3EA);
  static const Color _greenSoft = Color(0xFFE3F4E8);
  static const Color _greenText = Color(0xFF1F8A4C);
  static const Color _dangerText = Color(0xFFD9383A);

  int _currentBalance = 0;
  _DebtFilterTab _selectedTab = _DebtFilterTab.all;
  List<DebtModel> _dbDebts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDebtsData();
  }

  Future<void> _loadDebtsData() async {
    setState(() => _isLoading = true);
    try {
      final summary = await DatabaseService.getSummary();
      final debts = await DatabaseService.getDebts();
      if (!mounted) return;
      setState(() {
        _currentBalance = (summary['balance'] as num?)?.toInt() ?? 0;
        _dbDebts = debts;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            userFriendlyErrorMessage(
              error,
              fallback: 'Could not load debts. Please try again.',
            ),
          ),
        ),
      );
    }
  }

  String _formatWhole(int value) {
    final isNeg = value < 0;
    final digits = value.abs().toString();
    final formatted = digits.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
    return isNeg ? '-$formatted' : formatted;
  }

  int get _totalBorrowed => _dbDebts
      .where((d) => d.status != 'settled' && d.direction == 'i_owe')
      .fold(0, (sum, item) => sum + item.remainingAmount.toInt());

  int get _totalLent => _dbDebts
      .where((d) => d.status != 'settled' && d.direction == 'owed_to_me')
      .fold(0, (sum, item) => sum + item.remainingAmount.toInt());

  List<DebtModel> get _visibleDebts {
    switch (_selectedTab) {
      case _DebtFilterTab.all:
        return _dbDebts.where((d) => d.status != 'settled').toList();
      case _DebtFilterTab.borrow:
        return _dbDebts
            .where((d) => d.status != 'settled' && d.direction == 'i_owe')
            .toList();
      case _DebtFilterTab.lend:
        return _dbDebts
            .where((d) => d.status != 'settled' && d.direction == 'owed_to_me')
            .toList();
      case _DebtFilterTab.settled:
        return _dbDebts.where((d) => d.status == 'settled').toList();
    }
  }

  Future<void> _openAddDebtSheet({
    _DebtDirection initialDirection = _DebtDirection.borrow,
  }) async {
    _DebtDirection direction = initialDirection;
    _CounterpartyType partyType = _CounterpartyType.person;
    bool isTracklyUser = true;

    final usernameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final deadlineCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    String? errorMessage;

    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final isInstitute = partyType == _CounterpartyType.institute;
            final effectiveDirection = isInstitute
                ? _DebtDirection.borrow
                : direction;

            return Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                16,
                18,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: _borderSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'New Debt Entry',
                          style: TextStyle(
                            color: _plumDark,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _rosePill,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Balance: ${_formatWhole(_currentBalance)} EGP',
                            style: const TextStyle(
                              color: _plumMid,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _ChoicePill(
                            label: 'Person',
                            selected: partyType == _CounterpartyType.person,
                            activeColor: _plumMid,
                            onTap: () => setSheetState(() {
                              partyType = _CounterpartyType.person;
                              errorMessage = null;
                            }),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _ChoicePill(
                            label: 'Institute',
                            selected: partyType == _CounterpartyType.institute,
                            activeColor: _plumMid,
                            onTap: () => setSheetState(() {
                              partyType = _CounterpartyType.institute;
                              direction = _DebtDirection.borrow;
                              isTracklyUser = false;
                              phoneCtrl.clear();
                              errorMessage = null;
                            }),
                          ),
                        ),
                      ],
                    ),
                    if (!isInstitute) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: _bgColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: _borderSoft),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _ChoicePill(
                                label: 'Borrow (I Owe)',
                                selected: direction == _DebtDirection.borrow,
                                activeColor: _plumDeep,
                                onTap: () => setSheetState(() {
                                  direction = _DebtDirection.borrow;
                                  errorMessage = null;
                                }),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _ChoicePill(
                                label: 'Lend (Owed to Me)',
                                selected: direction == _DebtDirection.lend,
                                activeColor: _greenText,
                                onTap: () => setSheetState(() {
                                  direction = _DebtDirection.lend;
                                  errorMessage = null;
                                }),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Trackly App User?',
                            style: TextStyle(
                              color: _plumDark,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Switch(
                            value: isTracklyUser,
                            activeColor: _plumMid,
                            onChanged: (val) => setSheetState(() {
                              isTracklyUser = val;
                            }),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: usernameCtrl,
                      decoration: _inputDecoration(
                        label: isInstitute
                            ? 'Institute Name'
                            : (isTracklyUser ? 'Username' : 'Contact Name'),
                        hint: isInstitute
                            ? 'e.g. Cairo Microfinance'
                            : isTracklyUser
                            ? 'e.g. @karim_3moor'
                            : 'e.g. Person name',
                        icon: isTracklyUser
                            ? Icons.alternate_email_rounded
                            : Icons.person_outline_rounded,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (!isInstitute) ...[
                      TextField(
                        controller: phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: _inputDecoration(
                          label: isTracklyUser
                              ? 'Phone (Optional for T-User)'
                              : 'Phone (Optional)',
                          hint: isTracklyUser
                              ? 'Optional phone number'
                              : 'Enter phone number',
                          icon: Icons.phone_outlined,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    TextField(
                      controller: deadlineCtrl,
                      decoration: _inputDecoration(
                        label: 'Target Due Date (Optional)',
                        hint: 'e.g. 2026-12-10',
                        icon: Icons.calendar_today_outlined,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: amountCtrl,
                      keyboardType: TextInputType.number,
                      decoration: _inputDecoration(
                        label: 'Amount (EGP)',
                        hint: 'e.g. 1500',
                        icon: Icons.payments_outlined,
                      ),
                    ),
                    if (errorMessage != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        errorMessage!,
                        style: const TextStyle(
                          color: _dangerText,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          final username = usernameCtrl.text.trim();
                          final amount =
                              int.tryParse(amountCtrl.text.trim()) ?? 0;
                          final dueDateText = deadlineCtrl.text.trim();
                          final dueDate = dueDateText.isEmpty
                              ? null
                              : DateTime.tryParse(dueDateText);
                          if (username.isEmpty || amount <= 0) {
                            setSheetState(
                              () => errorMessage =
                                  'Please enter name and a valid amount.',
                            );
                            return;
                          }
                          if (dueDateText.isNotEmpty && dueDate == null) {
                            setSheetState(
                              () => errorMessage =
                                  'Enter the due date as YYYY-MM-DD.',
                            );
                            return;
                          }
                          if (dueDate != null &&
                              DateTime(
                                dueDate.year,
                                dueDate.month,
                                dueDate.day,
                              ).isBefore(DateUtils.dateOnly(DateTime.now()))) {
                            setSheetState(
                              () => errorMessage =
                                  'Due date cannot be before today.',
                            );
                            return;
                          }

                          final dirStr =
                              effectiveDirection == _DebtDirection.borrow
                              ? 'borrowing'
                              : 'lending';

                          final navigator = Navigator.of(ctx);
                          final messenger = ScaffoldMessenger.of(context);

                          try {
                            await DatabaseService.createDebt(
                              counterpartyName: username,
                              direction: dirStr,
                              counterpartyType: isInstitute
                                  ? 'entity'
                                  : isTracklyUser
                                  ? 'trackly_user'
                                  : 'external_person',
                              amount: amount.toDouble(),
                              phone: phoneCtrl.text.trim().isEmpty
                                  ? null
                                  : phoneCtrl.text.trim(),
                              dueDate: dueDate,
                              note: isInstitute ? 'Institute Loan' : null,
                            );
                            navigator.pop(true);
                          } catch (error) {
                            final message = userFriendlyErrorMessage(
                              error,
                              fallback: 'Could not create this debt. Please try again.',
                            );
                            setSheetState(() => errorMessage = message);
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(message),
                                backgroundColor: _dangerText,
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _plumDeep,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        child: Text(
                          effectiveDirection == _DebtDirection.borrow
                              ? 'Confirm Borrow (+ Balance)'
                              : 'Confirm Lend (- Balance)',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (created == true) {
      _loadDebtsData();
    }
  }

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, size: 20, color: _plumMid),
      filled: true,
      fillColor: _bgColor,
      labelStyle: const TextStyle(color: _mutedText, fontSize: 12.5),
      hintStyle: const TextStyle(color: _mutedText, fontSize: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _borderSoft),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _borderSoft),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _plumDeep, width: 1.4),
      ),
    );
  }

  Future<void> _toggleSettle(DebtModel record) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await DatabaseService.settleDebt(
        debtId: record.debtId,
        amount: record.remainingAmount,
      );
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Settled ${record.counterpartyName ?? record.note ?? 'Debt'}!',
          ),
        ),
      );
      _loadDebtsData();
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            userFriendlyErrorMessage(
              error,
              fallback: 'Could not settle this debt. Please try again.',
            ),
          ),
          backgroundColor: _dangerText,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final visibleList = _visibleDebts;

    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopAppBar(context),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: _loadDebtsData,
                      color: _plumMid,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildHeroHeaderCard(),
                            const SizedBox(height: 14),
                            _buildQuickActionButtons(),
                            const SizedBox(height: 14),
                            _buildFilterTabs(),
                            const SizedBox(height: 14),
                            _buildDebtsList(visibleList),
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

  Widget _buildTopAppBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _borderSoft)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () {
              if (Navigator.canPop(context)) Navigator.pop(context);
            },
            icon: const Icon(Icons.arrow_back_rounded, color: _plumDark),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          const SizedBox(width: 12),
          const Text(
            'Debts & IOUs',
            style: TextStyle(
              color: _plumDark,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: () => _openAddDebtSheet(),
            icon: const Icon(
              Icons.add_circle_outline_rounded,
              color: _plumMid,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroHeaderCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_plumDark, _plumDeep, _plumMid],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: _plumDeep.withValues(alpha: 0.22),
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
                'Debt Net Position',
                style: TextStyle(
                  color: Color(0xFFE8D4E3),
                  fontSize: 12.5,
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
                child: Text(
                  '${_dbDebts.where((d) => d.status != 'settled').length} Active',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${_formatWhole(_totalLent - _totalBorrowed)} EGP',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total Borrowed (I Owe)',
                        style: TextStyle(
                          color: Color(0xFFE8D4E3),
                          fontSize: 10.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_formatWhole(_totalBorrowed)} EGP',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total Lent (Owed to Me)',
                        style: TextStyle(
                          color: Color(0xFFE8D4E3),
                          fontSize: 10.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_formatWhole(_totalLent)} EGP',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionButtons() {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () =>
                _openAddDebtSheet(initialDirection: _DebtDirection.borrow),
            icon: const Icon(Icons.south_west_rounded, size: 18),
            label: const Text('Add Borrow'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _plumDeep,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () =>
                _openAddDebtSheet(initialDirection: _DebtDirection.lend),
            icon: const Icon(Icons.north_east_rounded, size: 18),
            label: const Text('Add Lend'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _plumDark,
              backgroundColor: Colors.white,
              side: const BorderSide(color: _borderSoft, width: 1.2),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFilterTabs() {
    final tabs = [
      MapEntry(
        _DebtFilterTab.all,
        'Active (${_dbDebts.where((d) => d.status != 'settled').length})',
      ),
      MapEntry(_DebtFilterTab.borrow, 'I Owe'),
      MapEntry(_DebtFilterTab.lend, 'Owed to Me'),
      MapEntry(
        _DebtFilterTab.settled,
        'Settled (${_dbDebts.where((d) => d.status == 'settled').length})',
      ),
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
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
              side: BorderSide(color: isSelected ? _plumDeep : _borderSoft),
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

  Widget _buildDebtsList(List<DebtModel> list) {
    if (list.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _borderSoft),
        ),
        child: const Column(
          children: [
            Icon(
              Icons.check_circle_outline_rounded,
              size: 36,
              color: _mutedText,
            ),
            SizedBox(height: 8),
            Text(
              'No debt records in this tab',
              style: TextStyle(
                color: _mutedText,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: list.map((record) => _buildDebtCard(record)).toList(),
    );
  }

  Widget _buildDebtCard(DebtModel record) {
    final isBorrow = record.direction == 'i_owe';
    final isSettled = record.status == 'settled';
    final title = record.counterpartyName ?? record.note ?? 'Debt Entry';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _borderSoft),
        boxShadow: [
          BoxShadow(
            color: _plumDark.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: isBorrow ? _rosePill : _greenSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isBorrow ? Icons.south_west_rounded : Icons.north_east_rounded,
              color: isBorrow ? _plumMid : _greenText,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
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
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          decoration: isSettled
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isBorrow ? _roseChip : _greenSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isBorrow ? 'I Owe' : 'Owed to Me',
                        style: TextStyle(
                          color: isBorrow ? _plumDeep : _greenText,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  record.dueDate != null
                      ? 'Target: ${record.dueDate!.day}/${record.dueDate!.month}/${record.dueDate!.year}'
                      : (record.note ?? 'No target date'),
                  style: const TextStyle(color: _mutedText, fontSize: 11.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${_formatWhole(record.remainingAmount.toInt())} EGP',
                style: TextStyle(
                  color: isSettled
                      ? _mutedText
                      : (isBorrow ? _dangerText : _greenText),
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              InkWell(
                onTap: () => _toggleSettle(record),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isSettled ? _greenSoft : _rosePill,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isSettled ? 'Settled ✓' : 'Settle',
                    style: TextStyle(
                      color: isSettled ? _greenText : _plumDeep,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChoicePill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  const _ChoicePill({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
        decoration: BoxDecoration(
          color: selected ? activeColor : const Color(0xFFFCF7FA),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? activeColor : const Color(0xFFF3E6EF),
          ),
        ),
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: selected ? Colors.white : const Color(0xFF3A0D2C),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

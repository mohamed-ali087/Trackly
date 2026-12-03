import 'package:flutter/material.dart';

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
  static const Color _dangerSoft = Color(0xFFFFECEC);
  static const Color _dangerText = Color(0xFFD9383A);

  late int _currentBalance;
  _DebtFilterTab _selectedTab = _DebtFilterTab.all;

  final List<_DebtRecord> _debts = [
    _DebtRecord(
      id: '1',
      direction: _DebtDirection.borrow,
      partyType: _CounterpartyType.person,
      isTracklyUser: true,
      username: 'karim_3moor',
      phone: '01012345678',
      deadline: 'Dec 10, 2026',
      amount: 1500,
    ),
    _DebtRecord(
      id: '2',
      direction: _DebtDirection.lend,
      partyType: _CounterpartyType.person,
      isTracklyUser: false,
      username: 'Omar Mohamed',
      phone: '01122334455',
      deadline: 'Dec 18, 2026',
      amount: 800,
    ),
    _DebtRecord(
      id: '3',
      direction: _DebtDirection.borrow,
      partyType: _CounterpartyType.institute,
      isTracklyUser: false,
      username: 'Cairo Microfinance',
      phone: '',
      deadline: 'Jan 05, 2027',
      amount: 4000,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _currentBalance = widget.initialBalance;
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

  int get _totalBorrowed => _debts
      .where((d) => !d.isSettled && d.direction == _DebtDirection.borrow)
      .fold(0, (sum, item) => sum + item.amount);

  int get _totalLent => _debts
      .where((d) => !d.isSettled && d.direction == _DebtDirection.lend)
      .fold(0, (sum, item) => sum + item.amount);

  List<_DebtRecord> get _visibleDebts {
    switch (_selectedTab) {
      case _DebtFilterTab.all:
        return _debts.where((d) => !d.isSettled).toList();
      case _DebtFilterTab.borrow:
        return _debts
            .where((d) => !d.isSettled && d.direction == _DebtDirection.borrow)
            .toList();
      case _DebtFilterTab.lend:
        return _debts
            .where((d) => !d.isSettled && d.direction == _DebtDirection.lend)
            .toList();
      case _DebtFilterTab.settled:
        return _debts.where((d) => d.isSettled).toList();
    }
  }

  void _applyBalanceDelta(int delta, String label) {
    setState(() {
      _currentBalance += delta;
    });
    widget.onBalanceChange?.call(delta, label: label, category: 'Debt');
  }

  Future<void> _openAddDebtSheet({
    _DebtDirection initialDirection = _DebtDirection.borrow,
  }) async {
    _DebtDirection direction = initialDirection;
    _CounterpartyType partyType = _CounterpartyType.person;
    bool isTracklyUser = true;

    final usernameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final deadlineCtrl = TextEditingController(text: 'Dec 20, 2026');
    final amountCtrl = TextEditingController();
    String? errorMessage;

    final created = await showModalBottomSheet<_DebtRecord>(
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
            final effectiveTracklyUser = isInstitute ? false : isTracklyUser;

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
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.verified_user_outlined,
                                  size: 18,
                                  color: _plumMid,
                                ),
                                SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Trackly User',
                                      style: TextStyle(
                                        color: _plumDark,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      'Send via Trackly account or external',
                                      style: TextStyle(
                                        color: _mutedText,
                                        fontSize: 10.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Switch(
                              value: isTracklyUser,
                              activeThumbColor: Colors.white,
                              activeTrackColor: _plumDeep,
                              onChanged: (val) => setSheetState(() {
                                isTracklyUser = val;
                                errorMessage = null;
                              }),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    if (isInstitute)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: _greenSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Institute mode: Borrow only (+ Balance)',
                          style: TextStyle(
                            color: _greenText,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: _ChoicePill(
                              label: 'Borrow (+ Balance)',
                              selected:
                                  effectiveDirection == _DebtDirection.borrow,
                              activeColor: _greenText,
                              onTap: () => setSheetState(() {
                                direction = _DebtDirection.borrow;
                                errorMessage = null;
                              }),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _ChoicePill(
                              label: 'Lend (- Balance)',
                              selected:
                                  effectiveDirection == _DebtDirection.lend,
                              activeColor: _plumDeep,
                              onTap: () => setSheetState(() {
                                direction = _DebtDirection.lend;
                                errorMessage = null;
                              }),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: usernameCtrl,
                      decoration: _inputDecoration(
                        label: effectiveTracklyUser
                            ? 'Trackly Username'
                            : 'Username',
                        hint: isInstitute
                            ? 'e.g. Institute name'
                            : effectiveTracklyUser
                            ? 'e.g. @karim_3moor'
                            : 'e.g. Person name',
                        icon: effectiveTracklyUser
                            ? Icons.alternate_email_rounded
                            : Icons.person_outline_rounded,
                      ),
                    ),
                    if (!isInstitute) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: _inputDecoration(
                          label: effectiveTracklyUser
                              ? 'Phone (optional for T-user)'
                              : 'Phone (required)',
                          hint: effectiveTracklyUser
                              ? 'Optional phone number'
                              : 'Enter phone number',
                          icon: Icons.phone_outlined,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    TextField(
                      controller: deadlineCtrl,
                      decoration: _inputDecoration(
                        label: 'Deadline',
                        hint: 'e.g. Dec 25, 2026',
                        icon: Icons.event_outlined,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: amountCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) {
                        if (errorMessage != null) {
                          setSheetState(() => errorMessage = null);
                        }
                      },
                      decoration: _inputDecoration(
                        label: 'Amount (EGP)',
                        hint: 'Enter amount',
                        icon: Icons.payments_outlined,
                      ).copyWith(suffixText: 'EGP'),
                    ),
                    if (errorMessage != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        errorMessage!,
                        style: const TextStyle(
                          color: _dangerText,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          final username = usernameCtrl.text.trim();
                          final amount =
                              int.tryParse(amountCtrl.text.trim()) ?? 0;
                          final deadline = deadlineCtrl.text.trim().isEmpty
                              ? 'No deadline'
                              : deadlineCtrl.text.trim();
                          final phone = !isInstitute
                              ? phoneCtrl.text.trim()
                              : '';

                          if (username.isEmpty) {
                            setSheetState(
                              () => errorMessage = 'Please enter Username',
                            );
                            return;
                          }
                          if (!isInstitute &&
                              !effectiveTracklyUser &&
                              phone.isEmpty) {
                            setSheetState(
                              () => errorMessage =
                                  'Phone is required for non-Trackly users',
                            );
                            return;
                          }
                          if (amount <= 0) {
                            setSheetState(
                              () => errorMessage = 'Enter a valid amount > 0',
                            );
                            return;
                          }
                          if (effectiveDirection == _DebtDirection.lend &&
                              amount > _currentBalance) {
                            setSheetState(
                              () => errorMessage =
                                  'Cannot lend more than your current balance (${_formatWhole(_currentBalance)} EGP)',
                            );
                            return;
                          }

                          Navigator.pop(
                            ctx,
                            _DebtRecord(
                              id: DateTime.now().microsecondsSinceEpoch
                                  .toString(),
                              direction: effectiveDirection,
                              partyType: partyType,
                              isTracklyUser: effectiveTracklyUser,
                              username: username,
                              phone: phone,
                              deadline: deadline,
                              amount: amount,
                            ),
                          );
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

    if (created != null) {
      setState(() {
        _debts.insert(0, created);
      });
      final delta = created.direction == _DebtDirection.borrow
          ? created.amount
          : -created.amount;
      _applyBalanceDelta(
        delta,
        created.direction == _DebtDirection.borrow
            ? 'Borrowed from ${created.username}'
            : 'Lent to ${created.username}',
      );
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

  void _toggleSettle(_DebtRecord record) {
    if (!record.isSettled && record.direction == _DebtDirection.borrow) {
      if (record.amount > _currentBalance) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Insufficient balance to repay ${record.username} (${_formatWhole(record.amount)} EGP)',
            ),
            backgroundColor: _dangerText,
          ),
        );
        return;
      }
    }

    setState(() {
      record.isSettled = !record.isSettled;
    });

    final settleDelta = record.isSettled
        ? (record.direction == _DebtDirection.borrow
              ? -record.amount
              : record.amount)
        : (record.direction == _DebtDirection.borrow
              ? record.amount
              : -record.amount);

    _applyBalanceDelta(
      settleDelta,
      record.isSettled
          ? 'Settled ${record.username}'
          : 'Reopened ${record.username}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleDebts;

    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildBalanceAndDebtsHero(),
                        const SizedBox(height: 14),
                        _buildFilterChips(),
                        const SizedBox(height: 14),
                        if (visible.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: _borderSoft),
                            ),
                            child: const Center(
                              child: Text(
                                'No debts in this filter',
                                style: TextStyle(
                                  color: _mutedText,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          )
                        else
                          ...visible.map(_buildDebtCard),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _borderSoft)),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
                Navigator.pushReplacementNamed(context, '/dashboard');
              }
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: _rosePill,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.chevron_left_rounded,
                size: 24,
                color: _plumDark,
              ),
            ),
          ),
          const SizedBox(width: 10),
          const Text(
            'Debts',
            style: TextStyle(
              color: _plumDark,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: () => _openAddDebtSheet(),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add Debt'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _plumDeep,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceAndDebtsHero() {
    return Container(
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
            blurRadius: 16,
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
                'Available Balance',
                style: TextStyle(
                  color: Color(0xFFEBD9E6),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Borrow / Lend',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${_formatWhole(_currentBalance)} EGP',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => _openAddDebtSheet(
                    initialDirection: _DebtDirection.borrow,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Borrowed (+)',
                          style: TextStyle(
                            color: Color(0xFFEBD9E6),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '+${_formatWhole(_totalBorrowed)} EGP',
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
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  onTap: () =>
                      _openAddDebtSheet(initialDirection: _DebtDirection.lend),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Lent (-)',
                          style: TextStyle(
                            color: Color(0xFFEBD9E6),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '-${_formatWhole(_totalLent)} EGP',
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
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    final items = [
      (_DebtFilterTab.all, 'Active'),
      (_DebtFilterTab.borrow, 'Borrow (+)'),
      (_DebtFilterTab.lend, 'Lend (-)'),
      (_DebtFilterTab.settled, 'Settled'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: items.map((entry) {
          final isSelected = _selectedTab == entry.$1;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => setState(() => _selectedTab = entry.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? _plumDeep : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? _plumDeep : _borderSoft,
                  ),
                ),
                child: Text(
                  entry.$2,
                  style: TextStyle(
                    color: isSelected ? Colors.white : _plumDark,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDebtCard(_DebtRecord record) {
    final isBorrow = record.direction == _DebtDirection.borrow;
    final badgeBg = isBorrow ? _greenSoft : _dangerSoft;
    final badgeFg = isBorrow ? _greenText : _dangerText;
    final amountPrefix = isBorrow ? '+' : '-';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
          CircleAvatar(
            radius: 21,
            backgroundColor: record.partyType == _CounterpartyType.person
                ? _roseChip
                : _rosePill,
            child: Icon(
              record.partyType == _CounterpartyType.person
                  ? Icons.person_outline_rounded
                  : Icons.account_balance_outlined,
              color: _plumDark,
              size: 21,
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
                        record.username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _plumDark,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isBorrow ? 'Borrow' : 'Lend',
                        style: TextStyle(
                          color: badgeFg,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: _rosePill,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        record.partyType == _CounterpartyType.institute
                            ? 'Institute'
                            : record.isTracklyUser
                            ? 'T-User'
                            : 'Person',
                        style: const TextStyle(
                          color: _plumMid,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  record.partyType == _CounterpartyType.person &&
                          record.phone.isNotEmpty
                      ? '${record.phone} • Due ${record.deadline}'
                      : 'Due ${record.deadline}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _mutedText,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$amountPrefix${_formatWhole(record.amount)} EGP',
                style: TextStyle(
                  color: badgeFg,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              InkWell(
                onTap: () => _toggleSettle(record),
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
                  child: Text(
                    record.isSettled ? 'Reopen' : 'Settle',
                    style: const TextStyle(
                      color: _plumDeep,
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

class _DebtRecord {
  final String id;
  final _DebtDirection direction;
  final _CounterpartyType partyType;
  final bool isTracklyUser;
  final String username;
  final String phone;
  final String deadline;
  final int amount;
  bool isSettled;

  _DebtRecord({
    required this.id,
    required this.direction,
    required this.partyType,
    required this.isTracklyUser,
    required this.username,
    required this.phone,
    required this.deadline,
    required this.amount,
    this.isSettled = false,
  });
}

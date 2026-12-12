import 'package:flutter/material.dart';

import '../../models/debt_model.dart';
import '../../utils/egypt_time.dart';
import 'debts_details_screen.dart';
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

  String _two(int v) => v.toString().padLeft(2, '0');

  String get _netLabel {
    final net = _totalLent - _totalBorrowed;
    if (net > 0) return 'Overall, people owe you more than you owe';
    if (net < 0) return 'Overall, you owe more than you are owed';
    return 'All even';
  }

  String get _emptyMessage {
    switch (_selectedTab) {
      case _DebtFilterTab.all:
        return 'No active debts.\nTap "I Borrowed" or "I Lent" to add one.';
      case _DebtFilterTab.borrow:
        return "You don't owe anyone right now.";
      case _DebtFilterTab.lend:
        return 'Nobody owes you right now.';
      case _DebtFilterTab.settled:
        return 'No settled debts yet.';
    }
  }

  (String, Color) _dueInfo(DebtModel r) {
    if (r.status == 'settled') return ('Settled', _greenText);
    final due = r.dueDate;
    if (due == null) return ('No due date', _mutedText);
    final days = DateUtils.dateOnly(due)
        .difference(DateUtils.dateOnly(egyptNow()))
        .inDays;
    final date = '${_two(due.day)}/${_two(due.month)}/${due.year}';
    if (days < 0) return ('Overdue ${-days}d • $date', _dangerText);
    if (days == 0) return ('Due today • $date', _dangerText);
    if (days <= 7) {
      return ('Due in $days days • $date', const Color(0xFFC77700));
    }
    return ('Due $date', _mutedText);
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
    final noteCtrl = TextEditingController();
    String? errorMessage;
    DateTime? pickedDueDate;
    String? foundTracklyName;
    bool isCheckingUser = false;

    void Function(VoidCallback)? setSheetStateFn;
    usernameCtrl.addListener(() async {
      final query = usernameCtrl.text.trim();
      if (partyType == _CounterpartyType.person && isTracklyUser) {
        if (query.isEmpty) {
          setSheetStateFn?.call(() => foundTracklyName = null);
          return;
        }
        setSheetStateFn?.call(() => isCheckingUser = true);
        final user = await DatabaseService.lookupTracklyUser(query);
        // Ignore stale results if the text changed while we were waiting.
        if (usernameCtrl.text.trim() != query) return;
        setSheetStateFn?.call(() {
          foundTracklyName = user != null
              ? (user['full_name'] as String?)
              : null;
          isCheckingUser = false;
        });
      }
    });

    final createdDebt = await showModalBottomSheet<DebtModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            setSheetStateFn = setSheetState;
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
                          'New Debt',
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
                            label: 'Institution',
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
                                label: 'I Borrowed',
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
                                label: 'I Lent',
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
                            'Is this a Trackly user?',
                            style: TextStyle(
                              color: _plumDark,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Switch(
                            value: isTracklyUser,
                            activeTrackColor: _plumMid,
                            onChanged: (val) => setSheetState(() {
                              isTracklyUser = val;
                              foundTracklyName = null;
                              isCheckingUser = false;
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
                            ? 'Institution Name'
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
                    if (!isInstitute &&
                        partyType == _CounterpartyType.person) ...[
                      if (foundTracklyName != null) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(
                              Icons.check_circle_rounded,
                              size: 15,
                              color: Color(0xFF1F8A4C),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Verified Name: $foundTracklyName',
                              style: const TextStyle(
                                color: Color(0xFF1F8A4C),
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ] else if (isCheckingUser) ...[
                        const SizedBox(height: 6),
                        const Text(
                          'Searching Trackly user...',
                          style: TextStyle(
                            color: _mutedText,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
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
                      readOnly: true,
                      showCursor: false,
                      onTap: () async {
                        final now = egyptNow();
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: pickedDueDate ?? now,
                          firstDate: DateUtils.dateOnly(now),
                          lastDate: DateTime(now.year + 10),
                          helpText: 'Select due date',
                        );
                        if (picked == null) return;
                        setSheetState(() {
                          pickedDueDate = picked;
                          deadlineCtrl.text =
                              '${_two(picked.day)}/${_two(picked.month)}/${picked.year}';
                          errorMessage = null;
                        });
                      },
                      decoration: _inputDecoration(
                        label: 'Due Date (Optional)',
                        hint: 'Tap to choose a date',
                        icon: Icons.calendar_today_outlined,
                        suffixIcon: pickedDueDate == null
                            ? const Icon(
                                Icons.expand_more_rounded,
                                color: _mutedText,
                              )
                            : IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                color: _mutedText,
                                tooltip: 'Clear date',
                                onPressed: () => setSheetState(() {
                                  pickedDueDate = null;
                                  deadlineCtrl.clear();
                                }),
                              ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: _inputDecoration(
                        label: 'Amount (EGP)',
                        hint: 'e.g. 1500',
                        icon: Icons.payments_outlined,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: noteCtrl,
                      minLines: 1,
                      maxLines: 3,
                      maxLength: 200,
                      keyboardType: TextInputType.multiline,
                      decoration: _inputDecoration(
                        label: 'Note (Optional)',
                        hint: 'e.g. for rent, car repair...',
                        icon: Icons.sticky_note_2_outlined,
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
                              double.tryParse(amountCtrl.text.trim()) ?? 0;
                          final dueDate = pickedDueDate;
                          if (username.isEmpty || amount <= 0) {
                            setSheetState(
                              () => errorMessage =
                                  'Please enter name and a valid amount.',
                            );
                            return;
                          }
                          if (dueDate != null &&
                              DateTime(
                                dueDate.year,
                                dueDate.month,
                                dueDate.day,
                              ).isBefore(DateUtils.dateOnly(egyptNow()))) {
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
                            var debt = await DatabaseService.createDebt(
                              counterpartyName: username,
                              direction: dirStr,
                              counterpartyType: isInstitute
                                  ? 'entity'
                                  : isTracklyUser
                                  ? 'trackly_user'
                                  : 'external_person',
                              amount: amount,
                              phone: phoneCtrl.text.trim().isEmpty
                                  ? null
                                  : phoneCtrl.text.trim(),
                              dueDate: dueDate,
                              note: noteCtrl.text.trim().isNotEmpty
                                  ? noteCtrl.text.trim()
                                  : (isInstitute ? 'Institution Loan' : null),
                            );
                            if ((debt.counterpartyName ?? '').trim().isEmpty &&
                                (foundTracklyName ?? '').trim().isNotEmpty) {
                              debt = debt.copyWith(
                                counterpartyName: foundTracklyName!.trim(),
                              );
                            }
                            navigator.pop(debt);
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
                              ? 'Save Borrowed Debt'
                              : 'Save Lent Debt',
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

    if (createdDebt != null) {
      await _loadDebtsData();
      if (!mounted) return;
      // لو الـ view لسه مرجعتش الاسم بعد الـ reload، نحتفظ بالاسم الموثق في الذاكرة
      if ((createdDebt.counterpartyName ?? '').trim().isNotEmpty) {
        setState(() {
          _dbDebts = _dbDebts.map((d) {
            if (d.debtId == createdDebt.debtId &&
                (d.counterpartyName ?? '').trim().isEmpty) {
              return d.copyWith(counterpartyName: createdDebt.counterpartyName);
            }
            return d;
          }).toList();
        });
      }
    }
  }

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      counterText: '',
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, size: 20, color: _plumMid),
      suffixIcon: suffixIcon,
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
            'Debts',
            style: TextStyle(
              color: _plumDark,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: () => _openAddDebtSheet(),
            tooltip: 'New debt',
            style: IconButton.styleFrom(
              backgroundColor: _plumDeep,
              foregroundColor: Colors.white,
              fixedSize: const Size(48, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: const Icon(Icons.add_rounded, size: 30),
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
                'Net Position',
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
            '${_totalLent - _totalBorrowed > 0 ? '+' : ''}${_formatWhole(_totalLent - _totalBorrowed)} EGP',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _netLabel,
            style: const TextStyle(
              color: Color(0xFFE8D4E3),
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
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
                        'Total I Owe',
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
                        'Total Owed to Me',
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
        child: Column(
          children: [
            const Icon(
              Icons.check_circle_outline_rounded,
              size: 36,
              color: _mutedText,
            ),
            const SizedBox(height: 8),
            Text(
              _emptyMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(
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
    final title = (record.counterpartyName ?? '').trim().isNotEmpty
        ? record.counterpartyName!.trim()
        : 'Debt Entry';
    final due = _dueInfo(record);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => DebtDetailsScreen(debt: record)),
      ),
      child: Container(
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
                  Row(
                    children: [
                      Icon(Icons.event_rounded, size: 12, color: due.$2),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          due.$1,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: due.$2,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if ((record.note ?? '').trim().isNotEmpty &&
                      record.note != title) ...[
                    const SizedBox(height: 2),
                    Text(
                      record.note!.trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _mutedText, fontSize: 11),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 110),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      '${_formatWhole(record.remainingAmount.toInt())} EGP',
                      style: TextStyle(
                        color: isSettled
                            ? _mutedText
                            : (isBorrow ? _dangerText : _greenText),
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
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

import 'package:flutter/material.dart';

import '../../models/transaction_model.dart';
import '../../models/user_profile.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../utils/category_style.dart';
import '../../utils/user_friendly_error.dart';
import '../analytics/statistics_screen.dart';
import '../transaction/transaction_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  final bool embedInShell;

  const DashboardScreen({super.key, this.embedInShell = false});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _hideBalance = false;
  int _selectedNavIndex = 1;

  UserProfile? _userProfile;
  double _balance = 0.0;
  double _savings = 0.0;
  double _weeklySpent = 0.0;
  String _nextDueTitle = 'No due bills';
  String _nextDueSubtitle = 'All settled';
  List<TransactionModel> _recentTransactions = [];
  bool _isLoadingData = true;

  static const Color _bgColor = Color(0xFFFCF7F9);
  static const Color _primaryPlum = Color(0xFF4D0A33);
  static const Color _accentPlum = Color(0xFF6B1D4C);
  static const Color _darkText = Color(0xFF331126);
  static const Color _mutedText = Color(0xFF7D6372);
  static const Color _softPink = Color(0xFFF9E6F0);

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() => _isLoadingData = true);
    try {
      final profile = await AuthService.fetchCurrentUserProfile();
      final summary = await DatabaseService.getSummary();
      final recent = await DatabaseService.getTransactions(limit: 20);

      // Descending sort: newest to oldest
      recent.sort((a, b) => _displayTime(b).compareTo(_displayTime(a)));
      final topFour = recent.take(4).toList();

      if (!mounted) return;
      setState(() {
        _userProfile = profile;
        _balance = (summary['balance'] as num?)?.toDouble() ?? 0.0;
        _savings = (summary['savings'] as num?)?.toDouble() ?? 0.0;
        _weeklySpent = (summary['weeklySpent'] as num?)?.toDouble() ?? 0.0;
        _nextDueTitle = summary['nextDueTitle'] as String? ?? 'No due bills';
        _nextDueSubtitle =
            summary['nextDueSubtitle'] as String? ?? 'All settled';
        _recentTransactions = topFour;
        _isLoadingData = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoadingData = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            userFriendlyErrorMessage(
              error,
              fallback: 'Could not load the dashboard. Please try again.',
            ),
          ),
        ),
      );
    }
  }

  void _openWeeklyStatistics() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            const StatisticsScreen(initialFilter: TimeFilter.weekly),
      ),
    ).then((_) => _loadDashboardData());
  }

  static const String _openingCategory = 'opening balance';
  static const String _addedFundsCategory = 'added funds';

  String _norm(String? v) => (v ?? '').trim().toLowerCase();

  /// Money entered once when the account was created.
  bool _isOpeningFunds(TransactionModel tx) {
    if (tx.txType != 'income') return false;
    return _norm(tx.categoryName) == _openingCategory ||
        _norm(tx.note) == 'initial account balance';
  }

  /// Money the user topped-up later through the "+ Funds" button.
  bool _isAddedFunds(TransactionModel tx) {
    if (tx.txType != 'income' || _isOpeningFunds(tx)) return false;
    return _norm(tx.categoryName) == _addedFundsCategory;
  }

  CategoryStyle _styleFor(TransactionModel tx) {
    if (_isOpeningFunds(tx)) {
      return const CategoryStyle(
        Icons.account_balance_wallet_outlined,
        Color(0xFFF3E6EF),
        _accentPlum,
      );
    }
    if (_isAddedFunds(tx)) {
      return const CategoryStyle(
        Icons.add_card_rounded,
        Color(0xFFE7F6EE),
        Color(0xFF1E8E54),
      );
    }
    return categoryStyleFor(
      tx.categoryName,
      merchant: tx.merchantName,
      isIncome: tx.txType == 'income',
    );
  }

  /// Opening / added-funds rows are shown 2 hours earlier than stored.
  DateTime _displayTime(TransactionModel tx) {
    final t = tx.occurredAt.toLocal();
    return (_isOpeningFunds(tx) || _isAddedFunds(tx))
        ? t.subtract(const Duration(hours: 2))
        : t;
  }

  String? _clean(String? v) {
    final t = (v ?? '').trim();
    return t.isEmpty ? null : t;
  }

  /// OPENING / ADDED for fund rows, otherwise MERCHANT or PERSON.
  String? _badgeFor(TransactionModel tx) {
    if (_isOpeningFunds(tx)) return 'OPENING';
    if (_isAddedFunds(tx)) return 'ADDED';
    if (_clean(tx.merchantName) != null) return 'MERCHANT';
    if (_clean(tx.counterpartyName) != null) return 'PERSON';
    return null;
  }

  Color _badgeColorFor(TransactionModel tx) {
    if (_isOpeningFunds(tx)) return _accentPlum;
    if (_isAddedFunds(tx)) return const Color(0xFF1E8E54);
    return _accentPlum;
  }

  String _resolveActivityTitle(TransactionModel tx) {
    if (_isOpeningFunds(tx)) return 'Opening Balance';
    if (_isAddedFunds(tx)) return 'Funds Added';

    return _clean(tx.merchantName) ??
        _clean(tx.counterpartyName) ??
        _clean(tx.note) ??
        _clean(tx.categoryName) ??
        'Transaction';
  }

  String _resolveActivityCategory(TransactionModel tx) {
    if (_isOpeningFunds(tx)) return 'Account setup';
    if (_isAddedFunds(tx)) {
      final note = (tx.note ?? '').trim();
      if (note.isEmpty || note.toLowerCase() == 'funds added') return 'Top-Up';
      return note;
    }
    return prettyCategory(tx.categoryName ?? 'General');
  }

  void _showAddFundsDialog() {
    final amountController = TextEditingController();
    final noteController = TextEditingController();
    bool isSubmitting = false;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text(
              'Add Funds',
              style: TextStyle(
                color: _darkText,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: amountController,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Amount (EGP)',
                    hintText: 'e.g. 500',
                    filled: true,
                    fillColor: const Color(0xFFFDF2F7),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteController,
                  decoration: InputDecoration(
                    labelText: 'Note (Optional)',
                    hintText: 'e.g. Salary, Allowance',
                    filled: true,
                    fillColor: const Color(0xFFFDF2F7),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                child: const Text(
                  'Cancel',
                  style: TextStyle(color: _mutedText),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryPlum,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: isSubmitting
                    ? null
                    : () async {
                        final amount = double.tryParse(
                          amountController.text.trim(),
                        );
                        if (amount == null || amount <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Enter a valid positive amount.'),
                            ),
                          );
                          return;
                        }

                        setDialogState(() => isSubmitting = true);
                        final messenger = ScaffoldMessenger.of(context);
                        final navigator = Navigator.of(ctx);

                        try {
                          await DatabaseService.addFunds(
                            amount: amount,
                            note: noteController.text,
                          );
                          if (!mounted) return;
                          navigator.pop();
                          await _loadDashboardData();
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                'Added ${_formatNumber(amount)} EGP to your balance.',
                              ),
                            ),
                          );
                        } catch (error) {
                          if (!mounted) return;
                          setDialogState(() => isSubmitting = false);
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                userFriendlyErrorMessage(
                                  error,
                                  fallback:
                                      'Could not add funds. Please try again.',
                                ),
                              ),
                              backgroundColor: Colors.red.shade700,
                            ),
                          );
                        }
                      },
                child: isSubmitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Add'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _onBottomNavTap(int index) {
    if (index == 1) {
      setState(() => _selectedNavIndex = 1);
      return;
    }
    if (index == 0) {
      Navigator.pushReplacementNamed(context, '/statistics');
      return;
    }
    if (index == 2) {
      Navigator.pushReplacementNamed(context, '/profile');
    }
  }

  String _formatNumber(double amount) {
    final isWhole = amount == amount.roundToDouble();
    final raw = isWhole ? amount.toStringAsFixed(0) : amount.toStringAsFixed(2);
    return raw.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
  }

  String _formatDateTime(DateTime value) {
    var dt = value;
    dt = dt.toLocal();
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day/$month/${dt.year} • $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Stack(
          children: [
            RefreshIndicator(
              onRefresh: _loadDashboardData,
              color: _accentPlum,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  18,
                  12,
                  18,
                  widget.embedInShell ? 28 : 110,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top Bar: Trackly + Notification Bell
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Trackly',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: _accentPlum,
                                letterSpacing: -0.4,
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('No new notifications.'),
                                  ),
                                );
                              },
                              icon: const Icon(
                                Icons.notifications_none_rounded,
                                color: _mutedText,
                                size: 24,
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 12, color: Color(0xFFF2E6EC)),
                        const SizedBox(height: 12),

                        // User Greeting Row
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [
                                  BoxShadow(
                                    color: _accentPlum.withValues(alpha: 0.05),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Image.asset(
                                'assets/icons/Trackly Trans.png',
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) =>
                                    const Icon(
                                      Icons.trending_up_rounded,
                                      color: _accentPlum,
                                      size: 26,
                                    ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Welcome,',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: _mutedText,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _userProfile != null
                                        ? '${_userProfile!.firstName} ${_userProfile!.secondName}'
                                        : (_isLoadingData
                                              ? 'Loading...'
                                              : 'Trackly User'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: _darkText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: _accentPlum.withValues(alpha: 0.05),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: IconButton(
                                onPressed: () {
                                  Navigator.pushNamed(
                                    context,
                                    '/history',
                                  ).then((_) => _loadDashboardData());
                                },
                                icon: const Icon(
                                  Icons.history_rounded,
                                  size: 19,
                                  color: _mutedText,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // Available Balance Card
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: _accentPlum.withValues(alpha: 0.05),
                                blurRadius: 22,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      const Text(
                                        'Available Balance',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                          color: _mutedText,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      GestureDetector(
                                        onTap: () {
                                          setState(() {
                                            _hideBalance = !_hideBalance;
                                          });
                                        },
                                        child: Icon(
                                          _hideBalance
                                              ? Icons.visibility_off_outlined
                                              : Icons.visibility_outlined,
                                          size: 18,
                                          color: _mutedText,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _softPink,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Row(
                                      children: const [
                                        CircleAvatar(
                                          radius: 3.5,
                                          backgroundColor: _accentPlum,
                                        ),
                                        SizedBox(width: 5),
                                        Text(
                                          'Live',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: _accentPlum,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Text(
                                      _hideBalance
                                          ? '••••••••'
                                          : _formatNumber(_balance),
                                      style: const TextStyle(
                                        fontSize: 32,
                                        fontWeight: FontWeight.w800,
                                        color: _darkText,
                                        letterSpacing: -0.8,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Text(
                                      'EGP',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: _mutedText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),
                              Row(
                                children: [
                                  Expanded(
                                    child: SizedBox(
                                      height: 46,
                                      child: ElevatedButton.icon(
                                        onPressed: () {
                                          Navigator.pushNamed(
                                            context,
                                            '/add-transaction',
                                          ).then((_) => _loadDashboardData());
                                        },
                                        icon: const Icon(
                                          Icons.add_rounded,
                                          size: 18,
                                        ),
                                        label: const FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            'Add Transaction',
                                            maxLines: 1,
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: _primaryPlum,
                                          foregroundColor: Colors.white,
                                          elevation: 0,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  SizedBox(
                                    height: 46,
                                    child: OutlinedButton.icon(
                                      onPressed: _showAddFundsDialog,
                                      icon: const Icon(
                                        Icons.add_card_rounded,
                                        size: 16,
                                      ),
                                      label: const Text(
                                        '+ Funds',
                                        maxLines: 1,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: _accentPlum,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                        ),
                                        side: BorderSide(
                                          color: _accentPlum.withValues(
                                            alpha: 0.35,
                                          ),
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Three Mini Summary Cards
                        Row(
                          children: [
                            Expanded(
                              child: _MiniStatCard(
                                title: 'Savings',
                                value: _formatNumber(_savings),
                                subtitle: 'EGP Stashed',
                                icon: Icons.savings_rounded,
                                iconBg: const Color(0xFFFCF3DC),
                                iconColor: const Color(0xFFC59B27),
                                onTap: () {
                                  Navigator.pushNamed(
                                    context,
                                    '/savings',
                                  ).then((_) => _loadDashboardData());
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _MiniStatCard(
                                title: 'Due Soon',
                                value: _nextDueSubtitle,
                                valueColor: const Color(0xFFC62828),
                                subtitle: _nextDueTitle,
                                icon: Icons.notifications_active_outlined,
                                iconBg: const Color(0xFFFDECEA),
                                iconColor: const Color(0xFFD32F2F),
                                onTap: () {
                                  Navigator.pushNamed(
                                    context,
                                    '/debts',
                                  ).then((_) => _loadDashboardData());
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _MiniStatCard(
                                title: 'This Week',
                                value: _formatNumber(_weeklySpent),
                                subtitle: 'EGP Spent',
                                icon: Icons.payments_outlined,
                                iconBg: _softPink,
                                iconColor: _accentPlum,
                                onTap: _openWeeklyStatistics,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Recent Activity Card (Name, Category • Date/Time, Amount)
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: _accentPlum.withValues(alpha: 0.05),
                                blurRadius: 22,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Recent Activity',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: _darkText,
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () {
                                      Navigator.pushNamed(
                                        context,
                                        '/history',
                                      ).then((_) => _loadDashboardData());
                                    },
                                    child: const Text(
                                      'View all',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: _accentPlum,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              if (_isLoadingData)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 20),
                                  child: Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                )
                              else if (_recentTransactions.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 20),
                                  child: Center(
                                    child: Text(
                                      'No recent activity recorded yet.',
                                      style: TextStyle(
                                        color: _mutedText,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                )
                              else
                                Column(
                                  children: List.generate(
                                    _recentTransactions.length,
                                    (index) {
                                      final tx = _recentTransactions[index];
                                      final isIncome = tx.txType == 'income';
                                      final style = _styleFor(tx);
                                      final name = _resolveActivityTitle(tx);
                                      final category = _resolveActivityCategory(
                                        tx,
                                      );
                                      final dateStr = _formatDateTime(
                                        _displayTime(tx),
                                      );
                                      final isLast =
                                          index ==
                                          _recentTransactions.length - 1;

                                      return Column(
                                        children: [
                                          InkWell(
                                            onTap: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) => TransactionDetailScreen(
                                                    transactionId: tx.transactionId,
                                                  ),
                                                ),
                                              ).then((_) => _loadDashboardData());
                                            },
                                            borderRadius: BorderRadius.circular(16),
                                            child: _ActivityTile(
                                              icon: style.icon,
                                              iconBg: style.bg,
                                              iconColor: style.fg,
                                              name: name,
                                              category: category,
                                              categoryBg: style.bg,
                                              categoryFg: style.fg,
                                              date: dateStr,
                                              badge: _badgeFor(tx),
                                              badgeColor: _badgeColorFor(tx),
                                              amount:
                                                  '${isIncome ? '+' : '-'}${_formatNumber(tx.amount)} EGP',
                                              isIncome: isIncome,
                                            ),
                                          ),
                                          if (!isLast)
                                            const Divider(
                                              height: 22,
                                              color: Color(0xFFF5EBF0),
                                            ),
                                        ],
                                      );
                                    },
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            if (!widget.embedInShell)
              Positioned(
                left: 28,
                right: 28,
                bottom: 20,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: Container(
                      height: 64,
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: _accentPlum.withValues(alpha: 0.10),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _NavIcon(
                            icon: Icons.bar_chart_rounded,
                            tooltip: 'Statistics',
                            isSelected: _selectedNavIndex == 0,
                            onTap: () => _onBottomNavTap(0),
                          ),
                          _NavIcon(
                            icon: Icons.home_outlined,
                            tooltip: 'Home',
                            isSelected: _selectedNavIndex == 1,
                            onTap: () => _onBottomNavTap(1),
                          ),
                          _NavIcon(
                            icon: Icons.person_outline_rounded,
                            tooltip: 'Profile',
                            isSelected: _selectedNavIndex == 2,
                            onTap: () => _onBottomNavTap(2),
                          ),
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
}

class _MiniStatCard extends StatelessWidget {
  const _MiniStatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    this.valueColor = const Color(0xFF331126),
    this.onTap,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final Color valueColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6B1D4C).withValues(alpha: 0.04),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF7D6372),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: iconBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 12.5, color: iconColor),
                ),
              ],
            ),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: valueColor,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10.5, color: Color(0xFF7D6372)),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.name,
    required this.category,
    required this.date,
    required this.amount,
    required this.isIncome,
    this.badge,
    this.badgeColor = const Color(0xFF6B1D4C),
    this.categoryBg = const Color(0xFFF9E6F0),
    this.categoryFg = const Color(0xFF6B1D4C),
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String name;
  final String category;
  final String date;
  final String amount;
  final bool isIncome;
  final String? badge;
  final Color badgeColor;
  final Color categoryBg;
  final Color categoryFg;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
          child: Icon(icon, color: iconColor, size: 20),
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
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF331126),
                      ),
                    ),
                  ),
                  if (badge != null) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        badge!,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                          color: badgeColor,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 3),
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: categoryBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    category,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: categoryFg,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 11,
                    color: Color(0xFFA894A0),
                  ),
                  const SizedBox(width: 3),
                  Flexible(
                    child: Text(
                      date,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFFA894A0),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 112),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              amount,
              maxLines: 1,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: isIncome
                    ? const Color(0xFF1E8E54)
                    : const Color(0xFF331126),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NavIcon extends StatelessWidget {
  const _NavIcon({
    required this.icon,
    required this.tooltip,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const activeColor = Color(0xFF6B1D4C);
    const inactiveColor = Color(0xFF9A8490);
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      icon: Icon(
        icon,
        size: 25,
        color: isSelected ? activeColor : inactiveColor,
      ),
    );
  }
}

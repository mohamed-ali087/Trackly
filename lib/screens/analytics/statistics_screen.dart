import 'package:flutter/material.dart';

import '../../services/database_service.dart';
import '../../utils/user_friendly_error.dart';

class TracklyColors {
  static const Color plumDark = Color(0xFF3A0D2C);
  static const Color plumDeep = Color(0xFF5A153E);
  static const Color plumMid = Color(0xFF6A1B4D);
  static const Color roseSoft = Color(0xFFF3E6EF);
  static const Color rosePill = Color(0xFFF9ECF5);
  static const Color roseChipActive = Color(0xFFF6D3EA);
  static const Color taupeMuted = Color(0xFFD9B1C7);
  static const Color taupeBar = Color(0xFFCBB6C2);
  static const Color goldAccent = Color(0xFFC6A24B);
  static const Color bgCanvas = Color(0xFFFCF7FA);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color textMuted = Color(0xFF7D6B77);
  static const Color dangerSoft = Color(0xFFFFE4E6);
  static const Color dangerText = Color(0xFFE11D48);
}

enum TimeFilter { weekly, monthly, allTime }

class StatisticsScreen extends StatefulWidget {
  final bool embedInShell;

  const StatisticsScreen({super.key, this.embedInShell = false});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  TimeFilter _selectedFilter = TimeFilter.allTime;
  int _navIndex = 0;
  bool _isLoading = true;

  double _avgWeekly = 0.0;
  double _totalExpenses = 0.0;
  int _txCount = 0;
  double _totalIncome = 0.0;
  String _topCategory = 'Food & Dining';
  double _topCategoryRatio = 0.0;
  String _topCategoryPctStr = '0%';
  double _pendingTotal = 0.0;
  int _pendingCount = 0;
  double _normalSpent = 0.0;
  double _weekendSpent = 0.0;
  double _holidaySpent = 0.0;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() => _isLoading = true);
    try {
      final String periodKey = _selectedFilter == TimeFilter.weekly
          ? 'weekly'
          : (_selectedFilter == TimeFilter.monthly ? 'monthly' : 'all_time');

      final stats = await DatabaseService.getAnalyticsStats(periodKey);

      if (!mounted) return;
      setState(() {
        _avgWeekly = (stats['avgWeekly'] as num?)?.toDouble() ?? 0.0;
        _totalExpenses = (stats['totalExpenses'] as num?)?.toDouble() ?? 0.0;
        _txCount = (stats['txCount'] as num?)?.toInt() ?? 0;
        _totalIncome = (stats['totalIncome'] as num?)?.toDouble() ?? 0.0;
        _topCategory = stats['topCategory'] as String? ?? 'Food';
        _topCategoryRatio =
            (stats['topCategoryRatio'] as num?)?.toDouble() ?? 0.0;
        _topCategoryPctStr = stats['topCategoryPctStr'] as String? ?? '0%';
        _pendingTotal = (stats['pendingTotal'] as num?)?.toDouble() ?? 0.0;
        _pendingCount = (stats['pendingCount'] as num?)?.toInt() ?? 0;
        _normalSpent = (stats['normalSpent'] as num?)?.toDouble() ?? 0.0;
        _weekendSpent = (stats['weekendSpent'] as num?)?.toDouble() ?? 0.0;
        _holidaySpent = (stats['holidaySpent'] as num?)?.toDouble() ?? 0.0;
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
              fallback: 'Could not load analytics. Please try again.',
            ),
          ),
        ),
      );
    }
  }

  void _onFilterChanged(TimeFilter filter) {
    if (_selectedFilter == filter) return;
    setState(() => _selectedFilter = filter);
    _loadStats();
  }

  String _formatWhole(double value) {
    final s = value.toStringAsFixed(0);
    return s.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
  }

  String get _periodLabel {
    switch (_selectedFilter) {
      case TimeFilter.weekly:
        return 'This\nWeek';
      case TimeFilter.monthly:
        return 'This\nMonth';
      case TimeFilter.allTime:
        return 'All\nTime';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TracklyColors.bgCanvas,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopAppBar(),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: _loadStats,
                      color: TracklyColors.plumMid,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildAnalyticsHeader(_periodLabel),
                            const SizedBox(height: 14),
                            _buildTopSummaryRow(),
                            const SizedBox(height: 14),
                            _buildNetSavingsCard(),
                            const SizedBox(height: 14),
                            _buildMiddleGrid(),
                            const SizedBox(height: 14),
                            _buildExpenseDistributionCard(),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: widget.embedInShell ? null : _buildBottomNav(),
    );
  }

  Widget _buildTopAppBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: const BoxDecoration(
        color: TracklyColors.surfaceWhite,
        border: Border(
          bottom: BorderSide(color: TracklyColors.roseSoft, width: 1),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              SizedBox(
                width: 28,
                height: 28,
                child: Image.asset(
                  'assets/icons/Trackly Trans.png',
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.trending_up_rounded,
                    color: TracklyColors.plumMid,
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Trackly',
                style: TextStyle(
                  color: TracklyColors.plumMid,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
            ],
          ),
          IconButton(
            onPressed: () {
              Navigator.pushNamed(context, '/debts').then((_) => _loadStats());
            },
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: TracklyColors.plumMid,
              size: 24,
            ),
            tooltip: 'Notifications',
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsHeader(String periodLabel) {
    return Row(
      children: [
        const Flexible(
          child: Text(
            'Analytics',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: TracklyColors.plumDark,
              fontSize: 21,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: TracklyColors.rosePill,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            periodLabel,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: TracklyColors.plumMid,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              height: 1.15,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: TracklyColors.rosePill,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildFilterTab('Weekly', TimeFilter.weekly),
              _buildFilterTab('Monthly', TimeFilter.monthly),
              _buildFilterTab('All\ntime', TimeFilter.allTime),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFilterTab(String label, TimeFilter filter) {
    final bool isSelected = _selectedFilter == filter;
    return GestureDetector(
      onTap: () => _onFilterChanged(filter),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? TracklyColors.plumDeep : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isSelected ? Colors.white : TracklyColors.plumMid,
            fontSize: 10.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            height: 1.1,
          ),
        ),
      ),
    );
  }

  Widget _buildTopSummaryRow() {
    final expenseProgress = _totalIncome > 0
        ? (_totalExpenses / _totalIncome).clamp(0.0, 1.0)
        : (_totalExpenses > 0 ? 1.0 : 0.0);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 25,
            child: _CardContainer(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Avg.\nWeekly',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: TracklyColors.textMuted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _formatWhole(_avgWeekly),
                      style: const TextStyle(
                        color: TracklyColors.plumDark,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'EGP / wk',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: TracklyColors.textMuted,
                      fontSize: 10.5,
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(height: 12),
                  Row(
                    children: const [
                      Icon(
                        Icons.trending_up_rounded,
                        size: 13,
                        color: TracklyColors.plumMid,
                      ),
                      SizedBox(width: 2),
                      Flexible(
                        child: Text(
                          'Live',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: TracklyColors.plumMid,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 40,
            child: InkWell(
              onTap: () => Navigator.pushNamed(
                context,
                '/history',
              ).then((_) => _loadStats()),
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDF5FA),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: TracklyColors.roseSoft),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        Flexible(
                          child: Text(
                            'Total Expenses',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: TracklyColors.plumDark,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.account_balance_wallet_outlined,
                          size: 16,
                          color: TracklyColors.plumMid,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _formatWhole(_totalExpenses),
                        style: const TextStyle(
                          color: TracklyColors.plumDark,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'EGP • $_txCount Tx',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: TracklyColors.textMuted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    const SizedBox(height: 10),
                    const Text(
                      'Budget Share',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: TracklyColors.textMuted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: expenseProgress,
                        minHeight: 5,
                        backgroundColor: TracklyColors.roseSoft,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          TracklyColors.plumMid,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 35,
            child: _CardContainer(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      Flexible(
                        child: Text(
                          'Total Income',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: TracklyColors.textMuted,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.show_chart_rounded,
                        size: 16,
                        color: TracklyColors.plumMid,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _formatWhole(_totalIncome),
                      style: const TextStyle(
                        color: TracklyColors.plumDark,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'EGP',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: TracklyColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(height: 12),
                  Row(
                    children: const [
                      Icon(
                        Icons.trending_up_rounded,
                        size: 13,
                        color: TracklyColors.plumMid,
                      ),
                      SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          'Recorded',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: TracklyColors.plumMid,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNetSavingsCard() {
    final netVal = _totalIncome - _totalExpenses;

    return _CardContainer(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: TracklyColors.rosePill,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.account_balance_rounded,
                  color: TracklyColors.plumMid,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Net Period Savings',
                    style: TextStyle(
                      color: TracklyColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${netVal >= 0 ? "+" : ""}${_formatWhole(netVal)} EGP',
                    style: TextStyle(
                      color: netVal >= 0
                          ? const Color(0xFF1E8E54)
                          : const Color(0xFFC62828),
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: TracklyColors.roseSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Net Ledger',
              style: TextStyle(
                color: TracklyColors.plumMid,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiddleGrid() {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 50,
            child: _CardContainer(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Flexible(
                        child: Text(
                          'Top Category',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: TracklyColors.plumDark,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: TracklyColors.rosePill,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _topCategory,
                          style: const TextStyle(
                            color: TracklyColors.plumMid,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: SizedBox(
                      width: 112,
                      height: 112,
                      child: CustomPaint(
                        painter: _TopCategoryDonutPainter(
                          ratio: _topCategoryRatio,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _topCategoryPctStr,
                              style: const TextStyle(
                                color: TracklyColors.plumDark,
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              _topCategory,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: TracklyColors.textMuted,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 50,
            child: InkWell(
              onTap: () => Navigator.pushNamed(
                context,
                '/debts',
              ).then((_) => _loadStats()),
              borderRadius: BorderRadius.circular(18),
              child: _CardContainer(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pending Clearance',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: TracklyColors.plumDark,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${_formatWhole(_pendingTotal)} EGP',
                      style: const TextStyle(
                        color: TracklyColors.plumMid,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Upcoming debts &\nopen bills',
                      style: const TextStyle(
                        color: TracklyColors.textMuted,
                        fontSize: 12,
                        height: 1.25,
                      ),
                    ),
                    const Spacer(),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: TracklyColors.rosePill,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            size: 15,
                            color: TracklyColors.plumMid,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '$_pendingCount active item${_pendingCount == 1 ? '' : 's'}',
                              style: const TextStyle(
                                color: TracklyColors.plumDark,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                height: 1.2,
                              ),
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
        ],
      ),
    );
  }

  Widget _buildExpenseDistributionCard() {
    final total = _normalSpent + _weekendSpent + _holidaySpent;
    final normalPct = total > 0
        ? '${((_normalSpent / total) * 100).toStringAsFixed(0)}%'
        : '0%';
    final weekendPct = total > 0
        ? '${((_weekendSpent / total) * 100).toStringAsFixed(0)}%'
        : '0%';
    final holidayPct = total > 0
        ? '${((_holidaySpent / total) * 100).toStringAsFixed(0)}%'
        : '0%';

    return _CardContainer(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Flexible(
                child: Text(
                  'Expense Distribution',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: TracklyColors.plumDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              SizedBox(width: 8),
              CircleAvatar(radius: 4.5, backgroundColor: TracklyColors.plumMid),
              SizedBox(width: 5),
              Text(
                'Live Breakdown',
                style: TextStyle(
                  color: TracklyColors.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          const Text(
            'Spending by weekday, weekend, and holiday',
            style: TextStyle(color: TracklyColors.textMuted, fontSize: 12.5),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            decoration: BoxDecoration(
              color: TracklyColors.rosePill.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: TracklyColors.roseSoft),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _VerticalColumnBarItem(
                  amount: _formatWhole(_normalSpent),
                  barColor: TracklyColors.taupeBar,
                  barHeight: 44,
                  label: 'Weekdays',
                  percent: normalPct,
                ),
                _VerticalColumnBarItem(
                  amount: _formatWhole(_weekendSpent),
                  barColor: TracklyColors.goldAccent,
                  barHeight: 48,
                  label: 'Weekends',
                  percent: weekendPct,
                ),
                _VerticalColumnBarItem(
                  amount: _formatWhole(_holidaySpent),
                  barColor: TracklyColors.plumMid,
                  barHeight: 40,
                  label: 'Holidays',
                  percent: holidayPct,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: TracklyColors.surfaceWhite,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: TracklyColors.roseSoft),
          boxShadow: [
            BoxShadow(
              color: TracklyColors.plumDark.withValues(alpha: 0.06),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _NavIconButton(
              icon: Icons.bar_chart_rounded,
              selected: _navIndex == 0,
              onTap: () => setState(() => _navIndex = 0),
            ),
            _NavIconButton(
              icon: Icons.home_outlined,
              selected: _navIndex == 1,
              onTap: () {
                setState(() => _navIndex = 1);
                Navigator.pushReplacementNamed(context, '/dashboard');
              },
            ),
            _NavIconButton(
              icon: Icons.person_outline_rounded,
              selected: _navIndex == 2,
              onTap: () {
                setState(() => _navIndex = 2);
                Navigator.pushReplacementNamed(context, '/profile');
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _VerticalColumnBarItem extends StatelessWidget {
  final String amount;
  final Color barColor;
  final double barHeight;
  final String label;
  final String percent;

  const _VerticalColumnBarItem({
    required this.amount,
    required this.barColor,
    required this.barHeight,
    required this.label,
    required this.percent,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            amount,
            style: const TextStyle(
              color: TracklyColors.plumDark,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: 48,
          height: barHeight,
          decoration: BoxDecoration(
            color: barColor,
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(
            color: TracklyColors.plumDark,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          percent,
          style: const TextStyle(
            color: TracklyColors.textMuted,
            fontSize: 11.5,
          ),
        ),
      ],
    );
  }
}

class _NavIconButton extends StatelessWidget {
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _NavIconButton({
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: selected ? TracklyColors.roseChipActive : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(
          icon,
          size: 22,
          color: selected ? TracklyColors.plumMid : TracklyColors.textMuted,
        ),
      ),
    );
  }
}

class _CardContainer extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _CardContainer({
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: TracklyColors.surfaceWhite,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: TracklyColors.roseSoft),
        boxShadow: [
          BoxShadow(
            color: TracklyColors.plumDark.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _TopCategoryDonutPainter extends CustomPainter {
  final double ratio;

  const _TopCategoryDonutPainter({required this.ratio});

  @override
  void paint(Canvas canvas, Size size) {
    final effectiveRatio = ratio <= 0 ? 0.05 : ratio;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 14) / 2;

    paint.color = TracklyColors.plumMid;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      0,
      effectiveRatio * 6.28,
      false,
      paint,
    );

    paint.color = TracklyColors.rosePill;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      effectiveRatio * 6.28,
      (1 - effectiveRatio) * 6.28,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _TopCategoryDonutPainter oldDelegate) =>
      oldDelegate.ratio != ratio;
}

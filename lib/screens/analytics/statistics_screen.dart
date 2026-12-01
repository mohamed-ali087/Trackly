import 'package:flutter/material.dart';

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

  final Map<TimeFilter, _PeriodStats> _statsByFilter = {
    TimeFilter.weekly: const _PeriodStats(
      periodLabel: 'Week\n48',
      avgWeekly: '3,250',
      avgDelta: '-4.2%',
      totalExpensesMain: '3,250',
      totalExpensesCents: '.00',
      txCount: 11,
      expenseProgress: 0.45,
      totalIncome: '7,000',
      incomeDelta: '+8.4%',
      donutPercent: '38%',
      donutLabel: 'Food',
      topCategoryBadge: 'Food',
      donutRatio: 0.38,
      pendingTotal: '4,300 EGP',
      pendingSubtitle: 'Upcoming recurring\nexpenses',
      pendingNote: '3 payments due\nthis week',
      normalAmount: '1,400',
      normalPercent: '40%',
      weekendAmount: '1,150',
      weekendPercent: '35%',
      holidayAmount: '700',
      holidayPercent: '25%',
    ),
    TimeFilter.monthly: const _PeriodStats(
      periodLabel: 'Nov\n2024',
      avgWeekly: '3,250',
      avgDelta: '-4.2%',
      totalExpensesMain: '13,680',
      totalExpensesCents: '.00',
      txCount: 42,
      expenseProgress: 0.56,
      totalIncome: '28,000',
      incomeDelta: '+10.2%',
      donutPercent: '38%',
      donutLabel: 'Food',
      topCategoryBadge: 'Food',
      donutRatio: 0.38,
      pendingTotal: '4,300 EGP',
      pendingSubtitle: 'Upcoming recurring\nexpenses',
      pendingNote: '3 payments due\nthis week',
      normalAmount: '5,400',
      normalPercent: '40%',
      weekendAmount: '4,800',
      weekendPercent: '35%',
      holidayAmount: '3,480',
      holidayPercent: '25%',
    ),
    TimeFilter.allTime: const _PeriodStats(
      periodLabel: 'All\nTime',
      avgWeekly: '3,120',
      avgDelta: '-2.8%',
      totalExpensesMain: '64,900',
      totalExpensesCents: '.00',
      txCount: 198,
      expenseProgress: 0.68,
      totalIncome: '142,000',
      incomeDelta: '+12.5%',
      donutPercent: '38%',
      donutLabel: 'Food',
      topCategoryBadge: 'Food',
      donutRatio: 0.38,
      pendingTotal: '4,300 EGP',
      pendingSubtitle: 'Upcoming recurring\nexpenses',
      pendingNote: '3 payments due\nthis week',
      normalAmount: '25,960',
      normalPercent: '40%',
      weekendAmount: '22,715',
      weekendPercent: '35%',
      holidayAmount: '16,225',
      holidayPercent: '25%',
    ),
  };

  @override
  Widget build(BuildContext context) {
    final stats = _statsByFilter[_selectedFilter]!;

    return Scaffold(
      backgroundColor: TracklyColors.bgCanvas,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopAppBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildAnalyticsHeader(stats.periodLabel),
                    const SizedBox(height: 14),
                    _buildTopSummaryRow(stats),
                    const SizedBox(height: 14),
                    _buildNetSavingsCard(stats),
                    const SizedBox(height: 14),
                    _buildMiddleGrid(stats),
                    const SizedBox(height: 14),
                    _buildExpenseDistributionCard(stats),
                  ],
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
                  errorBuilder: (_, __, ___) => const Icon(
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
              Navigator.pushNamed(context, '/debts');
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
        Flexible(
          child: const Text(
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
      onTap: () => setState(() => _selectedFilter = filter),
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

  Widget _buildTopSummaryRow(_PeriodStats stats) {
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
                      stats.avgWeekly,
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
                    children: [
                      const Icon(
                        Icons.trending_down_rounded,
                        size: 13,
                        color: TracklyColors.plumMid,
                      ),
                      const SizedBox(width: 2),
                      Flexible(
                        child: Text(
                          stats.avgDelta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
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
              onTap: () => Navigator.pushNamed(context, '/history'),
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
                      child: RichText(
                        text: TextSpan(
                          style: const TextStyle(fontFamily: 'Roboto'),
                          children: [
                            TextSpan(
                              text: stats.totalExpensesMain,
                              style: const TextStyle(
                                color: TracklyColors.plumDark,
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            TextSpan(
                              text: stats.totalExpensesCents,
                              style: const TextStyle(
                                color: TracklyColors.textMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'EGP • ${stats.txCount}',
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
                      'Transactions',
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
                        value: stats.expenseProgress,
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
                      stats.totalIncome,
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
                    children: [
                      const Icon(
                        Icons.trending_up_rounded,
                        size: 13,
                        color: TracklyColors.plumMid,
                      ),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          stats.incomeDelta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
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

  Widget _buildNetSavingsCard(_PeriodStats stats) {
    final incomeVal = double.tryParse(stats.totalIncome.replaceAll(',', '')) ?? 0.0;
    final expenseVal = double.tryParse(stats.totalExpensesMain.replaceAll(',', '')) ?? 0.0;
    final netVal = incomeVal - expenseVal;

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
                child: const Icon(Icons.account_balance_rounded, color: TracklyColors.plumMid, size: 22),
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
                    '${netVal >= 0 ? "+" : ""}${netVal.toStringAsFixed(0)} EGP',
                    style: TextStyle(
                      color: netVal >= 0 ? const Color(0xFF1E8E54) : const Color(0xFFC62828),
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
              'Logical Balance',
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

  Widget _buildMiddleGrid(_PeriodStats stats) {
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
                      Flexible(
                        child: const Text(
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
                          stats.topCategoryBadge,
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
                          ratio: stats.donutRatio,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              stats.donutPercent,
                              style: const TextStyle(
                                color: TracklyColors.plumDark,
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              stats.donutLabel,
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
              onTap: () => Navigator.pushNamed(context, '/debts'),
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
                      stats.pendingTotal,
                      style: const TextStyle(
                        color: TracklyColors.plumMid,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      stats.pendingSubtitle,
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
                              stats.pendingNote,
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

  Widget _buildExpenseDistributionCard(_PeriodStats stats) {
    return _CardContainer(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Flexible(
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
              const SizedBox(width: 8),
              const CircleAvatar(
                radius: 4.5,
                backgroundColor: TracklyColors.plumMid,
              ),
              const SizedBox(width: 5),
              const Text(
                'Peak',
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
            'Daily behavior & frequency impact',
            style: TextStyle(
              color: TracklyColors.textMuted,
              fontSize: 12.5,
            ),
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
                  amount: stats.normalAmount,
                  barColor: TracklyColors.taupeBar,
                  barHeight: 44,
                  label: 'Normal',
                  percent: stats.normalPercent,
                ),
                _VerticalColumnBarItem(
                  amount: stats.weekendAmount,
                  barColor: TracklyColors.goldAccent,
                  barHeight: 48,
                  label: 'Weekends',
                  percent: stats.weekendPercent,
                ),
                _VerticalColumnBarItem(
                  amount: stats.holidayAmount,
                  barColor: TracklyColors.plumDeep,
                  barHeight: 44,
                  label: 'Holidays',
                  percent: stats.holidayPercent,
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
            color: TracklyColors.plumDark.withOpacity(0.04),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _PeriodStats {
  final String periodLabel;
  final String avgWeekly;
  final String avgDelta;
  final String totalExpensesMain;
  final String totalExpensesCents;
  final int txCount;
  final double expenseProgress;
  final String totalIncome;
  final String incomeDelta;
  final String donutPercent;
  final String donutLabel;
  final String topCategoryBadge;
  final double donutRatio;
  final String pendingTotal;
  final String pendingSubtitle;
  final String pendingNote;
  final String normalAmount;
  final String normalPercent;
  final String weekendAmount;
  final String weekendPercent;
  final String holidayAmount;
  final String holidayPercent;

  const _PeriodStats({
    required this.periodLabel,
    required this.avgWeekly,
    required this.avgDelta,
    required this.totalExpensesMain,
    required this.totalExpensesCents,
    required this.txCount,
    required this.expenseProgress,
    required this.totalIncome,
    required this.incomeDelta,
    required this.donutPercent,
    required this.donutLabel,
    required this.topCategoryBadge,
    required this.donutRatio,
    required this.pendingTotal,
    required this.pendingSubtitle,
    required this.pendingNote,
    required this.normalAmount,
    required this.normalPercent,
    required this.weekendAmount,
    required this.weekendPercent,
    required this.holidayAmount,
    required this.holidayPercent,
  });
}

class _TopCategoryDonutPainter extends CustomPainter {
  final double ratio;

  const _TopCategoryDonutPainter({required this.ratio});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 14) / 2;

    paint.color = TracklyColors.plumMid;
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), 0, ratio * 6.28, false, paint);

    paint.color = TracklyColors.goldAccent;
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), ratio * 6.28, (1 - ratio) * 6.28, false, paint);
  }

  @override
  bool shouldRepaint(covariant _TopCategoryDonutPainter oldDelegate) => oldDelegate.ratio != ratio;
}
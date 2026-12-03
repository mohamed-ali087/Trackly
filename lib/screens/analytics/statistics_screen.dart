import 'dart:math' as math;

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
  int _categorySliceIndex = 0;
  bool _appliedInitialArgs = false;
  int _navIndex = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_appliedInitialArgs) return;
    _appliedInitialArgs = true;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map) {
      final rawTab = (args['initialTab'] ?? args['tab'] ?? args['period'] ?? '')
          .toString()
          .toLowerCase();
      if (rawTab.contains('week')) {
        _selectedFilter = TimeFilter.weekly;
      } else if (rawTab.contains('month')) {
        _selectedFilter = TimeFilter.monthly;
      } else if (rawTab.contains('all')) {
        _selectedFilter = TimeFilter.allTime;
      }
    }
  }

  final Map<TimeFilter, _PeriodStats> _statsByFilter = {
    TimeFilter.weekly: _PeriodStats(
      periodLabel: 'Week 48',
      avgWeekly: '3,250',
      avgDelta: '-4.2%',
      totalExpensesMain: '3,250',
      totalExpensesCents: '.00',
      txCount: 11,
      expenseProgress: 0.45,
      totalIncome: '7,000',
      incomeDelta: '+8.4%',
      categories: const [
        _CategorySlice(
          name: 'Food',
          ratio: 0.38,
          amountLabel: '1,235 EGP',
          color: TracklyColors.plumMid,
        ),
        _CategorySlice(
          name: 'Transport',
          ratio: 0.27,
          amountLabel: '878 EGP',
          color: TracklyColors.goldAccent,
        ),
        _CategorySlice(
          name: 'Bills',
          ratio: 0.20,
          amountLabel: '650 EGP',
          color: TracklyColors.plumDeep,
        ),
      ],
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
    TimeFilter.monthly: _PeriodStats(
      periodLabel: 'Nov 2024',
      avgWeekly: '3,250',
      avgDelta: '-4.2%',
      totalExpensesMain: '13,680',
      totalExpensesCents: '.00',
      txCount: 42,
      expenseProgress: 0.56,
      totalIncome: '28,000',
      incomeDelta: '+10.2%',
      categories: const [
        _CategorySlice(
          name: 'Food',
          ratio: 0.42,
          amountLabel: '5,746 EGP',
          color: TracklyColors.plumMid,
        ),
        _CategorySlice(
          name: 'Bills',
          ratio: 0.29,
          amountLabel: '3,967 EGP',
          color: TracklyColors.plumDeep,
        ),
        _CategorySlice(
          name: 'Shopping',
          ratio: 0.18,
          amountLabel: '2,462 EGP',
          color: TracklyColors.goldAccent,
        ),
      ],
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
    TimeFilter.allTime: _PeriodStats(
      periodLabel: 'All Time',
      avgWeekly: '3,120',
      avgDelta: '-2.8%',
      totalExpensesMain: '64,900',
      totalExpensesCents: '.00',
      txCount: 198,
      expenseProgress: 0.68,
      totalIncome: '142,000',
      incomeDelta: '+12.5%',
      categories: const [
        _CategorySlice(
          name: 'Food',
          ratio: 0.38,
          amountLabel: '24,662 EGP',
          color: TracklyColors.plumMid,
        ),
        _CategorySlice(
          name: 'Bills',
          ratio: 0.31,
          amountLabel: '20,119 EGP',
          color: TracklyColors.plumDeep,
        ),
        _CategorySlice(
          name: 'Transport',
          ratio: 0.19,
          amountLabel: '12,331 EGP',
          color: TracklyColors.goldAccent,
        ),
      ],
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

  void _selectFilter(TimeFilter filter) {
    setState(() {
      _selectedFilter = filter;
      _categorySliceIndex = 0;
    });
  }

  void _cycleCategorySlice(_PeriodStats stats) {
    if (stats.categories.isEmpty) return;
    setState(() {
      _categorySliceIndex = (_categorySliceIndex + 1) % stats.categories.length;
    });
  }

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
                padding: EdgeInsets.fromLTRB(
                  14,
                  14,
                  14,
                  widget.embedInShell ? 24 : 28,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
            mainAxisSize: MainAxisSize.min,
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
                  fontSize: 21,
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
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: TracklyColors.plumMid,
              size: 23,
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
        Expanded(
          child: Row(
            children: [
              const Flexible(
                child: Text(
                  'Analytics',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: TracklyColors.plumDark,
                    fontSize: 19.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: TracklyColors.rosePill,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  periodLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: TracklyColors.plumMid,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: TracklyColors.rosePill,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildFilterTab('Weekly', TimeFilter.weekly),
              _buildFilterTab('Monthly', TimeFilter.monthly),
              _buildFilterTab('All', TimeFilter.allTime),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFilterTab(String label, TimeFilter filter) {
    final bool isSelected = _selectedFilter == filter;
    return GestureDetector(
      onTap: () => _selectFilter(filter),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? TracklyColors.plumDeep : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            color: isSelected ? Colors.white : TracklyColors.plumMid,
            fontSize: 10.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildTopSummaryRow(_PeriodStats stats) {
    const double topCardHeight = 148;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 26,
          child: _CardContainer(
            height: topCardHeight,
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Avg. Weekly',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: TracklyColors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                  ],
                ),
                Row(
                  children: [
                    const Icon(
                      Icons.trending_down_rounded,
                      size: 13,
                      color: TracklyColors.plumMid,
                    ),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        stats.avgDelta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: TracklyColors.plumMid,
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
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 40,
          child: InkWell(
            onTap: () => Navigator.pushNamed(context, '/history'),
            borderRadius: BorderRadius.circular(18),
            child: _CardContainer(
              height: topCardHeight,
              padding: const EdgeInsets.all(11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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
                                  fontSize: 19.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              TextSpan(
                                text: stats.totalExpensesCents,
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
                      const SizedBox(height: 2),
                      Text(
                        'EGP • ${stats.txCount} tx',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: TracklyColors.textMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Transactions',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: TracklyColors.textMuted,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(end: stats.expenseProgress),
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOutCubic,
                          builder: (context, value, _) =>
                              LinearProgressIndicator(
                                value: value,
                                minHeight: 5,
                                backgroundColor: TracklyColors.roseSoft,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  TracklyColors.plumMid,
                                ),
                              ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 34,
          child: _CardContainer(
            height: topCardHeight,
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        stats.totalIncome,
                        style: const TextStyle(
                          color: TracklyColors.plumDark,
                          fontSize: 17.5,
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
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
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
                          fontWeight: FontWeight.w700,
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
    );
  }

  Widget _buildNetSavingsCard(_PeriodStats stats) {
    final incomeVal =
        double.tryParse(stats.totalIncome.replaceAll(',', '')) ?? 0.0;
    final expenseVal =
        double.tryParse(stats.totalExpensesMain.replaceAll(',', '')) ?? 0.0;
    final netVal = incomeVal - expenseVal;

    return _CardContainer(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: TracklyColors.rosePill,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.account_balance_rounded,
                  color: TracklyColors.plumMid,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Net Period Savings',
                    style: TextStyle(
                      color: TracklyColors.textMuted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${netVal >= 0 ? "+" : ""}${netVal.toStringAsFixed(0)} EGP',
                    style: TextStyle(
                      color: netVal >= 0
                          ? const Color(0xFF1E8E54)
                          : const Color(0xFFC62828),
                      fontSize: 17.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: TracklyColors.roseSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Logical Balance',
              style: TextStyle(
                color: TracklyColors.plumMid,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiddleGrid(_PeriodStats stats) {
    final safeIdx = _categorySliceIndex.clamp(0, stats.categories.length - 1);
    final activeSlice = stats.categories[safeIdx];
    final percentText = '${(activeSlice.ratio * 100).round()}%';
    const double middleCardHeight = 232;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 50,
          child: InkWell(
            onTap: () => _cycleCategorySlice(stats),
            borderRadius: BorderRadius.circular(18),
            child: _CardContainer(
              height: middleCardHeight,
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Top Category',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: TracklyColors.plumDark,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Center(
                    child: SizedBox(
                      width: 112,
                      height: 112,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(end: activeSlice.ratio),
                        duration: const Duration(milliseconds: 420),
                        curve: Curves.easeOutCubic,
                        builder: (context, animatedRatio, _) {
                          return Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: _TopCategoryDonutPainter(
                                    ratio: animatedRatio,
                                    activeColor: activeSlice.color,
                                  ),
                                ),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '${(animatedRatio * 100).round()}%',
                                    style: const TextStyle(
                                      color: TracklyColors.plumDark,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    activeSlice.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: TracklyColors.textMuted,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                  Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(stats.categories.length, (i) {
                          final isCurrent = i == safeIdx;
                          return GestureDetector(
                            onTap: () =>
                                setState(() => _categorySliceIndex = i),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: isCurrent ? 14 : 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: isCurrent
                                    ? TracklyColors.plumMid
                                    : TracklyColors.roseSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '$percentText • ${activeSlice.amountLabel}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: TracklyColors.textMuted,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 50,
          child: InkWell(
            onTap: () => Navigator.pushNamed(context, '/debts'),
            borderRadius: BorderRadius.circular(18),
            child: _CardContainer(
              height: middleCardHeight,
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pending Clearance',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: TracklyColors.plumDark,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        stats.pendingTotal,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: TracklyColors.plumMid,
                          fontSize: 17.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        stats.pendingSubtitle,
                        style: const TextStyle(
                          color: TracklyColors.textMuted,
                          fontSize: 11.5,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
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
                              fontSize: 11,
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
    );
  }

  Widget _buildExpenseDistributionCard(_PeriodStats stats) {
    return _CardContainer(
      padding: const EdgeInsets.all(15),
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
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              SizedBox(width: 8),
              CircleAvatar(radius: 4, backgroundColor: TracklyColors.plumMid),
              SizedBox(width: 4),
              Text(
                'Peak',
                style: TextStyle(
                  color: TracklyColors.textMuted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          const Text(
            'Daily behavior & frequency impact',
            style: TextStyle(color: TracklyColors.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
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
                  barHeight: 42,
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
                  barHeight: 42,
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

class _CardContainer extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double? height;

  const _CardContainer({
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: TracklyColors.surfaceWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: TracklyColors.roseSoft),
        boxShadow: [
          BoxShadow(
            color: TracklyColors.plumDark.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _TopCategoryDonutPainter extends CustomPainter {
  final double ratio;
  final Color activeColor;

  const _TopCategoryDonutPainter({
    required this.ratio,
    this.activeColor = TracklyColors.plumMid,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const double strokeWidth = 10.5;
    final double side = math.min(size.width, size.height);
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = (side - strokeWidth) / 2;
    if (radius <= 0) return;

    final rect = Rect.fromCircle(center: center, radius: radius);

    final bgPaint = Paint()
      ..color = TracklyColors.roseSoft
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final fgPaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, 0, 2 * math.pi, false, bgPaint);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * ratio.clamp(0.0, 1.0),
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _TopCategoryDonutPainter oldDelegate) {
    return oldDelegate.ratio != ratio || oldDelegate.activeColor != activeColor;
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
        Text(
          amount,
          style: const TextStyle(
            color: TracklyColors.plumDark,
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 7),
        Container(
          width: 34,
          height: barHeight,
          decoration: BoxDecoration(
            color: barColor,
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        const SizedBox(height: 7),
        Text(
          label,
          style: const TextStyle(
            color: TracklyColors.textMuted,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          percent,
          style: const TextStyle(
            color: TracklyColors.plumDark,
            fontSize: 11,
            fontWeight: FontWeight.w700,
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
        duration: const Duration(milliseconds: 180),
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: selected ? TracklyColors.roseChipActive : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 23,
          color: selected ? TracklyColors.plumDeep : TracklyColors.textMuted,
        ),
      ),
    );
  }
}

class _CategorySlice {
  final String name;
  final double ratio;
  final String amountLabel;
  final Color color;

  const _CategorySlice({
    required this.name,
    required this.ratio,
    required this.amountLabel,
    required this.color,
  });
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
  final List<_CategorySlice> categories;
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
    required this.categories,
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

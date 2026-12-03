import 'package:flutter/material.dart';

class TracklyColors {
  static const Color plumDark = Color(0xFF3A0D2C);
  static const Color plumDeep = Color(0xFF5A153E);
  static const Color plumMid = Color(0xFF6A1B4D);
  static const Color roseSoft = Color(0xFFF3E6EF);
  static const Color rosePill = Color(0xFFF9ECF5);
  static const Color goldAccent = Color(0xFFC6A24B);
  static const Color bgCanvas = Color(0xFFFCF7FA);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color textMuted = Color(0xFF7D6B77);
  static const Color greenText = Color(0xFF1F8A4C);
  static const Color greenSoft = Color(0xFFE3F4E8);
  static const Color dangerText = Color(0xFFD94343);
  static const Color dangerSoft = Color(0xFFFCE6E6);
  static const Color amberTint = Color(0xFFFBF0DC);
  static const Color amberIcon = Color(0xFFD29B2B);
  static const Color purpleTint = Color(0xFFEDE5F8);
  static const Color purpleIcon = Color(0xFF6F3EB8);
}

class TransactionHistoryScreen extends StatefulWidget {
  final bool embedInShell;

  const TransactionHistoryScreen({super.key, this.embedInShell = false});

  @override
  State<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  String _selectedType = 'All'; // All | Expense | Income

  static const List<_TransactionGroup> _groups = [
    _TransactionGroup(
      headerLabel: 'Today',
      summaryText: '-985 EGP',
      isPositiveSummary: false,
      items: [
        _TransactionItem(
          title: 'Gourmet Supermarket',
          category: 'Shopping',
          time: '18:42',
          amountText: '-840',
          isPositive: false,
          icon: Icons.shopping_bag_outlined,
          iconBg: TracklyColors.rosePill,
          iconColor: TracklyColors.plumMid,
        ),
        _TransactionItem(
          title: 'Starbucks Coffee',
          category: 'Food',
          time: '08:30',
          amountText: '-145',
          isPositive: false,
          icon: Icons.coffee_outlined,
          iconBg: TracklyColors.amberTint,
          iconColor: TracklyColors.amberIcon,
        ),
      ],
    ),
    _TransactionGroup(
      headerLabel: 'Yesterday',
      summaryText: '-970 EGP',
      isPositiveSummary: false,
      items: [
        _TransactionItem(
          title: 'Electricity Bill',
          category: 'Bills',
          time: '14:10',
          amountText: '-650',
          isPositive: false,
          icon: Icons.bolt_rounded,
          iconBg: TracklyColors.amberTint,
          iconColor: TracklyColors.amberIcon,
        ),
        _TransactionItem(
          title: 'Fuel - TotalEnergies',
          category: 'Transport',
          time: '11:05',
          amountText: '-320',
          isPositive: false,
          icon: Icons.local_gas_station_outlined,
          iconBg: TracklyColors.dangerSoft,
          iconColor: TracklyColors.dangerText,
        ),
      ],
    ),
    _TransactionGroup(
      headerLabel: 'Nov 20, 2024',
      summaryText: '+27,550 EGP',
      isPositiveSummary: true,
      items: [
        _TransactionItem(
          title: 'Salary Deposit - Tech',
          category: 'Income',
          time: '09:15',
          amountText: '+28,000',
          isPositive: true,
          icon: Icons.south_west_rounded,
          iconBg: TracklyColors.greenSoft,
          iconColor: TracklyColors.greenText,
        ),
        _TransactionItem(
          title: 'Gym Club Membership',
          category: 'Health',
          time: '19:22',
          amountText: '-450',
          isPositive: false,
          icon: Icons.fitness_center_rounded,
          iconBg: TracklyColors.purpleTint,
          iconColor: TracklyColors.purpleIcon,
        ),
      ],
    ),
    _TransactionGroup(
      headerLabel: 'Nov 18, 2024',
      summaryText: '-210 EGP',
      isPositiveSummary: false,
      items: [
        _TransactionItem(
          title: 'Uber Ride',
          category: 'Transport',
          time: '21:15',
          amountText: '-210',
          isPositive: false,
          icon: Icons.directions_car_outlined,
          iconBg: TracklyColors.rosePill,
          iconColor: TracklyColors.plumMid,
        ),
      ],
    ),
  ];

  List<_TransactionGroup> get _filteredGroups {
    if (_selectedType == 'All') return _groups;

    final wantPositive = _selectedType == 'Income';
    final result = <_TransactionGroup>[];

    for (final group in _groups) {
      final matchingItems = group.items
          .where((item) => item.isPositive == wantPositive)
          .toList();
      if (matchingItems.isNotEmpty) {
        double sum = 0;
        for (final item in matchingItems) {
          final cleaned = item.amountText.replaceAll(',', '');
          sum += double.tryParse(cleaned) ?? 0;
        }
        final formattedSum = sum >= 0
            ? '+${sum.toStringAsFixed(0)} EGP'
            : '${sum.toStringAsFixed(0)} EGP';
        result.add(
          _TransactionGroup(
            headerLabel: group.headerLabel,
            summaryText: formattedSum,
            isPositiveSummary: sum >= 0,
            items: matchingItems,
          ),
        );
      }
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final visibleGroups = _filteredGroups;

    return Scaffold(
      backgroundColor: TracklyColors.bgCanvas,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(context),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Transaction History',
                              style: TextStyle(
                                color: TracklyColors.plumDark,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'All recorded income & expenses',
                              style: TextStyle(
                                color: TracklyColors.textMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _buildFilterChips(),
                          ],
                        ),
                      ),
                      Expanded(
                        child: visibleGroups.isEmpty
                            ? const Center(
                                child: Text(
                                  'No transactions in this filter',
                                  style: TextStyle(
                                    color: TracklyColors.textMuted,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  6,
                                  16,
                                  24,
                                ),
                                itemCount: visibleGroups.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 16),
                                itemBuilder: (context, index) {
                                  return _buildGroupSection(
                                    visibleGroups[index],
                                  );
                                },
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
    );
  }

  Widget _buildTopBar(BuildContext context) {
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
                    color: TracklyColors.rosePill,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.chevron_left_rounded,
                    size: 24,
                    color: TracklyColors.plumDark,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 24,
                height: 24,
                child: Image.asset(
                  'assets/icons/Trackly Trans.png',
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.trending_up_rounded,
                    color: TracklyColors.plumMid,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Text(
                'Trackly',
                style: TextStyle(
                  color: TracklyColors.plumMid,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: TracklyColors.rosePill,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Ledger',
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

  Widget _buildFilterChips() {
    const filters = ['All', 'Expense', 'Income'];
    return Row(
      children: filters.map((type) {
        final isSelected = _selectedType == type;
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: GestureDetector(
            onTap: () => setState(() => _selectedType = type),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: isSelected
                    ? TracklyColors.plumDeep
                    : TracklyColors.surfaceWhite,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? TracklyColors.plumDeep
                      : TracklyColors.roseSoft,
                ),
              ),
              child: Text(
                type,
                style: TextStyle(
                  color: isSelected ? Colors.white : TracklyColors.plumDark,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildGroupSection(_TransactionGroup group) {
    final summaryColor = group.isPositiveSummary
        ? TracklyColors.greenText
        : TracklyColors.textMuted;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                group.headerLabel,
                style: const TextStyle(
                  color: TracklyColors.plumDark,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                group.summaryText,
                style: TextStyle(
                  color: summaryColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Container(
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
          child: Column(
            children: List.generate(group.items.length, (i) {
              final item = group.items[i];
              final isLast = i == group.items.length - 1;
              return Column(
                children: [
                  _buildTransactionRow(item),
                  if (!isLast)
                    const Divider(
                      height: 1,
                      thickness: 1,
                      indent: 68,
                      endIndent: 14,
                      color: TracklyColors.roseSoft,
                    ),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildTransactionRow(_TransactionItem item) {
    final amountColor = item.isPositive
        ? TracklyColors.greenText
        : TracklyColors.plumDark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: item.iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(item.icon, size: 20, color: item.iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: TracklyColors.plumDark,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: TracklyColors.rosePill,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        item.category,
                        style: const TextStyle(
                          color: TracklyColors.plumMid,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      item.time,
                      style: const TextStyle(
                        color: TracklyColors.textMuted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${item.amountText} EGP',
            style: TextStyle(
              color: amountColor,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionGroup {
  final String headerLabel;
  final String summaryText;
  final bool isPositiveSummary;
  final List<_TransactionItem> items;

  const _TransactionGroup({
    required this.headerLabel,
    required this.summaryText,
    required this.isPositiveSummary,
    required this.items,
  });
}

class _TransactionItem {
  final String title;
  final String category;
  final String time;
  final String amountText;
  final bool isPositive;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;

  const _TransactionItem({
    required this.title,
    required this.category,
    required this.time,
    required this.amountText,
    required this.isPositive,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
  });
}

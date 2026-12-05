import 'package:flutter/material.dart';

class DashboardScreen extends StatefulWidget {
  final bool embedInShell;

  const DashboardScreen({super.key, this.embedInShell = false});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _hideBalance = false;
  int _selectedNavIndex = 1;

  static const Color _bgColor = Color(0xFFFCF7F9);
  static const Color _primaryPlum = Color(0xFF4D0A33);
  static const Color _accentPlum = Color(0xFF6B1D4C);
  static const Color _darkText = Color(0xFF331126);
  static const Color _mutedText = Color(0xFF7D6372);
  static const Color _softPink = Color(0xFFF9E6F0);

  final List<_ActivityItem> _recentActivities = const [
    _ActivityItem(
      name: 'Supermarket Grocery',
      amount: 450.00,
      isIncome: false,
      category: 'Groceries',
      txType: 'Card',
      timeLabel: 'Today, 11:30 AM',
      icon: Icons.shopping_cart_outlined,
      iconBg: _softPink,
      iconColor: _accentPlum,
    ),
    _ActivityItem(
      name: 'Freelance Payout',
      amount: 4200.00,
      isIncome: true,
      category: 'Income',
      txType: 'Transfer',
      timeLabel: 'Yesterday',
      icon: Icons.south_west_rounded,
      iconBg: Color(0xFFE7F6EE),
      iconColor: Color(0xFF1E8E54),
    ),
    _ActivityItem(
      name: 'Starbucks Coffee',
      amount: 95.00,
      isIncome: false,
      category: 'Food & Drink',
      txType: 'Cash',
      timeLabel: '24 Oct',
      icon: Icons.local_cafe_outlined,
      iconBg: _softPink,
      iconColor: _accentPlum,
    ),
  ];

  void _openAnalyticsWeekly() {
    Navigator.pushNamed(
      context,
      '/statistics',
      arguments: const {'initialTab': 'Weekly', 'period': 'weekly'},
    );
  }

  void _openHistory() {
    Navigator.pushNamed(
      context,
      '/history',
      arguments: _recentActivities
          .map(
            (item) => {
              'name': item.name,
              'amount': item.amount,
              'sign': item.isIncome ? '+' : '-',
              'category': item.category,
              'tx_type': item.txType,
              'time': item.timeLabel,
            },
          )
          .toList(),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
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
                              Navigator.pushNamed(context, '/debts');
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
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.trending_up_rounded,
                                color: _accentPlum,
                                size: 26,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Good morning,',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: _mutedText,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Omar Mansour',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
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
                              onPressed: _openHistory,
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
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    _hideBalance ? '••••••••' : '24,850.00',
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
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  Navigator.pushNamed(
                                    context,
                                    '/add-transaction',
                                  );
                                },
                                icon: const Icon(Icons.add_rounded, size: 20),
                                label: const Text(
                                  'Add Transaction',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _primaryPlum,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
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
                              value: '15,000',
                              subtitle: 'EGP Stashed',
                              icon: Icons.savings_rounded,
                              iconBg: const Color(0xFFFCF3DC),
                              iconColor: const Color(0xFFC59B27),
                              onTap: () {
                                Navigator.pushNamed(context, '/savings');
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _MiniStatCard(
                              title: 'Due Soon',
                              value: 'In 4 Days',
                              valueColor: const Color(0xFFC62828),
                              subtitle: 'Electricity',
                              icon: Icons.notifications_active_outlined,
                              iconBg: const Color(0xFFFDECEA),
                              iconColor: const Color(0xFFD32F2F),
                              onTap: () {
                                Navigator.pushNamed(context, '/debts');
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _MiniStatCard(
                              title: 'This Week',
                              value: '3,420',
                              subtitle: 'EGP Spent',
                              icon: Icons.payments_outlined,
                              iconBg: _softPink,
                              iconColor: _accentPlum,
                              onTap: _openAnalyticsWeekly,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Recent Activity Card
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
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                                  onTap: _openHistory,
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
                            for (
                              int i = 0;
                              i < _recentActivities.length;
                              i++
                            ) ...[
                              _ActivityTile(item: _recentActivities[i]),
                              if (i < _recentActivities.length - 1)
                                const Divider(
                                  height: 22,
                                  color: Color(0xFFF5EBF0),
                                ),
                            ],
                          ],
                        ),
                      ),
                    ],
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

class _ActivityItem {
  const _ActivityItem({
    required this.name,
    required this.amount,
    required this.isIncome,
    required this.category,
    required this.txType,
    required this.timeLabel,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
  });

  final String name;
  final double amount;
  final bool isIncome;
  final String category;
  final String txType;
  final String timeLabel;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;

  String get formattedAmount {
    final sign = isIncome ? '+' : '-';
    final fixed = amount.toStringAsFixed(2);
    final parts = fixed.split('.');
    final intPart = parts[0].replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
    return '$sign$intPart.${parts[1]}';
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
  const _ActivityTile({required this.item});

  final _ActivityItem item;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: item.iconBg, shape: BoxShape.circle),
          child: Icon(item.icon, color: item.iconColor, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF331126),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${item.category} • ${item.txType} • ${item.timeLabel}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF7D6372),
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
              item.formattedAmount,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: item.isIncome
                    ? const Color(0xFF1E8E54)
                    : const Color(0xFF331126),
              ),
            ),
            const Text(
              'EGP',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF7D6372),
              ),
            ),
          ],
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
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF5A143E) : Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 23,
            color: isSelected ? Colors.white : const Color(0xFF7D6372),
          ),
        ),
      ),
    );
  }
}

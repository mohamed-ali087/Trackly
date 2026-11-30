import 'package:flutter/material.dart';

class TransactionHistoryScreen extends StatelessWidget {
  const TransactionHistoryScreen({super.key});

  static const Color _bgColor = Color(0xFFFCF7F9);
  static const Color _plumDark = Color(0xFF3A0D2C);
  static const Color _plumDeep = Color(0xFF5A153E);
  static const Color _mutedText = Color(0xFF7D6372);
  static const Color _borderSoft = Color(0xFFF3E6EF);

  static const Color _roseTint = Color(0xFFF6E8F1);
  static const Color _amberTint = Color(0xFFFBF0DC);
  static const Color _amberIcon = Color(0xFFD29B2B);
  static const Color _coralTint = Color(0xFFFCE6E6);
  static const Color _coralIcon = Color(0xFFD94343);
  static const Color _greenTint = Color(0xFFE3F4E8);
  static const Color _greenText = Color(0xFF1F8A4C);
  static const Color _purpleTint = Color(0xFFEDE5F8);
  static const Color _purpleIcon = Color(0xFF6F3EB8);

  static const List<_TransactionGroup> _groups = [
    _TransactionGroup(
      headerLabel: 'Today',
      summaryText: '-985 EGP',
      isPositiveSummary: false,
      items: [
        _TransactionItem(
          title: 'Gourmet Supermarket',
          time: '18:42',
          amountText: '-840',
          isPositive: false,
          icon: Icons.shopping_bag_outlined,
          iconBg: _roseTint,
          iconColor: _plumDeep,
        ),
        _TransactionItem(
          title: 'Starbucks Coffee',
          time: '08:30',
          amountText: '-145',
          isPositive: false,
          icon: Icons.coffee_outlined,
          iconBg: _amberTint,
          iconColor: _amberIcon,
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
          time: '14:10',
          amountText: '-650',
          isPositive: false,
          icon: Icons.bolt_rounded,
          iconBg: _amberTint,
          iconColor: _amberIcon,
        ),
        _TransactionItem(
          title: 'Fuel - TotalEnergies',
          time: '11:05',
          amountText: '-320',
          isPositive: false,
          icon: Icons.local_gas_station_outlined,
          iconBg: _coralTint,
          iconColor: _coralIcon,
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
          time: '09:15',
          amountText: '+28,000',
          isPositive: true,
          icon: Icons.south_rounded,
          iconBg: _greenTint,
          iconColor: _greenText,
        ),
        _TransactionItem(
          title: 'Gym Club Membership',
          time: '19:22',
          amountText: '-450',
          isPositive: false,
          icon: Icons.swap_horiz_rounded,
          iconBg: _purpleTint,
          iconColor: _purpleIcon,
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
          time: '21:15',
          amountText: '-210',
          isPositive: false,
          icon: Icons.directions_car_outlined,
          iconBg: _roseTint,
          iconColor: _plumDeep,
        ),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 20, 6),
              child: IconButton(
                onPressed: () {
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  }
                },
                icon: const Icon(
                  Icons.chevron_left_rounded,
                  size: 30,
                  color: _plumDark,
                ),
                tooltip: 'Back',
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Transaction History',
                style: TextStyle(
                  color: _plumDark,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                itemCount: _groups.length,
                separatorBuilder: (_, _) => const SizedBox(height: 20),
                itemBuilder: (context, index) {
                  return _buildGroupSection(_groups[index]);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupSection(_TransactionGroup group) {
    final summaryColor = group.isPositiveSummary ? _greenText : _mutedText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              group.headerLabel,
              style: const TextStyle(
                color: _plumDark,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              group.summaryText,
              style: TextStyle(
                color: summaryColor,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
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

  Widget _buildTransactionRow(_TransactionItem item) {
    final amountColor = item.isPositive ? _greenText : _plumDark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: item.iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(
              item.icon,
              size: 22,
              color: item.iconColor,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: const TextStyle(
                    color: _plumDark,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.time,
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
            '${item.amountText} EGP',
            style: TextStyle(
              color: amountColor,
              fontSize: 14.5,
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
  final String time;
  final String amountText;
  final bool isPositive;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;

  const _TransactionItem({
    required this.title,
    required this.time,
    required this.amountText,
    required this.isPositive,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
  });
}

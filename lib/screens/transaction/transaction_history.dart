import 'package:flutter/material.dart';

import '../../models/transaction_model.dart';
import '../../services/database_service.dart';
import '../../utils/category_style.dart';
import '../../utils/egypt_time.dart';
import 'transaction_details_screen.dart';
import '../../utils/user_friendly_error.dart';

class TransactionHistoryScreen extends StatefulWidget {
  final bool embedInShell;

  const TransactionHistoryScreen({super.key, this.embedInShell = false});

  @override
  State<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  static const Color _bgColor = Color(0xFFFCF7F9);
  static const Color _plumDark = Color(0xFF3A0D2C);
  static const Color _plumDeep = Color(0xFF5A153E);
  static const Color _mutedText = Color(0xFF7D6372);
  static const Color _borderSoft = Color(0xFFF3E6EF);

  static const Color _roseTint = Color(0xFFF6E8F1);
  static const Color _openingTint = Color(0xFFEDE4F2);
  static const Color _greenTint = Color(0xFFE7F6EE);
  static const Color _greenText = Color(0xFF1F8A4C);

  String _selectedFilter = 'All'; // All | Expense | Income
  List<TransactionModel> _transactions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    try {
      final list = await DatabaseService.getTransactions(limit: 100);
      // Descending sort: newest to oldest
      list.sort((a, b) => _displayTime(b).compareTo(_displayTime(a)));
      if (mounted) {
        setState(() {
          _transactions = list;
          _isLoading = false;
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            userFriendlyErrorMessage(
              error,
              fallback: 'Could not load transactions. Please try again.',
            ),
          ),
        ),
      );
    }
  }

  List<TransactionModel> get _filteredTransactions {
    final base = _selectedFilter == 'Expense'
        ? _transactions.where((t) => t.flowDirection == 'outcome').toList()
        : (_selectedFilter == 'Income'
              ? _transactions.where((t) => t.flowDirection == 'income').toList()
              : List<TransactionModel>.from(_transactions));

    base.sort((a, b) => _displayTime(b).compareTo(_displayTime(a)));
    return base;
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
        _openingTint,
        _plumDeep,
      );
    }
    if (_isAddedFunds(tx)) {
      return const CategoryStyle(
        Icons.add_card_rounded,
        _greenTint,
        _greenText,
      );
    }
    return categoryStyleFor(
      tx.categoryName,
      merchant: tx.merchantName,
      isIncome: tx.flowDirection == 'income',
    );
  }

  String _resolveTitle(TransactionModel tx) {
    if (_isOpeningFunds(tx)) return 'Opening Balance';
    if (_isAddedFunds(tx)) return 'Funds Added';
    return _clean(tx.merchantName) ??
        _clean(tx.counterpartyName) ??
        _clean(tx.categoryName) ??
        'Transaction';
  }

  String _resolveCategory(TransactionModel tx) {
    if (_isOpeningFunds(tx)) return 'Account setup';
    if (_isAddedFunds(tx)) return 'Top-Up';
    return prettyCategory(tx.categoryName ?? 'General');
  }

  /// Opening / added-funds rows use the stored local clock digits;
  /// other transactions are shown in Egypt time.
  DateTime _displayTime(TransactionModel tx) => toEgyptTime(tx.occurredAt);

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
    if (_isOpeningFunds(tx)) return _plumDeep;
    if (_isAddedFunds(tx)) return _greenText;
    return _plumDeep;
  }

  String _groupLabelFor(DateTime value) {
    final dt = value; // already Egypt wall-clock time
    final now = egyptNow();
    final todayStart = DateTime(now.year, now.month, now.day);
    final txDayStart = DateTime(dt.year, dt.month, dt.day);
    final diffDays = todayStart.difference(txDayStart).inDays;

    if (diffDays == 0) return 'Today';
    if (diffDays == 1) return 'Yesterday';
    if (diffDays > 1 && diffDays < 7) return 'This Week';
    if (dt.year == now.year && dt.month == now.month) return 'This Month';

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.year}';
  }

  String _formatDateTime(DateTime value) {
    final dt = value; // already Egypt wall-clock time
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day/$month/${dt.year} • $hour:$minute';
  }

  String _formatNumber(double amount) {
    final isWhole = amount == amount.roundToDouble();
    final raw = isWhole ? amount.toStringAsFixed(0) : amount.toStringAsFixed(2);
    return raw.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
  }

  Map<String, List<TransactionModel>> _groupTransactions(
    List<TransactionModel> items,
  ) {
    final Map<String, List<TransactionModel>> grouped = {};
    for (final tx in items) {
      final label = _groupLabelFor(_displayTime(tx));
      grouped.putIfAbsent(label, () => []).add(tx);
    }
    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final list = _filteredTransactions;
    final grouped = _groupTransactions(list);
    final groupKeys = grouped.keys.toList();

    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 20, 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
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
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _borderSoft),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(
                          Icons.arrow_downward_rounded,
                          size: 14,
                          color: _plumDeep,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Newest first',
                          style: TextStyle(
                            color: _plumDeep,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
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
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Wrap(
                spacing: 0,
                runSpacing: 4,
                children: ['All', 'Expense', 'Income'].map((type) {
                  final isSelected = _selectedFilter == type;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(type),
                      selected: isSelected,
                      onSelected: (_) => setState(() => _selectedFilter = type),
                      selectedColor: _plumDeep,
                      backgroundColor: Colors.white,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : _mutedText,
                        fontSize: 12.5,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                      side: BorderSide(
                        color: isSelected ? _plumDeep : _borderSoft,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      showCheckmark: false,
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : list.isEmpty
                  ? const Center(
                      child: Text(
                        'No transactions recorded yet.',
                        style: TextStyle(color: _mutedText, fontSize: 15),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadHistory,
                      color: _plumDeep,
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        itemCount: groupKeys.length,
                        itemBuilder: (context, groupIndex) {
                          final sectionTitle = groupKeys[groupIndex];
                          final sectionItems = grouped[sectionTitle]!;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (groupIndex > 0) const SizedBox(height: 18),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    sectionTitle,
                                    style: const TextStyle(
                                      color: _plumDark,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _roseTint,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '${sectionItems.length} tx',
                                      style: const TextStyle(
                                        color: _plumDeep,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              ...sectionItems.map((tx) {
                                final isIncome = tx.flowDirection == 'income';
                                final style = _styleFor(tx);
                                final name = _resolveTitle(tx);
                                final category = _resolveCategory(tx);
                                final dateTimeStr = _formatDateTime(
                                  _displayTime(tx),
                                );
                                final badge = _badgeFor(tx);
                                final badgeColor = _badgeColorFor(tx);

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            TransactionDetailsScreen(
                                              transaction: tx,
                                              displayTime: _displayTime(tx),
                                            ),
                                      ),
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(color: _borderSoft),
                                        boxShadow: [
                                          BoxShadow(
                                            color: _plumDeep.withValues(
                                              alpha: 0.03,
                                            ),
                                            blurRadius: 12,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Container(
                                            width: 44,
                                            height: 44,
                                            decoration: BoxDecoration(
                                              color: style.bg,
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              style.icon,
                                              color: style.fg,
                                              size: 20,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Flexible(
                                                      child: Text(
                                                        name,
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: _plumDark,
                                                          fontSize: 14.5,
                                                        ),
                                                      ),
                                                    ),
                                                    if (badge != null) ...[
                                                      const SizedBox(width: 6),
                                                      Container(
                                                        padding:
                                                            const EdgeInsets.symmetric(
                                                              horizontal: 6,
                                                              vertical: 2,
                                                            ),
                                                        decoration: BoxDecoration(
                                                          color: badgeColor
                                                              .withValues(
                                                                alpha: 0.10,
                                                              ),
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                6,
                                                              ),
                                                        ),
                                                        child: Text(
                                                          badge,
                                                          style: TextStyle(
                                                            fontSize: 9,
                                                            fontWeight:
                                                                FontWeight.w800,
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
                                                  alignment:
                                                      Alignment.centerLeft,
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 8,
                                                          vertical: 2,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: style.bg,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            8,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      category,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 10.5,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: style.fg,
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
                                                        dateTimeStr,
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: const TextStyle(
                                                          fontSize: 11,
                                                          color: Color(
                                                            0xFFA894A0,
                                                          ),
                                                          fontWeight:
                                                              FontWeight.w500,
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
                                            constraints: const BoxConstraints(
                                              maxWidth: 112,
                                            ),
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerRight,
                                              child: Text(
                                                '${isIncome ? '+' : '-'}${_formatNumber(tx.amount)} EGP',
                                                maxLines: 1,
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 14,
                                                  color: isIncome
                                                      ? _greenText
                                                      : _plumDark,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ],
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

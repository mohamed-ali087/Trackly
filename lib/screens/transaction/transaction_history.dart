import 'package:flutter/material.dart';

import '../../models/transaction_model.dart';
import '../../services/database_service.dart';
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
      final list = await DatabaseService.getTransactions(limit: 50);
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
    if (_selectedFilter == 'Expense') {
      return _transactions.where((t) => t.flowDirection == 'outcome').toList();
    } else if (_selectedFilter == 'Income') {
      return _transactions.where((t) => t.flowDirection == 'income').toList();
    }
    return _transactions;
  }

  @override
  Widget build(BuildContext context) {
    final list = _filteredTransactions;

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
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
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
            const SizedBox(height: 16),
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
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        itemCount: list.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final tx = list[index];
                          final isIncome = tx.flowDirection == 'income';
                          final title =
                              tx.merchantName ??
                              tx.counterpartyName ??
                              tx.categoryName ??
                              'Transaction';
                          final timeStr =
                              '${tx.occurredAt.hour.toString().padLeft(2, '0')}:${tx.occurredAt.minute.toString().padLeft(2, '0')}';

                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: _borderSoft),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: _roseTint,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    isIncome
                                        ? Icons.south_rounded
                                        : Icons.shopping_bag_outlined,
                                    color: _plumDeep,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        title,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: _plumDark,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${tx.occurredAt.day}/${tx.occurredAt.month}/${tx.occurredAt.year} $timeStr • ${tx.txType}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: _mutedText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '${isIncome ? '+' : '-'}${tx.amount.toStringAsFixed(2)} EGP',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14.5,
                                    color: isIncome ? _greenText : _plumDark,
                                  ),
                                ),
                              ],
                            ),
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

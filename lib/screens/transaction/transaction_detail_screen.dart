import 'package:flutter/material.dart';
import '../../services/database_service.dart';
import '../../utils/category_style.dart';
import '../../utils/user_friendly_error.dart';

class TransactionDetailScreen extends StatefulWidget {
  final int transactionId;

  const TransactionDetailScreen({
    super.key,
    required this.transactionId,
  });

  @override
  State<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  static const Color _bgColor = Color(0xFFFCF7F9);
  static const Color _primaryPlum = Color(0xFF6B1D4C);
  static const Color _darkText = Color(0xFF331126);
  static const Color _mutedText = Color(0xFF7D6372);
  static const Color _borderSoft = Color(0xFFF3E6EF);
  static const Color _goldAccent = Color(0xFFC6A24B);

  Map<String, dynamic>? _transactionData;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchTransactionDetails();
  }

  Future<void> _fetchTransactionDetails() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = await DatabaseService.getTransactionById(widget.transactionId);
      if (mounted) {
        setState(() {
          _transactionData = data;
          _isLoading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = userFriendlyErrorMessage(
            error,
            fallback: 'Failed to load transaction details. Please try again.',
          );
        });
      }
    }
  }

  String _formatDateTime(String rawDate) {
    try {
      final dt = DateTime.parse(rawDate).toLocal();
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      final day = dt.day.toString().padLeft(2, '0');
      final month = months[dt.month - 1];
      final year = dt.year;
      final hour = dt.hour.toString().padLeft(2, '0');
      final minute = dt.minute.toString().padLeft(2, '0');
      return '$day $month $year • $hour:$minute';
    } catch (_) {
      return rawDate;
    }
  }

  String _formatAmount(num amount) {
    final val = amount.toDouble();
    final isWhole = val == val.roundToDouble();
    final raw = isWhole ? val.toStringAsFixed(0) : val.toStringAsFixed(2);
    return raw.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: _darkText),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            }
          },
        ),
        title: const Text(
          'Transaction Details',
          style: TextStyle(
            color: _darkText,
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: _borderSoft),
        ),
      ),
      body: SafeArea(
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: _primaryPlum),
      );
    }

    if (_errorMessage != null || _transactionData == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 48,
                color: Colors.redAccent,
              ),
              const SizedBox(height: 12),
              Text(
                _errorMessage ?? 'Transaction not found.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _mutedText,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _fetchTransactionDetails,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryPlum,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final data = _transactionData!;
    final amount = (data['amount'] as num?) ?? 0;
    final txType = data['tx_type'] as String? ?? 'expense';
    final isIncome = txType == 'income' ||
        txType == 'debt_received' ||
        txType == 'savings_withdraw';

    final categoryName = data['categories']?['name'] as String? ?? 'General';
    final merchantName = data['merchants']?['name'] as String? ??
        (data['external_contacts']?['full_name'] as String? ??
            (data['counterparty_user'] != null
                ? '${data['counterparty_user']['first_name']} ${data['counterparty_user']['second_name']}'
                : null));

    final rawOccurredAt = data['occurred_at'] as String? ?? '';
    final formattedDate = _formatDateTime(rawOccurredAt);

    // Items and Products Extraction
    final itemsList = (data['transaction_items'] as List<dynamic>?) ?? [];
    String productName = 'N/A';
    int totalItemsCount = 1;

    if (itemsList.isNotEmpty) {
      final names = <String>[];
      int sumQty = 0;
      for (final item in itemsList) {
        final prodName = item['products']?['name'] as String?;
        if (prodName != null && prodName.trim().isNotEmpty) {
          names.add(prodName.trim());
        }
        final qty = (item['quantity'] as num?)?.toInt() ?? 1;
        sumQty += qty;
      }
      if (names.isNotEmpty) {
        productName = names.join(', ');
      }
      if (sumQty > 0) {
        totalItemsCount = sumQty;
      }
    } else {
      final note = (data['note'] as String?)?.trim();
      if (note != null && note.isNotEmpty) {
        productName = note;
      }
    }

    final style = categoryStyleFor(
      categoryName,
      merchant: merchantName,
      isIncome: isIncome,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Amount Header Card
          _buildAmountHeaderCard(
            amount: amount,
            isIncome: isIncome,
            txType: txType,
            style: style,
          ),
          const SizedBox(height: 20),

          const Text(
            'Transaction Information',
            style: TextStyle(
              color: _darkText,
              fontSize: 15,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 12),

          // Detail Fields Container (Strict Top-to-Bottom Order):
          // 1. Date
          // 2. Product Name
          // 3. Items Count
          // 4. Category
          // 5. Merchant Name
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _borderSoft),
              boxShadow: [
                BoxShadow(
                  color: _primaryPlum.withValues(alpha: 0.03),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              children: [
                // 1. Date
                _buildDetailTile(
                  icon: Icons.calendar_today_outlined,
                  label: 'Date',
                  value: formattedDate,
                  isFirst: true,
                ),
                const Divider(height: 1, thickness: 1, indent: 52, endIndent: 16, color: _borderSoft),

                // 2. Product Name
                _buildDetailTile(
                  icon: Icons.inventory_2_outlined,
                  label: 'Product Name',
                  value: productName,
                ),
                const Divider(height: 1, thickness: 1, indent: 52, endIndent: 16, color: _borderSoft),

                // 3. Items Count
                _buildDetailTile(
                  icon: Icons.format_list_numbered_rounded,
                  label: 'Items Count',
                  value: '$totalItemsCount ${totalItemsCount == 1 ? "item" : "items"}',
                ),
                const Divider(height: 1, thickness: 1, indent: 52, endIndent: 16, color: _borderSoft),

                // 4. Category
                _buildDetailTile(
                  icon: Icons.category_outlined,
                  label: 'Category',
                  value: prettyCategory(categoryName),
                  badgeWidget: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: style.bg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      prettyCategory(categoryName),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: style.fg,
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1, thickness: 1, indent: 52, endIndent: 16, color: _borderSoft),

                // 5. Merchant Name
                _buildDetailTile(
                  icon: Icons.storefront_outlined,
                  label: 'Merchant Name',
                  value: merchantName ?? 'N/A',
                  isLast: true,
                ),
              ],
            ),
          ),

          if (data['note'] != null &&
              (data['note'] as String).trim().isNotEmpty &&
              productName != data['note']) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _borderSoft),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Notes',
                    style: TextStyle(
                      color: _mutedText,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    (data['note'] as String).trim(),
                    style: const TextStyle(
                      color: _darkText,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAmountHeaderCard({
    required num amount,
    required bool isIncome,
    required String txType,
    required CategoryStyle style,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _borderSoft),
        boxShadow: [
          BoxShadow(
            color: _primaryPlum.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: style.bg,
              shape: BoxShape.circle,
            ),
            child: Icon(style.icon, size: 26, color: style.fg),
          ),
          const SizedBox(height: 12),
          const Text(
            'TRANSACTION AMOUNT',
            style: TextStyle(
              color: _mutedText,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${isIncome ? '+' : '-'}${_formatAmount(amount)}',
                style: TextStyle(
                  color: isIncome ? const Color(0xFF1E8E54) : _darkText,
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 6),
              const Text(
                'EGP',
                style: TextStyle(
                  color: _primaryPlum,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isIncome ? const Color(0xFFE7F6EE) : _bgColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 3.5,
                  backgroundColor: isIncome ? const Color(0xFF1E8E54) : _goldAccent,
                ),
                const SizedBox(width: 6),
                Text(
                  txType.replaceAll('_', ' ').toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isIncome ? const Color(0xFF1E8E54) : _mutedText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailTile({
    required IconData icon,
    required String label,
    required String value,
    Widget? badgeWidget,
    bool isFirst = false,
    bool isLast = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _bgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: _primaryPlum),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: _mutedText,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 2),
                badgeWidget ??
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _darkText,
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

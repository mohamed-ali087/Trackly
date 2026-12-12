import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/transaction_model.dart';
import '../../services/database_service.dart';
import '../../utils/category_style.dart';

/// Read-only details page for a single transaction (person / merchant / funds).
///
/// [displayTime] is the time already resolved by the history list, so the
/// list and this page always show the exact same date and time.
class TransactionDetailsScreen extends StatefulWidget {
  final TransactionModel transaction;
  final DateTime displayTime;

  const TransactionDetailsScreen({
    super.key,
    required this.transaction,
    required this.displayTime,
  });

  @override
  State<TransactionDetailsScreen> createState() =>
      _TransactionDetailsScreenState();
}

class _TransactionDetailsScreenState extends State<TransactionDetailsScreen> {
  String? _product;
  int? _count;
  String? _person;

  @override
  void initState() {
    super.initState();
    _loadExtras();
  }

  /// يجيب المنتج والعدد واسم الطرف التاني من الداتابيز لو ناقصين.
  Future<void> _loadExtras() async {
    final tx = widget.transaction as dynamic;
    int? id;
    for (final read in <num? Function()>[
      () => tx.transactionId as num?,
      () => tx.id as num?,
    ]) {
      try {
        id = read()?.toInt();
      } catch (_) {}
      if (id != null) break;
    }
    if (id == null) return;
    try {
      final extras = await DatabaseService.getTransactionExtras(id);
      if (!mounted) return;
      setState(() {
        _product = extras['product'] as String?;
        _count = extras['count'] as int?;
        _person = extras['person'] as String?;
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return _DetailsBody(
      transaction: widget.transaction,
      displayTime: widget.displayTime,
      extraProduct: _product,
      extraCount: _count,
      extraPerson: _person,
    );
  }
}

class _DetailsBody extends StatelessWidget {
  final TransactionModel transaction;
  final DateTime displayTime;
  final String? extraProduct;
  final int? extraCount;
  final String? extraPerson;

  const _DetailsBody({
    required this.transaction,
    required this.displayTime,
    this.extraProduct,
    this.extraCount,
    this.extraPerson,
  });

  static const Color _bgColor = Color(0xFFFCF7F9);
  static const Color _plumDark = Color(0xFF3A0D2C);
  static const Color _plumDeep = Color(0xFF5A153E);
  static const Color _plumMid = Color(0xFF6B1D4C);
  static const Color _mutedText = Color(0xFF7D6372);
  static const Color _hintText = Color(0xFFA894A0);
  static const Color _borderSoft = Color(0xFFF3E6EF);
  static const Color _rosePill = Color(0xFFF9ECF5);
  static const Color _greenText = Color(0xFF1F8A4C);
  static const Color _goldAccent = Color(0xFFC6A24B);

  static const _months = [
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

  // ---------------------------------------------------------------------------
  // Data helpers
  // ---------------------------------------------------------------------------
  TransactionModel get _tx => transaction;

  String? _clean(String? v) {
    final t = (v ?? '').trim();
    return t.isEmpty ? null : t;
  }

  String _norm(String? v) => (v ?? '').trim().toLowerCase();

  bool get _isOpening =>
      _tx.txType == 'income' &&
      (_norm(_tx.categoryName) == 'opening balance' ||
          _norm(_tx.note) == 'initial account balance');

  bool get _isAddedFunds =>
      _tx.txType == 'income' &&
      !_isOpening &&
      _norm(_tx.categoryName) == 'added funds';

  bool get _isIncome => _tx.flowDirection == 'income';

  String? get _resolvedPersonName =>
      _clean(_tx.counterpartyName) ?? _clean(extraPerson);

  String get _title {
    if (_isOpening) return 'Opening Balance';
    if (_isAddedFunds) return 'Funds Added';
    return _clean(_tx.merchantName) ??
        _resolvedPersonName ??
        _clean(_tx.categoryName) ??
        'Transaction';
  }

  String get _category {
    if (_isOpening) return 'Account setup';
    if (_isAddedFunds) return 'Top-Up';
    return prettyCategory(_tx.categoryName ?? 'General');
  }

  /// Person / Merchant / Funds / Other.
  ({String label, IconData icon}) get _kind {
    if (_isOpening || _isAddedFunds) {
      return (label: 'Funds', icon: Icons.account_balance_wallet_outlined);
    }
    if (_clean(_tx.merchantName) != null) {
      return (label: 'Merchant', icon: Icons.storefront_rounded);
    }
    if (_resolvedPersonName != null ||
        _tx.counterpartyUserId != null ||
        _tx.counterpartyContactId != null) {
      return (label: 'Person', icon: Icons.person_rounded);
    }
    return (label: 'Other', icon: Icons.receipt_long_rounded);
  }

  CategoryStyle get _style {
    if (_isOpening) {
      return const CategoryStyle(
        Icons.account_balance_wallet_outlined,
        Color(0xFFEDE4F2),
        _plumDeep,
      );
    }
    if (_isAddedFunds) {
      return const CategoryStyle(
        Icons.add_card_rounded,
        Color(0xFFE7F6EE),
        _greenText,
      );
    }
    return categoryStyleFor(
      _tx.categoryName,
      merchant: _tx.merchantName,
      isIncome: _isIncome,
    );
  }

  /// The note shown to the user. Auto-generated notes of fund rows are hidden.
  String? get _note {
    if (_isOpening) return null;
    final n = _clean(_tx.note);
    if (n == null) return null;
    if (_isAddedFunds && n.toLowerCase() == 'funds added') return null;
    return n;
  }

  /// Product / item name and quantity. They are read defensively because the
  /// model may not expose them yet; they simply show "—" when missing.
  T? _firstNonNull<T>(List<T? Function()> readers) {
    for (final read in readers) {
      try {
        final v = read();
        if (v != null) return v;
      } catch (_) {
        // field not present on the model
      }
    }
    return null;
  }

  String? get _items =>
      _clean(extraProduct) ??
      _clean(
        _firstNonNull<String>([
          () => (_tx as dynamic).productName as String?,
          () => (_tx as dynamic).product as String?,
        ]),
      );

  int? get _count =>
      extraCount ??
      _firstNonNull<int>([
        () => ((_tx as dynamic).itemQty as num?)?.toInt(),
        () => ((_tx as dynamic).itemCount as num?)?.toInt(),
        () => ((_tx as dynamic).itemsCount as num?)?.toInt(),
        () => ((_tx as dynamic).quantity as num?)?.toInt(),
      ]);

  String _two(int v) => v.toString().padLeft(2, '0');

  String get _dateText =>
      '${_two(displayTime.day)} ${_months[displayTime.month - 1]} ${displayTime.year}';

  String get _timeText {
    final h = displayTime.hour;
    final h12 = h % 12 == 0 ? 12 : h % 12;
    final suffix = h >= 12 ? 'PM' : 'AM';
    return '${_two(h12)}:${_two(displayTime.minute)} $suffix';
  }

  String get _amountText {
    final a = _tx.amount;
    final isWhole = a == a.roundToDouble();
    final raw = isWhole ? a.toStringAsFixed(0) : a.toStringAsFixed(2);
    final grouped = raw.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
    return '${_isIncome ? '+' : '-'}$grouped';
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final style = _style;
    final kind = _kind;

    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(context),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHero(style, kind),
                    const SizedBox(height: 16),
                    _buildInfoCard(style, kind),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 62,
                          child: _buildStatTile(
                            icon: Icons.shopping_bag_outlined,
                            label: 'ITEMS',
                            value: _items,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 38,
                          child: _buildStatTile(
                            icon: Icons.tag_rounded,
                            label: 'COUNT',
                            value: _count == null ? null : 'x$_count',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildNoteCard(context),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 20, 4),
      child: Row(
        children: [
          IconButton(
            onPressed: () {
              if (Navigator.canPop(context)) Navigator.pop(context);
            },
            icon: const Icon(
              Icons.chevron_left_rounded,
              size: 30,
              color: _plumDark,
            ),
            tooltip: 'Back',
          ),
          const SizedBox(width: 2),
          const Text(
            'Transaction Details',
            style: TextStyle(
              color: _plumDark,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHero(CategoryStyle style, ({String label, IconData icon}) kind) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_plumDark, _plumDeep, _plumMid],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: _plumDeep.withValues(alpha: 0.28),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: style.bg,
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.35),
                width: 3,
              ),
            ),
            child: Icon(style.icon, color: style.fg, size: 28),
          ),
          const SizedBox(height: 14),
          Text(
            _title,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  _amountText,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.8,
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'EGP',
                  style: TextStyle(
                    color: _goldAccent,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              if (kind.label != 'Other') _heroChip(kind.icon, kind.label),
              _heroChip(
                _isIncome ? Icons.south_west_rounded : Icons.north_east_rounded,
                _isIncome ? 'Income' : 'Expense',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(
    CategoryStyle style,
    ({String label, IconData icon}) kind,
  ) {
    final personName = _resolvedPersonName;
    final rows = <Widget>[
      _infoRow(
        icon: Icons.badge_outlined,
        label: 'Name',
        child: Text(_title, style: _valueStyle),
      ),
      if (personName != null)
        _infoRow(
          icon: Icons.person_outline_rounded,
          label: 'Trackly User / Person',
          child: Text(personName, style: _valueStyle),
        ),
      if (kind.label != 'Other')
        _infoRow(
          icon: kind.icon,
          label: 'Type',
          child: Text(kind.label, style: _valueStyle),
        ),
      _infoRow(
        icon: Icons.category_outlined,
        label: 'Category',
        child: Align(
          alignment: Alignment.centerRight,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: style.bg,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              _category,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: style.fg,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
      _infoRow(
        icon: Icons.event_rounded,
        label: 'Date',
        child: Text(_dateText, style: _valueStyle),
      ),
      _infoRow(
        icon: Icons.schedule_rounded,
        label: 'Time',
        child: Text(_timeText, style: _valueStyle),
      ),
    ];

    return Container(
      decoration: _cardDecoration,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            rows[i],
            if (i != rows.length - 1)
              const Divider(
                height: 1,
                thickness: 1,
                indent: 56,
                endIndent: 16,
                color: _borderSoft,
              ),
          ],
        ],
      ),
    );
  }

  Widget _infoRow({
    required IconData icon,
    required String label,
    required Widget child,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: _rosePill,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: _plumDeep),
          ),
          const SizedBox(width: 12),
          Text(
            label,
            style: const TextStyle(
              color: _mutedText,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: DefaultTextStyle.merge(
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              child: Align(alignment: Alignment.centerRight, child: child),
            ),
          ),
        ],
      ),
    );
  }

  static const TextStyle _valueStyle = TextStyle(
    color: _plumDark,
    fontSize: 13.5,
    fontWeight: FontWeight.w700,
  );

  Widget _buildStatTile({
    required IconData icon,
    required String label,
    required String? value,
  }) {
    final hasValue = value != null;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: _plumMid),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: _mutedText,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            hasValue ? value : '—',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: hasValue ? _plumDark : _hintText,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoteCard(BuildContext context) {
    final note = _note;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.sticky_note_2_outlined,
                size: 16,
                color: _plumMid,
              ),
              const SizedBox(width: 6),
              const Text(
                'NOTE',
                style: TextStyle(
                  color: _mutedText,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const Spacer(),
              if (note != null)
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: note));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Note copied')),
                    );
                  },
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.copy_rounded,
                      size: 16,
                      color: _mutedText,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _bgColor,
              borderRadius: BorderRadius.circular(12),
              border: const Border(
                left: BorderSide(color: _goldAccent, width: 3),
              ),
            ),
            child: Text(
              note ?? 'No note added',
              style: TextStyle(
                color: note == null ? _hintText : _plumDark,
                fontSize: 13.5,
                height: 1.45,
                fontStyle: note == null ? FontStyle.italic : FontStyle.normal,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration get _cardDecoration => BoxDecoration(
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
  );
}

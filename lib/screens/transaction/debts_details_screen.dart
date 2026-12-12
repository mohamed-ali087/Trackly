import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/debt_model.dart';
import '../../services/database_service.dart';
import '../../utils/egypt_time.dart';

/// Read-only details page for a single debt, opened from the debts list.
class DebtDetailsScreen extends StatefulWidget {
  final DebtModel debt;

  const DebtDetailsScreen({super.key, required this.debt});

  @override
  State<DebtDetailsScreen> createState() => _DebtDetailsScreenState();
}

class _DebtDetailsScreenState extends State<DebtDetailsScreen> {
  static const Color _bgColor = Color(0xFFFCF7FA);
  static const Color _plumDark = Color(0xFF3A0D2C);
  static const Color _plumDeep = Color(0xFF5A153E);
  static const Color _plumMid = Color(0xFF6A1B4D);
  static const Color _mutedText = Color(0xFF7D6B77);
  static const Color _hintText = Color(0xFFA894A0);
  static const Color _borderSoft = Color(0xFFF3E6EF);
  static const Color _rosePill = Color(0xFFF9ECF5);
  static const Color _greenSoft = Color(0xFFE3F4E8);
  static const Color _greenText = Color(0xFF1F8A4C);
  static const Color _dangerText = Color(0xFFD9383A);
  static const Color _amber = Color(0xFFC77700);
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

  List<({double amount, DateTime time, String? note})> _payments = [];
  bool _loadingPayments = true;

  DebtModel get _d => widget.debt;
  bool get _isBorrow => _d.direction == 'i_owe';
  bool get _isSettled => _d.status == 'settled';

  @override
  void initState() {
    super.initState();
    _loadPayments();
  }

  Future<void> _loadPayments() async {
    try {
      final rows = await DatabaseService.getDebtPayments(_d.debtId);
      final list = <({double amount, DateTime time, String? note})>[];
      for (final r in rows) {
        final raw = r['occurred_at'] as String?;
        if (raw == null) continue;
        list.add((
          amount: (r['amount'] as num).toDouble(),
          time: parseToEgyptTime(raw),
          note: (r['note'] as String?)?.trim(),
        ));
      }
      if (!mounted) return;
      setState(() {
        _payments = list;
        _loadingPayments = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingPayments = false);
    }
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------
  String _two(int v) => v.toString().padLeft(2, '0');

  String _date(DateTime d) =>
      '${_two(d.day)} ${_months[d.month - 1]} ${d.year}';

  String _time(DateTime d) {
    final h12 = d.hour % 12 == 0 ? 12 : d.hour % 12;
    return '${_two(h12)}:${_two(d.minute)} ${d.hour >= 12 ? 'PM' : 'AM'}';
  }

  String _money(double v) {
    final isWhole = v == v.roundToDouble();
    final raw = isWhole ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
    final parts = raw.split('.');
    final head = parts[0].replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
    return parts.length > 1 ? '$head.${parts[1]}' : head;
  }

  String get _title => (_d.counterpartyName ?? '').trim().isNotEmpty
      ? _d.counterpartyName!.trim()
      : ((_d.note ?? '').trim().isNotEmpty ? _d.note!.trim() : 'Debt Entry');

  double get _paid =>
      (_d.principalAmount - _d.remainingAmount).clamp(0, _d.principalAmount);

  double get _progress => _d.principalAmount <= 0
      ? 0
      : (_paid / _d.principalAmount).clamp(0.0, 1.0);

  ({String label, Color color}) get _statusInfo {
    if (_isSettled) return (label: 'Settled', color: _greenText);
    if (_d.status == 'partially_paid' || _paid > 0) {
      return (label: 'Partially paid', color: _amber);
    }
    return (label: 'Open', color: _plumMid);
  }

  ({String label, Color color}) get _dueInfo {
    final due = _d.dueDate;
    if (_isSettled) return (label: 'Settled', color: _greenText);
    if (due == null) return (label: 'No due date', color: _mutedText);
    final days = DateUtils.dateOnly(due)
        .difference(DateUtils.dateOnly(egyptNow()))
        .inDays;
    final date = _date(due);
    if (days < 0) {
      return (label: 'Overdue ${-days}d • $date', color: _dangerText);
    }
    if (days == 0) return (label: 'Due today • $date', color: _dangerText);
    if (days <= 7) return (label: 'In $days days • $date', color: _amber);
    return (label: date, color: _plumDark);
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(context),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHero(),
                    const SizedBox(height: 16),
                    _buildInfoCard(),
                    const SizedBox(height: 12),
                    _buildNoteCard(context),
                    const SizedBox(height: 12),
                    _buildPaymentsCard(),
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
            'Debt Details',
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

  Widget _buildHero() {
    final status = _statusInfo;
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
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: _isBorrow ? _rosePill : _greenSoft,
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.35),
                width: 3,
              ),
            ),
            child: Icon(
              _isBorrow ? Icons.south_west_rounded : Icons.north_east_rounded,
              color: _isBorrow ? _plumMid : _greenText,
              size: 28,
            ),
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
          const SizedBox(height: 4),
          const Text(
            'Remaining',
            style: TextStyle(
              color: Color(0xFFE8D4E3),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  _money(_d.remainingAmount),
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
              _heroChip(
                _isBorrow ? Icons.south_west_rounded : Icons.north_east_rounded,
                _isBorrow ? 'I Owe' : 'Owed to Me',
              ),
              _heroChip(Icons.circle, status.label, dotColor: status.color),
            ],
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: _progress,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.18),
              valueColor: const AlwaysStoppedAnimation<Color>(_goldAccent),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Paid ${_money(_paid)}',
                style: const TextStyle(
                  color: Color(0xFFE8D4E3),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'of ${_money(_d.principalAmount)} EGP',
                style: const TextStyle(
                  color: Color(0xFFE8D4E3),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroChip(IconData icon, String text, {Color? dotColor}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: dotColor != null ? 8 : 13,
            color: dotColor ?? Colors.white,
          ),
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

  Widget _buildInfoCard() {
    final due = _dueInfo;
    final rows = <Widget>[
      _infoRow(Icons.badge_outlined, 'Name', Text(_title, style: _valueStyle)),
      _infoRow(
        Icons.swap_vert_rounded,
        'Type',
        Text(_isBorrow ? 'I Owe' : 'Owed to Me', style: _valueStyle),
      ),
      _infoRow(
        Icons.payments_outlined,
        'Original',
        Text('${_money(_d.principalAmount)} EGP', style: _valueStyle),
      ),
      _infoRow(
        Icons.check_circle_outline_rounded,
        'Paid',
        Text(
          '${_money(_paid)} EGP',
          style: _valueStyle.copyWith(color: _greenText),
        ),
      ),
      _infoRow(
        Icons.hourglass_bottom_rounded,
        'Remaining',
        Text(
          '${_money(_d.remainingAmount)} EGP',
          style: _valueStyle.copyWith(
            color: _isSettled
                ? _mutedText
                : (_isBorrow ? _dangerText : _greenText),
          ),
        ),
      ),
      _infoRow(
        Icons.event_available_rounded,
        'Created',
        Text(
          '${_date(_d.createdAt)} • ${_time(_d.createdAt)}',
          style: _valueStyle,
        ),
      ),
      _infoRow(
        Icons.event_rounded,
        'Due',
        Text(due.label, style: _valueStyle.copyWith(color: due.color)),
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

  static const TextStyle _valueStyle = TextStyle(
    color: _plumDark,
    fontSize: 13.5,
    fontWeight: FontWeight.w700,
  );

  Widget _infoRow(IconData icon, String label, Widget value) {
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
              child: Align(alignment: Alignment.centerRight, child: value),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoteCard(BuildContext context) {
    final raw = (_d.note ?? '').trim();
    final note = raw.isEmpty ? null : raw;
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

  Widget _buildPaymentsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.receipt_long_rounded, size: 16, color: _plumMid),
              const SizedBox(width: 6),
              const Text(
                'PAYMENTS',
                style: TextStyle(
                  color: _mutedText,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const Spacer(),
              if (_payments.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _rosePill,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${_payments.length}',
                    style: const TextStyle(
                      color: _plumDeep,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (_loadingPayments)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              ),
            )
          else if (_payments.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Text(
                'No payments recorded yet',
                style: TextStyle(
                  color: _hintText,
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                ),
              ),
            )
          else
            for (var i = 0; i < _payments.length; i++) ...[
              if (i > 0)
                const Divider(height: 18, thickness: 1, color: _borderSoft),
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      color: _greenSoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: _greenText,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _date(_payments[i].time),
                          style: const TextStyle(
                            color: _plumDark,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          _time(_payments[i].time),
                          style: const TextStyle(
                            color: _hintText,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${_money(_payments[i].amount)} EGP',
                    style: const TextStyle(
                      color: _greenText,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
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

import '../utils/egypt_time.dart';

class DebtModel {
  final int debtId;
  final String userId;
  final String? counterpartyUserId;
  final int? counterpartyContactId;
  final String direction; // 'i_owe', 'owed_to_me'
  final double principalAmount;
  final double remainingAmount;
  final String status; // 'open', 'partially_paid', 'settled'
  final DateTime? dueDate;
  final String? note;
  final DateTime createdAt; // بتوقيت مصر
  final String? counterpartyName;

  DebtModel({
    required this.debtId,
    required this.userId,
    this.counterpartyUserId,
    this.counterpartyContactId,
    required this.direction,
    required this.principalAmount,
    required this.remainingAmount,
    required this.status,
    this.dueDate,
    this.note,
    required this.createdAt,
    this.counterpartyName,
  });

  DebtModel copyWith({String? counterpartyName}) {
    return DebtModel(
      debtId: debtId,
      userId: userId,
      counterpartyUserId: counterpartyUserId,
      counterpartyContactId: counterpartyContactId,
      direction: direction,
      principalAmount: principalAmount,
      remainingAmount: remainingAmount,
      status: status,
      dueDate: dueDate,
      note: note,
      createdAt: createdAt,
      counterpartyName: counterpartyName ?? this.counterpartyName,
    );
  }

  factory DebtModel.fromMap(Map<String, dynamic> map) {
    final storedDirection = map['direction'] as String;
    final direction = switch (storedDirection) {
      'borrowing' => 'i_owe',
      'lending' => 'owed_to_me',
      'i_owe' || 'owed_to_me' => storedDirection,
      _ => throw FormatException(
        'Unsupported debt direction: $storedDirection',
      ),
    };
    final cpUser = map['counterparty_user'] as Map<String, dynamic>?;
    final cpUserFullName = cpUser == null
        ? null
        : '${cpUser['first_name'] ?? ''} ${cpUser['second_name'] ?? ''}'.trim();
    final directName = (map['counterparty_name'] as String?)?.trim();
    final externalName = (map['external_contacts']?['full_name'] as String?)
        ?.trim();

    final counterpartyName = (directName != null && directName.isNotEmpty)
        ? directName
        : (externalName != null && externalName.isNotEmpty)
        ? externalName
        : (cpUserFullName != null && cpUserFullName.isNotEmpty)
        ? cpUserFullName
        : null;

    // Shown 2 hours earlier than before (the extra +2h offset was wrong).
    final adjustedCreatedAt = parseToEgyptTime(map['created_at'] as String);

    return DebtModel(
      debtId: (map['debt_id'] as num).toInt(),
      userId: map['user_id'] as String,
      counterpartyUserId: map['counterparty_user_id'] as String?,
      counterpartyContactId: (map['counterparty_contact_id'] as num?)?.toInt(),
      direction: direction,
      principalAmount: (map['principal_amount'] as num).toDouble(),
      remainingAmount: (map['remaining_amount'] as num).toDouble(),
      status: map['status'] as String,
      // due_date تاريخ فقط (بدون وقت) فمش بيتحوّل
      dueDate: map['due_date'] != null
          ? DateTime.parse(map['due_date'] as String)
          : null,
      note: map['note'] as String?,
      createdAt: adjustedCreatedAt,
      counterpartyName: counterpartyName,
    );
  }
}

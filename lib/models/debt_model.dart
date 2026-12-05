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
  final DateTime createdAt;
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
    final counterpartyName =
        map['counterparty_name'] as String? ??
        (map['external_contacts'] != null
            ? map['external_contacts']['full_name'] as String?
            : (map['counterparty_user'] != null
                  ? '${map['counterparty_user']['first_name']} ${map['counterparty_user']['second_name']}'
                  : null));

    return DebtModel(
      debtId: (map['debt_id'] as num).toInt(),
      userId: map['user_id'] as String,
      counterpartyUserId: map['counterparty_user_id'] as String?,
      counterpartyContactId: (map['counterparty_contact_id'] as num?)?.toInt(),
      direction: direction,
      principalAmount: (map['principal_amount'] as num).toDouble(),
      remainingAmount: (map['remaining_amount'] as num).toDouble(),
      status: map['status'] as String,
      dueDate: map['due_date'] != null
          ? DateTime.parse(map['due_date'] as String)
          : null,
      note: map['note'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      counterpartyName: counterpartyName,
    );
  }
}

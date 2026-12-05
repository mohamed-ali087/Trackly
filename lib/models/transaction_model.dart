class TransactionModel {
  final int transactionId;
  final String userId;
  final int categoryId;
  final String txType; // 'expense', 'income', 'savings', 'debt_given', 'debt_received', 'debt_repayment'
  final int? merchantId;
  final String? counterpartyUserId;
  final int? counterpartyContactId;
  final int? debtId;
  final double amount;
  final DateTime occurredAt;
  final String? note;
  final String? merchantName;
  final String? counterpartyName;
  final String? categoryName;

  TransactionModel({
    required this.transactionId,
    required this.userId,
    required this.categoryId,
    required this.txType,
    this.merchantId,
    this.counterpartyUserId,
    this.counterpartyContactId,
    this.debtId,
    required this.amount,
    required this.occurredAt,
    this.note,
    this.merchantName,
    this.counterpartyName,
    this.categoryName,
  });

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      transactionId: (map['transaction_id'] as num).toInt(),
      userId: map['user_id'] as String,
      categoryId: (map['category_id'] as num).toInt(),
      txType: map['tx_type'] as String,
      merchantId: (map['merchant_id'] as num?)?.toInt(),
      counterpartyUserId: map['counterparty_user_id'] as String?,
      counterpartyContactId: (map['counterparty_contact_id'] as num?)?.toInt(),
      debtId: (map['debt_id'] as num?)?.toInt(),
      amount: (map['amount'] as num).toDouble(),
      occurredAt: DateTime.parse(map['occurred_at'] as String),
      note: map['note'] as String?,
      merchantName: map['merchants'] != null ? map['merchants']['name'] as String? : null,
      counterpartyName: map['external_contacts'] != null ? map['external_contacts']['full_name'] as String? : null,
      categoryName: map['categories'] != null ? map['categories']['name'] as String? : null,
    );
  }
}

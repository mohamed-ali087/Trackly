class TransactionModel {
  final int transactionId;
  final String userId;
  final int categoryId;
  final String txType; // 'expense', 'income', 'savings', 'debt_given', 'debt_received', 'debt_repayment'
  final String flowDirection;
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
  final String? productName;
  final int? itemQty;

  TransactionModel({
    required this.transactionId,
    required this.userId,
    required this.categoryId,
    required this.txType,
    required this.flowDirection,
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
    this.productName,
    this.itemQty,
  });

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    final txType = map['tx_type'] as String;
    final debt = map['debts'] as Map<String, dynamic>?;
    final flowDirection =
        map['flow_direction'] as String? ??
        switch (txType) {
          'income' || 'debt_received' || 'savings_withdraw' => 'income',
          'debt_repayment' when debt?['direction'] == 'lending' => 'income',
          _ => 'outcome',
        };
    final counterpartyUser = map['counterparty_user'] as Map<String, dynamic>?;
    final cpUserFullName = counterpartyUser == null
        ? null
        : '${counterpartyUser['first_name'] ?? ''} ${counterpartyUser['second_name'] ?? ''}'
              .trim();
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

    final rawProduct = (map['product_name'] as String?)?.trim();

    return TransactionModel(
      transactionId: (map['transaction_id'] as num).toInt(),
      userId: map['user_id'] as String,
      categoryId: (map['category_id'] as num).toInt(),
      txType: txType,
      flowDirection: flowDirection,
      merchantId: (map['merchant_id'] as num?)?.toInt(),
      counterpartyUserId: map['counterparty_user_id'] as String?,
      counterpartyContactId: (map['counterparty_contact_id'] as num?)?.toInt(),
      debtId: (map['debt_id'] as num?)?.toInt(),
      amount: (map['amount'] as num).toDouble(),
      occurredAt: DateTime.parse(map['occurred_at'] as String),
      note: map['note'] as String?,
      merchantName: map['merchants'] != null
          ? map['merchants']['name'] as String?
          : null,
      counterpartyName: counterpartyName,
      categoryName: map['categories'] != null
          ? map['categories']['name'] as String?
          : null,
      productName: (rawProduct == null || rawProduct.isEmpty)
          ? null
          : rawProduct,
      itemQty: (map['item_qty'] as num?)?.toInt(),
    );
  }
}

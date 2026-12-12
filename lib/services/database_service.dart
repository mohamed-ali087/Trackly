import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/category_model.dart';
import '../models/debt_model.dart';
import '../models/transaction_model.dart';
import '../utils/egypt_time.dart';
import 'supabase_service.dart';

class DatabaseService {
  static SupabaseClient get _supabase => SupabaseService.client;

  static const String _pendingBalanceKey = 'pending_initial_balance';
  static const String _pendingBalanceEmailKey = 'pending_initial_balance_email';

  static String get _currentUserId {
    final user = SupabaseService.currentUser;
    if (user == null) throw const AuthException('User is not authenticated.');
    return user.id;
  }

  static Future<int> _getOrCreateCategory({
    required String name,
    required String categoryType,
  }) async {
    final normalizedName = name.trim();
    final ownCategory = await _supabase
        .from('categories')
        .select('category_id')
        .eq('user_id', _currentUserId)
        .eq('name', normalizedName)
        .maybeSingle();
    if (ownCategory != null) {
      return (ownCategory['category_id'] as num).toInt();
    }

    final globalCategory = await _supabase
        .from('categories')
        .select('category_id')
        .isFilter('user_id', null)
        .eq('name', normalizedName)
        .eq('category_type', categoryType)
        .maybeSingle();
    if (globalCategory != null) {
      return (globalCategory['category_id'] as num).toInt();
    }

    final createdCategory = await _supabase
        .from('categories')
        .insert({
          'user_id': _currentUserId,
          'name': normalizedName,
          'category_type': categoryType,
        })
        .select('category_id')
        .single();
    return (createdCategory['category_id'] as num).toInt();
  }

  // ==========================================
  // INITIAL BALANCE
  // ==========================================
  static Future<void> savePendingInitialBalance({
    required double amount,
    String? email,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_pendingBalanceKey, amount);
    if (email != null && email.trim().isNotEmpty) {
      await prefs.setString(
        _pendingBalanceEmailKey,
        email.trim().toLowerCase(),
      );
    }
  }

  static Future<void> applyPendingInitialBalanceIfAny({
    required String userId,
    String? email,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey(_pendingBalanceKey)) return;

    final savedEmail = prefs.getString(_pendingBalanceEmailKey);
    if (savedEmail != null &&
        email != null &&
        savedEmail.isNotEmpty &&
        savedEmail != email.trim().toLowerCase()) {
      return;
    }

    final amount = prefs.getDouble(_pendingBalanceKey) ?? 0.0;
    await setInitialBalance(amount: amount);

    await prefs.remove(_pendingBalanceKey);
    await prefs.remove(_pendingBalanceEmailKey);
  }

  static Future<void> setInitialBalance({required double amount}) async {
    if (amount <= 0) return;

    final categoryId = await _getOrCreateCategory(
      name: 'Opening Balance',
      categoryType: 'income',
    );

    await _supabase.from('transactions').insert({
      'user_id': _currentUserId,
      'category_id': categoryId,
      'tx_type': 'income',
      'amount': amount,
      'occurred_at': DateTime.now().toUtc().toIso8601String(),
      'note': 'Initial account balance',
    });
  }

  /// Later top-ups made by the user (kept separate from the opening balance).
  static Future<void> addFunds({required double amount, String? note}) async {
    if (amount <= 0) {
      throw const AuthException('Amount must be greater than zero.');
    }
    final categoryId = await _getOrCreateCategory(
      name: 'Added Funds',
      categoryType: 'income',
    );
    final cleanNote = note?.trim() ?? '';

    await _supabase.from('transactions').insert({
      'user_id': _currentUserId,
      'category_id': categoryId,
      'tx_type': 'income',
      'amount': amount,
      'occurred_at': DateTime.now().toUtc().toIso8601String(),
      'note': cleanNote.isEmpty ? 'Funds added' : cleanNote,
    });
  }

  // ==========================================
  // CATEGORIES (User-owned only)
  // ==========================================
  static Future<List<CategoryModel>> getCategories() async {
    final res = await _supabase
        .from('categories')
        .select()
        .eq('user_id', _currentUserId)
        .order('name', ascending: true);

    return (res as List).map((map) => CategoryModel.fromMap(map)).toList();
  }

  static Future<CategoryModel> addCategory({
    required String name,
    required String categoryType,
  }) async {
    final res = await _supabase
        .from('categories')
        .insert({
          'user_id': _currentUserId,
          'name': name.trim(),
          'category_type': categoryType,
        })
        .select()
        .single();

    return CategoryModel.fromMap(res);
  }

  static Future<void> deleteCategory(int categoryId) async {
    await _supabase
        .from('categories')
        .delete()
        .eq('category_id', categoryId)
        .eq('user_id', _currentUserId);
  }

  // ==========================================
  // TRANSACTIONS
  // ==========================================
  static Future<List<TransactionModel>> getTransactions({
    int limit = 50,
  }) async {
    final res = await _supabase
        .from('transactions')
        .select('''
          *,
          merchants(name),
          categories(name),
          external_contacts(full_name),
          debts(direction)
        ''')
        .eq('user_id', _currentUserId)
        .order('occurred_at', ascending: false)
        .limit(limit);

    return (res as List).map((map) => TransactionModel.fromMap(map)).toList();
  }

  static Future<Map<String, dynamic>> getSummary() async {
    final userId = _currentUserId;
    final homeSummary = await _supabase
        .from('vw_home_summary')
        .select('available_balance, savings_balance, this_week_spent, due_soon')
        .eq('user_id', userId)
        .maybeSingle();
    if (homeSummary == null) {
      throw const AuthException('Your Trackly profile could not be found.');
    }

    final history = await _supabase
        .from('vw_user_transaction_history')
        .select('flow_direction, signed_amount')
        .eq('user_id', userId);

    double totalIncome = 0;
    double totalExpense = 0;
    for (final row in history as List) {
      final signedAmount = (row['signed_amount'] as num).toDouble();
      if (row['flow_direction'] == 'income') {
        totalIncome += signedAmount;
      } else {
        totalExpense += signedAmount.abs();
      }
    }

    final debtsRes = await _supabase
        .from('vw_active_debts')
        .select('status')
        .eq('user_id', userId)
        .neq('status', 'settled');
    final nextDue = homeSummary['due_soon'] as Map<String, dynamic>?;

    String nextDueTitle = 'No upcoming bills';
    String nextDueSubtitle = 'All settled';
    if (nextDue != null) {
      nextDueTitle = nextDue['counterparty_name'] as String? ?? 'Upcoming debt';
      final days = (nextDue['days_until_due'] as num?)?.toInt();
      if (days != null) {
        nextDueSubtitle = days < 0
            ? 'Overdue by ${days.abs()}d'
            : days == 0
            ? 'Due Today'
            : 'In $days Days';
      } else {
        nextDueSubtitle = 'Pending';
      }
    }

    return {
      'balance': (homeSummary['available_balance'] as num).toDouble(),
      'income': totalIncome,
      'expense': totalExpense,
      'savings': (homeSummary['savings_balance'] as num).toDouble(),
      'weeklySpent': (homeSummary['this_week_spent'] as num).toDouble(),
      'dueSoonCount': (debtsRes as List).length,
      'nextDueTitle': nextDueTitle,
      'nextDueSubtitle': nextDueSubtitle,
    };
  }

  /// Allowed by the `merchants_merchant_type_check` constraint.
  static const Set<String> _dbMerchantTypes = {
    'supermarket',
    'local_store',
    'cafe',
    'restaurant',
    'gym',
    'hospital',
    'pharmacy',
    'cinema',
    'online_store',
    'other',
  };

  /// Maps the labels shown in the merchant screen to the values the
  /// database accepts.
  static String _toDbMerchantType(String label) {
    final raw = label.trim();
    if (_dbMerchantTypes.contains(raw)) return raw;
    return switch (raw) {
      'Supermarket / Grocery' => 'supermarket',
      'Restaurant / Cafe' => 'restaurant',
      'Retail / Clothing' => 'local_store',
      'Pharmacy / Health' => 'pharmacy',
      'Electronics / Tech' => 'local_store',
      'Fuel / Auto' => 'other',
      _ => 'other',
    };
  }

  static Future<TransactionModel> addMerchantTransaction({
    required double amount,
    required String categoryName,
    required String merchantName,
    required String merchantType,
    String? productName,
    int itemCount = 1,
    String? note,
  }) async {
    final categoryId = await _getOrCreateCategory(
      name: categoryName,
      categoryType: 'expense',
    );
    final response = await _supabase.rpc(
      'fn_add_transaction',
      params: {
        'p_amount': amount,
        'p_category_id': categoryId,
        'p_tx_type': 'expense',
        'p_target_mode': 'merchant',
        'p_merchant_type': _toDbMerchantType(merchantType),
        'p_brand_name': merchantName,
        'p_product_name': productName?.trim().isEmpty == true
            ? null
            : productName?.trim(),
        'p_item_qty': itemCount,
        'p_note': note,
      },
    );
    if (response is! num) {
      throw const AuthException(
        'The database did not return the new transaction ID.',
      );
    }
    final txRes = await _supabase
        .from('transactions')
        .select('*, merchants(name), categories(name)')
        .eq('transaction_id', response.toInt())
        .single();

    return TransactionModel.fromMap(txRes);
  }

  static Future<TransactionModel> addPersonTransaction({
    required double amount,
    required String categoryName,
    required String personName,
    required bool isTracklyUser,
    String? phone,
    String? productName,
    int itemCount = 1,
    String? note,
  }) async {
    final normalizedPersonName = personName.trim();
    if (normalizedPersonName.isEmpty) {
      throw const AuthException('Enter a username or person name.');
    }
    if (amount <= 0) {
      throw const AuthException(
        'Transaction amount must be greater than zero.',
      );
    }
    if (categoryName.trim().length > 50) {
      throw const AuthException(
        'Category name must be 50 characters or fewer.',
      );
    }
    if (isTracklyUser && normalizedPersonName.length > 50) {
      throw const AuthException('Username must be 50 characters or fewer.');
    }
    if (!isTracklyUser && normalizedPersonName.length > 100) {
      throw const AuthException('Person name must be 100 characters or fewer.');
    }
    if (phone != null && phone.trim().length > 20) {
      throw const AuthException('Phone number must be 20 characters or fewer.');
    }
    if ((productName?.trim().length ?? 0) > 150) {
      throw const AuthException(
        'Product name must be 150 characters or fewer.',
      );
    }

    final categoryId = await _getOrCreateCategory(
      name: categoryName,
      categoryType: 'expense',
    );
    final response = await _supabase.rpc(
      'fn_add_transaction',
      params: {
        'p_amount': amount,
        'p_category_id': categoryId,
        'p_tx_type': 'expense',
        'p_target_mode': 'person',
        // Tracking only: the person is always recorded as a plain name, even
        // for Trackly users, so nothing is linked to / credited to their
        // account. Only the sender's own balance is affected.
        'p_is_trackly_user': false,
        'p_username': null,
        'p_person_name': normalizedPersonName,
        'p_person_phone': (phone == null || phone.trim().isEmpty)
            ? null
            : phone.trim(),
        'p_product_name': productName?.trim().isEmpty == true
            ? null
            : productName?.trim(),
        'p_item_qty': itemCount,
        'p_note': note,
      },
    );
    if (response is! num) {
      throw const AuthException(
        'The database did not return the new transaction ID.',
      );
    }

    final transaction = await _supabase
        .from('transactions')
        .select('''
          *,
          merchants(name),
          categories(name),
          external_contacts(full_name),
          counterparty_user:users!transactions_counterparty_user_id_fkey(first_name, second_name),
          debts(direction)
        ''')
        .eq('transaction_id', response.toInt())
        .single();
    return TransactionModel.fromMap(transaction);
  }

  // ==========================================
  // SAVINGS
  // ==========================================
  static Future<Map<String, dynamic>> getSavingsSummary() async {
    final res = await _supabase
        .from('transactions')
        .select('*, categories(name)')
        .eq('user_id', _currentUserId)
        .inFilter('tx_type', ['savings_deposit', 'savings_withdraw'])
        .order('occurred_at', ascending: false);

    double total = 0.0;
    double monthlyAdded = 0.0;
    final now = egyptNow();
    final startOfMonth = egyptWallToUtc(DateTime(now.year, now.month, 1));

    final list = res as List;

    for (final row in list) {
      final amount = (row['amount'] as num).toDouble();
      final occurredAt = DateTime.parse(row['occurred_at'] as String);
      final isDeposit = row['tx_type'] == 'savings_deposit';
      total += isDeposit ? amount : -amount;
      if (isDeposit && occurredAt.isAfter(startOfMonth)) {
        monthlyAdded += amount;
      }
    }

    return {
      'total': total,
      'monthlyAdded': monthlyAdded,
      'history': list.map((m) => TransactionModel.fromMap(m)).toList(),
    };
  }

  static Future<void> addSavingsTransaction({
    required double amount,
    required bool isDeposit,
    String? note,
  }) async {
    await _supabase.rpc(
      'fn_transfer_savings',
      params: {
        'p_action': isDeposit ? 'deposit' : 'withdraw',
        'p_amount': amount,
        'p_vault_name': 'General Stash',
        'p_note':
            note ?? (isDeposit ? 'Added to Savings' : 'Withdrawn from Savings'),
      },
    );
  }

  // ==========================================
  // DEBTS & BILLS
  // ==========================================
  static Future<List<DebtModel>> getDebts() async {
    final res = await _supabase
        .from('vw_active_debts')
        .select()
        .eq('user_id', _currentUserId)
        .order('created_at', ascending: false);

    return (res as List).map((map) => DebtModel.fromMap(map)).toList();
  }

  static Future<DebtModel> createDebt({
    required String counterpartyName,
    required String direction,
    required String counterpartyType,
    required double amount,
    String? phone,
    DateTime? dueDate,
    String? note,
  }) async {
    final normalizedDirection = switch (direction) {
      'i_owe' || 'borrowing' => 'borrowing',
      'owed_to_me' || 'lending' => 'lending',
      _ => throw const AuthException(
        'Choose whether you are borrowing or lending.',
      ),
    };
    if (!{
      'trackly_user',
      'external_person',
      'entity',
    }.contains(counterpartyType)) {
      throw const AuthException('Unsupported debt counterparty type.');
    }
    if (counterpartyName.trim().isEmpty || amount <= 0) {
      throw const AuthException('Enter a counterparty and a positive amount.');
    }
    final maxNameLength = switch (counterpartyType) {
      'trackly_user' => 50,
      'external_person' => 100,
      'entity' => 120,
      _ => 0,
    };
    if (counterpartyName.trim().length > maxNameLength) {
      throw AuthException(
        'Counterparty name must be $maxNameLength characters or fewer.',
      );
    }
    if (phone != null && phone.trim().length > 20) {
      throw const AuthException('Phone number must be 20 characters or fewer.');
    }
    if (dueDate != null) {
      final today = egyptNow();
      final normalizedDueDate = DateTime(
        dueDate.year,
        dueDate.month,
        dueDate.day,
      );
      if (normalizedDueDate.isBefore(
        DateTime(today.year, today.month, today.day),
      )) {
        throw const AuthException('Due date cannot be before today.');
      }
    }

    final debtId = await _supabase.rpc(
      'fn_create_debt',
      params: {
        'p_direction': normalizedDirection,
        'p_counterparty_type': counterpartyType,
        'p_amount': amount,
        'p_debt_date': egyptNow().toIso8601String().split('T').first,
        'p_due_date': dueDate?.toIso8601String().split('T').first,
        'p_note': note,
        'p_username': counterpartyType == 'trackly_user'
            ? counterpartyName
            : null,
        'p_external_name': counterpartyType == 'external_person'
            ? counterpartyName
            : null,
        'p_external_phone': counterpartyType == 'external_person'
            ? phone
            : null,
        'p_entity_name': counterpartyType == 'entity' ? counterpartyName : null,
      },
    );
    if (debtId is! num) {
      throw const AuthException('The database did not return the new debt ID.');
    }

    final res = await _supabase
        .from('vw_active_debts')
        .select()
        .eq('debt_id', debtId.toInt())
        .single();

    return DebtModel.fromMap(res);
  }

  static Future<void> settleDebt({
    required int debtId,
    required double amount,
  }) async {
    final categoryId = await _getOrCreateCategory(
      name: 'Debt',
      categoryType: 'debt',
    );

    await _supabase.from('transactions').insert({
      'user_id': _currentUserId,
      'category_id': categoryId,
      'tx_type': 'debt_repayment',
      'debt_id': debtId,
      'amount': amount,
      'occurred_at': DateTime.now().toUtc().toIso8601String(),
      'note': 'Debt repayment',
    });
  }

  // ==========================================
  // PROFILE & PHONES
  // ==========================================
  static Future<List<Map<String, dynamic>>> getUserPhones() async {
    final user = SupabaseService.currentUser;
    if (user == null) return [];
    final res = await _supabase
        .from('user_phones')
        .select()
        .eq('user_id', user.id)
        .order('is_primary', ascending: false);
    return List<Map<String, dynamic>>.from(res as List);
  }

  static Future<void> updateProfile({
    required String firstName,
    required String lastName,
    String? primaryPhone,
    String? secondaryPhone,
  }) async {
    await _supabase
        .from('users')
        .update({'first_name': firstName, 'second_name': lastName})
        .eq('user_id', _currentUserId);

    if (primaryPhone != null && primaryPhone.trim().isNotEmpty) {
      await _supabase
          .from('user_phones')
          .update({'is_primary': false})
          .eq('user_id', _currentUserId)
          .eq('is_primary', true);

      await _supabase.from('user_phones').upsert({
        'user_id': _currentUserId,
        'phone_number': primaryPhone.trim(),
        'label': 'Personal',
        'is_primary': true,
      }, onConflict: 'user_id, phone_number');
    }

    if (secondaryPhone != null && secondaryPhone.trim().isNotEmpty) {
      await _supabase.from('user_phones').upsert({
        'user_id': _currentUserId,
        'phone_number': secondaryPhone.trim(),
        'label': 'Backup',
        'is_primary': false,
      }, onConflict: 'user_id, phone_number');
    }
  }

  static Future<void> deleteTransaction(int transactionId) async {
    await _supabase
        .from('transactions')
        .delete()
        .eq('transaction_id', transactionId)
        .eq('user_id', _currentUserId);
  }

  static Future<TransactionModel> updateTransaction({
    required int transactionId,
    required double amount,
    String? note,
  }) async {
    final res = await _supabase
        .from('transactions')
        .update({'amount': amount, 'note': note})
        .eq('transaction_id', transactionId)
        .eq('user_id', _currentUserId)
        .select(
          '*, merchants(name), categories(name), external_contacts(full_name)',
        )
        .maybeSingle();
    if (res == null) {
      throw const AuthException('Transaction not found or access denied.');
    }
    return TransactionModel.fromMap(res);
  }

  static Future<void> deleteDebt(int debtId) async {
    await _supabase
        .from('debts')
        .delete()
        .eq('debt_id', debtId)
        .eq('user_id', _currentUserId);
  }

  static Future<List<Map<String, dynamic>>> getDebtPayments(int debtId) async {
    final res = await _supabase
        .from('transactions')
        .select('*')
        .eq('debt_id', debtId)
        .eq('user_id', _currentUserId)
        .order('occurred_at', ascending: false);
    return List<Map<String, dynamic>>.from(res as List);
  }

  static Future<Map<String, dynamic>> getTransactionExtras(
    int transactionId,
  ) async {
    final res = await _supabase
        .from('transactions')
        .select(
          '*, transaction_items(quantity, products(name)), external_contacts(full_name)',
        )
        .eq('transaction_id', transactionId)
        .maybeSingle();
    if (res == null) return {};
    final items = res['transaction_items'] as List?;
    String? product;
    int? count;
    if (items != null && items.isNotEmpty) {
      final first = items.first as Map;
      count = (first['quantity'] as num?)?.toInt();
      product = (first['products'] as Map?)?['name'] as String?;
    }
    final person = (res['external_contacts'] as Map?)?['full_name'] as String?;
    return {'product': product, 'count': count, 'person': person};
  }

  static Future<Map<String, dynamic>?> lookupTracklyUser(
    String username,
  ) async {
    try {
      final res = await _supabase.rpc(
        'fn_lookup_trackly_user',
        params: {
          'p_username': username.trim().replaceFirst(RegExp(r'^@+'), ''),
        },
      );
      if (res is List && res.isNotEmpty) {
        return Map<String, dynamic>.from(res.first as Map);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // ==========================================
  // ANALYTICS & STATISTICS
  // ==========================================
  static Future<Map<String, dynamic>> getAnalyticsStats(
    String periodFilter,
  ) async {
    final normalizedPeriod = switch (periodFilter) {
      'weekly' => 'weekly',
      'monthly' => 'monthly',
      'allTime' || 'all_time' => 'all_time',
      _ => throw const AuthException('Unsupported analytics period.'),
    };
    final response = await _supabase.rpc(
      'fn_get_analytics_dashboard',
      params: {'p_period': normalizedPeriod},
    );
    if (response is! Map) {
      throw const AuthException(
        'The analytics service returned an invalid response.',
      );
    }

    final result = Map<String, dynamic>.from(response);
    final categories = (result['categories'] as List<dynamic>? ?? const []);
    final firstCategory = categories.isEmpty
        ? null
        : Map<String, dynamic>.from(categories.first as Map);
    final categoryPercentage =
        (firstCategory?['percentage'] as num?)?.toDouble() ?? 0;
    final distribution =
        (result['expense_distribution'] as List<dynamic>? ?? const []).map(
          (row) => Map<String, dynamic>.from(row as Map),
        );

    double spendFor(String bucket) {
      for (final row in distribution) {
        if (row['day_bucket'] == bucket) {
          return (row['total_spent'] as num).toDouble();
        }
      }
      return 0;
    }

    return {
      'avgWeekly': (result['avg_weekly_expense'] as num?)?.toDouble() ?? 0,
      'totalExpenses': (result['total_expenses'] as num?)?.toDouble() ?? 0,
      'txCount': (result['expense_tx_count'] as num?)?.toInt() ?? 0,
      'totalIncome': (result['total_income'] as num?)?.toDouble() ?? 0,
      'topCategory': firstCategory?['category_name'] as String? ?? 'Food',
      'topCategoryRatio': (categoryPercentage / 100).clamp(0.0, 1.0),
      'topCategoryPctStr': '${categoryPercentage.toStringAsFixed(0)}%',
      'pendingTotal': (result['pending_clearance'] as num?)?.toDouble() ?? 0,
      'pendingCount': (result['pending_count'] as num?)?.toInt() ?? 0,
      'normalSpent': spendFor('Normal'),
      'weekendSpent': spendFor('Weekends'),
      'holidaySpent': spendFor('Holidays'),
    };
  }
}

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/category_model.dart';
import '../models/debt_model.dart';
import '../models/transaction_model.dart';
import 'supabase_service.dart';

class DatabaseService {
  static SupabaseClient get _supabase => SupabaseService.client;

  static String get _currentUserId {
    final user = SupabaseService.currentUser;
    if (user == null) throw const AuthException('User is not authenticated.');
    return user.id;
  }

  // ==========================================
  // CATEGORIES
  // ==========================================
  static Future<List<CategoryModel>> getCategories() async {
    final res = await _supabase
        .from('categories')
        .select()
        .or('user_id.is.null,user_id.eq.$_currentUserId')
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
          external_contacts(full_name)
        ''')
        .eq('user_id', _currentUserId)
        .order('occurred_at', ascending: false)
        .limit(limit);

    return (res as List).map((map) => TransactionModel.fromMap(map)).toList();
  }

  static Future<Map<String, dynamic>> getSummary() async {
    final res = await _supabase
        .from('transactions')
        .select('tx_type, amount, occurred_at')
        .eq('user_id', _currentUserId);

    double totalIncome = 0;
    double totalExpense = 0;
    double totalSavings = 0;
    double weeklySpent = 0;

    final now = DateTime.now();
    final sevenDaysAgo = now.subtract(const Duration(days: 7));

    for (final row in res as List) {
      final type = row['tx_type'] as String;
      final amount = (row['amount'] as num).toDouble();
      final occurredAt = DateTime.parse(row['occurred_at'] as String);

      if (type == 'income') {
        totalIncome += amount;
      } else if (type == 'expense' || type == 'debt_given') {
        totalExpense += amount;
        if (occurredAt.isAfter(sevenDaysAgo)) {
          weeklySpent += amount;
        }
      } else if (type == 'savings') {
        totalSavings += amount;
      }
    }

    // Active debts summary from vw_active_debts
    final debtsRes = await _supabase
        .from('vw_active_debts')
        .select()
        .eq('user_id', _currentUserId)
        .order('due_date', ascending: true);

    int dueSoonCount = (debtsRes as List).length;
    String nextDueTitle = 'No upcoming bills';
    String nextDueSubtitle = 'All settled';

    if (debtsRes.isNotEmpty) {
      final first = debtsRes.first;
      nextDueTitle = (first['note'] as String?)?.isNotEmpty == true
          ? first['note'] as String
          : (first['counterparty_name'] as String? ?? 'Upcoming Debt');
      final days = (first['days_until_due'] as num?)?.toInt();
      if (days != null) {
        if (days < 0) {
          nextDueSubtitle = 'Overdue by ${days.abs()}d';
        } else if (days == 0) {
          nextDueSubtitle = 'Due Today';
        } else {
          nextDueSubtitle = 'In $days Days';
        }
      } else {
        nextDueSubtitle = 'Pending';
      }
    }

    return {
      'balance': totalIncome - totalExpense - totalSavings,
      'income': totalIncome,
      'expense': totalExpense,
      'savings': totalSavings,
      'weeklySpent': weeklySpent,
      'dueSoonCount': dueSoonCount,
      'nextDueTitle': nextDueTitle,
      'nextDueSubtitle': nextDueSubtitle,
    };
  }

  static Future<TransactionModel> addMerchantTransaction({
    required double amount,
    required String categoryName,
    required String merchantName,
    required String merchantType,
    String? note,
  }) async {
    // 1. Get or create category
    final catRes = await _supabase
        .from('categories')
        .select('category_id')
        .eq('name', categoryName)
        .maybeSingle();

    int categoryId;
    if (catRes == null) {
      final newCat = await _supabase
          .from('categories')
          .insert({
            'user_id': _currentUserId,
            'name': categoryName,
            'category_type': 'expense',
          })
          .select('category_id')
          .single();
      categoryId = (newCat['category_id'] as num).toInt();
    } else {
      categoryId = (catRes['category_id'] as num).toInt();
    }

    // 2. Get or create merchant
    final merchRes = await _supabase
        .from('merchants')
        .select('merchant_id')
        .eq('name', merchantName)
        .maybeSingle();

    int merchantId;
    if (merchRes == null) {
      final newMerch = await _supabase
          .from('merchants')
          .insert({
            'name': merchantName,
            'merchant_type': merchantType.toLowerCase().contains('supermarket')
                ? 'supermarket'
                : 'other',
          })
          .select('merchant_id')
          .single();
      merchantId = (newMerch['merchant_id'] as num).toInt();
    } else {
      merchantId = (merchRes['merchant_id'] as num).toInt();
    }

    // 3. Insert transaction
    final txRes = await _supabase
        .from('transactions')
        .insert({
          'user_id': _currentUserId,
          'category_id': categoryId,
          'tx_type': 'expense',
          'merchant_id': merchantId,
          'amount': amount,
          'note': note,
        })
        .select('*, merchants(name), categories(name)')
        .single();

    return TransactionModel.fromMap(txRes);
  }

  static Future<TransactionModel> addPersonTransaction({
    required double amount,
    required String categoryName,
    required String personName,
    String? phone,
    String? note,
  }) async {
    // 1. Get or create external contact
    final contactRes = await _supabase
        .from('external_contacts')
        .select('contact_id')
        .eq('owner_user_id', _currentUserId)
        .eq('full_name', personName)
        .maybeSingle();

    int contactId;
    if (contactRes == null) {
      final newContact = await _supabase
          .from('external_contacts')
          .insert({
            'owner_user_id': _currentUserId,
            'full_name': personName,
            'phone_number': phone,
          })
          .select('contact_id')
          .single();
      contactId = (newContact['contact_id'] as num).toInt();
    } else {
      contactId = (contactRes['contact_id'] as num).toInt();
    }

    // 2. Get or create category
    final catRes = await _supabase
        .from('categories')
        .select('category_id')
        .eq('name', categoryName)
        .maybeSingle();

    int categoryId;
    if (catRes == null) {
      final newCat = await _supabase
          .from('categories')
          .insert({
            'user_id': _currentUserId,
            'name': categoryName,
            'category_type': 'expense',
          })
          .select('category_id')
          .single();
      categoryId = (newCat['category_id'] as num).toInt();
    } else {
      categoryId = (catRes['category_id'] as num).toInt();
    }

    // 3. Insert transaction
    final txRes = await _supabase
        .from('transactions')
        .insert({
          'user_id': _currentUserId,
          'category_id': categoryId,
          'tx_type': 'expense',
          'counterparty_contact_id': contactId,
          'amount': amount,
          'note': note,
        })
        .select('*, external_contacts(full_name), categories(name)')
        .single();

    return TransactionModel.fromMap(txRes);
  }

  // ==========================================
  // SAVINGS
  // ==========================================
  static Future<Map<String, dynamic>> getSavingsSummary() async {
    final res = await _supabase
        .from('transactions')
        .select('*, categories(name)')
        .eq('user_id', _currentUserId)
        .eq('tx_type', 'savings')
        .order('occurred_at', ascending: false);

    double total = 0.0;
    double monthlyAdded = 0.0;
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);

    final list = res as List;

    for (final row in list) {
      final amount = (row['amount'] as num).toDouble();
      final occurredAt = DateTime.parse(row['occurred_at'] as String);
      total += amount;
      if (occurredAt.isAfter(startOfMonth) && amount > 0) {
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
    final catRes = await _supabase
        .from('categories')
        .select('category_id')
        .eq('name', 'Savings')
        .maybeSingle();

    int categoryId;
    if (catRes == null) {
      final newCat = await _supabase
          .from('categories')
          .insert({
            'user_id': _currentUserId,
            'name': 'Savings',
            'category_type': 'savings',
          })
          .select('category_id')
          .single();
      categoryId = (newCat['category_id'] as num).toInt();
    } else {
      categoryId = (catRes['category_id'] as num).toInt();
    }

    await _supabase.from('transactions').insert({
      'user_id': _currentUserId,
      'category_id': categoryId,
      'tx_type': 'savings',
      'amount': isDeposit ? amount : -amount,
      'occurred_at': DateTime.now().toIso8601String(),
      'note': note ?? (isDeposit ? 'Added to Savings' : 'Withdrawn from Savings'),
    });
  }

  // ==========================================
  // DEBTS & BILLS
  // ==========================================
  static Future<List<DebtModel>> getDebts() async {
    final res = await _supabase
        .from('debts')
        .select('*, external_contacts(full_name)')
        .eq('user_id', _currentUserId)
        .order('created_at', ascending: false);

    return (res as List).map((map) => DebtModel.fromMap(map)).toList();
  }

  static Future<DebtModel> createDebt({
    required String counterpartyName,
    required String direction, // 'i_owe', 'owed_to_me'
    required double amount,
    DateTime? dueDate,
    String? note,
  }) async {
    final contactRes = await _supabase
        .from('external_contacts')
        .select('contact_id')
        .eq('owner_user_id', _currentUserId)
        .eq('full_name', counterpartyName)
        .maybeSingle();

    int contactId;
    if (contactRes == null) {
      final newContact = await _supabase
          .from('external_contacts')
          .insert({
            'owner_user_id': _currentUserId,
            'full_name': counterpartyName,
          })
          .select('contact_id')
          .single();
      contactId = (newContact['contact_id'] as num).toInt();
    } else {
      contactId = (contactRes['contact_id'] as num).toInt();
    }

    final res = await _supabase
        .from('debts')
        .insert({
          'user_id': _currentUserId,
          'counterparty_contact_id': contactId,
          'direction': direction,
          'principal_amount': amount,
          'remaining_amount': amount,
          'status': 'open',
          'due_date': dueDate?.toIso8601String().split('T').first,
          'note': note,
        })
        .select('*, external_contacts(full_name)')
        .single();

    return DebtModel.fromMap(res);
  }

  /// Repay/Settle a debt via transaction which invokes DB trigger `trg_apply_debt_repayment`
  static Future<void> settleDebt({
    required int debtId,
    required double amount,
  }) async {
    final catRes = await _supabase
        .from('categories')
        .select('category_id')
        .eq('name', 'Debt')
        .maybeSingle();

    int categoryId;
    if (catRes == null) {
      final newCat = await _supabase
          .from('categories')
          .insert({
            'user_id': _currentUserId,
            'name': 'Debt',
            'category_type': 'debt',
          })
          .select('category_id')
          .single();
      categoryId = (newCat['category_id'] as num).toInt();
    } else {
      categoryId = (catRes['category_id'] as num).toInt();
    }

    await _supabase.from('transactions').insert({
      'user_id': _currentUserId,
      'category_id': categoryId,
      'tx_type': 'debt_repayment',
      'debt_id': debtId,
      'amount': amount,
      'occurred_at': DateTime.now().toIso8601String(),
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
    required String username,
    String? phone,
  }) async {
    await _supabase
        .from('users')
        .update({
          'first_name': firstName,
          'second_name': lastName,
          'username': username,
        })
        .eq('user_id', _currentUserId);

    if (phone != null && phone.trim().isNotEmpty) {
      await _supabase
          .from('user_phones')
          .update({'is_primary': false})
          .eq('user_id', _currentUserId)
          .eq('is_primary', true);

      await _supabase.from('user_phones').upsert({
        'user_id': _currentUserId,
        'phone_number': phone.trim(),
        'label': 'Personal',
        'is_primary': true,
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

  // ==========================================
  // ANALYTICS & STATISTICS
  // ==========================================
  static Future<Map<String, dynamic>> getAnalyticsStats(String periodFilter) async {
    final now = DateTime.now();
    DateTime cutoffDate;

    if (periodFilter == 'weekly') {
      cutoffDate = now.subtract(const Duration(days: 7));
    } else if (periodFilter == 'monthly') {
      cutoffDate = DateTime(now.year, now.month, 1);
    } else {
      cutoffDate = DateTime(2000, 1, 1);
    }

    // 1. Transactions query for period
    final txRes = await _supabase
        .from('transactions')
        .select('*, categories(name)')
        .eq('user_id', _currentUserId)
        .gte('occurred_at', cutoffDate.toIso8601String());

    final txList = txRes as List;
    double totalExpenses = 0;
    double totalIncome = 0;
    int expenseCount = 0;

    double normalSpent = 0; // Sun-Thu (day 0,1,2,3,4)
    double weekendSpent = 0; // Fri-Sat (day 5,6)

    for (final row in txList) {
      final type = row['tx_type'] as String;
      final amt = (row['amount'] as num).toDouble();
      final date = DateTime.parse(row['occurred_at'] as String);

      if (type == 'expense' || type == 'debt_given') {
        totalExpenses += amt;
        expenseCount++;

        final dow = date.weekday; // 1 = Mon ... 7 = Sun
        if (dow == DateTime.friday || dow == DateTime.saturday) {
          weekendSpent += amt;
        } else {
          normalSpent += amt;
        }
      } else if (type == 'income') {
        totalIncome += amt;
      }
    }

    // 2. Spending by Category View
    final catRes = await _supabase
        .from('vw_spending_by_category')
        .select()
        .eq('user_id', _currentUserId)
        .order('total_spent', ascending: false);

    String topCategory = 'Food & Dining';
    double topCategoryRatio = 0.0;
    String topCategoryPctStr = '0%';

    if ((catRes as List).isNotEmpty) {
      final first = catRes.first;
      topCategory = first['category_name'] as String? ?? 'Food';
      final pct = (first['pct_of_month'] as num?)?.toDouble() ?? 0.0;
      topCategoryRatio = (pct / 100.0).clamp(0.0, 1.0);
      topCategoryPctStr = '${pct.toStringAsFixed(0)}%';
    }

    // 3. Active Debts View
    final debtsRes = await _supabase
        .from('vw_active_debts')
        .select()
        .eq('user_id', _currentUserId);

    double pendingTotal = 0.0;
    final debtsList = debtsRes as List;
    for (final d in debtsList) {
      pendingTotal += (d['remaining_amount'] as num).toDouble();
    }

    final double avgWeeklyVal = periodFilter == 'weekly'
        ? totalExpenses
        : (periodFilter == 'monthly' ? totalExpenses / 4.0 : totalExpenses / 52.0);

    return {
      'avgWeekly': avgWeeklyVal,
      'totalExpenses': totalExpenses,
      'txCount': expenseCount,
      'totalIncome': totalIncome,
      'topCategory': topCategory,
      'topCategoryRatio': topCategoryRatio,
      'topCategoryPctStr': topCategoryPctStr,
      'pendingTotal': pendingTotal,
      'pendingCount': debtsList.length,
      'normalSpent': normalSpent,
      'weekendSpent': weekendSpent,
    };
  }
}

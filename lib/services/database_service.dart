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
        .or('user_id.is.null,user_id.eq.$_currentUserId');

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
          'name': name,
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

  static Future<Map<String, double>> getSummary() async {
    final res = await _supabase
        .from('transactions')
        .select('tx_type, amount')
        .eq('user_id', _currentUserId);

    double totalIncome = 0;
    double totalExpense = 0;

    for (final row in res as List) {
      final type = row['tx_type'] as String;
      final amount = (row['amount'] as num).toDouble();
      if (type == 'income') {
        totalIncome += amount;
      } else if (type == 'expense' ||
          type == 'savings' ||
          type == 'debt_given') {
        totalExpense += amount;
      }
    }

    return {
      'balance': totalIncome - totalExpense,
      'income': totalIncome,
      'expense': totalExpense,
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

  // ==========================================
  // PROFILE UPDATES
  // ==========================================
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
}

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:trackly/services/auth_service.dart';
import 'package:trackly/models/user_profile.dart';
import 'package:trackly/models/transaction_model.dart';
import 'package:trackly/models/debt_model.dart';
import 'package:trackly/models/category_model.dart';

void main() {
  group('AuthService', () {
    test(
      'rejects a date of birth that is today before contacting Supabase',
      () {
        final today = DateTime.now();

        expect(
          () => AuthService.signUp(
            email: 'person@example.com',
            password: 'password',
            username: 'person',
            firstName: 'First',
            lastName: 'Last',
            dob: today,
          ),
          throwsA(
            isA<AuthException>().having(
              (error) => error.message,
              'message',
              'Date of birth must be before today.',
            ),
          ),
        );
      },
    );
  });

  group('Trackly Data Models Unit Tests', () {
    test('UserProfile.fromMap parses correctly', () {
      final map = {
        'user_id': 'f47ac10b-58cc-4372-a567-0e02b2c3d479',
        'username': 'omarmansour',
        'email': 'omar@example.com',
        'first_name': 'Omar',
        'second_name': 'Mansour',
        'dob': '1996-09-18',
        'is_working': true,
        'dependents_count': 0,
        'currency_code': 'EGP',
        'created_at': '2024-01-01T00:00:00Z',
      };

      final profile = UserProfile.fromMap(map, phone: '+201001234567');

      expect(profile.userId, 'f47ac10b-58cc-4372-a567-0e02b2c3d479');
      expect(profile.username, 'omarmansour');
      expect(profile.email, 'omar@example.com');
      expect(profile.firstName, 'Omar');
      expect(profile.secondName, 'Mansour');
      expect(profile.phoneNumber, '+201001234567');
      expect(profile.currencyCode, 'EGP');
    });

    test('CategoryModel.fromMap parses correctly', () {
      final map = {
        'category_id': 1,
        'user_id': null,
        'name': 'Food & Dining',
        'category_type': 'expense',
      };

      final cat = CategoryModel.fromMap(map);

      expect(cat.categoryId, 1);
      expect(cat.userId, isNull);
      expect(cat.name, 'Food & Dining');
      expect(cat.categoryType, 'expense');
    });

    test('TransactionModel.fromMap parses merchant transaction correctly', () {
      final map = {
        'transaction_id': 101,
        'user_id': 'f47ac10b-58cc-4372-a567-0e02b2c3d479',
        'category_id': 2,
        'tx_type': 'expense',
        'merchant_id': 5,
        'amount': 840.50,
        'occurred_at': '2024-11-25T18:42:00Z',
        'note': 'Grocery shopping',
        'merchants': {'name': 'Gourmet Supermarket'},
        'categories': {'name': 'Food & Dining'},
      };

      final tx = TransactionModel.fromMap(map);

      expect(tx.transactionId, 101);
      expect(tx.amount, 840.50);
      expect(tx.merchantName, 'Gourmet Supermarket');
      expect(tx.categoryName, 'Food & Dining');
    });

    test('DebtModel.fromMap parses debt entry correctly', () {
      final map = {
        'debt_id': 201,
        'user_id': 'f47ac10b-58cc-4372-a567-0e02b2c3d479',
        'direction': 'i_owe',
        'principal_amount': 500.0,
        'remaining_amount': 500.0,
        'status': 'open',
        'due_date': '2024-12-01',
        'created_at': '2024-11-20T10:00:00Z',
        'external_contacts': {'full_name': 'Ali Hassan'},
      };

      final debt = DebtModel.fromMap(map);

      expect(debt.debtId, 201);
      expect(debt.direction, 'i_owe');
      expect(debt.principalAmount, 500.0);
      expect(debt.counterpartyName, 'Ali Hassan');
    });
  });
}

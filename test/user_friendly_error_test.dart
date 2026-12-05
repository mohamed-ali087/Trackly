import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:trackly/utils/user_friendly_error.dart';

void main() {
  test(
    'turns the database insufficient-balance error into helpful guidance',
    () {
      final error = PostgrestException(
        message:
            'Insufficient available balance (0.00.2f EGP available, '
            '343.00.2f EGP requested).',
        code: 'P0001',
      );

      expect(
        userFriendlyErrorMessage(error),
        'Your available balance is too low for this transaction. '
        'Add funds or reduce the amount and try again.',
      );
    },
  );

  test('does not expose unknown database exception details', () {
    final error = PostgrestException(
      message: 'internal database statement details',
      code: 'XX000',
    );

    expect(
      userFriendlyErrorMessage(
        error,
        fallback: 'We could not save the transaction.',
      ),
      'We could not save the transaction.',
    );
  });

  test('replaces generic signup trigger errors with a clear message', () {
    const error = AuthException('Database error saving new user');

    expect(
      userFriendlyErrorMessage(error),
      'We couldn’t create your account because of a server issue. '
      'Please try again later.',
    );
  });

  test('does not expose technical auth exception details', () {
    const error = AuthException(
      'Unexpected PostgREST error with SQL state XX000',
    );

    expect(
      userFriendlyErrorMessage(
        error,
        fallback: 'Could not complete the request.',
      ),
      'Could not complete the request.',
    );
  });
}

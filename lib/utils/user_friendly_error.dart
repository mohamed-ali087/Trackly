import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

String userFriendlyErrorMessage(
  Object error, {
  String fallback = 'Something went wrong. Please try again.',
}) {
  if (error is PostgrestException) {
    // DEBUG: prints the real database error to the console (remove later).
    debugPrint(
      '[PostgrestException] code=${error.code} message=${error.message} '
      'details=${error.details} hint=${error.hint}',
    );
    return _databaseErrorMessage(error, fallback);
  }
  if (error is AuthException) {
    return _authErrorMessage(error, fallback);
  }
  if (error is TimeoutException) {
    return 'The request took too long. Check your connection and try again.';
  }
  if (error is FormatException) {
    return 'Some information could not be processed. Check your entries and try again.';
  }
  return fallback;
}

String _databaseErrorMessage(PostgrestException error, String fallback) {
  final message = error.message.toLowerCase();

  if (message.contains('insufficient available balance') ||
      message.contains('cannot add more to savings than available balance')) {
    return 'Your available balance is too low for this transaction. Add funds or reduce the amount and try again.';
  }
  if (message.contains('cannot withdraw more than savings balance')) {
    return 'Your savings balance is too low for this withdrawal.';
  }
  if (message.contains('exceeds remaining debt')) {
    return 'The payment is greater than the remaining debt.';
  }
  if (message.contains('trackly user') && message.contains('not found')) {
    return 'We couldn’t find that Trackly username. Check it and try again.';
  }

  switch (error.code) {
    case '23505':
      return 'That value is already in use. Please choose another.';
    case '23503':
      return 'This item is linked to other data and can’t be changed.';
    case '23514':
      return 'Some details are invalid. Review your entries and try again.';
    case '42501':
      return 'You don’t have permission to do that. Please sign in and try again.';
    case 'PGRST116':
      return 'That information is no longer available. Refresh and try again.';
    default:
      return fallback;
  }
}

String _authErrorMessage(AuthException error, String fallback) {
  final message = error.message.trim();
  final normalized = message.toLowerCase();

  if (normalized.contains('database error saving new user') ||
      normalized.contains('unexpected_failure')) {
    return 'We couldn’t create your account because of a server issue. Please try again later.';
  }
  if (normalized.contains('invalid login credentials')) {
    return 'Email or password is incorrect.';
  }
  if (normalized.contains('email not confirmed')) {
    return 'Please confirm your email before signing in.';
  }
  if (normalized.contains('user already registered')) {
    return 'An account with this email already exists.';
  }
  if (normalized.contains('weak password')) {
    return 'Choose a stronger password and try again.';
  }
  if (normalized.contains('rate limit')) {
    return 'Too many attempts. Please wait a moment and try again.';
  }

  final containsTechnicalDetails = RegExp(
    r'database|postgrest|pgrst|exception|stack trace|unexpected_failure|sql state',
  ).hasMatch(normalized);
  return message.isEmpty || containsTechnicalDetails ? fallback : message;
}

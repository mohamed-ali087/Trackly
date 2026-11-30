import 'package:flutter/material.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/sign_up.dart';
import 'screens/analytics/statistics_screen.dart';
import 'screens/transaction/transaction_person.dart';
import 'screens/transaction/transaction_history.dart';
import 'screens/transaction/savings.dart';
import 'screens/transaction/debts_bills.dart';

void main() {
  runApp(const TracklyApp());
}

class TracklyApp extends StatelessWidget {
  const TracklyApp({super.key});

  static const Color primaryPlum = Color(0xFF6B1D4C);
  static const Color bgColor = Color(0xFFFCF7F9);
  static const Color darkText = Color(0xFF331126);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Trackly',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: bgColor,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryPlum,
          primary: primaryPlum,
          surface: bgColor,
        ),
      ),
      initialRoute: '/debts-bills',
      routes: {
        '/login': (context) => const LoginScreen(),
        '/signup': (context) => const SignUpScreen(),
        '/statistics': (context) => const StatisticsScreen(),
        '/add-transaction-person': (context) =>
        const AddTransactionPersonScreen(),
        '/transaction-history': (context) => const TransactionHistoryScreen(),
        '/savings': (context) => const SavingsScreen(),
        '/debts-bills': (context) => const DebtsBillsScreen(),
      },
    );
  }
}
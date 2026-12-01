import 'package:flutter/material.dart';

import 'screens/dashboard/dashboard_screen.dart';
import 'screens/transaction/debts_bills.dart';
import 'screens/auth/login_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/transaction/savings.dart';
import 'screens/auth/sign_up.dart';
import 'screens/analytics/statistics_screen.dart';
import 'screens/transaction/transaction_history.dart';
import 'screens/transaction/transaction_merchant.dart';
import 'screens/transaction/transaction_person.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'services/supabase_service.dart';
import 'services/supabase_config.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (SupabaseConfig.url.isEmpty || SupabaseConfig.anonKey.isEmpty) {
    throw StateError(
      'Missing Supabase configuration. Provide SUPABASE_URL and '
      'SUPABASE_ANON_KEY with --dart-define.',
    );
  }
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.anonKey,
  );
  runApp(const TracklyApp());
}

class TracklyApp extends StatefulWidget {
  const TracklyApp({super.key});

  @override
  State<TracklyApp> createState() => _TracklyAppState();
}

class _TracklyAppState extends State<TracklyApp> {
  late Stream<AuthState> _authStates;
  Session? _initialSession;

  @override
  void initState() {
    super.initState();
    try {
      final client = Supabase.instance.client;
      _authStates = client.auth.onAuthStateChange;
      _initialSession = client.auth.currentSession;
    } catch (_) {
      _authStates = const Stream<AuthState>.empty();
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: _authStates,
      initialData: AuthState(AuthChangeEvent.initialSession, _initialSession),
      builder: (context, snapshot) {
        final isAuthenticated =
            snapshot.data?.session != null || SupabaseService.isAuthenticated;

        return MaterialApp(
          title: 'Trackly',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            scaffoldBackgroundColor: TracklyColors.bgCanvas,
            colorScheme: ColorScheme.fromSeed(
              seedColor: TracklyColors.plumMid,
              primary: TracklyColors.plumMid,
              surface: TracklyColors.surfaceWhite,
            ),
          ),
          initialRoute: isAuthenticated ? '/dashboard' : '/login',
          onGenerateRoute: (settings) {
            final protectedRoutes = {
              '/dashboard',
              '/statistics',
              '/profile',
              '/debts',
              '/savings',
              '/history',
              '/add-transaction',
              '/add-transaction-person',
            };
            if (protectedRoutes.contains(settings.name) && !isAuthenticated) {
              return MaterialPageRoute(
                settings: const RouteSettings(name: '/login'),
                builder: (_) => const LoginScreen(),
              );
            }
            return null;
          },
          routes: {
            '/login': (_) => const LoginScreen(),
            '/signup': (_) => const SignUpScreen(),
            '/dashboard': (_) => const TracklyShell(initialIndex: 1),
            '/statistics': (_) => const TracklyShell(initialIndex: 0),
            '/profile': (_) => const TracklyShell(initialIndex: 2),
            '/debts': (_) => const DebtsBillsScreen(),
            '/savings': (_) => const SavingsScreen(),
            '/history': (_) => const TransactionHistoryScreen(),
            '/add-transaction': (_) => const AddTransactionMerchantScreen(),
            '/add-transaction-person': (_) =>
                const AddTransactionPersonScreen(),
          },
        );
      },
    );
  }
}

class TracklyShell extends StatefulWidget {
  final int initialIndex;

  const TracklyShell({super.key, this.initialIndex = 1});

  @override
  State<TracklyShell> createState() => _TracklyShellState();
}

class _TracklyShellState extends State<TracklyShell> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void _openTab(int index) {
    if (index == _currentIndex) return;
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      const StatisticsScreen(embedInShell: true),
      const DashboardScreen(embedInShell: true),
      const ProfileScreen(embedInShell: true),
    ];

    return Scaffold(
      backgroundColor: TracklyColors.bgCanvas,
      body: IndexedStack(index: _currentIndex, children: screens),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(24, 4, 24, 16),
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            color: TracklyColors.surfaceWhite,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: TracklyColors.roseSoft),
            boxShadow: [
              BoxShadow(
                color: TracklyColors.plumMid.withValues(alpha: 0.10),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _ShellNavButton(
                icon: Icons.bar_chart_rounded,
                tooltip: 'Statistics',
                selected: _currentIndex == 0,
                onTap: () => _openTab(0),
              ),
              _ShellNavButton(
                icon: Icons.home_outlined,
                tooltip: 'Home',
                selected: _currentIndex == 1,
                onTap: () => _openTab(1),
              ),
              _ShellNavButton(
                icon: Icons.person_outline_rounded,
                tooltip: 'Profile',
                selected: _currentIndex == 2,
                onTap: () => _openTab(2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShellNavButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  const _ShellNavButton({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: selected ? TracklyColors.roseChipActive : Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 23,
            color: selected ? TracklyColors.plumMid : TracklyColors.textMuted,
          ),
        ),
      ),
    );
  }
}

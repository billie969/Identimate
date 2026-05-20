import 'package:flutter/material.dart';
import 'package:identimate_test1/app/app_routes.dart';
import 'package:identimate_test1/core/app_chrome.dart';
import 'package:identimate_test1/features/auth/data/auth_repository.dart';
import 'package:identimate_test1/features/history/presentation/screens/history_screen.dart';
import 'package:identimate_test1/features/home/presentation/screens/home_screen.dart';
import 'package:identimate_test1/features/library/presentation/screens/library_folders_screen.dart';
import 'package:identimate_test1/features/profile/presentation/screens/profile_screen.dart';
import 'package:identimate_test1/shared/models/app_user_session.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  final _authRepository = AuthRepository();

  AppUserSession? _session;
  int _selectedIndex = 0;
  bool _isLoading = true;
  bool _redirectScheduled = false;

  @override
  void initState() {
    super.initState();
    _loadSession();
  }

  Future<void> _loadSession() async {
    final session = await _authRepository.getActiveSession();
    if (!mounted) return;

    if (session == null) {
      _redirectToLogin();
      return;
    }

    setState(() {
      _session = session;
      _isLoading = false;
    });
  }

  Future<void> _refreshSession() async {
    final session = await _authRepository.getActiveSession();
    if (!mounted || session == null) return;
    setState(() => _session = session);
  }

  void _redirectToLogin() {
    if (_redirectScheduled) return;
    _redirectScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.login,
        (route) => false,
      );
    });
  }

  Future<void> _handleLogout() async {
    await _authRepository.logout();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.login,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: AppBackground(
          child: Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    final session = _session;
    if (session == null) {
      return const SizedBox.shrink();
    }

    final pages = [
      HomeScreen(
        session: session,
        onProfileUpdated: _refreshSession,
      ),
      const LibraryFoldersScreen(),
      HistoryScreen(session: session),
      ProfileScreen(
        session: session,
        onLogout: _handleLogout,
        onProfileUpdated: _refreshSession,
      ),
    ];

    return Scaffold(
      backgroundColor: AppPalette.background,
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _selectedIndex,
            children: pages,
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_copy_outlined),
            selectedIcon: Icon(Icons.folder_copy_rounded),
            label: 'Library',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history_rounded),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

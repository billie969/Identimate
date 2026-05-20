import 'package:flutter/material.dart';
import 'package:identimate_test1/app/app_routes.dart';
import 'package:identimate_test1/core/app_chrome.dart';
import 'package:identimate_test1/features/auth/data/auth_repository.dart';
import 'package:identimate_test1/shared/widgets/app_page_scaffold.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final _authRepository = AuthRepository();
  String _statusText = 'Menyiapkan sesi terakhir...';

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final session = await _authRepository.getActiveSession();
    if (!mounted) return;

    setState(() {
      _statusText =
          session == null ? 'Belum ada sesi aktif, arahkan ke login.' : 'Sesi ditemukan, membuka dashboard.';
    });

    await Future.delayed(const Duration(milliseconds: 850));
    if (!mounted) return;

    Navigator.of(context).pushReplacementNamed(
      session == null ? AppRoutes.login : AppRoutes.main,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppPageScaffold(
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Identimate',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppPalette.textPrimary,
            ),
          ),
          const SizedBox(height: 24),
          const SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(strokeWidth: 2.2),
          ),
          const SizedBox(height: 18),
          Text(
            _statusText,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppPalette.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

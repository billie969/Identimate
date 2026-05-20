import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:identimate_test1/core/app_chrome.dart';
import 'package:identimate_test1/core/app_database.dart';
import 'package:identimate_test1/core/session_role.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _npmController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _isPasswordVisible = false;
  String? _errorMessage;

  static const String _adminNpm = '2415061';
  static const String _adminPassword = 'admin123';

  String _resolveRole(String npm, String password) {
    if (npm == _adminNpm && password == _adminPassword) return SessionRole.admin;
    return SessionRole.viewer;
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    await Future.delayed(const Duration(milliseconds: 700));

    try {
      final npm = _npmController.text.trim();
      final password = _passwordController.text;
      final role = _resolveRole(npm, password);
      final prefs = await SharedPreferences.getInstance();
      String userName;

      final isAdmin = role == SessionRole.admin;
      if (isAdmin) {
        userName = 'Admin';
      } else {
        final dbUser = await AppDatabase.instance.authenticateUser(
          npm: npm,
          password: password,
        );

        if (dbUser != null) {
          userName = dbUser['name']?.toString() ?? 'Mahasiswa $npm';
        } else {
          final oldPassword = prefs.getString('registered_password_$npm');
          if (oldPassword == null || oldPassword != password) {
            throw Exception('NPM atau password salah');
          }

          final registeredName =
              _findRegisteredNameByNpm(
                prefs.getStringList('registered_accounts') ?? [],
                npm,
              ) ??
              prefs.getString('registered_name_$npm');
          userName =
              (registeredName != null && registeredName.isNotEmpty)
                  ? registeredName
                  : 'Mahasiswa $npm';

          await AppDatabase.instance.upsertUser(
            npm: npm,
            name: userName,
            password: password,
          );
        }
      }

      await prefs.setString('user_name', userName);
      await prefs.setString('user_nim', npm);
      await prefs.setString(SessionRole.roleKey, role);
      final postingan = prefs.getInt('postingan_$npm') ?? 0;
      await prefs.setInt('postingan', postingan);
      await prefs.setInt('angkatan', 27);

      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed('/home');
    } catch (e) {
      setState(() => _errorMessage = 'Login gagal: $e');
    }

    if (!mounted) return;
    setState(() => _isLoading = false);
  }

  @override
  void dispose() {
    _npmController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _findRegisteredNameByNpm(List<String> rawAccounts, String npm) {
    for (final raw in rawAccounts) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map && decoded['npm']?.toString() == npm) {
          final name = decoded['name']?.toString();
          if (name != null && name.isNotEmpty) return name;
        }
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AppHeroBanner(
                      title: 'Welcome Back',
                      subtitle:
                          'Masuk ke Identimate untuk mengelola kegiatan, kehadiran, dan dokumentasi mahasiswa dengan lebih rapi.',
                      icon: Icons.admin_panel_settings_outlined,
                    ),
                    const SizedBox(height: 18),
                    AppPanel(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const AppSectionTitle(
                              title: 'Masuk Akun',
                              subtitle: 'Gunakan NPM dan password yang sudah terdaftar.',
                            ),
                            const SizedBox(height: 18),
                            TextFormField(
                              controller: _npmController,
                              keyboardType: TextInputType.number,
                              style: const TextStyle(color: AppPalette.textPrimary),
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(10),
                              ],
                              decoration: const InputDecoration(
                                labelText: 'NPM',
                                prefixIcon: Icon(Icons.badge_outlined),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) return 'NPM wajib diisi';
                                if (value.length < 7) return 'NPM minimal 7 digit';
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _passwordController,
                              obscureText: !_isPasswordVisible,
                              style: const TextStyle(color: AppPalette.textPrimary),
                              decoration: InputDecoration(
                                labelText: 'Password',
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _isPasswordVisible
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                  onPressed: () => setState(
                                    () => _isPasswordVisible = !_isPasswordVisible,
                                  ),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) return 'Password wajib diisi';
                                if (value.length < 6) return 'Password minimal 6 karakter';
                                return null;
                              },
                            ),
                            if (_errorMessage != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0x33E57373),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: const Color(0xFF9D4A4A)),
                                ),
                                child: Text(
                                  _errorMessage!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Color(0xFFFFC7C7)),
                                ),
                              ),
                            ],
                            const SizedBox(height: 18),
                            FilledButton(
                              onPressed: _isLoading ? null : _handleLogin,
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Text('Login'),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () => Navigator.pushNamed(context, '/forgot'),
                              child: const Text('Lupa Password?'),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 4,
                              children: [
                                const Text(
                                  'Belum punya akun?',
                                  style: TextStyle(color: AppPalette.textSecondary),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pushNamed(context, '/register'),
                                  child: const Text('Daftar'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            const AppMetricChip(
                              icon: Icons.verified_user_outlined,
                              label: 'Demo admin',
                              value: '2415061 / admin123',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

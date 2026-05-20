import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:identimate_test1/core/app_chrome.dart';
import 'package:identimate_test1/core/app_database.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _npmController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;

  void register() {
    final name = _nameController.text.trim();
    final npm = _npmController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (name.isEmpty || npm.isEmpty || password.isEmpty || confirmPassword.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Semua field harus diisi')));
    } else if (!RegExp(r'^\d+$').hasMatch(npm)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('NPM hanya boleh berisi angka')));
    } else if (password != confirmPassword) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password tidak cocok')));
    } else if (password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password minimal 6 karakter')));
    } else {
      _saveRegistration(name: name, npm: npm, password: password);
    }
  }

  Future<void> _saveRegistration({
    required String name,
    required String npm,
    required String password,
  }) async {
    await AppDatabase.instance.upsertUser(
      npm: npm,
      name: name,
      password: password,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('registered_name_$npm', name);
    await prefs.setString('registered_password_$npm', password);

    final accountList = prefs.getStringList('registered_accounts') ?? [];
    final nowIso = DateTime.now().toIso8601String();
    final updated = <String>[];
    var replaced = false;

    for (final raw in accountList) {
      try {
        final map = jsonDecode(raw);
        if (map is Map && map['npm']?.toString() == npm) {
          updated.add(
            jsonEncode({
              'name': name,
              'npm': npm,
              'password': password,
              'updatedAt': nowIso,
              'createdAt': map['createdAt'] ?? nowIso,
            }),
          );
          replaced = true;
        } else {
          updated.add(raw);
        }
      } catch (_) {
        updated.add(raw);
      }
    }

    if (!replaced) {
      updated.add(
        jsonEncode({
          'name': name,
          'npm': npm,
          'password': password,
          'createdAt': nowIso,
          'updatedAt': nowIso,
        }),
      );
    }

    await prefs.setStringList('registered_accounts', updated);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Registrasi berhasil untuk $name ($npm)')),
    );
    Navigator.pop(context);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _npmController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Akun')),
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
                      title: 'Buat Akun Baru',
                      subtitle:
                          'Lengkapi identitas mahasiswa agar data profil, homepage, dan absensi tersimpan lebih rapi.',
                      icon: Icons.person_add_alt_1_outlined,
                    ),
                    const SizedBox(height: 18),
                    AppPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const AppSectionTitle(
                            title: 'Registrasi',
                            subtitle: 'Nama dan NPM akan dipakai di homepage serta data event.',
                          ),
                          const SizedBox(height: 18),
                          TextField(
                            controller: _nameController,
                            style: const TextStyle(color: AppPalette.textPrimary),
                            decoration: const InputDecoration(
                              labelText: 'Nama',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _npmController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                            style: const TextStyle(color: AppPalette.textPrimary),
                            decoration: const InputDecoration(
                              labelText: 'NPM',
                              prefixIcon: Icon(Icons.badge_outlined),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _passwordController,
                            obscureText: !_isPasswordVisible,
                            style: const TextStyle(color: AppPalette.textPrimary),
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                onPressed: () => setState(
                                  () => _isPasswordVisible = !_isPasswordVisible,
                                ),
                                icon: Icon(
                                  _isPasswordVisible
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _confirmPasswordController,
                            obscureText: !_isConfirmPasswordVisible,
                            style: const TextStyle(color: AppPalette.textPrimary),
                            decoration: InputDecoration(
                              labelText: 'Konfirmasi Password',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                onPressed: () => setState(
                                  () => _isConfirmPasswordVisible = !_isConfirmPasswordVisible,
                                ),
                                icon: Icon(
                                  _isConfirmPasswordVisible
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          FilledButton(
                            onPressed: register,
                            child: const Text('Daftar'),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Sudah punya akun? Login'),
                          ),
                        ],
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

import 'dart:convert';

import 'package:identimate_test1/core/app_database.dart';
import 'package:identimate_test1/core/services/session_service.dart';
import 'package:identimate_test1/core/session_role.dart';
import 'package:identimate_test1/features/auth/data/auth_repository.dart';
import 'package:identimate_test1/features/profile/data/profile_exception.dart';
import 'package:identimate_test1/shared/models/app_user.dart';
import 'package:identimate_test1/shared/models/app_user_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileRepository {
  ProfileRepository({
    AppDatabase? database,
    SessionService? sessionService,
    AuthRepository? authRepository,
  })  : _database = database ?? AppDatabase.instance,
        _sessionService = sessionService ?? SessionService(),
        _authRepository = authRepository ?? AuthRepository();

  final AppDatabase _database;
  final SessionService _sessionService;
  final AuthRepository _authRepository;

  Future<AppUserSession?> getActiveSession() {
    return _authRepository.getActiveSession();
  }

  Future<AppUser?> getActiveUser() {
    return _authRepository.getActiveUser();
  }

  Future<AppUserSession> updateActiveProfile({
    required String name,
    required String npm,
  }) async {
    final activeSession = await _authRepository.getActiveSession();
    if (activeSession == null) {
      throw ProfileException('Sesi aktif tidak ditemukan.');
    }
    if (activeSession.role == SessionRole.admin) {
      throw ProfileException('Akun admin demo tidak dapat diubah.');
    }

    final normalizedName = _normalizeName(name);
    final normalizedNpm = npm.trim();
    final currentUser = await _database.findUserByNpm(activeSession.npm);

    if (currentUser == null) {
      throw ProfileException('Data pengguna tidak ditemukan di database.');
    }
    if (normalizedNpm != activeSession.npm) {
      final anotherUser = await _database.findUserByNpm(normalizedNpm);
      if (anotherUser != null) {
        throw ProfileException('NPM sudah dipakai oleh akun lain.');
      }
    }

    await _database.updateUserProfile(
      currentNpm: activeSession.npm,
      newNpm: normalizedNpm,
      newName: normalizedName,
    );

    await _migrateScopedPreferenceData(
      oldNpm: activeSession.npm,
      newNpm: normalizedNpm,
      newName: normalizedName,
      password: currentUser['password']?.toString() ?? '',
    );

    final updatedSession = AppUserSession(
      npm: normalizedNpm,
      name: normalizedName,
      role: activeSession.role,
      lastLoginAt: DateTime.now(),
    );

    await _database.createSession(
      userNpm: updatedSession.npm,
      userName: updatedSession.name,
      role: updatedSession.role,
    );
    await _sessionService.persistSession(updatedSession);

    return updatedSession;
  }

  Future<void> _migrateScopedPreferenceData({
    required String oldNpm,
    required String newNpm,
    required String newName,
    required String password,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('registered_name_$newNpm', newName);
    if (password.isNotEmpty) {
      await prefs.setString('registered_password_$newNpm', password);
    }

    if (oldNpm != newNpm) {
      await _copyStringListPref(prefs, 'photo_posts_$oldNpm', 'photo_posts_$newNpm');
      await _copyIntPref(prefs, 'postingan_$oldNpm', 'postingan_$newNpm');
      await _copyStringPref(prefs, 'last_location_$oldNpm', 'last_location_$newNpm');
      await _copyStringPref(prefs, 'last_open_at_$oldNpm', 'last_open_at_$newNpm');

      await prefs.remove('registered_name_$oldNpm');
      await prefs.remove('registered_password_$oldNpm');
      await prefs.remove('photo_posts_$oldNpm');
      await prefs.remove('postingan_$oldNpm');
      await prefs.remove('last_location_$oldNpm');
      await prefs.remove('last_open_at_$oldNpm');
    }

    final rawAccounts = prefs.getStringList('registered_accounts') ?? <String>[];
    final updatedAccounts = <String>[];
    var updatedExistingAccount = false;
    for (final raw in rawAccounts) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map && decoded['npm']?.toString() == oldNpm) {
          updatedExistingAccount = true;
          updatedAccounts.add(
            jsonEncode({
              'name': newName,
              'npm': newNpm,
              'password': password,
              'createdAt': decoded['createdAt'] ?? DateTime.now().toIso8601String(),
              'updatedAt': DateTime.now().toIso8601String(),
            }),
          );
        } else {
          updatedAccounts.add(raw);
        }
      } catch (_) {
        updatedAccounts.add(raw);
      }
    }

    if (!updatedExistingAccount) {
      updatedAccounts.add(
        jsonEncode({
          'name': newName,
          'npm': newNpm,
          'password': password,
          'createdAt': DateTime.now().toIso8601String(),
          'updatedAt': DateTime.now().toIso8601String(),
        }),
      );
    }

    await prefs.setStringList('registered_accounts', updatedAccounts);
  }

  Future<void> _copyStringPref(
    SharedPreferences prefs,
    String oldKey,
    String newKey,
  ) async {
    final value = prefs.getString(oldKey);
    if (value != null) {
      await prefs.setString(newKey, value);
    }
  }

  Future<void> _copyStringListPref(
    SharedPreferences prefs,
    String oldKey,
    String newKey,
  ) async {
    final value = prefs.getStringList(oldKey);
    if (value != null) {
      await prefs.setStringList(newKey, value);
    }
  }

  Future<void> _copyIntPref(
    SharedPreferences prefs,
    String oldKey,
    String newKey,
  ) async {
    final value = prefs.getInt(oldKey);
    if (value != null) {
      await prefs.setInt(newKey, value);
    }
  }

  String _normalizeName(String value) {
    return value
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .join(' ');
  }
}

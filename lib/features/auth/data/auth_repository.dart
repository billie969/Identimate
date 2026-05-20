import 'dart:convert';

import 'package:identimate_test1/core/app_database.dart';
import 'package:identimate_test1/core/services/session_service.dart';
import 'package:identimate_test1/core/session_role.dart';
import 'package:identimate_test1/features/auth/data/auth_exception.dart';
import 'package:identimate_test1/shared/models/app_user.dart';
import 'package:identimate_test1/shared/models/app_user_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthRepository {
  AuthRepository({
    AppDatabase? database,
    SessionService? sessionService,
  })  : _database = database ?? AppDatabase.instance,
        _sessionService = sessionService ?? SessionService();

  final AppDatabase _database;
  final SessionService _sessionService;

  static const adminNpm = '2415061';
  static const adminPassword = 'admin123';
  static const adminName = 'Admin Identimate';

  Future<void> register({
    required String name,
    required String npm,
    required String password,
  }) async {
    final normalizedName = _normalizeName(name);
    final normalizedNpm = npm.trim();

    final existingUser = await _database.findUserByNpm(normalizedNpm);
    if (existingUser != null) {
      throw AuthException('NPM sudah terdaftar. Silakan login.');
    }

    await _database.upsertUser(
      npm: normalizedNpm,
      name: normalizedName,
      password: password,
    );
    await _persistLegacyRegistration(
      name: normalizedName,
      npm: normalizedNpm,
      password: password,
    );
  }

  Future<AppUserSession> login({
    required String npm,
    required String password,
  }) async {
    final normalizedNpm = npm.trim();

    if (normalizedNpm == adminNpm && password == adminPassword) {
      final adminSession = AppUserSession(
        npm: normalizedNpm,
        name: adminName,
        role: SessionRole.admin,
        lastLoginAt: DateTime.now(),
      );
      await _persistSession(adminSession);
      return adminSession;
    }

    var userRow = await _database.authenticateUser(
      npm: normalizedNpm,
      password: password,
    );
    userRow ??= await _migrateLegacyUserIfNeeded(
      npm: normalizedNpm,
      password: password,
    );

    if (userRow == null) {
      throw AuthException('NPM atau password salah.');
    }

    final session = AppUserSession(
      npm: normalizedNpm,
      name: userRow['name']?.toString() ?? 'Mahasiswa $normalizedNpm',
      role: SessionRole.student,
      lastLoginAt: DateTime.now(),
    );
    await _persistSession(session);
    return session;
  }

  Future<AppUserSession?> getActiveSession() async {
    final dbSession = await _database.fetchActiveSession();
    if (dbSession != null) {
      return AppUserSession.fromMap(dbSession);
    }

    final storedSession = await _sessionService.readSession();
    if (storedSession != null) {
      await _database.createSession(
        userNpm: storedSession.npm,
        userName: storedSession.name,
        role: storedSession.role,
      );
    }
    return storedSession;
  }

  Future<AppUser?> getActiveUser() async {
    final session = await getActiveSession();
    if (session == null || session.role == SessionRole.admin) {
      return null;
    }

    final userRow = await _database.findUserByNpm(session.npm);
    if (userRow == null) return null;
    return AppUser.fromMap(userRow);
  }

  Future<void> logout() async {
    await _database.clearActiveSessions();
    await _sessionService.clearSession();
  }

  Future<void> _persistSession(AppUserSession session) async {
    await _database.createSession(
      userNpm: session.npm,
      userName: session.name,
      role: session.role,
    );
    await _sessionService.persistSession(session);
  }

  Future<Map<String, dynamic>?> _migrateLegacyUserIfNeeded({
    required String npm,
    required String password,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final storedPassword = prefs.getString('registered_password_$npm');
    if (storedPassword == null || storedPassword != password) {
      return null;
    }

    final fallbackName =
        prefs.getString('registered_name_$npm') ??
        _findRegisteredNameByNpm(
          prefs.getStringList('registered_accounts') ?? const [],
          npm,
        ) ??
        'Mahasiswa $npm';

    await _database.upsertUser(
      npm: npm,
      name: fallbackName,
      password: password,
    );
    return _database.findUserByNpm(npm);
  }

  Future<void> _persistLegacyRegistration({
    required String name,
    required String npm,
    required String password,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('registered_name_$npm', name);
    await prefs.setString('registered_password_$npm', password);

    final rawAccounts = prefs.getStringList('registered_accounts') ?? <String>[];
    final now = DateTime.now().toIso8601String();
    final updatedAccounts = <String>[];
    var replaced = false;

    for (final raw in rawAccounts) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map && decoded['npm']?.toString() == npm) {
          updatedAccounts.add(
            jsonEncode({
              'name': name,
              'npm': npm,
              'password': password,
              'createdAt': decoded['createdAt'] ?? now,
              'updatedAt': now,
            }),
          );
          replaced = true;
        } else {
          updatedAccounts.add(raw);
        }
      } catch (_) {
        updatedAccounts.add(raw);
      }
    }

    if (!replaced) {
      updatedAccounts.add(
        jsonEncode({
          'name': name,
          'npm': npm,
          'password': password,
          'createdAt': now,
          'updatedAt': now,
        }),
      );
    }

    await prefs.setStringList('registered_accounts', updatedAccounts);
  }

  String? _findRegisteredNameByNpm(List<String> rawAccounts, String npm) {
    for (final raw in rawAccounts) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map && decoded['npm']?.toString() == npm) {
          final name = decoded['name']?.toString();
          if (name != null && name.isNotEmpty) {
            return name;
          }
        }
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  String _normalizeName(String value) {
    return value
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .join(' ');
  }
}

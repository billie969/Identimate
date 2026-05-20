import 'package:identimate_test1/core/session_role.dart';
import 'package:identimate_test1/shared/models/app_user_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SessionService {
  static const _userNameKey = 'user_name';
  static const _userNpmKey = 'user_nim';
  static const _lastLoginKey = 'last_login_at';

  Future<void> persistSession(AppUserSession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userNameKey, session.name);
    await prefs.setString(_userNpmKey, session.npm);
    await prefs.setString(SessionRole.roleKey, session.role);
    await prefs.setString(_lastLoginKey, session.lastLoginAt.toIso8601String());
  }

  Future<AppUserSession?> readSession() async {
    final prefs = await SharedPreferences.getInstance();
    final npm = prefs.getString(_userNpmKey);
    final name = prefs.getString(_userNameKey);
    if (npm == null || npm.isEmpty || name == null || name.isEmpty) {
      return null;
    }

    return AppUserSession(
      npm: npm,
      name: name,
      role: prefs.getString(SessionRole.roleKey) ?? SessionRole.viewer,
      lastLoginAt: DateTime.tryParse(prefs.getString(_lastLoginKey) ?? '') ?? DateTime.now(),
    );
  }

  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userNameKey);
    await prefs.remove(_userNpmKey);
    await prefs.remove(SessionRole.roleKey);
    await prefs.remove(_lastLoginKey);
  }
}

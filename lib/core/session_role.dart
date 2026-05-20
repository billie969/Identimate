import 'package:shared_preferences/shared_preferences.dart';

class SessionRole {
  static const String roleKey = 'user_role';
  static const String admin = 'admin';
  static const String viewer = 'viewer';
  static const String student = viewer;

  static Future<String> getRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(roleKey) ?? viewer;
  }

  static Future<bool> isAdmin() async {
    final role = await getRole();
    return role == admin;
  }

  static String displayLabel(String role) {
    if (role == admin) return 'Admin';
    return 'Mahasiswa';
  }
}

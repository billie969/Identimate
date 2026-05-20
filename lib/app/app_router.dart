import 'package:flutter/material.dart';
import 'package:identimate_test1/app/app_routes.dart';
import 'package:identimate_test1/features/auth/presentation/screens/login_screen.dart';
import 'package:identimate_test1/features/auth/presentation/screens/register_screen.dart';
import 'package:identimate_test1/features/auth/presentation/screens/splash_screen.dart';
import 'package:identimate_test1/features/navigation/presentation/main_navigation_screen.dart';
import 'package:identimate_test1/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:identimate_test1/lupa_password.dart';

class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.splash:
        return MaterialPageRoute(builder: (_) => const SplashScreen());
      case AppRoutes.login:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case AppRoutes.register:
        return MaterialPageRoute(builder: (_) => const RegisterScreen());
      case AppRoutes.main:
        return MaterialPageRoute(builder: (_) => const MainNavigationScreen());
      case AppRoutes.editProfile:
        return MaterialPageRoute(builder: (_) => const EditProfileScreen());
      case AppRoutes.forgotPassword:
        return MaterialPageRoute(builder: (_) => const ForgotPasswordScreen());
      default:
        return MaterialPageRoute(builder: (_) => const SplashScreen());
    }
  }
}

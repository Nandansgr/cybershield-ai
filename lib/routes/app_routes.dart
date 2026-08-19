import 'package:flutter/material.dart';
import '../screens/auth/login_screen.dart';
import '../screens/main_shell.dart';

class AppRoutes {
  static const String login = '/login';
  static const String home = '/home';
  static const String dashboard = '/dashboard';
  static const String traffic = '/traffic';
  static const String packets = '/packets';
  static const String attacks = '/attacks';
  static const String detection = '/detection';
  static const String logs = '/logs';
  static const String analytics = '/analytics';
  static const String reports = '/reports';
  static const String settings = '/settings';
  static const String help = '/help';
  static const String about = '/about';

  static Map<String, WidgetBuilder> get routes {
    return {
      login: (context) => const LoginScreen(),
      home: (context) => const MainShell(),
      dashboard: (context) => const MainShell(initialIndex: 0),
      traffic: (context) => const MainShell(initialIndex: 1),
      packets: (context) => const MainShell(initialIndex: 2),
      attacks: (context) => const MainShell(initialIndex: 3),
      detection: (context) => const MainShell(initialIndex: 4),
      logs: (context) => const MainShell(initialIndex: 5),
      analytics: (context) => const MainShell(initialIndex: 6),
      reports: (context) => const MainShell(initialIndex: 7),
      settings: (context) => const MainShell(initialIndex: 8),
      help: (context) => const MainShell(initialIndex: 9),
      about: (context) => const MainShell(initialIndex: 10),
    };
  }
}

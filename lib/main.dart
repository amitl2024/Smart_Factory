import 'package:factory_main/admin/add_machine_page.dart';
import 'package:factory_main/admin/machine_admin_page.dart';
import 'package:factory_main/provider/admin_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';

import 'auth/auth_provider.dart';
import 'auth/login_page.dart';
import 'auth/signup_page.dart';
import 'theme_provider.dart';
import 'provider/machine_provider.dart';
import 'provider/maintenance_provider.dart';
import 'technician/tech_home_page.dart';
import 'admin/admin_dashboard_page.dart';
import 'admin/spare_part_requests_page.dart';
import 'technician/add_maintenance_log_page.dart';
import 'technician/maintenance_history_page.dart';
import 'admin/maintenance_calendar_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => MachineProvider()),
        ChangeNotifierProvider(create: (_) => MaintenanceProvider()),
        ChangeNotifierProvider(create: (_) => AdminProvider()),
      ],
      child: Consumer2<AuthProvider, ThemeProvider>(
        builder: (context, auth, theme, _) {
          return MaterialApp(
            key: ValueKey<String>(
              'app-${auth.user?.uid ?? "guest"}-${auth.userRole}',
            ),
            debugShowCheckedModeBanner: false,
            title: 'Factory Maintenance',
            theme: theme.lightTheme.copyWith(
              pageTransitionsTheme: const PageTransitionsTheme(
                builders: {
                  TargetPlatform.android: CupertinoPageTransitionsBuilder(),
                  TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
                  TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
                  TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
                  TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
                  TargetPlatform.fuchsia: FadeUpwardsPageTransitionsBuilder(),
                },
              ),
            ),
            darkTheme: theme.darkTheme.copyWith(
              pageTransitionsTheme: const PageTransitionsTheme(
                builders: {
                  TargetPlatform.android: CupertinoPageTransitionsBuilder(),
                  TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
                  TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
                  TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
                  TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
                  TargetPlatform.fuchsia: FadeUpwardsPageTransitionsBuilder(),
                },
              ),
            ),
            themeMode: theme.themeMode,
            home: _handleHome(auth),
            routes: {
              '/login': (_) => const LoginPage(),
              '/signup': (_) => const SignupPage(),
              '/technician': (_) => const TechnicianHomePage(),
              '/admin': (_) => const AdminDashboardPage(),
              '/addLog': (_) => const AddMaintenanceLogPage(),
              '/history': (_) => const MaintenanceHistoryPage(),
              '/addMachine': (_) => const AddMachinePage(),
              '/manageMachines': (_) => const ManageMachinesPage(),
              '/calendar': (_) => const MaintenanceCalendarPage(),
              '/requests': (_) => const SparePartRequestsPage(),
            },
          );
        },
      ),
    );
  }

  Widget _handleHome(AuthProvider auth) {
    if (auth.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (auth.isAuthenticated) {
      if (auth.userRole == 'admin') {
        return const AdminDashboardPage();
      } else {
        return const TechnicianHomePage();
      }
    }

    return const LoginPage();
  }
}

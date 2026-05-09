import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/today/today_screen.dart';
import '../features/medicines/medicine_list_screen.dart';
import '../features/medicines/add_medicine_screen.dart';
import '../features/medicines/medicine_detail_screen.dart';
import '../features/progress/progress_screen.dart';
import '../features/settings/settings_screen.dart';
import '../shared/widgets/app_shell.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/onboarding',
    redirect: (context, state) async {
      final prefs = await SharedPreferences.getInstance();
      final onboardingComplete =
          prefs.getBool(AppConstants.keyOnboardingComplete) ?? false;

      if (state.matchedLocation == '/onboarding' && onboardingComplete) {
        return '/today';
      }
      if (state.matchedLocation != '/onboarding' && !onboardingComplete) {
        return '/onboarding';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: '/today',
            pageBuilder: (context, state) => NoTransitionPage(
              child: const TodayScreen(),
            ),
          ),
          GoRoute(
            path: '/medicines',
            pageBuilder: (context, state) => NoTransitionPage(
              child: const MedicineListScreen(),
            ),
          ),
          GoRoute(
            path: '/progress',
            pageBuilder: (context, state) => NoTransitionPage(
              child: const ProgressScreen(),
            ),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (context, state) => NoTransitionPage(
              child: const SettingsScreen(),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/medicine/add',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AddMedicineScreen(),
      ),
      GoRoute(
        path: '/medicine/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);
          return MedicineDetailScreen(medicineId: id);
        },
      ),
      GoRoute(
        path: '/medicine/:id/edit',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);
          return AddMedicineScreen(editMedicineId: id);
        },
      ),
    ],
  );
});

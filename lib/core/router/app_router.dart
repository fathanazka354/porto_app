import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../../features/age_verification/presentation/age_verification_screen.dart';
import '../../features/webview/presentation/webview_screen.dart';
import '../constants/app_constants.dart';
import '../utils/storage_service.dart';

class AppRouter {
  static final _rootNavigatorKey = GlobalKey<NavigatorState>();
  
  static GoRouter get router => _router;
  
  static final GoRouter _router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    routes: [
      // Splash Route
      GoRoute(
        path: '/splash',
        name: 'splash',
        builder: (context, state) => SplashScreen(
          onComplete: () => _handleSplashComplete(context),
        ),
      ),
      
      // Age Verification Route
      GoRoute(
        path: '/age-verification',
        name: 'age_verification',
        builder: (context, state) => AgeVerificationScreen(
          onVerified: () => _handleAgeVerified(context),
        ),
      ),
      
      // WebView Route
      GoRoute(
        path: '/webview',
        name: 'webview',
        builder: (context, state) {
          final url = state.uri.queryParameters['url'] ?? AppConstants.defaultUrl;
          return WebViewScreen(initialUrl: url);
        },
      ),
    ],
    redirect: (context, state) {
      // Tidak perlu redirect logic di sini karena sudah handle di splash
      return null;
    },
  );
  
  static void _handleSplashComplete(BuildContext context) {
    // Check if age verification is completed
    final isAgeVerified = StorageService.instance.getBool(
      AppConstants.ageVerificationKey,
    );
    
    if (isAgeVerified) {
      // Langsung ke WebView
      context.goNamed('webview');
    } else {
      // Ke age verification dulu
      context.goNamed('age_verification');
    }
  }
  
  static void _handleAgeVerified(BuildContext context) {
    // Setelah age verification berhasil, langsung ke WebView
    context.goNamed('webview');
  }
  
  // Helper methods for navigation
  static void goToSplash(BuildContext context) {
    context.goNamed('splash');
  }
  
  static void goToAgeVerification(BuildContext context) {
    context.goNamed('age_verification');
  }
  
  static void goToWebView(BuildContext context, {String? url}) {
    if (url != null) {
      context.goNamed('webview', queryParameters: {'url': url});
    } else {
      context.goNamed('webview');
    }
  }
}

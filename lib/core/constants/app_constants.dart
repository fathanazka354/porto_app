class AppConstants {
  // App Info
  static const String appName = 'Porto App';
  static const String appVersion = '1.0.0';
  
  // URLs
  static const String defaultUrl = 'https://chabibdev.my.id/'; // URL utama
  static const String fallbackUrl = 'https://google.com'; // URL fallback jika utama gagal
  
  // Storage Keys
  static const String ageVerificationKey = 'age_verification_completed';
  static const String firstLaunchKey = 'first_launch';
  
  // Animation Durations
  static const Duration splashDuration = Duration(seconds: 3);
  static const Duration fadeAnimationDuration = Duration(milliseconds: 800);
  
  // Age Verification
  static const int minimumAge = 18;
  
  // WebView Settings
  static const String userAgent = 'Porto App WebView';
}

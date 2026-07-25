import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'ForgeCircle';

  @override
  String get tagline => 'Your alumni network, anywhere';

  @override
  String get splashSubtitle => 'Your alumni network, anywhere';

  @override
  String get errorNotFoundTitle => 'Page not found';

  @override
  String get errorNotFoundMessage => 'The page you\'re looking for doesn\'t exist or may have moved.';

  @override
  String get errorUnauthorizedTitle => 'Access denied';

  @override
  String get errorUnauthorizedMessage => 'You don\'t have permission to access this page.';

  @override
  String get errorGoHome => 'Go home';

  @override
  String get errorGoBack => 'Go back';

  @override
  String get biometricSettingsTitle => 'Biometric Unlock';

  @override
  String get biometricSettingsDescription => 'Enable biometric authentication (Face ID / fingerprint) to quickly and securely unlock ForgeCircle without typing your password.';

  @override
  String get biometricSettingsHelp => 'When enabled, you\'ll be prompted to authenticate with biometrics when opening the app or after 15 minutes of inactivity. You can disable this at any time.';

  @override
  String biometricEnrolledLabel(String biometrics) {
    return 'Enrolled: $biometrics';
  }

  @override
  String get biometricToggleTitle => 'Use biometric unlock';

  @override
  String get biometricToggleEnabled => 'Enabled — biometric unlock is on';

  @override
  String get biometricToggleDisabled => 'Disabled — password required on launch';

  @override
  String get biometricUnavailableTitle => 'Biometrics unavailable';

  @override
  String get biometricUnavailableMessage => 'Your device doesn\'t have biometric authentication enrolled. Add a fingerprint or face scan in your device settings to enable this feature.';

  @override
  String get biometricEnablePrompt => 'Authenticate to enable biometric unlock';

  @override
  String get biometricAuthFailed => 'Biometric authentication failed. Please try again.';

  @override
  String get lockScreenTitle => 'App Locked';

  @override
  String get lockScreenSubtitle => 'Authenticate with biometrics to continue using ForgeCircle.';

  @override
  String get lockScreenPrompt => 'Authenticate to unlock ForgeCircle';

  @override
  String get lockScreenUnlock => 'Unlock with biometrics';

  @override
  String get lockScreenAuthFailed => 'Authentication failed. Please try again.';

  @override
  String get lockScreenSignOut => 'Sign out instead';

  @override
  String get loginTitle => 'Welcome back';

  @override
  String get loginSubtitle => 'Sign in to continue to ForgeCircle';

  @override
  String get loginEmailLabel => 'Email';

  @override
  String get loginPasswordLabel => 'Password';

  @override
  String get loginEmailRequired => 'Email is required';

  @override
  String get loginPasswordRequired => 'Password is required';

  @override
  String get loginEmailInvalid => 'Enter a valid email';

  @override
  String get loginButton => 'Sign In';

  @override
  String get loginForgotPassword => 'Forgot password?';

  @override
  String get loginNoAccount => 'Don\'t have an account?';

  @override
  String get loginSignUpLink => 'Sign Up';

  @override
  String get loginErrorDefault => 'An unexpected error occurred';

  @override
  String get loginResetSent => 'Check your email for a reset link';

  @override
  String get loginResetFailed => 'Failed to send reset email';

  @override
  String get loginEnterEmailFirst => 'Enter your email above first';

  @override
  String get loginOrContinueWith => 'or continue with';

  @override
  String get loginGoogleButton => 'Continue with Google';

  @override
  String get loginAppleButton => 'Continue with Apple';

  @override
  String get loginOAuthError => 'Sign-in failed. Please try again.';

  @override
  String get signupTitle => 'Create your account';

  @override
  String get signupSubtitle => 'Join the ForgeCircle alumni network';

  @override
  String get signupEmailLabel => 'Email';

  @override
  String get signupPasswordLabel => 'Password';

  @override
  String get signupConfirmPasswordLabel => 'Confirm password';

  @override
  String get signupEmailRequired => 'Email is required';

  @override
  String get signupPasswordRequired => 'Password is required';

  @override
  String get signupEmailInvalid => 'Enter a valid email';

  @override
  String get signupPasswordTooShort => 'Password must be at least 8 characters';

  @override
  String get signupPasswordMismatch => 'Passwords do not match';

  @override
  String get signupButton => 'Sign Up';

  @override
  String get signupHaveAccount => 'Already have an account?';

  @override
  String get signupLoginLink => 'Sign In';

  @override
  String get signupErrorDefault => 'An unexpected error occurred';

  @override
  String get signupConfirmBanner => 'Check your email to confirm your account, then sign in.';

  @override
  String get dashboardTitle => 'Dashboard';

  @override
  String get dashboardWelcome => 'Welcome';

  @override
  String get dashboardSignOut => 'Sign Out';

  @override
  String get dashboardSignOutFailed => 'Failed to sign out';

  @override
  String get commonLoading => 'Loading…';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonClose => 'Close';
}

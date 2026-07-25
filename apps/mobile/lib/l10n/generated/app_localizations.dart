import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en')
  ];

  /// Application name
  ///
  /// In en, this message translates to:
  /// **'ForgeCircle'**
  String get appName;

  /// App tagline shown on login/signup
  ///
  /// In en, this message translates to:
  /// **'Your alumni network, anywhere'**
  String get tagline;

  /// Subtitle shown on the splash screen while auth state resolves
  ///
  /// In en, this message translates to:
  /// **'Your alumni network, anywhere'**
  String get splashSubtitle;

  /// Title shown on the 404 error screen
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get errorNotFoundTitle;

  /// Message shown on the 404 error screen
  ///
  /// In en, this message translates to:
  /// **'The page you\'re looking for doesn\'t exist or may have moved.'**
  String get errorNotFoundMessage;

  /// Title shown on the 403 unauthorized error screen
  ///
  /// In en, this message translates to:
  /// **'Access denied'**
  String get errorUnauthorizedTitle;

  /// Message shown on the 403 unauthorized error screen
  ///
  /// In en, this message translates to:
  /// **'You don\'t have permission to access this page.'**
  String get errorUnauthorizedMessage;

  /// Button label to return home from the error screen
  ///
  /// In en, this message translates to:
  /// **'Go home'**
  String get errorGoHome;

  /// Button label to go back from the error screen
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get errorGoBack;

  /// Title of the biometric settings screen
  ///
  /// In en, this message translates to:
  /// **'Biometric Unlock'**
  String get biometricSettingsTitle;

  /// Description shown on the biometric settings screen
  ///
  /// In en, this message translates to:
  /// **'Enable biometric authentication (Face ID / fingerprint) to quickly and securely unlock ForgeCircle without typing your password.'**
  String get biometricSettingsDescription;

  /// Help text shown below the biometric toggle
  ///
  /// In en, this message translates to:
  /// **'When enabled, you\'ll be prompted to authenticate with biometrics when opening the app or after 15 minutes of inactivity. You can disable this at any time.'**
  String get biometricSettingsHelp;

  /// Label showing which biometrics are enrolled on the device
  ///
  /// In en, this message translates to:
  /// **'Enrolled: {biometrics}'**
  String biometricEnrolledLabel(String biometrics);

  /// Title for the biometric enable/disable toggle
  ///
  /// In en, this message translates to:
  /// **'Use biometric unlock'**
  String get biometricToggleTitle;

  /// Status text when biometric is enabled
  ///
  /// In en, this message translates to:
  /// **'Enabled — biometric unlock is on'**
  String get biometricToggleEnabled;

  /// Status text when biometric is disabled
  ///
  /// In en, this message translates to:
  /// **'Disabled — password required on launch'**
  String get biometricToggleDisabled;

  /// Title shown when biometrics are not available on the device
  ///
  /// In en, this message translates to:
  /// **'Biometrics unavailable'**
  String get biometricUnavailableTitle;

  /// Message shown when biometrics are not available
  ///
  /// In en, this message translates to:
  /// **'Your device doesn\'t have biometric authentication enrolled. Add a fingerprint or face scan in your device settings to enable this feature.'**
  String get biometricUnavailableMessage;

  /// Prompt shown when user toggles biometric on — they must authenticate first
  ///
  /// In en, this message translates to:
  /// **'Authenticate to enable biometric unlock'**
  String get biometricEnablePrompt;

  /// Error message when biometric authentication fails during enable
  ///
  /// In en, this message translates to:
  /// **'Biometric authentication failed. Please try again.'**
  String get biometricAuthFailed;

  /// Title shown on the lock screen
  ///
  /// In en, this message translates to:
  /// **'App Locked'**
  String get lockScreenTitle;

  /// Subtitle shown on the lock screen
  ///
  /// In en, this message translates to:
  /// **'Authenticate with biometrics to continue using ForgeCircle.'**
  String get lockScreenSubtitle;

  /// System biometric prompt reason shown on the lock screen
  ///
  /// In en, this message translates to:
  /// **'Authenticate to unlock ForgeCircle'**
  String get lockScreenPrompt;

  /// Button label to trigger biometric unlock
  ///
  /// In en, this message translates to:
  /// **'Unlock with biometrics'**
  String get lockScreenUnlock;

  /// Error message when biometric auth fails on the lock screen
  ///
  /// In en, this message translates to:
  /// **'Authentication failed. Please try again.'**
  String get lockScreenAuthFailed;

  /// Button label to sign out from the lock screen
  ///
  /// In en, this message translates to:
  /// **'Sign out instead'**
  String get lockScreenSignOut;

  /// Title on the login screen
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get loginTitle;

  /// Subtitle on the login screen
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue to ForgeCircle'**
  String get loginSubtitle;

  /// No description provided for @loginEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get loginEmailLabel;

  /// No description provided for @loginPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get loginPasswordLabel;

  /// No description provided for @loginEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Email is required'**
  String get loginEmailRequired;

  /// No description provided for @loginPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Password is required'**
  String get loginPasswordRequired;

  /// No description provided for @loginEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get loginEmailInvalid;

  /// No description provided for @loginButton.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get loginButton;

  /// No description provided for @loginForgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get loginForgotPassword;

  /// No description provided for @loginNoAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get loginNoAccount;

  /// No description provided for @loginSignUpLink.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get loginSignUpLink;

  /// No description provided for @loginErrorDefault.
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred'**
  String get loginErrorDefault;

  /// No description provided for @loginResetSent.
  ///
  /// In en, this message translates to:
  /// **'Check your email for a reset link'**
  String get loginResetSent;

  /// No description provided for @loginResetFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to send reset email'**
  String get loginResetFailed;

  /// No description provided for @loginEnterEmailFirst.
  ///
  /// In en, this message translates to:
  /// **'Enter your email above first'**
  String get loginEnterEmailFirst;

  /// No description provided for @loginOrContinueWith.
  ///
  /// In en, this message translates to:
  /// **'or continue with'**
  String get loginOrContinueWith;

  /// No description provided for @loginGoogleButton.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get loginGoogleButton;

  /// No description provided for @loginAppleButton.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get loginAppleButton;

  /// No description provided for @loginOAuthError.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed. Please try again.'**
  String get loginOAuthError;

  /// No description provided for @signupTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your account'**
  String get signupTitle;

  /// No description provided for @signupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Join the ForgeCircle alumni network'**
  String get signupSubtitle;

  /// No description provided for @signupEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get signupEmailLabel;

  /// No description provided for @signupPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get signupPasswordLabel;

  /// No description provided for @signupConfirmPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get signupConfirmPasswordLabel;

  /// No description provided for @signupEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Email is required'**
  String get signupEmailRequired;

  /// No description provided for @signupPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Password is required'**
  String get signupPasswordRequired;

  /// No description provided for @signupEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get signupEmailInvalid;

  /// No description provided for @signupPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters'**
  String get signupPasswordTooShort;

  /// No description provided for @signupPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get signupPasswordMismatch;

  /// No description provided for @signupButton.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get signupButton;

  /// No description provided for @signupHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get signupHaveAccount;

  /// No description provided for @signupLoginLink.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signupLoginLink;

  /// No description provided for @signupErrorDefault.
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred'**
  String get signupErrorDefault;

  /// No description provided for @signupConfirmBanner.
  ///
  /// In en, this message translates to:
  /// **'Check your email to confirm your account, then sign in.'**
  String get signupConfirmBanner;

  /// No description provided for @dashboardTitle.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboardTitle;

  /// No description provided for @dashboardWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get dashboardWelcome;

  /// No description provided for @dashboardSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get dashboardSignOut;

  /// No description provided for @dashboardSignOutFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to sign out'**
  String get dashboardSignOutFailed;

  /// No description provided for @commonLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get commonLoading;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en': return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}

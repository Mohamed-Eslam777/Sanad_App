import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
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
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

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
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// The application title
  ///
  /// In en, this message translates to:
  /// **'Sanad'**
  String get appTitle;

  /// Settings screen title
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsLabel;

  /// Language selection label
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// Arabic language option
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get arabic;

  /// English language option
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// Message shown to banned users
  ///
  /// In en, this message translates to:
  /// **'Your account has been banned. Please contact support.'**
  String get bannedMessage;

  /// Profile settings screen title
  ///
  /// In en, this message translates to:
  /// **'Profile & Settings'**
  String get profileSettings;

  /// Phone number label
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get phoneNumber;

  /// Change password section title
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get changePassword;

  /// New password hint
  ///
  /// In en, this message translates to:
  /// **'New Password'**
  String get newPassword;

  /// Confirm password hint
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get confirmPassword;

  /// Save changes button
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get saveChanges;

  /// Volunteer role label
  ///
  /// In en, this message translates to:
  /// **'Volunteer'**
  String get volunteer;

  /// Individual role label
  ///
  /// In en, this message translates to:
  /// **'Individual in Need'**
  String get individual;

  /// Login button/title
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// Register button/title
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get register;

  /// Home screen title
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// Logout button
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// Loading indicator text
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// Generic error message
  ///
  /// In en, this message translates to:
  /// **'An error occurred'**
  String get error;

  /// Generic success message
  ///
  /// In en, this message translates to:
  /// **'Operation successful'**
  String get success;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome Back!'**
  String get welcomeBack;

  /// No description provided for @loginToContinue.
  ///
  /// In en, this message translates to:
  /// **'Login to continue'**
  String get loginToContinue;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @loginButton.
  ///
  /// In en, this message translates to:
  /// **'Login 🚀'**
  String get loginButton;

  /// No description provided for @forgotPasswordLink.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password?'**
  String get forgotPasswordLink;

  /// No description provided for @noAccountLink.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account? Create one now'**
  String get noAccountLink;

  /// No description provided for @errorInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Invalid email'**
  String get errorInvalidEmail;

  /// No description provided for @errorRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get errorRequired;

  /// No description provided for @loggingIn.
  ///
  /// In en, this message translates to:
  /// **'Logging in...'**
  String get loggingIn;

  /// No description provided for @welcomeUser.
  ///
  /// In en, this message translates to:
  /// **'✅ Welcome {name}!'**
  String welcomeUser(String name);

  /// No description provided for @errorLoginFailed.
  ///
  /// In en, this message translates to:
  /// **'❌ Incorrect email or password!'**
  String get errorLoginFailed;

  /// No description provided for @errorServerDown.
  ///
  /// In en, this message translates to:
  /// **'⚠️ Make sure the backend server is running!'**
  String get errorServerDown;

  /// No description provided for @registerTitle.
  ///
  /// In en, this message translates to:
  /// **'New Account'**
  String get registerTitle;

  /// No description provided for @creatingAccount.
  ///
  /// In en, this message translates to:
  /// **'Creating account...'**
  String get creatingAccount;

  /// No description provided for @errorPhoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'⚠️ Phone number must be 11 digits and start with 01'**
  String get errorPhoneInvalid;

  /// No description provided for @errorMediaRequired.
  ///
  /// In en, this message translates to:
  /// **'⚠️ You must upload ID card and selfie!'**
  String get errorMediaRequired;

  /// No description provided for @successRegister.
  ///
  /// In en, this message translates to:
  /// **'✅ Account created successfully!'**
  String get successRegister;

  /// No description provided for @errorRegisterFailed.
  ///
  /// In en, this message translates to:
  /// **'❌ An error occurred during registration'**
  String get errorRegisterFailed;

  /// No description provided for @errorInvalidPassword.
  ///
  /// In en, this message translates to:
  /// **'❌ Invalid password'**
  String get errorInvalidPassword;

  /// No description provided for @personalData.
  ///
  /// In en, this message translates to:
  /// **'Personal Data 👤'**
  String get personalData;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fullName;

  /// No description provided for @age.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get age;

  /// No description provided for @gender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get gender;

  /// No description provided for @male.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get male;

  /// No description provided for @female.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get female;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get phone;

  /// No description provided for @loginData.
  ///
  /// In en, this message translates to:
  /// **'Login Data 🔒'**
  String get loginData;

  /// No description provided for @errorPasswordShort.
  ///
  /// In en, this message translates to:
  /// **'Password is too short'**
  String get errorPasswordShort;

  /// No description provided for @errorPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match!'**
  String get errorPasswordMismatch;

  /// No description provided for @accountType.
  ///
  /// In en, this message translates to:
  /// **'Account Type 🤝'**
  String get accountType;

  /// No description provided for @searchForHelp.
  ///
  /// In en, this message translates to:
  /// **'Looking for help'**
  String get searchForHelp;

  /// No description provided for @disabilityType.
  ///
  /// In en, this message translates to:
  /// **'Disability Type'**
  String get disabilityType;

  /// No description provided for @disabilityPhysical.
  ///
  /// In en, this message translates to:
  /// **'Physical'**
  String get disabilityPhysical;

  /// No description provided for @disabilityVisual.
  ///
  /// In en, this message translates to:
  /// **'Visual'**
  String get disabilityVisual;

  /// No description provided for @disabilityHearing.
  ///
  /// In en, this message translates to:
  /// **'Hearing'**
  String get disabilityHearing;

  /// No description provided for @disabilityMental.
  ///
  /// In en, this message translates to:
  /// **'Mental'**
  String get disabilityMental;

  /// No description provided for @disabilityLearning.
  ///
  /// In en, this message translates to:
  /// **'Learning Difficulties'**
  String get disabilityLearning;

  /// No description provided for @other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get other;

  /// No description provided for @enterDisability.
  ///
  /// In en, this message translates to:
  /// **'Enter disability type'**
  String get enterDisability;

  /// No description provided for @requiredDocs.
  ///
  /// In en, this message translates to:
  /// **'Required Documents 📄'**
  String get requiredDocs;

  /// No description provided for @idCard.
  ///
  /// In en, this message translates to:
  /// **'ID Card'**
  String get idCard;

  /// No description provided for @idCardReady.
  ///
  /// In en, this message translates to:
  /// **'ID Card ready ✅'**
  String get idCardReady;

  /// No description provided for @change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// No description provided for @selfie.
  ///
  /// In en, this message translates to:
  /// **'Selfie'**
  String get selfie;

  /// No description provided for @selfieReady.
  ///
  /// In en, this message translates to:
  /// **'Selfie ready ✅'**
  String get selfieReady;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create Account 🚀'**
  String get createAccount;

  /// No description provided for @errorPhoneStart.
  ///
  /// In en, this message translates to:
  /// **'Phone number must be 11 digits and start with 01'**
  String get errorPhoneStart;

  /// No description provided for @errorPasswordMin.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get errorPasswordMin;

  /// No description provided for @profileUpdated.
  ///
  /// In en, this message translates to:
  /// **'✅ Profile updated successfully!'**
  String get profileUpdated;

  /// No description provided for @profileUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to update profile'**
  String get profileUpdateFailed;

  /// No description provided for @deleteAccountConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete account permanently?'**
  String get deleteAccountConfirmTitle;

  /// No description provided for @deleteAccountConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure? All your data and requests will be erased and cannot be recovered.'**
  String get deleteAccountConfirmMessage;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @yesDelete.
  ///
  /// In en, this message translates to:
  /// **'Yes, delete'**
  String get yesDelete;

  /// No description provided for @deleteAccountFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete account'**
  String get deleteAccountFailed;

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark Mode'**
  String get darkMode;

  /// No description provided for @lightMode.
  ///
  /// In en, this message translates to:
  /// **'Light Mode'**
  String get lightMode;

  /// No description provided for @deleteAccountButton.
  ///
  /// In en, this message translates to:
  /// **'Delete Account Permanently'**
  String get deleteAccountButton;

  /// No description provided for @adminPanelTitle.
  ///
  /// In en, this message translates to:
  /// **'Admin Dashboard'**
  String get adminPanelTitle;

  /// No description provided for @volunteersTab.
  ///
  /// In en, this message translates to:
  /// **'Volunteers'**
  String get volunteersTab;

  /// No description provided for @individualsTab.
  ///
  /// In en, this message translates to:
  /// **'Individuals'**
  String get individualsTab;

  /// No description provided for @platformStats.
  ///
  /// In en, this message translates to:
  /// **'Platform Statistics'**
  String get platformStats;

  /// No description provided for @totalUsers.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get totalUsers;

  /// No description provided for @totalRequests.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get totalRequests;

  /// No description provided for @bannedUsers.
  ///
  /// In en, this message translates to:
  /// **'Banned'**
  String get bannedUsers;

  /// No description provided for @noVolunteers.
  ///
  /// In en, this message translates to:
  /// **'No volunteers registered'**
  String get noVolunteers;

  /// No description provided for @noIndividuals.
  ///
  /// In en, this message translates to:
  /// **'No individuals registered'**
  String get noIndividuals;

  /// No description provided for @userBanned.
  ///
  /// In en, this message translates to:
  /// **'Banned'**
  String get userBanned;

  /// No description provided for @viewDetails.
  ///
  /// In en, this message translates to:
  /// **'View Details'**
  String get viewDetails;

  /// No description provided for @banUser.
  ///
  /// In en, this message translates to:
  /// **'Ban'**
  String get banUser;

  /// No description provided for @unbanUser.
  ///
  /// In en, this message translates to:
  /// **'Unban'**
  String get unbanUser;

  /// No description provided for @confirmBan.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to ban {name}?'**
  String confirmBan(String name);

  /// No description provided for @confirmUnban.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to unban {name}?'**
  String confirmUnban(String name);

  /// No description provided for @successBanned.
  ///
  /// In en, this message translates to:
  /// **'✅ User banned'**
  String get successBanned;

  /// No description provided for @successUnbanned.
  ///
  /// In en, this message translates to:
  /// **'✅ Unban successful'**
  String get successUnbanned;

  /// No description provided for @successUserDeleted.
  ///
  /// In en, this message translates to:
  /// **'✅ User deleted permanently'**
  String get successUserDeleted;

  /// No description provided for @errorDeleteUserFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete user'**
  String get errorDeleteUserFailed;

  /// No description provided for @errorServerDownAdmin.
  ///
  /// In en, this message translates to:
  /// **'Make sure the server is running!'**
  String get errorServerDownAdmin;

  /// No description provided for @errorConnection.
  ///
  /// In en, this message translates to:
  /// **'Connection error'**
  String get errorConnection;

  /// No description provided for @deleteUserTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete User'**
  String get deleteUserTitle;

  /// No description provided for @confirmDeleteUser.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete {name}?'**
  String confirmDeleteUser(String name);

  /// No description provided for @noVolunteersYet.
  ///
  /// In en, this message translates to:
  /// **'No volunteers yet'**
  String get noVolunteersYet;

  /// No description provided for @noIndividualsYet.
  ///
  /// In en, this message translates to:
  /// **'No individuals yet'**
  String get noIndividualsYet;

  /// No description provided for @cancelledRequests.
  ///
  /// In en, this message translates to:
  /// **'Cancelled Requests'**
  String get cancelledRequests;

  /// No description provided for @ratings.
  ///
  /// In en, this message translates to:
  /// **'ratings'**
  String get ratings;

  /// No description provided for @banUserAction.
  ///
  /// In en, this message translates to:
  /// **'Ban User'**
  String get banUserAction;

  /// No description provided for @unbanUserAction.
  ///
  /// In en, this message translates to:
  /// **'Unban User'**
  String get unbanUserAction;

  /// No description provided for @helpRequestsTitle.
  ///
  /// In en, this message translates to:
  /// **'Help Requests'**
  String get helpRequestsTitle;

  /// No description provided for @notificationsActive.
  ///
  /// In en, this message translates to:
  /// **'🔔 Instant notifications activated'**
  String get notificationsActive;

  /// No description provided for @connected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get connected;

  /// No description provided for @disconnected.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get disconnected;

  /// No description provided for @errorLoadingRequests.
  ///
  /// In en, this message translates to:
  /// **'Error loading requests'**
  String get errorLoadingRequests;

  /// No description provided for @errorCallFailed.
  ///
  /// In en, this message translates to:
  /// **'Cannot make call'**
  String get errorCallFailed;

  /// No description provided for @successRequestAccepted.
  ///
  /// In en, this message translates to:
  /// **'✅ Request accepted successfully!'**
  String get successRequestAccepted;

  /// No description provided for @errorAcceptFailed.
  ///
  /// In en, this message translates to:
  /// **'❌ Failed to accept request'**
  String get errorAcceptFailed;

  /// No description provided for @noRequests.
  ///
  /// In en, this message translates to:
  /// **'No help requests currently'**
  String get noRequests;

  /// No description provided for @locationLabel.
  ///
  /// In en, this message translates to:
  /// **'Location:'**
  String get locationLabel;

  /// No description provided for @requestType.
  ///
  /// In en, this message translates to:
  /// **'Request type:'**
  String get requestType;

  /// No description provided for @location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// No description provided for @detailsLabel.
  ///
  /// In en, this message translates to:
  /// **'Details:'**
  String get detailsLabel;

  /// No description provided for @callButton.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get callButton;

  /// No description provided for @acceptButton.
  ///
  /// In en, this message translates to:
  /// **'Accept Request'**
  String get acceptButton;

  /// No description provided for @waitingForApproval.
  ///
  /// In en, this message translates to:
  /// **'Waiting for individual\'s approval'**
  String get waitingForApproval;

  /// No description provided for @chatButton.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chatButton;

  /// No description provided for @myRequestsTitle.
  ///
  /// In en, this message translates to:
  /// **'My Requests'**
  String get myRequestsTitle;

  /// No description provided for @successVolunteerAccepted.
  ///
  /// In en, this message translates to:
  /// **'✅ Volunteer accepted!'**
  String get successVolunteerAccepted;

  /// No description provided for @errorVolunteerRejected.
  ///
  /// In en, this message translates to:
  /// **'❌ Volunteer rejected'**
  String get errorVolunteerRejected;

  /// No description provided for @confirmCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm Cancellation'**
  String get confirmCancelTitle;

  /// No description provided for @confirmCancelMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to cancel this request permanently?'**
  String get confirmCancelMessage;

  /// No description provided for @confirmCancelAcceptedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your request has already been accepted by a volunteer. Cancelling now will notify them. Do you wish to continue?'**
  String get confirmCancelAcceptedMessage;

  /// No description provided for @yesCancel.
  ///
  /// In en, this message translates to:
  /// **'Yes, cancel'**
  String get yesCancel;

  /// No description provided for @successRequestCancelled.
  ///
  /// In en, this message translates to:
  /// **'✅ Request cancelled successfully'**
  String get successRequestCancelled;

  /// No description provided for @errorCancelFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to cancel request'**
  String get errorCancelFailed;

  /// No description provided for @newHelpRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'New Help Request'**
  String get newHelpRequestTitle;

  /// No description provided for @requestDetailsLabel.
  ///
  /// In en, this message translates to:
  /// **'Request Details'**
  String get requestDetailsLabel;

  /// No description provided for @sendRequestButton.
  ///
  /// In en, this message translates to:
  /// **'Send Request'**
  String get sendRequestButton;

  /// No description provided for @successRequestCreated.
  ///
  /// In en, this message translates to:
  /// **'✅ Request created successfully!'**
  String get successRequestCreated;

  /// No description provided for @errorCreateRequestFailed.
  ///
  /// In en, this message translates to:
  /// **'Error creating request'**
  String get errorCreateRequestFailed;

  /// No description provided for @noRequestsYet.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t created any requests yet'**
  String get noRequestsYet;

  /// No description provided for @clickToCreate.
  ///
  /// In en, this message translates to:
  /// **'Press the button below to create a request'**
  String get clickToCreate;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get statusPending;

  /// No description provided for @statusAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted by volunteer'**
  String get statusAccepted;

  /// No description provided for @statusConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get statusConfirmed;

  /// No description provided for @cancelRequestButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel Request'**
  String get cancelRequestButton;

  /// No description provided for @volunteerLabel.
  ///
  /// In en, this message translates to:
  /// **'Volunteer:'**
  String get volunteerLabel;

  /// No description provided for @requestHelpButton.
  ///
  /// In en, this message translates to:
  /// **'Request Help'**
  String get requestHelpButton;

  /// No description provided for @settingsAndProfile.
  ///
  /// In en, this message translates to:
  /// **'Settings & Profile'**
  String get settingsAndProfile;

  /// No description provided for @accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get accept;

  /// No description provided for @reject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get reject;

  /// No description provided for @complete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get complete;

  /// No description provided for @rejectButton.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get rejectButton;

  /// No description provided for @completeButton.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get completeButton;

  /// No description provided for @forgotPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password'**
  String get forgotPasswordTitle;

  /// No description provided for @enterPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter your phone number'**
  String get enterPhoneNumber;

  /// No description provided for @verificationCodeSent.
  ///
  /// In en, this message translates to:
  /// **'We will send a 6-digit verification code to your number'**
  String get verificationCodeSent;

  /// No description provided for @sendCodeButton.
  ///
  /// In en, this message translates to:
  /// **'Send Code'**
  String get sendCodeButton;

  /// No description provided for @errorInvalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Invalid phone number'**
  String get errorInvalidPhone;

  /// No description provided for @verificationCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Verification Code'**
  String get verificationCodeTitle;

  /// No description provided for @enterVerificationCode.
  ///
  /// In en, this message translates to:
  /// **'Enter verification code'**
  String get enterVerificationCode;

  /// No description provided for @codeSentTo.
  ///
  /// In en, this message translates to:
  /// **'A 6-digit code has been sent to {phone}'**
  String codeSentTo(String phone);

  /// No description provided for @verifyButton.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verifyButton;

  /// No description provided for @errorInvalidOtp.
  ///
  /// In en, this message translates to:
  /// **'Invalid verification code'**
  String get errorInvalidOtp;

  /// No description provided for @newPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'New Password'**
  String get newPasswordTitle;

  /// No description provided for @setNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Set a new password'**
  String get setNewPassword;

  /// No description provided for @successPasswordReset.
  ///
  /// In en, this message translates to:
  /// **'Password changed successfully!'**
  String get successPasswordReset;

  /// No description provided for @changeButton.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get changeButton;

  /// No description provided for @adminDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Admin Panel 🛡️'**
  String get adminDialogTitle;

  /// No description provided for @adminDialogHint.
  ///
  /// In en, this message translates to:
  /// **'Enter secret code to continue'**
  String get adminDialogHint;

  /// No description provided for @adminDialogPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'••••••••'**
  String get adminDialogPlaceholder;

  /// No description provided for @enterButton.
  ///
  /// In en, this message translates to:
  /// **'Enter'**
  String get enterButton;

  /// No description provided for @motto.
  ///
  /// In en, this message translates to:
  /// **'Together.. for a better tomorrow ❤️'**
  String get motto;

  /// No description provided for @errorInvalidOtpLength.
  ///
  /// In en, this message translates to:
  /// **'Enter 6 digits'**
  String get errorInvalidOtpLength;

  /// No description provided for @sentSuccess.
  ///
  /// In en, this message translates to:
  /// **'Sent successfully!'**
  String get sentSuccess;

  /// No description provided for @newPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'New Password'**
  String get newPasswordLabel;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get confirmPasswordLabel;

  /// No description provided for @phoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get phoneLabel;

  /// No description provided for @ratingsCount.
  ///
  /// In en, this message translates to:
  /// **'({count} ratings)'**
  String ratingsCount(int count);

  /// No description provided for @requestsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} requests'**
  String requestsCount(int count);

  /// No description provided for @noName.
  ///
  /// In en, this message translates to:
  /// **'No Name'**
  String get noName;

  /// No description provided for @noPhone.
  ///
  /// In en, this message translates to:
  /// **'No Phone Number'**
  String get noPhone;

  /// No description provided for @bannedTitle.
  ///
  /// In en, this message translates to:
  /// **'Account Banned'**
  String get bannedTitle;

  /// No description provided for @bannedDetail.
  ///
  /// In en, this message translates to:
  /// **'Due to inappropriate behavior and low ratings, your account has been permanently banned from the Sanad platform.'**
  String get bannedDetail;

  /// No description provided for @supportContact.
  ///
  /// In en, this message translates to:
  /// **'For inquiries, please contact technical support'**
  String get supportContact;

  /// No description provided for @backToLogin.
  ///
  /// In en, this message translates to:
  /// **'Back to Login'**
  String get backToLogin;

  /// No description provided for @rateVolunteer.
  ///
  /// In en, this message translates to:
  /// **'Rate Volunteer'**
  String get rateVolunteer;

  /// No description provided for @selectRatingError.
  ///
  /// In en, this message translates to:
  /// **'Please select a rating'**
  String get selectRatingError;

  /// No description provided for @thanksForRating.
  ///
  /// In en, this message translates to:
  /// **'✅ Thank you for your rating!'**
  String get thanksForRating;

  /// No description provided for @ratingFailed.
  ///
  /// In en, this message translates to:
  /// **'❌ Failed to send rating'**
  String get ratingFailed;

  /// No description provided for @commentLabel.
  ///
  /// In en, this message translates to:
  /// **'Comment (Optional)'**
  String get commentLabel;

  /// No description provided for @commentHint.
  ///
  /// In en, this message translates to:
  /// **'Share your opinion about the service...'**
  String get commentHint;

  /// No description provided for @sendButton.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get sendButton;

  /// No description provided for @userDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'User Details'**
  String get userDetailsTitle;

  /// No description provided for @retryButton.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retryButton;

  /// No description provided for @errorLoadingUserDetails.
  ///
  /// In en, this message translates to:
  /// **'Failed to load user data'**
  String get errorLoadingUserDetails;

  /// No description provided for @errorServerConnection.
  ///
  /// In en, this message translates to:
  /// **'Server connection error'**
  String get errorServerConnection;

  /// No description provided for @activeStatus.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get activeStatus;

  /// No description provided for @documentsAndImages.
  ///
  /// In en, this message translates to:
  /// **'Documents and Images'**
  String get documentsAndImages;

  /// No description provided for @idCardPhoto.
  ///
  /// In en, this message translates to:
  /// **'ID Card Photo'**
  String get idCardPhoto;

  /// No description provided for @personalPhoto.
  ///
  /// In en, this message translates to:
  /// **'Personal Photo'**
  String get personalPhoto;

  /// No description provided for @tapToViewFull.
  ///
  /// In en, this message translates to:
  /// **'Tap to view full size'**
  String get tapToViewFull;

  /// No description provided for @noImage.
  ///
  /// In en, this message translates to:
  /// **'No image'**
  String get noImage;

  /// No description provided for @imageLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load image'**
  String get imageLoadFailed;

  /// No description provided for @volunteerStats.
  ///
  /// In en, this message translates to:
  /// **'Volunteer Statistics'**
  String get volunteerStats;

  /// No description provided for @individualStats.
  ///
  /// In en, this message translates to:
  /// **'Individual Statistics'**
  String get individualStats;

  /// No description provided for @ratingLabel.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get ratingLabel;

  /// No description provided for @acceptedRequests.
  ///
  /// In en, this message translates to:
  /// **'Accepted Requests'**
  String get acceptedRequests;

  /// No description provided for @completedRequests.
  ///
  /// In en, this message translates to:
  /// **'Completed Requests'**
  String get completedRequests;

  /// No description provided for @totalRequestsLabel.
  ///
  /// In en, this message translates to:
  /// **'Total Requests'**
  String get totalRequestsLabel;

  /// No description provided for @volunteerRole.
  ///
  /// In en, this message translates to:
  /// **'Volunteer'**
  String get volunteerRole;

  /// No description provided for @needyRole.
  ///
  /// In en, this message translates to:
  /// **'Needs Help'**
  String get needyRole;

  /// No description provided for @noMessagesYet.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get noMessagesYet;

  /// No description provided for @startConversation.
  ///
  /// In en, this message translates to:
  /// **'Start the conversation now!'**
  String get startConversation;

  /// No description provided for @typeMessage.
  ///
  /// In en, this message translates to:
  /// **'Type a message...'**
  String get typeMessage;

  /// No description provided for @recordingStatus.
  ///
  /// In en, this message translates to:
  /// **'Recording...'**
  String get recordingStatus;

  /// No description provided for @micPermissionError.
  ///
  /// In en, this message translates to:
  /// **'Please grant microphone permission'**
  String get micPermissionError;

  /// No description provided for @errorStartingRecord.
  ///
  /// In en, this message translates to:
  /// **'Error starting recording'**
  String get errorStartingRecord;

  /// No description provided for @errorReadingAudio.
  ///
  /// In en, this message translates to:
  /// **'Failed to read audio file'**
  String get errorReadingAudio;

  /// No description provided for @errorUploadingAudio.
  ///
  /// In en, this message translates to:
  /// **'Failed to upload audio'**
  String get errorUploadingAudio;

  /// No description provided for @errorSendingMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to send message'**
  String get errorSendingMessage;

  /// No description provided for @noAudioUrl.
  ///
  /// In en, this message translates to:
  /// **'Server did not return audio URL'**
  String get noAudioUrl;

  /// No description provided for @performanceStats.
  ///
  /// In en, this message translates to:
  /// **'Performance Statistics'**
  String get performanceStats;

  /// No description provided for @updatedTooltip.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updatedTooltip;

  /// No description provided for @totalReceived.
  ///
  /// In en, this message translates to:
  /// **'Total Received'**
  String get totalReceived;

  /// No description provided for @banDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'⛔ Your Account is Banned'**
  String get banDialogTitle;

  /// No description provided for @banReasonShort.
  ///
  /// In en, this message translates to:
  /// **'Your account has been banned due to misconduct'**
  String get banReasonShort;

  /// No description provided for @okButton.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get okButton;

  /// No description provided for @newRequestNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'🆕 New Help Request'**
  String get newRequestNotificationTitle;

  /// No description provided for @requestAcceptedNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'✅ Your offer was accepted'**
  String get requestAcceptedNotificationTitle;

  /// No description provided for @requestAcceptedNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'{name} accepted your offer to help'**
  String requestAcceptedNotificationBody(Object name);

  /// No description provided for @newVolunteerOfferTitle.
  ///
  /// In en, this message translates to:
  /// **'👋 New Volunteer'**
  String get newVolunteerOfferTitle;

  /// No description provided for @newVolunteerOfferBody.
  ///
  /// In en, this message translates to:
  /// **'{name} offered to help you'**
  String newVolunteerOfferBody(Object name);

  /// No description provided for @reconnectErrorMessage.
  ///
  /// In en, this message translates to:
  /// **'Connection failed after several attempts'**
  String get reconnectErrorMessage;

  /// No description provided for @helpLabel.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get helpLabel;

  /// No description provided for @unknownLocation.
  ///
  /// In en, this message translates to:
  /// **'Unknown Location'**
  String get unknownLocation;

  /// No description provided for @needyPerson.
  ///
  /// In en, this message translates to:
  /// **'Needy Person'**
  String get needyPerson;

  /// No description provided for @loadingRegister.
  ///
  /// In en, this message translates to:
  /// **'Creating account...'**
  String get loadingRegister;

  /// No description provided for @publicProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Public Profile'**
  String get publicProfileTitle;

  /// No description provided for @reviews.
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get reviews;

  /// No description provided for @averageRating.
  ///
  /// In en, this message translates to:
  /// **'Average Rating'**
  String get averageRating;

  /// No description provided for @noReviewsYet.
  ///
  /// In en, this message translates to:
  /// **'No reviews yet'**
  String get noReviewsYet;

  /// No description provided for @totalReviews.
  ///
  /// In en, this message translates to:
  /// **'Total Reviews'**
  String get totalReviews;

  /// No description provided for @deleteReviewConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Review?'**
  String get deleteReviewConfirmTitle;

  /// No description provided for @deleteReviewConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this comment? This action cannot be undone.'**
  String get deleteReviewConfirmMessage;

  /// No description provided for @readMore.
  ///
  /// In en, this message translates to:
  /// **'Read More'**
  String get readMore;

  /// No description provided for @readLess.
  ///
  /// In en, this message translates to:
  /// **'Read Less'**
  String get readLess;

  /// Report user button label
  ///
  /// In en, this message translates to:
  /// **'Report User'**
  String get reportUser;

  /// Report user dialog title
  ///
  /// In en, this message translates to:
  /// **'Report User'**
  String get reportUserTitle;

  /// Hint text for report reason field
  ///
  /// In en, this message translates to:
  /// **'Describe the reason for reporting...'**
  String get reportReasonHint;

  /// Label for report reason field
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get reportReasonLabel;

  /// Submit report button
  ///
  /// In en, this message translates to:
  /// **'Submit Report'**
  String get reportSubmit;

  /// Success snackbar after submitting a report
  ///
  /// In en, this message translates to:
  /// **'Report submitted successfully'**
  String get reportSubmitted;

  /// Error snackbar when report submission fails
  ///
  /// In en, this message translates to:
  /// **'Failed to submit report'**
  String get reportFailed;

  /// Validation message for empty reason
  ///
  /// In en, this message translates to:
  /// **'Please enter a reason'**
  String get reportReasonRequired;

  /// Admin reports screen title
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get adminReportsTitle;

  /// Reports management nav item
  ///
  /// In en, this message translates to:
  /// **'Reports Management'**
  String get reportsManagement;

  /// Pending report status label
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get reportStatusPending;

  /// Resolved report status label
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get reportStatusResolved;

  /// Dismissed report status label
  ///
  /// In en, this message translates to:
  /// **'Dismissed'**
  String get reportStatusDismissed;

  /// Label for reporter ID field in report card
  ///
  /// In en, this message translates to:
  /// **'Reporter ID'**
  String get reporterIdLabel;

  /// Label for reported user ID field in report card
  ///
  /// In en, this message translates to:
  /// **'Reported User ID'**
  String get reportedUserIdLabel;

  /// Resolve report button
  ///
  /// In en, this message translates to:
  /// **'Resolve'**
  String get resolveReport;

  /// Dismiss report button
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismissReport;

  /// Hint text for admin notes field
  ///
  /// In en, this message translates to:
  /// **'Optional admin notes...'**
  String get adminNotesHint;

  /// Success message when report is resolved
  ///
  /// In en, this message translates to:
  /// **'Report resolved'**
  String get reportResolvedSuccess;

  /// Success message when report is dismissed
  ///
  /// In en, this message translates to:
  /// **'Report dismissed'**
  String get reportDismissedSuccess;

  /// Error message when resolve/dismiss fails
  ///
  /// In en, this message translates to:
  /// **'Action failed'**
  String get reportActionFailed;

  /// Empty state message for reports list
  ///
  /// In en, this message translates to:
  /// **'No reports yet'**
  String get noReportsYet;

  /// Error message when reports fail to load
  ///
  /// In en, this message translates to:
  /// **'Failed to load reports'**
  String get errorLoadingReports;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

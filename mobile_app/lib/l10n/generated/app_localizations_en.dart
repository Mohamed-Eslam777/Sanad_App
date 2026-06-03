// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Sanad';

  @override
  String get settingsLabel => 'Settings';

  @override
  String get languageLabel => 'Language';

  @override
  String get arabic => 'Arabic';

  @override
  String get english => 'English';

  @override
  String get bannedMessage =>
      'Your account has been banned. Please contact support.';

  @override
  String get profileSettings => 'Profile & Settings';

  @override
  String get phoneNumber => 'Phone Number';

  @override
  String get changePassword => 'Change Password';

  @override
  String get newPassword => 'New Password';

  @override
  String get confirmPassword => 'Confirm Password';

  @override
  String get saveChanges => 'Save Changes';

  @override
  String get volunteer => 'Volunteer';

  @override
  String get individual => 'Individual in Need';

  @override
  String get login => 'Login';

  @override
  String get register => 'Create Account';

  @override
  String get home => 'Home';

  @override
  String get logout => 'Logout';

  @override
  String get loading => 'Loading...';

  @override
  String get error => 'An error occurred';

  @override
  String get success => 'Operation successful';

  @override
  String get welcomeBack => 'Welcome Back!';

  @override
  String get loginToContinue => 'Login to continue';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get loginButton => 'Login 🚀';

  @override
  String get forgotPasswordLink => 'Forgot Password?';

  @override
  String get noAccountLink => 'Don\'t have an account? Create one now';

  @override
  String get errorInvalidEmail => 'Invalid email';

  @override
  String get errorRequired => 'Required';

  @override
  String get loggingIn => 'Logging in...';

  @override
  String welcomeUser(String name) {
    return '✅ Welcome $name!';
  }

  @override
  String get errorLoginFailed => '❌ Incorrect email or password!';

  @override
  String get errorServerDown => '⚠️ Make sure the backend server is running!';

  @override
  String get registerTitle => 'New Account';

  @override
  String get creatingAccount => 'Creating account...';

  @override
  String get errorPhoneInvalid =>
      '⚠️ Phone number must be 11 digits and start with 01';

  @override
  String get errorMediaRequired => '⚠️ You must upload ID card and selfie!';

  @override
  String get successRegister => '✅ Account created successfully!';

  @override
  String get errorRegisterFailed => '❌ An error occurred during registration';

  @override
  String get errorInvalidPassword => '❌ Invalid password';

  @override
  String get personalData => 'Personal Data 👤';

  @override
  String get fullName => 'Full Name';

  @override
  String get age => 'Age';

  @override
  String get gender => 'Gender';

  @override
  String get male => 'Male';

  @override
  String get female => 'Female';

  @override
  String get phone => 'Phone Number';

  @override
  String get loginData => 'Login Data 🔒';

  @override
  String get errorPasswordShort => 'Password is too short';

  @override
  String get errorPasswordMismatch => 'Passwords do not match!';

  @override
  String get accountType => 'Account Type 🤝';

  @override
  String get searchForHelp => 'Looking for help';

  @override
  String get disabilityType => 'Disability Type';

  @override
  String get disabilityPhysical => 'Physical';

  @override
  String get disabilityVisual => 'Visual';

  @override
  String get disabilityHearing => 'Hearing';

  @override
  String get disabilityMental => 'Mental';

  @override
  String get disabilityLearning => 'Learning Difficulties';

  @override
  String get other => 'Other';

  @override
  String get enterDisability => 'Enter disability type';

  @override
  String get requiredDocs => 'Required Documents 📄';

  @override
  String get idCard => 'ID Card';

  @override
  String get idCardReady => 'ID Card ready ✅';

  @override
  String get change => 'Change';

  @override
  String get selfie => 'Selfie';

  @override
  String get selfieReady => 'Selfie ready ✅';

  @override
  String get back => 'Back';

  @override
  String get next => 'Next';

  @override
  String get createAccount => 'Create Account 🚀';

  @override
  String get errorPhoneStart =>
      'Phone number must be 11 digits and start with 01';

  @override
  String get errorPasswordMin => 'Password must be at least 6 characters';

  @override
  String get profileUpdated => '✅ Profile updated successfully!';

  @override
  String get profileUpdateFailed => 'Failed to update profile';

  @override
  String get deleteAccountConfirmTitle => 'Delete account permanently?';

  @override
  String get deleteAccountConfirmMessage =>
      'Are you sure? All your data and requests will be erased and cannot be recovered.';

  @override
  String get cancel => 'Cancel';

  @override
  String get yesDelete => 'Yes, delete';

  @override
  String get deleteAccountFailed => 'Failed to delete account';

  @override
  String get darkMode => 'Dark Mode';

  @override
  String get lightMode => 'Light Mode';

  @override
  String get deleteAccountButton => 'Delete Account Permanently';

  @override
  String get adminPanelTitle => 'Admin Dashboard';

  @override
  String get volunteersTab => 'Volunteers';

  @override
  String get individualsTab => 'Individuals';

  @override
  String get platformStats => 'Platform Statistics';

  @override
  String get totalUsers => 'Users';

  @override
  String get totalRequests => 'Requests';

  @override
  String get bannedUsers => 'Banned';

  @override
  String get noVolunteers => 'No volunteers registered';

  @override
  String get noIndividuals => 'No individuals registered';

  @override
  String get userBanned => 'Banned';

  @override
  String get viewDetails => 'View Details';

  @override
  String get banUser => 'Ban';

  @override
  String get unbanUser => 'Unban';

  @override
  String confirmBan(String name) {
    return 'Are you sure you want to ban $name?';
  }

  @override
  String confirmUnban(String name) {
    return 'Are you sure you want to unban $name?';
  }

  @override
  String get successBanned => '✅ User banned';

  @override
  String get successUnbanned => '✅ Unban successful';

  @override
  String get successUserDeleted => '✅ User deleted permanently';

  @override
  String get errorDeleteUserFailed => 'Failed to delete user';

  @override
  String get errorServerDownAdmin => 'Make sure the server is running!';

  @override
  String get errorConnection => 'Connection error';

  @override
  String get deleteUserTitle => 'Delete User';

  @override
  String confirmDeleteUser(String name) {
    return 'Are you sure you want to delete $name?';
  }

  @override
  String get noVolunteersYet => 'No volunteers yet';

  @override
  String get noIndividualsYet => 'No individuals yet';

  @override
  String get cancelledRequests => 'Cancelled Requests';

  @override
  String get ratings => 'ratings';

  @override
  String get banUserAction => 'Ban User';

  @override
  String get unbanUserAction => 'Unban User';

  @override
  String get helpRequestsTitle => 'Help Requests';

  @override
  String get notificationsActive => '🔔 Instant notifications activated';

  @override
  String get connected => 'Connected';

  @override
  String get disconnected => 'Disconnected';

  @override
  String get errorLoadingRequests => 'Error loading requests';

  @override
  String get errorCallFailed => 'Cannot make call';

  @override
  String get successRequestAccepted => '✅ Request accepted successfully!';

  @override
  String get errorAcceptFailed => '❌ Failed to accept request';

  @override
  String get noRequests => 'No help requests currently';

  @override
  String get locationLabel => 'Location:';

  @override
  String get requestType => 'Request type:';

  @override
  String get location => 'Location';

  @override
  String get detailsLabel => 'Details:';

  @override
  String get callButton => 'Call';

  @override
  String get acceptButton => 'Accept Request';

  @override
  String get waitingForApproval => 'Waiting for individual\'s approval';

  @override
  String get chatButton => 'Chat';

  @override
  String get myRequestsTitle => 'My Requests';

  @override
  String get successVolunteerAccepted => '✅ Volunteer accepted!';

  @override
  String get errorVolunteerRejected => '❌ Volunteer rejected';

  @override
  String get confirmCancelTitle => 'Confirm Cancellation';

  @override
  String get confirmCancelMessage =>
      'Are you sure you want to cancel this request permanently?';

  @override
  String get confirmCancelAcceptedMessage =>
      'Your request has already been accepted by a volunteer. Cancelling now will notify them. Do you wish to continue?';

  @override
  String get yesCancel => 'Yes, cancel';

  @override
  String get successRequestCancelled => '✅ Request cancelled successfully';

  @override
  String get errorCancelFailed => 'Failed to cancel request';

  @override
  String get newHelpRequestTitle => 'New Help Request';

  @override
  String get requestDetailsLabel => 'Request Details';

  @override
  String get sendRequestButton => 'Send Request';

  @override
  String get successRequestCreated => '✅ Request created successfully!';

  @override
  String get errorCreateRequestFailed => 'Error creating request';

  @override
  String get noRequestsYet => 'You haven\'t created any requests yet';

  @override
  String get clickToCreate => 'Press the button below to create a request';

  @override
  String get statusPending => 'Pending';

  @override
  String get statusAccepted => 'Accepted by volunteer';

  @override
  String get statusConfirmed => 'Confirmed';

  @override
  String get cancelRequestButton => 'Cancel Request';

  @override
  String get volunteerLabel => 'Volunteer:';

  @override
  String get requestHelpButton => 'Request Help';

  @override
  String get settingsAndProfile => 'Settings & Profile';

  @override
  String get accept => 'Accept';

  @override
  String get reject => 'Reject';

  @override
  String get complete => 'Complete';

  @override
  String get rejectButton => 'Reject';

  @override
  String get completeButton => 'Complete';

  @override
  String get forgotPasswordTitle => 'Forgot Password';

  @override
  String get enterPhoneNumber => 'Enter your phone number';

  @override
  String get verificationCodeSent =>
      'We will send a 6-digit verification code to your number';

  @override
  String get sendCodeButton => 'Send Code';

  @override
  String get errorInvalidPhone => 'Invalid phone number';

  @override
  String get verificationCodeTitle => 'Verification Code';

  @override
  String get enterVerificationCode => 'Enter verification code';

  @override
  String codeSentTo(String phone) {
    return 'A 6-digit code has been sent to $phone';
  }

  @override
  String get verifyButton => 'Verify';

  @override
  String get errorInvalidOtp => 'Invalid verification code';

  @override
  String get newPasswordTitle => 'New Password';

  @override
  String get setNewPassword => 'Set a new password';

  @override
  String get successPasswordReset => 'Password changed successfully!';

  @override
  String get changeButton => 'Change';

  @override
  String get adminDialogTitle => 'Admin Panel 🛡️';

  @override
  String get adminDialogHint => 'Enter secret code to continue';

  @override
  String get adminDialogPlaceholder => '••••••••';

  @override
  String get enterButton => 'Enter';

  @override
  String get motto => 'Together.. for a better tomorrow ❤️';

  @override
  String get errorInvalidOtpLength => 'Enter 6 digits';

  @override
  String get sentSuccess => 'Sent successfully!';

  @override
  String get newPasswordLabel => 'New Password';

  @override
  String get confirmPasswordLabel => 'Confirm Password';

  @override
  String get phoneLabel => 'Phone Number';

  @override
  String ratingsCount(int count) {
    return '($count ratings)';
  }

  @override
  String requestsCount(int count) {
    return '$count requests';
  }

  @override
  String get noName => 'No Name';

  @override
  String get noPhone => 'No Phone Number';

  @override
  String get bannedTitle => 'Account Banned';

  @override
  String get bannedDetail =>
      'Due to inappropriate behavior and low ratings, your account has been permanently banned from the Sanad platform.';

  @override
  String get supportContact =>
      'For inquiries, please contact technical support';

  @override
  String get backToLogin => 'Back to Login';

  @override
  String get rateVolunteer => 'Rate Volunteer';

  @override
  String get selectRatingError => 'Please select a rating';

  @override
  String get thanksForRating => '✅ Thank you for your rating!';

  @override
  String get ratingFailed => '❌ Failed to send rating';

  @override
  String get commentLabel => 'Comment (Optional)';

  @override
  String get commentHint => 'Share your opinion about the service...';

  @override
  String get sendButton => 'Send';

  @override
  String get userDetailsTitle => 'User Details';

  @override
  String get retryButton => 'Retry';

  @override
  String get errorLoadingUserDetails => 'Failed to load user data';

  @override
  String get errorServerConnection => 'Server connection error';

  @override
  String get activeStatus => 'Active';

  @override
  String get documentsAndImages => 'Documents and Images';

  @override
  String get idCardPhoto => 'ID Card Photo';

  @override
  String get personalPhoto => 'Personal Photo';

  @override
  String get tapToViewFull => 'Tap to view full size';

  @override
  String get noImage => 'No image';

  @override
  String get imageLoadFailed => 'Failed to load image';

  @override
  String get volunteerStats => 'Volunteer Statistics';

  @override
  String get individualStats => 'Individual Statistics';

  @override
  String get ratingLabel => 'Rating';

  @override
  String get acceptedRequests => 'Accepted Requests';

  @override
  String get completedRequests => 'Completed Requests';

  @override
  String get totalRequestsLabel => 'Total Requests';

  @override
  String get volunteerRole => 'Volunteer';

  @override
  String get needyRole => 'Needs Help';

  @override
  String get noMessagesYet => 'No messages yet';

  @override
  String get startConversation => 'Start the conversation now!';

  @override
  String get typeMessage => 'Type a message...';

  @override
  String get recordingStatus => 'Recording...';

  @override
  String get micPermissionError => 'Please grant microphone permission';

  @override
  String get errorStartingRecord => 'Error starting recording';

  @override
  String get errorReadingAudio => 'Failed to read audio file';

  @override
  String get errorUploadingAudio => 'Failed to upload audio';

  @override
  String get errorSendingMessage => 'Failed to send message';

  @override
  String get noAudioUrl => 'Server did not return audio URL';

  @override
  String get performanceStats => 'Performance Statistics';

  @override
  String get updatedTooltip => 'Update';

  @override
  String get totalReceived => 'Total Received';

  @override
  String get banDialogTitle => '⛔ Your Account is Banned';

  @override
  String get banReasonShort => 'Your account has been banned due to misconduct';

  @override
  String get okButton => 'OK';

  @override
  String get newRequestNotificationTitle => '🆕 New Help Request';

  @override
  String get requestAcceptedNotificationTitle => '✅ Your offer was accepted';

  @override
  String requestAcceptedNotificationBody(Object name) {
    return '$name accepted your offer to help';
  }

  @override
  String get newVolunteerOfferTitle => '👋 New Volunteer';

  @override
  String newVolunteerOfferBody(Object name) {
    return '$name offered to help you';
  }

  @override
  String get reconnectErrorMessage =>
      'Connection failed after several attempts';

  @override
  String get helpLabel => 'Help';

  @override
  String get unknownLocation => 'Unknown Location';

  @override
  String get needyPerson => 'Needy Person';

  @override
  String get loadingRegister => 'Creating account...';

  @override
  String get publicProfileTitle => 'Public Profile';

  @override
  String get reviews => 'Reviews';

  @override
  String get averageRating => 'Average Rating';

  @override
  String get noReviewsYet => 'No reviews yet';

  @override
  String get totalReviews => 'Total Reviews';

  @override
  String get deleteReviewConfirmTitle => 'Delete Review?';

  @override
  String get deleteReviewConfirmMessage =>
      'Are you sure you want to delete this comment? This action cannot be undone.';

  @override
  String get readMore => 'Read More';

  @override
  String get readLess => 'Read Less';

  @override
  String get reportUser => 'Report User';

  @override
  String get reportUserTitle => 'Report User';

  @override
  String get reportReasonHint => 'Describe the reason for reporting...';

  @override
  String get reportReasonLabel => 'Reason';

  @override
  String get reportSubmit => 'Submit Report';

  @override
  String get reportSubmitted => 'Report submitted successfully';

  @override
  String get reportFailed => 'Failed to submit report';

  @override
  String get reportReasonRequired => 'Please enter a reason';

  @override
  String get adminReportsTitle => 'Reports';

  @override
  String get reportsManagement => 'Reports Management';

  @override
  String get reportStatusPending => 'Pending';

  @override
  String get reportStatusResolved => 'Resolved';

  @override
  String get reportStatusDismissed => 'Dismissed';

  @override
  String get reporterIdLabel => 'Reporter ID';

  @override
  String get reportedUserIdLabel => 'Reported User ID';

  @override
  String get resolveReport => 'Resolve';

  @override
  String get dismissReport => 'Dismiss';

  @override
  String get adminNotesHint => 'Optional admin notes...';

  @override
  String get reportResolvedSuccess => 'Report resolved';

  @override
  String get reportDismissedSuccess => 'Report dismissed';

  @override
  String get reportActionFailed => 'Action failed';

  @override
  String get noReportsYet => 'No reports yet';

  @override
  String get errorLoadingReports => 'Failed to load reports';
}

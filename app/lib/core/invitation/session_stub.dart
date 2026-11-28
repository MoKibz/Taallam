export 'invitation_expired.dart';

bool get nativeInvitationSupported => false;
Future<Duration> redeemInvitation(Uri origin, String code) =>
    throw UnsupportedError('Open the website invitation');
Future<String> redeemDemoRole(Uri origin, String role) =>
    throw UnsupportedError('Open the website invitation');
Future<Duration?> restoreInvitation(Uri origin) async => null;

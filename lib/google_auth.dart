import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

Future<void>? _ready;
Future<void> initGoogle() => _ready ??= GoogleSignIn.instance.initialize();

Future<OAuthCredential> googleCredential() async {
  await initGoogle();
  final account = await GoogleSignIn.instance.authenticate();
  return GoogleAuthProvider.credential(
      idToken: account.authentication.idToken);
}

bool usesPassword(User user) =>
    user.providerData.any((p) => p.providerId == 'password');

Future<void> signOut() async {
  try {
    await initGoogle();
    await GoogleSignIn.instance.signOut();
  } catch (_) {
    // Firebase sign-out below must still happen.
  }
  await FirebaseAuth.instance.signOut();
}

import 'package:google_sign_in/google_sign_in.dart';

bool _inited = false;

Future<void> ensureGoogleSignIn() async {
  if (_inited) return;
  await GoogleSignIn.instance.initialize();
  _inited = true;
}

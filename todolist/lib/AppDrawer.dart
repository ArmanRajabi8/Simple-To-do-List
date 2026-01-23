// dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'package:todolist/main.dart';
import 'ProfilePage.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  Future<UserCredential?> _signInWithGoogle(BuildContext context) async {
    try {
      await GoogleSignIn.instance.initialize();

      final GoogleSignInAccount? googleUser =
      await GoogleSignIn.instance.authenticate(scopeHint: ['email']);

      if (googleUser == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sign in cancelled')),
        );
        return null;
      }

      final googleAuth = googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      final userCredential =
      await FirebaseAuth.instance.signInWithCredential(credential);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Signed in successfully')),
      );
      Navigator.of(context).pop();
      return userCredential;
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Sign in failed: $e')),
      );
      return null;
    }
  }

  Future<void> _signOut(BuildContext context) async {
    try {
      await GoogleSignIn.instance.signOut();
      await FirebaseAuth.instance.signOut();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Signed out')),
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MyApp(userId: '')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Sign out failed: $e')),
      );
    }
  }


  @override
  Widget build(BuildContext context) {
    final User? user = FirebaseAuth.instance.currentUser;

    return Drawer(
      child: Column(
        children: [
          if (user != null)
            UserAccountsDrawerHeader(
              accountName: Text(user.displayName ?? 'No name'),
              accountEmail: Text(user.email ?? ''),
              currentAccountPicture: user.photoURL != null
                  ? CircleAvatar(backgroundImage: NetworkImage(user.photoURL!))
                  : const CircleAvatar(child: Icon(Icons.person)),
              decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary),
            )
          else
            DrawerHeader(
              decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Text('Welcome', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white)),
              ),
            ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                ListTile(
                  leading: const Icon(Icons.home),
                  title: const Text('Home'),
                  onTap: () {
                    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => MyApp(userId: user?.uid ?? '')));
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.person),
                  title: const Text('Profile'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => ProfilePage(user: user)));
                  },
                ),
                const Divider(),
                if (user == null)
                  ListTile(
                    leading: const Icon(Icons.login),
                    title: const Text('Login with Google'),
                    onTap: () => _signInWithGoogle(context),
                  )
                else
                  ListTile(
                    leading: const Icon(Icons.logout),
                    title: const Text('Logout'),
                    onTap: () async => await _signOut(context),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'ProfilePage.dart';
import 'google_sign_in_service.dart';
import 'main.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});



  Future<void> _signOut(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();

      if (!kIsWeb) {
        await GoogleSignIn.instance.signOut();
      }

      if (!context.mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Signed out')));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Sign out failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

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
            )
          else
            const DrawerHeader(child: Align(alignment: Alignment.bottomLeft, child: Text('Welcome'))),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                ListTile(
                  leading: const Icon(Icons.person),
                  title: const Text('Profile'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => ProfilePage(user: user)));
                  },
                ),
                if (user != null) ...[
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.logout),
                    title: const Text('Logout'),
                    onTap: () => _signOut(context),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

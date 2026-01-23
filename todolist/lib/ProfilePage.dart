import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ProfilePage extends StatelessWidget {
  final User? user;
  const ProfilePage({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final u = user;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: u == null
            ? const Text('No user')
            : Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Name: ${u.displayName ?? ''}'),
            const SizedBox(height: 8),
            Text('Email: ${u.email ?? ''}'),
            const SizedBox(height: 8),
            Text('UID: ${u.uid}'),
          ],
        ),
      ),
    );
  }
}

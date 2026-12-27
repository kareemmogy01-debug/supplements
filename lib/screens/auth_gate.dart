import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/store_models.dart';
import '../services/firebase_store_service.dart';
import 'home_screen.dart';
import 'login_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const LoginScreen();

    return FutureBuilder<AppUser>(
      future: FirebaseStoreService().getCurrentAppUser(user.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFF17C3B2)),
            ),
          );
        }
        if (!snapshot.hasData) return const LoginScreen();
        return HomeScreen(currentUser: snapshot.data!);
      },
    );
  }
}

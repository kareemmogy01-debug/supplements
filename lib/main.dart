import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'models/store_models.dart';
import 'screens/welcome_screen.dart';
import 'services/firebase_store_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
 await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: 'AIzaSyALsQHIQkF-MrWQnRo3imD3S-w5xtgPxrs',
      appId: '1:302263291661:android:c3673b35148edb895faa44',
      messagingSenderId: '302263291661',
      projectId: 'almgadmi-supplements',
    
    ),
  );

  AppUser? initialUser;
  final currentAuthUser = FirebaseAuth.instance.currentUser;
  if (currentAuthUser != null) {
    try {
      initialUser =
          await FirebaseStoreService().getCurrentAppUser(currentAuthUser.uid);
    } catch (_) {
      initialUser = null;
    }
  }

  runApp(AlmgadmiSupplementsApp(initialUser: initialUser));
}

class AlmgadmiSupplementsApp extends StatelessWidget {
  final AppUser? initialUser;

  const AlmgadmiSupplementsApp({super.key, this.initialUser});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Almgadmi Supplements',
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF5F7F8),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F766E),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
     home: const WelcomeScreen(),
    );
  }
}
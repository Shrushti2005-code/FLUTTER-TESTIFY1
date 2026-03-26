import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart'; //
import 'home_page.dart'; 

void main() async {
  // 1. Ensure Flutter is ready for async calls
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Initialize Firebase
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // Look for this in the VS Code "Debug Console"
    print("🚀 SUCCESS: Firebase is connected to project newprojectflutter-5349f!"); 
  } catch (e) {
    print("❌ Firebase initialization failed: $e");
  }

  // 3. Start the app
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Firebase App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      // Removed 'const' here to fix the red squiggle error
      home: HomePage(), 
    );
  }
}
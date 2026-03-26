import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'admin_page.dart';
import 'student_page.dart';

class LoginPage extends StatefulWidget {
  final String role; // Expects "admin" or "student"
  const LoginPage({super.key, required this.role});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool isLoading = false;

  // Track if password should be hidden or shown
  bool obscurePassword = true;

  Future<void> login() async {
    if (emailController.text.isEmpty || passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter email and password")),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final email = emailController.text.trim();
      final password = passwordController.text.trim();

      // 1. Authenticate with Firebase
      UserCredential userCred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final uid = userCred.user!.uid;

      // 2. Fetch User Data from Firestore
      var doc = await FirebaseFirestore.instance
          .collection("users")
          .doc(uid)
          .get();

      // DEBUG SECTION: Check your "Run" tab in Android Studio
      print("--- LOGIN ATTEMPT ---");
      print("UID: $uid");
      print("Doc exists: ${doc.exists}");
      if (doc.exists) {
        print("Role in Database: ${doc["role"]}");
        print("Role expected: ${widget.role}");
      }
      print("----------------------");

      // 3. Role validation (Case-insensitive)
      if (!doc.exists || doc["role"].toString().toLowerCase() != widget.role.toLowerCase()) {
        await FirebaseAuth.instance.signOut();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Access Denied: Role Mismatch for this account")),
          );
        }
        return;
      }

      // 4. Success - Go to the correct page
      if (mounted) {
        routeUser(widget.role.toLowerCase(), email);
      }

    } on FirebaseAuthException catch (e) {
      print("🚨 AUTH ERROR: ${e.code}");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message ?? "Login failed")));
      }
    } catch (e) {
      print("🚨 SYSTEM ERROR: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Unexpected error. Check Debug Console.")),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void routeUser(String role, String email) {
    if (role == "admin") {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => AdminPage(username: email)),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => StudentPage(username: email)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.black, Color(0xFF0E402D)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: const [
                    BoxShadow(color: Colors.black45, blurRadius: 20, spreadRadius: 1)
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 35,
                      backgroundColor: Colors.green[700],
                      child: Icon(
                        widget.role.toLowerCase() == "admin" ? Icons.admin_panel_settings : Icons.person,
                        size: 35,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      "${widget.role.toUpperCase()} LOGIN",
                      style: GoogleFonts.poppins(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.green[800],
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 30),

                    // EMAIL FIELD
                    _buildTextField(
                      controller: emailController,
                      label: "Email Address",
                      icon: Icons.email_outlined,
                      hint: "example@gmail.com",
                    ),
                    const SizedBox(height: 20),

                    // PASSWORD FIELD WITH EYE TOGGLE
                    _buildTextField(
                      controller: passwordController,
                      label: "Password",
                      icon: Icons.lock_outline,
                      isPassword: true,
                    ),

                    const SizedBox(height: 35),

                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.black, width: 1.5),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                        ),
                        onPressed: isLoading ? null : login,
                        child: isLoading
                            ? const CircularProgressIndicator(color: Colors.green)
                            : Text(
                          "LOGIN",
                          style: GoogleFonts.poppins(
                            color: Colors.green[800],
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 15),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        "Go Back",
                        style: GoogleFonts.poppins(color: Colors.grey[600]),
                      ),
                    )
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    bool isPassword = false,
  }) {
    return TextField(
      controller: controller,
      // If it's a password field, use our toggle state, otherwise keep it visible
      obscureText: isPassword ? obscurePassword : false,
      style: GoogleFonts.poppins(fontSize: 15),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: Colors.green[700]),

        // EYE ICON LOGIC
        suffixIcon: isPassword
            ? IconButton(
          icon: Icon(
            obscurePassword ? Icons.visibility_off : Icons.visibility,
            color: Colors.grey,
          ),
          onPressed: () {
            setState(() {
              obscurePassword = !obscurePassword;
            });
          },
        )
            : null,

        labelStyle: TextStyle(color: Colors.grey[700]),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Colors.black12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Colors.green, width: 1.5),
        ),
        filled: true,
        fillColor: Colors.grey[50],
      ),
    );
  }
}
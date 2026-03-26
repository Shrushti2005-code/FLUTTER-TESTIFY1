import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'admin_page.dart';
import 'student_page.dart';
import 'login_page.dart';

class SignupPage extends StatefulWidget {
  final String role;
  const SignupPage({super.key, required this.role});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool isLoading = false;
  bool obscurePassword = true;

  Future<void> signUp() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill all fields")),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      // 1. Create Firebase Auth user
      UserCredential userCred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final uid = userCred.user!.uid;

      // 2. Save user metadata to Firestore
      await FirebaseFirestore.instance.collection("users").doc(uid).set({
        "email": email,
        "role": widget.role.toLowerCase(),
        "createdAt": FieldValue.serverTimestamp(),
      });

      // 3. Success Routing
      if (mounted) {
        routeUser(widget.role.toLowerCase(), email);
      }

    } on FirebaseAuthException catch (e) {
      String message = e.message ?? "An error occurred";
      if (e.code == 'email-already-in-use') message = "This email is already registered.";
      if (e.code == 'weak-password') message = "Password should be at least 6 characters.";

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: Colors.black),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void routeUser(String role, String username) {
    if (role == "admin") {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => AdminPage(username: username)),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => StudentPage(username: username)),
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
                      backgroundColor: const Color(0xFF0E402D),
                      child: const Icon(Icons.person_add_alt_1, size: 35, color: Colors.white),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      "CREATE ${widget.role.toUpperCase()} ACCOUNT",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF0E402D),
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 30),

                    // EMAIL FIELD
                    _buildTextField(
                      controller: emailController,
                      label: "Email Address",
                      icon: Icons.email_outlined,
                      hint: "user@example.com",
                    ),
                    const SizedBox(height: 20),

                    // PASSWORD FIELD
                    _buildTextField(
                      controller: passwordController,
                      label: "Create Password",
                      icon: Icons.lock_outline,
                      isPassword: true,
                    ),

                    const SizedBox(height: 35),

                    // SIGN UP BUTTON
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.black, width: 1.5),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                        ),
                        onPressed: isLoading ? null : signUp,
                        child: isLoading
                            ? const CircularProgressIndicator(color: Color(0xFF0E402D))
                            : Text(
                          "SIGN UP",
                          style: GoogleFonts.poppins(
                            color: const Color(0xFF0E402D),
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 15),
                    TextButton(
                      onPressed: () {
                        // Smallest change: swap the current page for the Login page
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (_) => LoginPage(role: widget.role)),
                        );
                      },
                      child: Text(
                        "Already have an account? Login",
                        style: GoogleFonts.poppins(color: Colors.grey[600], fontSize: 13),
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
      obscureText: isPassword ? obscurePassword : false,
      style: GoogleFonts.poppins(fontSize: 15),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: const Color(0xFF0E402D)),
        suffixIcon: isPassword
            ? IconButton(
          icon: Icon(
            obscurePassword ? Icons.visibility_off : Icons.visibility,
            color: Colors.grey,
          ),
          onPressed: () => setState(() => obscurePassword = !obscurePassword),
        )
            : null,
        labelStyle: TextStyle(color: Colors.grey[700]),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Colors.black12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0xFF0E402D), width: 1.5),
        ),
        filled: true,
        fillColor: Colors.grey[50],
      ),
    );
  }
}
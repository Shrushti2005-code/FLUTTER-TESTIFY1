import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';

class ProctoredExamPage extends StatefulWidget {
  final String testId;
  final String testName;
  final Map questions;
  final String studentEmail;
  final String adminEmail; // Required for Admin Isolation
  final String marksPerQ;  // Required for Score Calculation

  const ProctoredExamPage({
    super.key,
    required this.testId,
    required this.testName,
    required this.questions,
    required this.studentEmail,
    required this.adminEmail,
    required this.marksPerQ,
  });

  @override
  State<ProctoredExamPage> createState() => _ProctoredExamPageState();
}

class _ProctoredExamPageState extends State<ProctoredExamPage> {
  Map<String, String> answers = {};
  late Timer _timer;
  int _start = 600; // 10 Minutes
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    // Initialize empty answers for all questions
    widget.questions.forEach((key, value) {
      answers[key] = "";
    });
    startTimer();
  }

  void startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_start == 0) {
        timer.cancel();
        submitExam();
      } else {
        setState(() => _start--);
      }
    });
  }

  Future<void> submitExam() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    _timer.cancel();

    try {
      await FirebaseFirestore.instance.collection("submissions").add({
        "testName": widget.testName,
        "studentEmail": widget.studentEmail.toLowerCase().trim(),
        "answers": answers,
        "questions": widget.questions,
        "submittedAt": FieldValue.serverTimestamp(),
        "status": "pending",
        "createdBy": widget.adminEmail, // Tags the admin who assigned it
        "marksPerQuestion": widget.marksPerQ, // Fixes the 8/0 calculation error
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text("Exam Submitted Successfully"),
              backgroundColor: Color(0xFF0E402D)
          ),
        );
        Navigator.pop(context); // Go back to student dashboard
      }
    } catch (e) {
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Submission Error: $e"))
      );
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        automaticallyImplyLeading: false, // Prevent student from leaving early
        backgroundColor: Colors.black,
        title: Text(
            "EXAM: ${widget.testName}",
            style: GoogleFonts.poppins(color: Colors.white, fontSize: 14)
        ),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Text(
                "${(_start ~/ 60)}:${(_start % 60).toString().padLeft(2, '0')}",
                style: const TextStyle(
                    color: Colors.redAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 18
                ),
              ),
            ),
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            ...widget.questions.entries.map((entry) =>
                _buildQuestionCard(entry.key, entry.value)).toList(),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0E402D),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)
                  ),
                ),
                onPressed: _isSubmitting ? null : submitExam,
                child: _isSubmitting
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                    "FINISH EXAM",
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)
                ),
              ),
            ),
            const SizedBox(height: 50),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionCard(String qKey, String questionText) {
    return Container(
      margin: const EdgeInsets.only(bottom: 25),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              questionText,
              style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600)
          ),
          const SizedBox(height: 15),
          TextField(
            maxLines: 4,
            onChanged: (val) => answers[qKey] = val,
            decoration: InputDecoration(
              hintText: "Type your answer here...",
              filled: true,
              fillColor: const Color(0xFFF9F9F9),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none
              ),
            ),
          ),
        ],
      ),
    );
  }
}
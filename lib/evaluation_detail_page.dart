import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

class EvaluationDetailPage extends StatefulWidget {
  final String docId;
  final Map<String, dynamic> data;

  const EvaluationDetailPage({super.key, required this.docId, required this.data});

  @override
  State<EvaluationDetailPage> createState() => _EvaluationDetailPageState();
}

class _EvaluationDetailPageState extends State<EvaluationDetailPage> {
  List<TextEditingController> _markControllers = [];
  final TextEditingController feedbackController = TextEditingController();

  double totalCalculatedMarks = 0.0;
  double maxPossibleMarks = 0.0;
  double marksPerQSetting = 0.0;
  String calculationString = "";
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    Map questions = widget.data['questions'] ?? {};

    // 1. Try to get marks from submission data
    double? mPerQ = double.tryParse(widget.data['marksPerQuestion']?.toString() ?? "");

    // 2. Fallback: Check original test doc to prevent "8 / 0" error
    if (mPerQ == null || mPerQ == 0) {
      var testDoc = await FirebaseFirestore.instance
          .collection("tests")
          .doc(widget.data['testName'])
          .get();
      if (testDoc.exists) {
        mPerQ = double.tryParse(testDoc.data()?['marksPerQuestion']?.toString() ?? "0");
      }
    }

    marksPerQSetting = (mPerQ == null || mPerQ == 0) ? 1.0 : mPerQ;
    maxPossibleMarks = questions.length * marksPerQSetting;

    _markControllers = List.generate(
      questions.length,
          (index) => TextEditingController(text: "0"),
    );

    for (var controller in _markControllers) {
      controller.addListener(_calculateTotal);
    }

    setState(() {
      isLoading = false;
      _calculateTotal();
    });
  }

  void _calculateTotal() {
    double sum = 0;
    List<String> marksList = [];
    for (var controller in _markControllers) {
      double val = double.tryParse(controller.text) ?? 0.0;
      sum += val;
      marksList.add(val.toString());
    }
    setState(() {
      totalCalculatedMarks = sum;
      calculationString = marksList.join(" + ");
    });
  }

  Future<void> submitEvaluation() async {
    if (totalCalculatedMarks > maxPossibleMarks) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Cannot exceed Max Marks!"), backgroundColor: Colors.red));
      return;
    }

    await FirebaseFirestore.instance.collection("submissions").doc(widget.docId).update({
      "totalMarks": totalCalculatedMarks.toString(),
      "maxMarks": maxPossibleMarks.toString(),
      "calculationPath": calculationString,
      "adminFeedback": feedbackController.text.trim(),
      "status": "evaluated",
    });

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    Map questions = widget.data['questions'] ?? {};
    Map answers = widget.data['answers'] ?? {};
    final questionEntries = questions.entries.toList();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: Colors.black,
        title: Text("Evaluate Submission", style: GoogleFonts.poppins(color: Colors.white, fontSize: 16)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _buildInfoCard(),
            const SizedBox(height: 25),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: questionEntries.length,
              itemBuilder: (context, index) {
                return _buildQuestionTile(index, questionEntries[index].value, answers[questionEntries[index].key], _markControllers[index]);
              },
            ),
            const SizedBox(height: 20),
            _buildCalculationSummary(),
            const SizedBox(height: 20),
            _buildFeedbackForm(),
            const SizedBox(height: 30),
            _submitButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(15)),
      child: Column(
        children: [
          _infoRow(Icons.person, "Student", widget.data['studentEmail'] ?? "N/A"),
          _infoRow(Icons.assignment, "Test Name", widget.data['testName'] ?? "N/A"),
          _infoRow(Icons.star, "Max Possible Score", "$maxPossibleMarks"),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.white70),
          const SizedBox(width: 10),
          Text("$label: ", style: const TextStyle(color: Colors.white70)),
          Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildQuestionTile(int index, String question, String? answer, TextEditingController controller) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(border: Border.all(color: Colors.black12), borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text("Q${index+1}: $question", style: const TextStyle(fontWeight: FontWeight.bold))),
              SizedBox(width: 70, child: TextField(controller: controller, textAlign: TextAlign.center, decoration: InputDecoration(labelText: "/$marksPerQSetting", labelStyle: const TextStyle(fontSize: 10)))),
            ],
          ),
          const SizedBox(height: 10),
          Text(answer ?? "No answer", style: const TextStyle(color: Colors.black54, fontStyle: FontStyle.italic)),
        ],
      ),
    );
  }

  Widget _buildCalculationSummary() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(15)),
      child: Column(
        children: [
          Text("SCORE CALCULATION", style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold)),
          const Divider(),
          Text("Add: $calculationString"),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("FINAL SCORE:", style: TextStyle(fontWeight: FontWeight.bold)),
              Text("$totalCalculatedMarks / $maxPossibleMarks", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Color(0xFF0E402D))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFeedbackForm() {
    return TextField(controller: feedbackController, maxLines: 2, decoration: const InputDecoration(labelText: "Admin Feedback", border: OutlineInputBorder()));
  }

  Widget _submitButton() {
    return SizedBox(width: double.infinity, height: 55, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0E402D)), onPressed: submitEvaluation, child: const Text("SUBMIT FINAL EVALUATION", style: TextStyle(color: Colors.white))));
  }
}
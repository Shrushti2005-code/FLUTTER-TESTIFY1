import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'proctored_exam_page.dart';

class StudentPage extends StatefulWidget {
  final String username;
  const StudentPage({super.key, required this.username});

  @override
  State<StudentPage> createState() => _StudentPageState();
}

class _StudentPageState extends State<StudentPage> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          elevation: 0,
          backgroundColor: Colors.black,
          title: Text(
            "STUDENT DASHBOARD",
            style: GoogleFonts.poppins(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
          ),
          bottom: TabBar(
            indicatorColor: const Color(0xFF0E402D),
            labelColor: Colors.white,
            unselectedLabelColor: Colors.grey,
            tabs: const [
              Tab(text: "ASSIGNED"),
              Tab(text: "RESULTS"),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            )
          ],
        ),
        body: TabBarView(
          children: [
            _buildAssignedTab(),
            _buildResultsTab(),
          ],
        ),
      ),
    );
  }

  // TAB 1: Tests assigned to the student
  Widget _buildAssignedTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection("tests")
          .where("assignedStudent", isEqualTo: widget.username.toLowerCase().trim())
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        var docs = snapshot.data!.docs;
        if (docs.isEmpty) return _emptyState("No tests assigned yet.");

        return ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: docs.length,
          itemBuilder: (context, i) {
            var data = docs[i].data() as Map<String, dynamic>;
            return _testCard(data);
          },
        );
      },
    );
  }

  // TAB 2: Evaluated scores from 'submissions' collection
  Widget _buildResultsTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection("submissions")
          .where("studentEmail", isEqualTo: widget.username.toLowerCase().trim())
          .where("status", isEqualTo: "evaluated") // Only show finished ones
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        var docs = snapshot.data!.docs;
        if (docs.isEmpty) return _emptyState("No results published yet.");

        return ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: docs.length,
          itemBuilder: (context, i) {
            var data = docs[i].data() as Map<String, dynamic>;
            return _resultCard(data);
          },
        );
      },
    );
  }

  Widget _testCard(Map<String, dynamic> data) {
    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        leading: const Icon(Icons.assignment, color: Color(0xFF0E402D)),
        title: Text(data['testName'] ?? "Test", style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text("Marks/Q: ${data['marksPerQuestion']}"),
        trailing: const Icon(Icons.play_circle_fill, color: Color(0xFF0E402D), size: 30),
        onTap: () => _startTest(data),
      ),
    );
  }

  Widget _resultCard(Map<String, dynamic> data) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F7F4),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFF0E402D).withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(data['testName'] ?? "Test", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: const Color(0xFF0E402D), borderRadius: BorderRadius.circular(8)),
                child: Text(
                  "${data['totalMarks']} / ${data['maxMarks']}",
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const Divider(height: 25),
          const Text("Admin Feedback:", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 5),
          Text(data['adminFeedback'] ?? "No feedback provided.", style: const TextStyle(fontStyle: FontStyle.italic)),
        ],
      ),
    );
  }

  Widget _emptyState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.info_outline, color: Colors.grey[300], size: 60),
          const SizedBox(height: 10),
          Text(message, style: const TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  void _startTest(Map<String, dynamic> testData) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProctoredExamPage(
          testId: testData['testName'],
          testName: testData['testName'] ?? "Exam",
          questions: testData['questions'] as Map,
          studentEmail: widget.username,
          adminEmail: testData['createdBy'] ?? "unknown",
          marksPerQ: testData['marksPerQuestion']?.toString() ?? "0",
        ),
      ),
    );
  }
}
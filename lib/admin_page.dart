import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'evaluation_detail_page.dart';

class AdminPage extends StatefulWidget {
  final String username;
  const AdminPage({super.key, required this.username});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  final testNameController = TextEditingController();
  final studentEmailController = TextEditingController();
  final marksPerQController = TextEditingController();
  final countController = TextEditingController();
  List<TextEditingController> questionControllers = [];
  bool isSaving = false;

  void generateFields() {
    int count = int.tryParse(countController.text) ?? 0;
    if (count > 50) count = 50;
    setState(() {
      questionControllers = List.generate(count, (i) => TextEditingController());
    });
  }

  Future<void> saveTest() async {
    if (testNameController.text.isEmpty || studentEmailController.text.isEmpty || marksPerQController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill all fields")));
      return;
    }

    setState(() => isSaving = true);
    Map<String, String> qMap = {};
    for (int i = 0; i < questionControllers.length; i++) {
      qMap["q${i + 1}"] = questionControllers[i].text.trim();
    }

    try {
      await FirebaseFirestore.instance.collection("tests").doc(testNameController.text.trim()).set({
        "testName": testNameController.text.trim(),
        "assignedStudent": studentEmailController.text.trim().toLowerCase(),
        "marksPerQuestion": marksPerQController.text.trim(),
        "questions": qMap,
        "createdAt": FieldValue.serverTimestamp(),
        "createdBy": widget.username.toLowerCase().trim(),
      });

      setState(() {
        isSaving = false;
        questionControllers.clear();
        testNameController.clear();
        countController.clear();
        studentEmailController.clear();
        marksPerQController.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Test Created Successfully"), backgroundColor: Color(0xFF0E402D)),
      );
    } catch (e) {
      setState(() => isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.black,
          title: Text("ADMIN PANEL", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18)),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ],
          bottom: TabBar(
            indicatorColor: const Color(0xFF0E402D),
            labelColor: Colors.white,
            tabs: const [
              Tab(text: "CREATE TEST"),
              Tab(text: "EVALUATE"),
              Tab(text: "ASSIGNED"),
            ],
          ),
        ),
        body: TabBarView(children: [_createTestTab(), _evaluateTab(), _assignedTab()]),
      ),
    );
  }

  Widget _createTestTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _adminTextField(testNameController, "Test Title", Icons.title),
          const SizedBox(height: 15),
          _adminTextField(studentEmailController, "Target Student Email", Icons.alternate_email),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(child: _adminTextField(marksPerQController, "Marks Per Q", Icons.grade_outlined)),
              const SizedBox(width: 15),
              Expanded(child: _adminTextField(countController, "Total Questions", Icons.format_list_numbered)),
            ],
          ),
          const SizedBox(height: 25),
          Center(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.black),
              onPressed: generateFields,
              child: const Text("GENERATE FIELDS", style: TextStyle(color: Colors.white)),
            ),
          ),
          const SizedBox(height: 20),
          ...questionControllers.asMap().entries.map((e) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _adminTextField(e.value, "Question ${e.key + 1}", Icons.help_outline),
          )),
          if (questionControllers.isNotEmpty)
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0E402D)),
                onPressed: isSaving ? null : saveTest,
                child: const Text("PUBLISH TEST", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _evaluateTab() {
    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection("submissions")
          .where("createdBy", isEqualTo: widget.username.toLowerCase().trim())
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

        var docs = snapshot.data!.docs;
        if (docs.isEmpty) return const Center(child: Text("No submissions for your tests yet."));

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, i) {
            var data = docs[i].data() as Map<String, dynamic>;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text(data['testName'] ?? "Test", style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(data['studentEmail'] ?? ""),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => EvaluationDetailPage(docId: docs[i].id, data: data))),
              ),
            );
          },
        );
      },
    );
  }

  Widget _assignedTab() {
    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection("tests")
          .where("createdBy", isEqualTo: widget.username.toLowerCase().trim())
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

        var docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const Center(
            child: Text(
              "No tests assigned yet.",
              style: TextStyle(color: Colors.grey, fontSize: 15),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, i) {
            var data = docs[i].data() as Map<String, dynamic>;
            final testName = data['testName'] ?? "Untitled Test";
            final assignedStudent = data['assignedStudent'] ?? "Unknown";

            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 2,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E402D).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.assignment_outlined, color: Color(0xFF0E402D)),
                ),
                title: Text(
                  testName,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.person_outline, size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          assignedStudent,
                          style: const TextStyle(color: Colors.grey, fontSize: 13),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _adminTextField(TextEditingController controller, String label, IconData icon) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFF0E402D)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: const Color(0xFFF9F9F9),
      ),
    );
  }
}
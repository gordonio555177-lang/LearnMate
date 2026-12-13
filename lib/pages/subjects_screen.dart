import 'package:flutter/material.dart';

import 'course_detail_screen.dart'; 

class SubjectsScreen extends StatelessWidget {
  final String studentId; // Added this

  const SubjectsScreen({super.key, required this.studentId});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> subjects = [
      {'code': 'CCE106L(3450)', 'name': 'APPLICATION DEVELOPMENT AND EMERGING TECHNOLOGIES', 'color': Colors.blue},
      {'code': 'IT12(5104)', 'name': 'Information Technology 12', 'color': Colors.orange},
      {'code': 'IT13(3449)', 'name': 'Information Technology 13', 'color': Colors.green},
    ];

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'My Courses', 
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF5D4037))
          ),
          const SizedBox(height: 24),
          
          Expanded(
            child: ListView.builder(
              itemCount: subjects.length,
              itemBuilder: (context, index) {
                final subject = subjects[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.brown.withValues(alpha: 0.05), 
                        blurRadius: 10, 
                        offset: const Offset(0, 4)
                      )
                    ],
                  ),
                  child: Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      leading: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: subject['color'] as Color,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.book, color: Colors.white),
                      ),
                      title: Text(
                        subject['code'] as String,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF5D4037)),
                      ),
                      subtitle: Text(
                        subject['name'] as String,
                        style: const TextStyle(color: Color(0xFF8D6E63), fontSize: 12),
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF8D6E63)),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CourseDetailScreen(
                              courseCode: subject['code'] as String,
                              courseName: subject['name'] as String,
                              studentId: studentId,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
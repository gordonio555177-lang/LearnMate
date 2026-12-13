import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart'; // Import Firebase
import 'package:flutter/material.dart';

class QuizScreen extends StatefulWidget {
  // We accept dynamic data so you can use this for any quiz
  final Map<String, dynamic>? quizData; 

  const QuizScreen({super.key, this.quizData});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  int _currentQuestion = 1;
  final int _totalQuestions = 3;
  String? _selectedOption;
  bool _isSubmitted = false;
  int _score = 0;
  int _secondsRemaining = 900; // 15 minutes
  Timer? _timer;

  // Default mock data if none is passed
  final List<Map<String, dynamic>> _questions = [
    {
      'question': 'What is the capital of the Philippines?',
      'options': ['Manila', 'Cebu', 'Davao'],
      'answer': 'Manila',
    },
    {
      'question': 'What does IT stand for?',
      'options': ['Information Technology', 'Internal Transfer', 'Internet Terminal'],
      'answer': 'Information Technology',
    },
    {
      'question': 'Which is a programming language?',
      'options': ['Python', 'HTTP', 'JPEG'],
      'answer': 'Python',
    },
  ];

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        _timer?.cancel();
        _submitQuiz();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatTime(int seconds) {
    int minutes = seconds ~/ 60;
    int remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  void _submitQuiz() async {
    if (_isSubmitted) return;

    // Check if answer is correct for the current question
    if (_selectedOption == _questions[_currentQuestion - 1]['answer']) {
      _score++;
    }

    if (_currentQuestion < _totalQuestions) {
      // Go to next question
      setState(() {
        _currentQuestion++;
        _selectedOption = null;
      });
    } else {
      // Quiz is finished
      _timer?.cancel();
      setState(() => _isSubmitted = true);

      // Save to Firebase with a placeholder studentId so the query doesn't break
      try {
        await FirebaseFirestore.instance.collection('submitted_scores').add({
          'quizId': 'mock_quiz',
          'quizTitle': 'Mock Test Quiz',
          'studentId': 'mock_student',
          'studentName': 'Test Student',
          'teacherId': 'mock_teacher',
          'subject': 'IT12(5104)',
          'score': _score,
          'totalQuestions': _totalQuestions,
          'dateSubmitted': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        debugPrint("Error saving score: $e");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isSubmitted) {
      return _buildResultScreen();
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5EFE6),
      appBar: AppBar(
        backgroundColor: const Color(0xFF5D4037),
        foregroundColor: Colors.white,
        title: const Text('Take Quiz'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Center(
              child: Text(
                '⏱ ${_formatTime(_secondsRemaining)}', 
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)
              ),
            ),
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LinearProgressIndicator(
              value: _currentQuestion / _totalQuestions, 
              color: const Color(0xFF5D4037),
              backgroundColor: Colors.brown.withValues(alpha: 0.2),
            ),
            const SizedBox(height: 16),
            Text('Question $_currentQuestion of $_totalQuestions', style: const TextStyle(color: Color(0xFF8D6E63), fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),

            Text(
              _questions[_currentQuestion - 1]['question'], 
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF5D4037))
            ),
            const SizedBox(height: 24),

            RadioGroup<String>(
              groupValue: _selectedOption ?? '',
              onChanged: (val) => setState(() => _selectedOption = val),
              child: Column(
                children: (_questions[_currentQuestion - 1]['options'] as List<dynamic>).map<Widget>((option) {
                  final String opt = option as String;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedOption = opt),
                    child: Card(
                      elevation: 0,
                      color: _selectedOption == opt
                          ? const Color(0xFF5D4037).withValues(alpha: 0.1)
                          : Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                            color: _selectedOption == opt
                                ? const Color(0xFF5D4037)
                                : Colors.grey.shade300),
                      ),
                      child: Row(
                        children: [
                          Radio<String>(
                            value: opt,
                            activeColor: const Color(0xFF5D4037),
                          ),
                          Expanded(
                            child: Text(opt,
                                style: const TextStyle(color: Color(0xFF5D4037))),
                          ),
                          const SizedBox(width: 12),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            const Spacer(),
            SizedBox(
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5D4037),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _selectedOption == null ? null : _submitQuiz,
                child: Text(
                  _currentQuestion == _totalQuestions ? 'Submit Quiz' : 'Next Question',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultScreen() {
    return Scaffold(
      backgroundColor: const Color(0xFFF5EFE6),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle, size: 100, color: Colors.green),
            const SizedBox(height: 24),
            const Text('Quiz Completed!', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF5D4037))),
            const SizedBox(height: 16),
            Text('Your Score: $_score / $_totalQuestions', style: const TextStyle(fontSize: 20, color: Color(0xFF8D6E63))),
            const SizedBox(height: 40),
            SizedBox(
              width: 200,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5D4037),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text('Back to Dashboard', style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
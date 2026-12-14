import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/app_colors.dart';

class QuizTakingScreen extends StatefulWidget {
  final Map<String, dynamic> quizData;
  final String studentId;
  final String studentName;

  const QuizTakingScreen({
    super.key,
    required this.quizData,
    required this.studentId,
    required this.studentName,
  });

  @override
  State<QuizTakingScreen> createState() => _QuizTakingScreenState();
}

class _QuizTakingScreenState extends State<QuizTakingScreen> {
  // ── Quiz data ──────────────────────────────────────────────────────
  late String _quizTitle;
  late String _subject;
  late List<_QuizQuestion> _questions;

  // ── Progress ───────────────────────────────────────────────────────
  int _currentIndex = 0;
  final List<int?> _selectedAnswers = []; // index into options list, or null
  bool _isSubmitted = false;
  int _score = 0;

  // ── Timer ──────────────────────────────────────────────────────────
  late int _secondsRemaining;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _loadQuizData();
    // 2 minutes per question, min 5 minutes, max 60 minutes
    final int mins = (_questions.length * 2).clamp(5, 60);
    _secondsRemaining = mins * 60;
    _startTimer();
  }

  void _loadQuizData() {
    _quizTitle = widget.quizData['title'] ?? 'Untitled Quiz';
    _subject   = widget.quizData['subject'] ?? '';

    final raw = widget.quizData['questions'];
    if (raw != null && raw is List && raw.isNotEmpty) {
      // ── New multi-question format ────────────────────────────────
      _questions = raw.map((q) {
        final opts = List<String>.from(q['options'] ?? []);
        final int ci = (q['correctIndex'] as num?)?.toInt() ?? 0;
        return _QuizQuestion(
          text:         q['question'] ?? '',
          options:      opts,
          correctIndex: ci.clamp(0, opts.isEmpty ? 0 : opts.length - 1),
        );
      }).toList();
    } else {
      // ── Legacy single-question format ────────────────────────────
      final opts = List<String>.from(widget.quizData['options'] ?? []);
      String rawCorrect = widget.quizData['correctAnswer'] ?? 'Option 1';
      int ci = 0;
      if (rawCorrect == 'Option 2') ci = 1;
      if (rawCorrect == 'Option 3') ci = 2;
      if (rawCorrect == 'Option 4') ci = 3;
      _questions = [
        _QuizQuestion(
          text:         widget.quizData['question'] ?? '',
          options:      opts,
          correctIndex: ci.clamp(0, opts.isEmpty ? 0 : opts.length - 1),
        ),
      ];
    }

    // Pre-fill answer slots
    _selectedAnswers.addAll(List<int?>.filled(_questions.length, null));
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        t.cancel();
        _submitQuiz();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatTime(int s) {
    final m = s ~/ 60;
    final sec = s % 60;
    return '${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
  }

  // ── Navigation ─────────────────────────────────────────────────────
  void _goNext() {
    if (_currentIndex < _questions.length - 1) {
      setState(() => _currentIndex++);
    }
  }

  void _goPrev() {
    if (_currentIndex > 0) {
      setState(() => _currentIndex--);
    }
  }

  bool get _isLastQuestion => _currentIndex == _questions.length - 1;

  // ── Submit ─────────────────────────────────────────────────────────
  Future<void> _submitQuiz() async {
    if (_isSubmitted) return;
    _timer?.cancel();

    // Compute score
    int correct = 0;
    for (int i = 0; i < _questions.length; i++) {
      if (_selectedAnswers[i] == _questions[i].correctIndex) correct++;
    }
    _score = correct;

    try {
      await FirebaseFirestore.instance.collection('submitted_scores').add({
        'quizId':        widget.quizData['id'] ?? 'unknown_id',
        'quizTitle':     _quizTitle,
        'studentId':     widget.studentId,
        'studentName':   widget.studentName,
        'teacherId':     widget.quizData['teacherId'] ?? 'unknown_teacher',
        'subject':       _subject,
        'score':         _score,
        'totalQuestions': _questions.length,
        'dateSubmitted': FieldValue.serverTimestamp(),
      });

      // Write a notification for the teacher
      final String teacherId =
          widget.quizData['teacherId'] ?? 'unknown_teacher';
      if (teacherId != 'unknown_teacher') {
        await FirebaseFirestore.instance.collection('notifications').add({
          'recipientId': teacherId,
          'type': 'quiz_submitted',
          'title': 'Quiz Submitted',
          'body':
              '${widget.studentName} submitted "$_quizTitle" — $_score/${_questions.length}',
          'studentId': widget.studentId,
          'studentName': widget.studentName,
          'quizTitle': _quizTitle,
          'subject': _subject,
          'score': _score,
          'totalQuestions': _questions.length,
          'read': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      debugPrint('Error saving score: $e');
    }

    if (!mounted) return;
    setState(() => _isSubmitted = true);
  }

  // ── Build ──────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (_isSubmitted) return _buildResultScreen();
    return _buildQuizScreen();
  }

  Widget _buildQuizScreen() {
    final q = _questions[_currentIndex];
    final total = _questions.length;
    final answeredCount = _selectedAnswers.where((a) => a != null).length;

    return Scaffold(
      backgroundColor: AppColors.bg(context),
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF2E1B10), Color(0xFF5D4037)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_quizTitle,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            Text(_subject,
                style: const TextStyle(fontSize: 11, color: Colors.white60)),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.timer_outlined,
                    size: 16, color: Color(0xFFFFD600)),
                const SizedBox(width: 5),
                Text(
                  _formatTime(_secondsRemaining),
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFFFD600)),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Progress bar ───────────────────────────────────────────
          SizedBox(
            height: 4,
            child: LinearProgressIndicator(
              value: (_currentIndex + 1) / total,
              backgroundColor: Colors.brown.withValues(alpha: 0.15),
              color: const Color(0xFFFFD600),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Progress info ────────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFF5D4037).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Question ${_currentIndex + 1} of $total',
                          style: const TextStyle(
                            color: Color(0xFF5D4037),
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Text(
                        '$answeredCount/$total answered',
                        style: TextStyle(
                            color: AppColors.body(context), fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // ── Question card ────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.card(context),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary(context).withValues(alpha: 0.08),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.surface(context),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.help_outline,
                                  color: Color(0xFF5D4037), size: 20),
                            ),
                            const SizedBox(width: 10),
                            Text('Read carefully',
                                style: TextStyle(
                                    color: AppColors.body(context), fontSize: 12)),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          q.text,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: AppColors.text(context),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),
                  Text('Choose your answer',
                      style: TextStyle(
                          color: AppColors.body(context),
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),

                  // ── Options ──────────────────────────────────────
                  ...q.options.asMap().entries.map((entry) {
                    final int i = entry.key;
                    final String opt = entry.value;
                    final bool selected =
                        _selectedAnswers[_currentIndex] == i;
                    const labels = ['A', 'B', 'C', 'D'];
                    return GestureDetector(
                      onTap: () => setState(
                          () => _selectedAnswers[_currentIndex] = i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: selected
                              ? const Color(0xFF4E342E)
                              : AppColors.card(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected
                                ? const Color(0xFF4E342E)
                                : AppColors.border(context),
                            width: selected ? 2 : 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.brown.withValues(alpha: 0.04),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: selected
                                    ? const Color(0xFFFFD600)
                                    : AppColors.surface(context),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  i < labels.length ? labels[i] : '${i+1}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13,
                                    color: selected
                                        ? const Color(0xFF3E2723)
                                        : AppColors.heading(context),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                opt,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  color: selected
                                      ? Colors.white
                                      : AppColors.text(context),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 24),

                  // ── Navigation buttons ───────────────────────────
                  Row(
                    children: [
                      if (_currentIndex > 0) ...[
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF5D4037),
                              side: const BorderSide(
                                  color: Color(0xFF5D4037)),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                              padding: const EdgeInsets.symmetric(
                                  vertical: 14),
                            ),
                            onPressed: _goPrev,
                            icon: const Icon(Icons.arrow_back, size: 18),
                            label: const Text('Previous',
                                style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isLastQuestion
                                ? const Color(0xFF2E7D32)
                                : const Color(0xFF4E342E),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            elevation: 0,
                          ),
                          onPressed: _isLastQuestion
                              ? (_selectedAnswers[_currentIndex] == null
                                  ? null
                                  : _submitQuiz)
                              : _goNext,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _isLastQuestion
                                    ? Icons.check_circle_outline
                                    : Icons.arrow_forward,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _isLastQuestion
                                    ? 'Submit Quiz'
                                    : 'Next Question',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // ── Question navigator dots ───────────────────────
                  if (total > 1)
                    Center(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: List.generate(total, (i) {
                          final answered = _selectedAnswers[i] != null;
                          final isCurrent = i == _currentIndex;
                          return GestureDetector(
                            onTap: () => setState(() => _currentIndex = i),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isCurrent
                                    ? const Color(0xFF4E342E)
                                    : answered
                                        ? const Color(0xFF4E342E)
                                            .withValues(alpha: 0.15)
                                        : Colors.grey.shade200,
                                border: isCurrent
                                    ? Border.all(
                                        color: const Color(0xFFFFD600),
                                        width: 2)
                                    : null,
                              ),
                              child: Center(
                                child: Text(
                                  '${i + 1}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: isCurrent
                                        ? Colors.white
                                        : answered
                                            ? const Color(0xFF4E342E)
                                            : Colors.grey,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Result Screen ──────────────────────────────────────────────────
  Widget _buildResultScreen() {
    final int total = _questions.length;
    final double pct = total > 0 ? (_score / total) * 100 : 0;
    final bool isPassed = pct >= 60;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF2E1B10), Color(0xFF5D4037)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const SizedBox(height: 20),
                // Trophy / X
                Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: (isPassed ? Colors.green : Colors.redAccent)
                        .withValues(alpha: 0.15),
                    border: Border.all(
                      color: isPassed ? Colors.green : Colors.redAccent,
                      width: 3,
                    ),
                  ),
                  child: Icon(
                    isPassed ? Icons.emoji_events : Icons.close_rounded,
                    size: 56,
                    color: isPassed ? const Color(0xFFFFD600) : Colors.redAccent,
                  ),
                ),
                const SizedBox(height: 20),
                const Text('Quiz Completed!',
                    style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: Colors.white)),
                const SizedBox(height: 6),
                Text(
                  isPassed ? 'Great job! Keep it up.' : 'Better luck next time!',
                  style: TextStyle(
                      fontSize: 15,
                      color: Colors.white.withValues(alpha: 0.7)),
                ),
                const SizedBox(height: 32),

                // Score card
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: AppColors.card(context),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.surface(context),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _subject,
                          style: const TextStyle(
                            color: Color(0xFF5D4037),
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _resultStat('Score', '$_score / $total',
                              isPassed ? Colors.green : Colors.orange),
                          Container(
                              width: 1,
                              height: 50,
                              color: AppColors.divider(context)),
                          _resultStat(
                              'Percentage',
                              '${pct.toStringAsFixed(0)}%',
                              isPassed ? Colors.green : Colors.orange),
                          Container(
                              width: 1,
                              height: 50,
                              color: AppColors.divider(context)),
                          _resultStat(
                              'Status',
                              isPassed ? 'PASSED' : 'FAILED',
                              isPassed ? Colors.green : Colors.redAccent),
                        ],
                      ),
                      const SizedBox(height: 20),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: pct / 100,
                          backgroundColor: AppColors.surface(context),
                          color: isPassed ? Colors.green : Colors.orange,
                          minHeight: 10,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.blue.shade100),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline,
                                color: Colors.blue.shade600, size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Score saved. View it in My Grades.',
                                style: TextStyle(
                                    color: Colors.blue.shade700, fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF4E342E),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                          ),
                          icon: const Icon(Icons.grade, size: 18),
                          label: const Text('View My Grades',
                              style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700)),
                          onPressed: () =>
                              Navigator.pop(context, 'view_grades'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF5D4037),
                            side: const BorderSide(color: Color(0xFFD7CCC8)),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Back to Dashboard',
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _resultStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(label,
            style: const TextStyle(color: Colors.grey, fontSize: 11)),
        const SizedBox(height: 4),
        Text(value,
            style: TextStyle(
                fontSize: 20, fontWeight: FontWeight.w900, color: color)),
      ],
    );
  }
}

// ── Data model ───────────────────────────────────────────────────────────────
class _QuizQuestion {
  final String text;
  final List<String> options;
  final int correctIndex;

  const _QuizQuestion({
    required this.text,
    required this.options,
    required this.correctIndex,
  });
}




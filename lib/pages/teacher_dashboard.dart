import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/app_colors.dart';
import '../widgets/dark_mode_toggle.dart';
import 'login_screen.dart';
import 'profile_screen.dart';

class TeacherDashboard extends StatefulWidget {
  final String teacherId;
  final String teacherName;
  final String phone;
  final String email;

  const TeacherDashboard({
    super.key,
    required this.teacherId,
    required this.teacherName,
    required this.phone,
    required this.email,
  });

  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard> {
  int _selectedIndex = 0;

  // Teacher's own subject — loaded from Firestore once
  String _teacherSubject = '';

  // Quiz creation
  final _quizTitleController = TextEditingController();
  bool _isPublishingQuiz = false;
  int _quizItemCount = 1;
  final List<Map<String, dynamic>> _questionItems = [];

  Map<String, dynamic> _blankItem() => {
        'questionCtrl': TextEditingController(),
        'optionACtrl':  TextEditingController(),
        'optionBCtrl':  TextEditingController(),
        'optionCCtrl':  TextEditingController(),
        'optionDCtrl':  TextEditingController(),
        'correct': 'Option A',
      };

  final _announcementTitleController = TextEditingController();
  final _announcementBodyController = TextEditingController();
  bool _isPublishingAnnouncement = false;

  final _assignmentTitleController = TextEditingController();
  final _assignmentDescController = TextEditingController();
  bool _isPublishingAssignment = false;

  // Grading tab filter
  String _gradingSubjectFilter = 'All Subjects';

  String get _initials {
    final parts = widget.teacherName.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return widget.teacherName.isNotEmpty
        ? widget.teacherName[0].toUpperCase()
        : 'T';
  }

  @override
  void initState() {
    super.initState();
    _questionItems.add(_blankItem());
    _loadTeacherSubject();
  }

  Future<void> _loadTeacherSubject() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.teacherId)
          .get();
      if (doc.exists && mounted) {
        final subject =
            (doc.data() as Map<String, dynamic>)['subject'] as String? ?? '';
        setState(() => _teacherSubject = subject);
      }
    } catch (e) {
      debugPrint('Could not load teacher subject: $e');
    }
  }

  @override
  void dispose() {
    _quizTitleController.dispose();
    _announcementTitleController.dispose();
    _announcementBodyController.dispose();
    _assignmentTitleController.dispose();
    _assignmentDescController.dispose();
    for (final item in _questionItems) {
      (item['questionCtrl'] as TextEditingController).dispose();
      (item['optionACtrl']  as TextEditingController).dispose();
      (item['optionBCtrl']  as TextEditingController).dispose();
      (item['optionCCtrl']  as TextEditingController).dispose();
      (item['optionDCtrl']  as TextEditingController).dispose();
    }
    super.dispose();
  }

  void _logout() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _openProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          userId: widget.teacherId,
          name: widget.teacherName,
          phone: widget.phone,
          email: widget.email,
          role: 'Teacher',
        ),
      ),
    );
  }

  Future<void> _publishQuiz() async {
    if (_quizTitleController.text.trim().isEmpty) {
      _snack('Please fill in the Quiz Title', isError: true);
      return;
    }

    // Validate all question items
    for (int i = 0; i < _quizItemCount; i++) {
      final item = _questionItems[i];
      final qText =
          (item['questionCtrl'] as TextEditingController).text.trim();
      final opA =
          (item['optionACtrl'] as TextEditingController).text.trim();
      final opB =
          (item['optionBCtrl'] as TextEditingController).text.trim();
      if (qText.isEmpty || opA.isEmpty || opB.isEmpty) {
        _snack('Question ${i + 1}: fill in the question text and at least Options A & B',
            isError: true);
        return;
      }
    }

    setState(() => _isPublishingQuiz = true);

    try {
      // Build questions array
      final List<Map<String, dynamic>> questions = [];
      for (int i = 0; i < _quizItemCount; i++) {
        final item = _questionItems[i];
        final String correct = item['correct'] as String;
        // Map "Option A/B/C/D" → index 0/1/2/3
        final int answerIndex = ['Option A', 'Option B', 'Option C', 'Option D']
            .indexOf(correct);
        questions.add({
          'question': (item['questionCtrl'] as TextEditingController)
              .text
              .trim(),
          'options': [
            (item['optionACtrl'] as TextEditingController).text.trim(),
            (item['optionBCtrl'] as TextEditingController).text.trim(),
            (item['optionCCtrl'] as TextEditingController).text.trim(),
            (item['optionDCtrl'] as TextEditingController).text.trim(),
          ],
          'correctIndex': answerIndex >= 0 ? answerIndex : 0,
        });
      }

      await FirebaseFirestore.instance.collection('quizzes').add({
        'teacherId':   widget.teacherId,
        'teacherName': widget.teacherName,
        'subject':     _teacherSubject,
        'title':       _quizTitleController.text.trim(),
        'totalItems':  _quizItemCount,
        'questions':   questions,
        'question':    questions.first['question'],
        'options':     questions.first['options'],
        'correctAnswer': 'Option ${_quizItemCount > 0 ? (questions.first['correctIndex'] as int) + 1 : 1}',
        'dateCreated': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      _snack('Quiz published — $_quizItemCount item${_quizItemCount > 1 ? 's' : ''}!');

      // Reset
      _quizTitleController.clear();
      for (final item in _questionItems) {
        (item['questionCtrl'] as TextEditingController).clear();
        (item['optionACtrl']  as TextEditingController).clear();
        (item['optionBCtrl']  as TextEditingController).clear();
        (item['optionCCtrl']  as TextEditingController).clear();
        (item['optionDCtrl']  as TextEditingController).clear();
        item['correct'] = 'Option A';
      }

      setState(() {
        _isPublishingQuiz = false;
        _quizItemCount = 1;
        _selectedIndex = 0;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isPublishingQuiz = false);
      _snack('Error: $e', isError: true);
    }
  }

  Future<void> _publishAnnouncement() async {
    if (_announcementTitleController.text.isEmpty ||
        _announcementBodyController.text.isEmpty) {
      _snack('Please fill in the Title and Body', isError: true);
      return;
    }
    setState(() => _isPublishingAnnouncement = true);
    try {
      await FirebaseFirestore.instance
          .collection('announcements')
          .add({
        'teacherId': widget.teacherId,
        'teacherName': widget.teacherName,
        'subject': _teacherSubject,
        'title': _announcementTitleController.text,
        'body': _announcementBodyController.text,
        'dateCreated': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      _snack('Announcement Posted!');
      _announcementTitleController.clear();
      _announcementBodyController.clear();
      setState(() {
        _isPublishingAnnouncement = false;
        _selectedIndex = 0;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isPublishingAnnouncement = false);
      _snack('Error: $e', isError: true);
    }
  }

  Future<void> _publishAssignment() async {
    if (_assignmentTitleController.text.isEmpty ||
        _assignmentDescController.text.isEmpty) {
      _snack('Please fill in the Title and Description',
          isError: true);
      return;
    }
    setState(() => _isPublishingAssignment = true);
    try {
      await FirebaseFirestore.instance
          .collection('assignments')
          .add({
        'teacherId': widget.teacherId,
        'teacherName': widget.teacherName,
        'subject': _teacherSubject,
        'title': _assignmentTitleController.text,
        'description': _assignmentDescController.text,
        'dateCreated': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      _snack('Assignment Created!');
      _assignmentTitleController.clear();
      _assignmentDescController.clear();
      setState(() {
        _isPublishingAssignment = false;
        _selectedIndex = 0;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isPublishingAssignment = false);
      _snack('Error: $e', isError: true);
    }
  }

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(msg)),
          ],
        ),
        backgroundColor: isError
            ? const Color(0xFFB71C1C)
            : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Widget _buildBody() {
    switch (_selectedIndex) {
      case 0:
        return _buildDashboardTab();
      case 1:
        return _buildMyStudentsTab();
      case 2:
        return _buildGradingTab();
      case 3:
        return _buildCreateQuizTab();
      case 4:
        return _buildCreateAnnouncementTab();
      case 5:
        return _buildCreateAssignmentTab();
      default:
        return _buildDashboardTab();
    }
  }

  // ══════════════════════════════════════════════════════════════════
  // SIDEBAR
  // ══════════════════════════════════════════════════════════════════
  Widget _buildSidebarContent() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1A0F0A), Color(0xFF2C1810)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Scrollable nav area
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 48, 20, 20),
                    child: Column(
                      children: [
                        Image.asset('assets/logo.png',
                            height: 56, fit: BoxFit.contain),
                        const SizedBox(height: 6),
                        const Text(
                          'LearnMate',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const Text(
                          'Teacher Portal',
                          style: TextStyle(
                            color: Color(0xFFFFD600),
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Container(
                            height: 1,
                            color: Colors.white.withValues(alpha: 0.08)),
                        const SizedBox(height: 20),
                        GestureDetector(
                          onTap: _openProfile,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.07),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                  color:
                                      Colors.white.withValues(alpha: 0.1)),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFFFD600),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      _initials,
                                      style: TextStyle(
                                        color: AppColors.heading(context),
                                        fontWeight: FontWeight.w900,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        widget.teacherName,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const Text(
                                        'Teacher',
                                        style: TextStyle(
                                          color: Color(0xFFFFD600),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(Icons.edit_outlined,
                                    color: Colors.white
                                        .withValues(alpha: 0.4),
                                    size: 14),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding:
                        const EdgeInsets.fromLTRB(20, 4, 20, 8),
                    child: Text(
                      'NAVIGATION',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.3),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                  _sideItem(0, 'Dashboard',
                      Icons.dashboard_outlined, Icons.dashboard),
                  _sideItem(1, 'My Students',
                      Icons.people_outlined, Icons.people),
                  _sideItem(2, 'Grading',
                      Icons.grade_outlined, Icons.grade),
                  Padding(
                    padding:
                        const EdgeInsets.fromLTRB(20, 12, 20, 6),
                    child: Text(
                      'CREATE',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.3),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                  _sideItem(3, 'Create Quiz',
                      Icons.quiz_outlined, Icons.quiz),
                  _sideItem(4, 'Announcement',
                      Icons.campaign_outlined, Icons.campaign),
                  _sideItem(5, 'Assignment',
                      Icons.assignment_outlined, Icons.assignment),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          // Fixed Sign Out at bottom
          Container(
            height: 1,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            color: Colors.white.withValues(alpha: 0.08),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: ListTile(
              leading: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.logout,
                    color: Colors.redAccent, size: 18),
              ),
              title: const Text(
                'Sign Out',
                style: TextStyle(
                    color: Colors.redAccent,
                    fontWeight: FontWeight.w600,
                    fontSize: 14),
              ),
              onTap: _logout,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _sideItem(
      int index, String title, IconData outlined, IconData filled) {
    final bool sel = _selectedIndex == index;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: sel
            ? const Color(0xFFFFD600).withValues(alpha: 0.15)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            setState(() => _selectedIndex = index);
            if (MediaQuery.of(context).size.width <= 800) {
              Navigator.pop(context);
            }
          },
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: sel
                        ? const Color(0xFFFFD600).withValues(alpha: 0.2)
                        : Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    sel ? filled : outlined,
                    color: sel
                        ? const Color(0xFFFFD600)
                        : Colors.white.withValues(alpha: 0.5),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: sel
                          ? const Color(0xFFFFD600)
                          : Colors.white.withValues(alpha: 0.65),
                      fontWeight:
                          sel ? FontWeight.w700 : FontWeight.w400,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isWide = MediaQuery.of(context).size.width > 800;
    return Scaffold(
      backgroundColor: AppColors.bg(context),
      drawer: !isWide ? Drawer(child: _buildSidebarContent()) : null,
      body: Row(
        children: [
          if (isWide)
            SizedBox(width: 260, child: _buildSidebarContent()),
          Expanded(
            child: Column(
              children: [
                _buildTopBar(isWide),
                Expanded(child: _buildBody()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(bool isWide) {
    return Container(
      height: 68,
      decoration: BoxDecoration(
        color: AppColors.topBar(context),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary(context).withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          if (!isWide)
            Builder(
              builder: (ctx) => IconButton(
                icon:
                    const Icon(Icons.menu, color: Color(0xFF5D4037)),
                onPressed: () => Scaffold.of(ctx).openDrawer(),
              ),
            ),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surface(context),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.school, color: AppColors.primary(context), size: 16),
                const SizedBox(width: 6),
                Text(
                  'Teacher Portal',
                  style: TextStyle(
                    color: AppColors.primary(context),
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          const DarkModeToggle(),
          const SizedBox(width: 4),
          _buildTeacherNotifBell(),
        ],
      ),
    );
  }

  /// Notification bell for teacher — shows unread quiz submissions,
  /// marks all as read when tapped.
  Widget _buildTeacherNotifBell() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('notifications')
          .where('recipientId', isEqualTo: widget.teacherId)
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        final unread = docs.where((d) {
          return (d.data() as Map<String, dynamic>)['read'] == false;
        }).toList();
        final int count = unread.length;

        return Stack(
          children: [
            IconButton(
              icon: const Icon(Icons.notifications_outlined,
                  color: Color(0xFF5D4037), size: 22),
              onPressed: () => _showTeacherNotifications(docs),
            ),
            if (count > 0)
              Positioned(
                right: 6,
                top: 6,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: Color(0xFFE53935),
                    shape: BoxShape.circle,
                  ),
                  constraints:
                      const BoxConstraints(minWidth: 16, minHeight: 16),
                  child: Text(
                    count > 9 ? '9+' : '$count',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  void _showTeacherNotifications(List<QueryDocumentSnapshot> docs) {
    // Mark all as read
    for (final doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      if (data['read'] == false) {
        FirebaseFirestore.instance
            .collection('notifications')
            .doc(doc.id)
            .update({'read': true});
      }
    }

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: SizedBox(
          width: 440,
          height: 500,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(24, 20, 16, 16),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF4E342E), Color(0xFF6D4C41)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.notifications,
                        color: Color(0xFFFFD600), size: 22),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Notifications',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close,
                          color: Colors.white70, size: 20),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: docs.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.notifications_none,
                                size: 48, color: Colors.grey),
                            SizedBox(height: 12),
                            Text('No notifications yet.',
                                style: TextStyle(color: Colors.grey)),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: docs.length,
                        separatorBuilder: (_, i) =>
                            const SizedBox(height: 8),
                        itemBuilder: (context, i) {
                          final data =
                              docs[i].data() as Map<String, dynamic>;
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.inputFill(context),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: AppColors.border(context)),
                            ),
                            child: Row(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.green
                                        .withValues(alpha: 0.1),
                                    borderRadius:
                                        BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                      Icons.assignment_turned_in,
                                      color: Colors.green,
                                      size: 18),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        data['title'] ?? 'Notification',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        data['body'] ?? '',
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // DASHBOARD TAB
  // ══════════════════════════════════════════════════════════════════
  Widget _buildDashboardTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Welcome back,',
            style: TextStyle(
                color: AppColors.body(context), fontSize: 14),
          ),
          Text(
            widget.teacherName,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppColors.heading(context),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .where('role', isEqualTo: 'Student')
                    .snapshots(),
                builder: (context, snapshot) {
                  final count = snapshot.hasData
                      ? snapshot.data!.docs.length
                      : 0;
                  return _statCard('$count', 'Students',
                      Icons.people, Colors.blue);
                },
              ),
              const SizedBox(width: 14),
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('quizzes')
                    .where('teacherId',
                        isEqualTo: widget.teacherId)
                    .snapshots(),
                builder: (context, snapshot) {
                  final count = snapshot.hasData
                      ? snapshot.data!.docs.length
                      : 0;
                  return _statCard(
                      '$count', 'Quizzes', Icons.quiz, Colors.orange);
                },
              ),
              const SizedBox(width: 14),
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('submitted_scores')
                    .snapshots(),
                builder: (context, snapshot) {
                  final count = snapshot.hasData
                      ? snapshot.data!.docs
                          .where((d) =>
                              (d.data() as Map<String,
                                      dynamic>)['teacherId'] ==
                              widget.teacherId)
                          .length
                      : 0;
                  return _statCard(
                      '$count', 'Submissions', Icons.grade, Colors.green);
                },
              ),
            ],
          ),
          const SizedBox(height: 28),
          Text(
            'Quick Actions',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.heading(context),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _quickAction(
                  3, 'Create Quiz', Icons.quiz, const Color(0xFF1565C0)),
              const SizedBox(width: 12),
              _quickAction(4, 'Announce', Icons.campaign,
                  const Color(0xFFE65100)),
              const SizedBox(width: 12),
              _quickAction(2, 'Grading', Icons.grade,
                  const Color(0xFF2E7D32)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statCard(
      String value, String label, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.card(context),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.1),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                  color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickAction(
      int tabIndex, String label, IconData icon, Color color) {
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedIndex = tabIndex),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border:
                Border.all(color: color.withValues(alpha: 0.2)),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // MY STUDENTS TAB
  // ══════════════════════════════════════════════════════════════════
  Widget _buildMyStudentsTab() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('My Students',
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.heading(context))),
          const SizedBox(height: 20),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .where('role', isEqualTo: 'Student')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                      child: CircularProgressIndicator(
                          color: Color(0xFF5D4037)));
                }
                if (!snapshot.hasData ||
                    snapshot.data!.docs.isEmpty) {
                  return const Center(
                      child: Text('No students registered yet.',
                          style: TextStyle(color: Colors.grey)));
                }
                return ListView.builder(
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    final student = snapshot.data!.docs[index].data()
                        as Map<String, dynamic>;
                    final String sName = student['name'] ?? 'Unknown';
                    final String init = sName.isNotEmpty
                        ? sName.trim().split(' ').map((p) => p[0]).take(2).join().toUpperCase()
                        : 'S';
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                      color: AppColors.card(context),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary(context).withValues(alpha: 0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        leading: CircleAvatar(
                          backgroundColor: Colors.blue.shade100,
                          child: Text(
                            init,
                            style: TextStyle(
                                color: Colors.blue.shade700,
                                fontWeight: FontWeight.bold,
                                fontSize: 14),
                          ),
                        ),
                        title: Text(sName,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14)),
                        subtitle: Text(student['email'] ?? '',
                            style: const TextStyle(
                                color: Colors.grey, fontSize: 12)),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // GRADING TAB
  // ══════════════════════════════════════════════════════════════════

  /// Converts a 0–100 percentage into a letter grade.
  String _letterGrade(double pct) {
    if (pct >= 97) return 'A+';
    if (pct >= 93) return 'A';
    if (pct >= 90) return 'A-';
    if (pct >= 87) return 'B+';
    if (pct >= 83) return 'B';
    if (pct >= 80) return 'B-';
    if (pct >= 77) return 'C+';
    if (pct >= 73) return 'C';
    if (pct >= 70) return 'C-';
    if (pct >= 67) return 'D+';
    if (pct >= 63) return 'D';
    if (pct >= 60) return 'D-';
    return 'F';
  }

  Color _gradeColor(double pct) {
    if (pct >= 90) return const Color(0xFF2E7D32);
    if (pct >= 80) return const Color(0xFF1565C0);
    if (pct >= 70) return const Color(0xFFE65100);
    if (pct >= 60) return const Color(0xFFF57F17);
    return const Color(0xFFC62828);
  }

  Widget _buildGradingTab() {
    final List<String> subjectOptions = [
      'All Subjects',
      'CCE106L(3450)',
      'IT12(5104)',
      'IT13(3449)',
    ];

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header row ────────────────────────────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Student Grading',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppColors.heading(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Quiz scores grouped by student',
                      style: TextStyle(
                          fontSize: 13, color: AppColors.body(context)),
                    ),
                  ],
                ),
              ),
              // Subject filter chip
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.card(context),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border(context)),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary(context).withValues(alpha: 0.06),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _gradingSubjectFilter,
                    isDense: true,
                    icon: const Icon(Icons.filter_list,
                        size: 16, color: Color(0xFF5D4037)),
                    style: TextStyle(
                      color: AppColors.heading(context),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    items: subjectOptions
                        .map((s) => DropdownMenuItem(
                            value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) =>
                        setState(() => _gradingSubjectFilter = v!),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ── Grade legend ──────────────────────────────────────────
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _legendChip('A  90–100%', const Color(0xFF2E7D32)),
                const SizedBox(width: 8),
                _legendChip('B  80–89%', const Color(0xFF1565C0)),
                const SizedBox(width: 8),
                _legendChip('C  70–79%', const Color(0xFFE65100)),
                const SizedBox(width: 8),
                _legendChip('D  60–69%', const Color(0xFFF57F17)),
                const SizedBox(width: 8),
                _legendChip('F  Below 60%', const Color(0xFFC62828)),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ── Data ──────────────────────────────────────────────────
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              // Fetch ALL submitted_scores then filter client-side
              // to avoid composite-index errors.
              stream: FirebaseFirestore.instance
                  .collection('submitted_scores')
                  .snapshots(),
              builder: (context, scoresSnap) {
                if (scoresSnap.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                      child: CircularProgressIndicator(
                          color: Color(0xFF5D4037)));
                }
                if (scoresSnap.hasError) {
                  return Center(
                    child: Text(
                      'Could not load grades.\n${scoresSnap.error}',
                      style: const TextStyle(color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                // Filter to this teacher's scores only
                final allDocs = scoresSnap.data?.docs ?? [];
                final teacherDocs = allDocs.where((d) {
                  final data = d.data() as Map<String, dynamic>;
                  return data['teacherId'] == widget.teacherId;
                }).toList();

                // Apply subject filter
                final filteredDocs =
                    _gradingSubjectFilter == 'All Subjects'
                        ? teacherDocs
                        : teacherDocs.where((d) {
                            final data =
                                d.data() as Map<String, dynamic>;
                            return data['subject'] ==
                                _gradingSubjectFilter;
                          }).toList();

                if (filteredDocs.isEmpty) {
                  return _emptyGrading();
                }

                // Group by studentId → list of score docs
                final Map<String, List<Map<String, dynamic>>>
                    byStudent = {};
                for (final doc in filteredDocs) {
                  final data = doc.data() as Map<String, dynamic>;
                  final String sid = data['studentId'] ?? 'unknown';
                  byStudent.putIfAbsent(sid, () => []).add(data);
                }

                // Sort students alphabetically by name
                final entries = byStudent.entries.toList()
                  ..sort((a, b) {
                    final nameA =
                        (a.value.first['studentName'] ?? '')
                            .toString()
                            .toLowerCase();
                    final nameB =
                        (b.value.first['studentName'] ?? '')
                            .toString()
                            .toLowerCase();
                    return nameA.compareTo(nameB);
                  });

                return ListView.builder(
                  itemCount: entries.length,
                  itemBuilder: (context, i) {
                    return _studentGradeCard(
                        entries[i].key, entries[i].value);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _emptyGrading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.grade_outlined,
                size: 56, color: Colors.grey.shade400),
          ),
          const SizedBox(height: 16),
          const Text(
            'No Grades Yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _gradingSubjectFilter == 'All Subjects'
                ? 'No students have submitted a quiz yet.'
                : 'No submissions found for $_gradingSubjectFilter.',
            style: const TextStyle(color: Colors.grey, fontSize: 13),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// Card for one student — shows overall grade + expandable quiz list.
  Widget _studentGradeCard(
      String studentId, List<Map<String, dynamic>> scores) {
    // Compute overall average across all this student's scores shown
    double totalScore = 0;
    double totalQuestions = 0;
    for (final s in scores) {
      totalScore += (s['score'] as num? ?? 0).toDouble();
      totalQuestions += (s['totalQuestions'] as num? ?? 1).toDouble();
    }
    final double overallPct =
        totalQuestions > 0 ? (totalScore / totalQuestions) * 100 : 0;
    final String letter = _letterGrade(overallPct);
    final Color gradeCol = _gradeColor(overallPct);

    final String studentName =
        scores.first['studentName'] ?? 'Unknown';
    final String init = studentName.isNotEmpty
        ? studentName
            .trim()
            .split(' ')
            .map((p) => p.isNotEmpty ? p[0] : '')
            .take(2)
            .join()
            .toUpperCase()
        : 'S';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: gradeCol.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Theme(
        // Remove the default ExpansionTile divider lines
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
        ),
        child: ExpansionTile(
          tilePadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          leading: CircleAvatar(
            radius: 22,
            backgroundColor: gradeCol.withValues(alpha: 0.15),
            child: Text(
              init,
              style: TextStyle(
                color: gradeCol,
                fontWeight: FontWeight.w900,
                fontSize: 15,
              ),
            ),
          ),
          title: Text(
            studentName,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: AppColors.text(context),
            ),
          ),
          subtitle: Text(
            '${scores.length} quiz${scores.length == 1 ? '' : 'zes'} submitted',
            style: const TextStyle(color: Colors.grey, fontSize: 12),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Letter grade badge
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: gradeCol.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                  border:
                      Border.all(color: gradeCol.withValues(alpha: 0.4)),
                ),
                child: Center(
                  child: Text(
                    letter,
                    style: TextStyle(
                      color: gradeCol,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${overallPct.toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      color: gradeCol,
                    ),
                  ),
                  Text(
                    'Overall',
                    style: TextStyle(
                      fontSize: 10,
                      color: gradeCol.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 4),
            ],
          ),
          // ── Expanded quiz breakdown ──────────────────────────────
          children: [
            // overall progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: overallPct / 100,
                backgroundColor: gradeCol.withValues(alpha: 0.1),
                color: gradeCol,
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 14),
            Divider(height: 1, color: AppColors.divider(context)),
            const SizedBox(height: 10),
            // per-quiz rows
            ...scores.map((s) {
              final int sc = (s['score'] as num? ?? 0).toInt();
              final int tot =
                  (s['totalQuestions'] as num? ?? 1).toInt();
              final double pct =
                  tot > 0 ? (sc / tot) * 100 : 0;
              final Color qCol = _gradeColor(pct);
              final String qLetter = _letterGrade(pct);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: qCol.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.quiz_outlined,
                          color: qCol, size: 16),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s['quizTitle'] ?? 'Quiz',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: AppColors.text(context),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            s['subject'] ?? '',
                            style: const TextStyle(
                                color: Colors.grey, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // score chip
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: qCol.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: qCol.withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        '$sc/$tot',
                        style: TextStyle(
                          color: qCol,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    // letter badge
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: qCol.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          qLetter,
                          style: TextStyle(
                            color: qCol,
                            fontWeight: FontWeight.w900,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  // ── Subject badge (replaces the old subject dropdown) ────────────
  Widget _subjectBadge() {
    final String label = _teacherSubject.isNotEmpty
        ? _teacherSubject
        : 'Loading subject…';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primary(context).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary(context).withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.subject, color: Color(0xFF5D4037), size: 18),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Subject',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.body(context),
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                label,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.heading(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Form input decoration ─────────────────────────────────────────
  InputDecoration _inputDec(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: AppColors.body(context), fontSize: 14),
      prefixIcon: Icon(icon, color: AppColors.body(context), size: 20),
      filled: true,
      fillColor: AppColors.inputFill(context),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColors.border(context)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColors.border(context)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide:
            BorderSide(color: AppColors.primary(context), width: 1.8),
      ),
    );
  }

  Widget _formCard({required String title, required IconData icon, required Color color, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.08),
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
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.heading(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Divider(height: 1, color: AppColors.divider(context)),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // CREATE QUIZ TAB  (1–20 questions, dynamic builder)
  // ══════════════════════════════════════════════════════════════════
  Widget _buildCreateQuizTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Create New Quiz',
            style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.heading(context)),
          ),
          const SizedBox(height: 20),

          // ── Quiz meta ──────────────────────────────────────────────
          _formCard(
            title: 'Quiz Details',
            icon: Icons.quiz,
            color: Colors.blue,
            child: Column(
              children: [
                _subjectBadge(),
                const SizedBox(height: 14),
                TextField(
                  controller: _quizTitleController,
                  decoration: _inputDec('Quiz Title', Icons.title),
                ),
                const SizedBox(height: 14),

                // ── Number of items slider ───────────────────────────
                Row(
                  children: [
                    Icon(Icons.format_list_numbered,
                        color: AppColors.body(context), size: 20),
                    const SizedBox(width: 10),
                    Text(
                      'Number of Questions: $_quizItemCount',
                      style: TextStyle(
                        color: AppColors.heading(context),
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _quizItemCount.toDouble(),
                  min: 1,
                  max: 20,
                  divisions: 19,
                  activeColor: const Color(0xFF5D4037),
                  inactiveColor:
                      const Color(0xFF5D4037).withValues(alpha: 0.2),
                  label: '$_quizItemCount item${_quizItemCount > 1 ? 's' : ''}',
                  onChanged: (v) {
                    final newCount = v.toInt();
                    setState(() {
                      _quizItemCount = newCount;
                      // Grow the list if needed
                      while (
                          _questionItems.length < newCount) {
                        _questionItems.add(_blankItem());
                      }
                    });
                  },
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('1 item',
                        style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 11)),
                    Text('20 items',
                        style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 11)),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ── Per-question cards ─────────────────────────────────────
          ...List.generate(_quizItemCount, (qi) {
            final item = _questionItems[qi];
            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.card(context),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: AppColors.border(context), width: 1),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary(context).withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFF5D4037)
                              .withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Question ${qi + 1}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF5D4037),
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Question text
                  TextField(
                    controller: item['questionCtrl']
                        as TextEditingController,
                    maxLines: 2,
                    decoration: _inputDec(
                        'Question text', Icons.help_outline),
                  ),
                  const SizedBox(height: 14),

                  // Options A–D
                  Text(
                    'Answer Options',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.heading(context),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...['A', 'B', 'C', 'D'].asMap().entries.map((e) {
                    final letter = e.value;
                    final ctrl = item['option${letter}Ctrl']
                        as TextEditingController;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: TextField(
                        controller: ctrl,
                        decoration: _inputDec(
                          'Option $letter',
                          _optionIcon(letter),
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 10),

                  // Correct answer picker
                  DropdownButtonFormField<String>(
                    initialValue: item['correct'] as String,
                    decoration: _inputDec(
                        'Correct Answer',
                        Icons.check_circle_outline),
                    items: ['Option A', 'Option B', 'Option C', 'Option D']
                        .map((a) => DropdownMenuItem(
                            value: a, child: Text(a)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() => item['correct'] = v);
                      }
                    },
                  ),
                ],
              ),
            );
          }),

          const SizedBox(height: 8),

          // ── Publish button ─────────────────────────────────────────
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4E342E),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              onPressed: _isPublishingQuiz ? null : _publishQuiz,
              child: _isPublishingQuiz
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2.5),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.publish, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'Publish Quiz ($_quizItemCount item${_quizItemCount > 1 ? 's' : ''})',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  IconData _optionIcon(String letter) {
    switch (letter) {
      case 'A': return Icons.looks_one_outlined;
      case 'B': return Icons.looks_two_outlined;
      case 'C': return Icons.looks_3_outlined;
      default:  return Icons.looks_4_outlined;
    }
  }

  // ══════════════════════════════════════════════════════════════════
  // CREATE ANNOUNCEMENT TAB
  // ══════════════════════════════════════════════════════════════════
  Widget _buildCreateAnnouncementTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Create Announcement',
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.heading(context))),
          const SizedBox(height: 20),
          _formCard(
            title: 'Announcement Details',
            icon: Icons.campaign,
            color: Colors.orange,
            child: Column(
              children: [
                _subjectBadge(),
                const SizedBox(height: 14),
                TextField(
                    controller: _announcementTitleController,
                    decoration:
                        _inputDec('Announcement Title', Icons.title)),
                const SizedBox(height: 14),
                TextField(
                    controller: _announcementBodyController,
                    maxLines: 5,
                    decoration:
                        _inputDec('Message Body', Icons.message_outlined)),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4E342E),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    onPressed: _isPublishingAnnouncement
                        ? null
                        : _publishAnnouncement,
                    child: _isPublishingAnnouncement
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.send, size: 18),
                              SizedBox(width: 8),
                              Text('Post Announcement',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15)),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // CREATE ASSIGNMENT TAB
  // ══════════════════════════════════════════════════════════════════
  Widget _buildCreateAssignmentTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Create Assignment',
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.heading(context))),
          const SizedBox(height: 20),
          _formCard(
            title: 'Assignment Details',
            icon: Icons.assignment,
            color: Colors.green,
            child: Column(
              children: [
                _subjectBadge(),
                const SizedBox(height: 14),
                TextField(
                    controller: _assignmentTitleController,
                    decoration:
                        _inputDec('Assignment Title', Icons.title)),
                const SizedBox(height: 14),
                TextField(
                    controller: _assignmentDescController,
                    maxLines: 5,
                    decoration: _inputDec(
                        'Assignment Description', Icons.description_outlined)),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4E342E),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    onPressed: _isPublishingAssignment
                        ? null
                        : _publishAssignment,
                    child: _isPublishingAssignment
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.upload_file, size: 18),
                              SizedBox(width: 8),
                              Text('Create Assignment',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15)),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}




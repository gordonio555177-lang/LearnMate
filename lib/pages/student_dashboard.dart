import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/app_colors.dart';
import '../widgets/dark_mode_toggle.dart';
import 'course_detail_screen.dart';
import 'login_screen.dart';
import 'profile_screen.dart';
import 'quiz_taking_screen.dart';

class StudentDashboard extends StatefulWidget {
  final String studentId;
  final String studentName;
  final String phone;
  final String email;

  const StudentDashboard({
    super.key,
    required this.studentId,
    required this.studentName,
    required this.phone,
    required this.email,
  });

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  int _selectedIndex = 0;

  String get _initials {
    final parts = widget.studentName.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return widget.studentName.isNotEmpty
        ? widget.studentName[0].toUpperCase()
        : 'S';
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
          userId: widget.studentId,
          name: widget.studentName,
          phone: widget.phone,
          email: widget.email,
          role: 'Student',
        ),
      ),
    );
  }

  // ── Notifications (announcements) ─────────────────────────────────
  // The red dot count is based on announcements in Firestore.
  // When the bell is tapped, the dialog opens and the dot clears
  // by storing a "lastSeenCount" in local state.
  int _lastSeenNotifCount = 0;

  void _showNotifications(List<QueryDocumentSnapshot> docs) {
    // Mark as seen by updating local count
    setState(() => _lastSeenNotifCount = docs.length);

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.card(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: SizedBox(
          width: 440,
          height: 520,
          child: Column(
            children: [
              // header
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
                          color: Colors.white,
                        ),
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
              // list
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
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final data =
                              docs[index].data() as Map<String, dynamic>;
                          return Material(
                            color: AppColors.surface(context),
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () {
                                showDialog(
                                  context: context,
                                  builder: (c) => AlertDialog(
                                    backgroundColor: AppColors.card(c),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(16)),
                                    title: Text(
                                        data['title'] ?? 'Announcement',
                                        style: TextStyle(
                                            color:
                                                AppColors.heading(c))),
                                    content: Text(data['body'] ?? '',
                                        style: TextStyle(
                                            color: AppColors.text(c))),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(c),
                                        child: const Text('Close',
                                            style: TextStyle(
                                                color:
                                                    Color(0xFF5D4037))),
                                      ),
                                    ],
                                  ),
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.orange
                                            .withValues(alpha: 0.15),
                                        borderRadius:
                                            BorderRadius.circular(10),
                                      ),
                                      child: const Icon(Icons.campaign,
                                          color: Colors.orange, size: 20),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            data['title'] ??
                                                'Announcement',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                              color:
                                                  AppColors.text(context),
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            data['body'] ?? '',
                                            style: TextStyle(
                                                fontSize: 12,
                                                color:
                                                    AppColors.body(context)),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(Icons.chevron_right,
                                        color: AppColors.body(context),
                                        size: 18),
                                  ],
                                ),
                              ),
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

  Widget _buildBody() {
    if (_selectedIndex == 0) return _buildInstitutionPage();
    if (_selectedIndex == 1) return _buildSubjectsPage();
    if (_selectedIndex == 2) return _buildQuizzesPage();
    return _buildMyGradesPage();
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
                                      style: const TextStyle(
                                        color: Color(0xFF3E2723),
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
                                        widget.studentName,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const Text(
                                        'Student',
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
                                    color:
                                        Colors.white.withValues(alpha: 0.4),
                                    size: 14),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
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
                  _buildSidebarItem(
                      0, 'Home', Icons.home_outlined, Icons.home),
                  _buildSidebarItem(1, 'Courses',
                      Icons.menu_book_outlined, Icons.menu_book),
                  _buildSidebarItem(
                      2, 'Quizzes', Icons.quiz_outlined, Icons.quiz),
                  _buildSidebarItem(
                      3, 'My Grades', Icons.grade_outlined, Icons.grade),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          Container(
            height: 1,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            color: Colors.white.withValues(alpha: 0.08),
          ),
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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

  Widget _buildSidebarItem(
      int index, String title, IconData outlinedIcon, IconData filledIcon) {
    final bool isSelected = _selectedIndex == index;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: isSelected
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
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFFFFD600).withValues(alpha: 0.2)
                        : Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    isSelected ? filledIcon : outlinedIcon,
                    color: isSelected
                        ? const Color(0xFFFFD600)
                        : Colors.white.withValues(alpha: 0.5),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: TextStyle(
                    color: isSelected
                        ? const Color(0xFFFFD600)
                        : Colors.white.withValues(alpha: 0.65),
                    fontWeight: isSelected
                        ? FontWeight.w700
                        : FontWeight.w400,
                    fontSize: 14,
                  ),
                ),
                if (isSelected) ...[
                  const Spacer(),
                  Container(
                    width: 4,
                    height: 4,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFFD600),
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // TOP BAR
  // ══════════════════════════════════════════════════════════════════
  Widget _buildTopBar(bool isWideScreen) {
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
          if (!isWideScreen)
            Builder(
              builder: (ctx) => IconButton(
                icon: Icon(Icons.menu,
                    color: AppColors.primary(context)),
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
                Icon(Icons.school,
                    color: AppColors.primary(context), size: 16),
                const SizedBox(width: 6),
                Text(
                  'LearnMate',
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
          // Notification bell — clears red dot when tapped
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('announcements')
                .snapshots(),
            builder: (context, snapshot) {
              final docs = snapshot.data?.docs ?? [];
              final int total = docs.length;
              final int unread =
                  total > _lastSeenNotifCount ? total - _lastSeenNotifCount : 0;

              return Stack(
                children: [
                  IconButton(
                    icon: Icon(Icons.notifications_outlined,
                        color: AppColors.primary(context), size: 22),
                    onPressed: () => _showNotifications(docs),
                  ),
                  if (unread > 0)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                          color: Color(0xFFE53935),
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                            minWidth: 16, minHeight: 16),
                        child: Text(
                          unread > 9 ? '9+' : '$unread',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isWideScreen = MediaQuery.of(context).size.width > 800;
    return Scaffold(
      backgroundColor: AppColors.bg(context),
      drawer: !isWideScreen
          ? Drawer(child: _buildSidebarContent())
          : null,
      body: Row(
        children: [
          if (isWideScreen)
            SizedBox(width: 260, child: _buildSidebarContent()),
          Expanded(
            child: Column(
              children: [
                _buildTopBar(isWideScreen),
                Expanded(child: _buildBody()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // MY GRADES PAGE — per-subject, independent averages
  // ══════════════════════════════════════════════════════════════════
  static const List<Map<String, dynamic>> _subjects = [
    {
      'code': 'CCE106L(3450)',
      'name': 'Application Development & Emerging Tech',
      'icon': Icons.code,
      'color': Color(0xFF1565C0),
      'bg': Color(0xFFE3F2FD),
    },
    {
      'code': 'IT12(5104)',
      'name': 'Information Technology 12',
      'icon': Icons.computer,
      'color': Color(0xFFE65100),
      'bg': Color(0xFFFBE9E7),
    },
    {
      'code': 'IT13(3449)',
      'name': 'Information Technology 13',
      'icon': Icons.storage,
      'color': Color(0xFF2E7D32),
      'bg': Color(0xFFE8F5E9),
    },
  ];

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

  Widget _buildMyGradesPage() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('submitted_scores')
          .where('studentId', isEqualTo: widget.studentId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
              child: CircularProgressIndicator(
                  color: AppColors.primary(context)));
        }
        if (snapshot.hasError) {
          return Center(
            child: Text('Could not load grades.\n${snapshot.error}',
                style: TextStyle(color: AppColors.body(context)),
                textAlign: TextAlign.center),
          );
        }

        final allDocs = snapshot.data?.docs ?? [];

        final Map<String, List<Map<String, dynamic>>> bySubject = {};
        for (final doc in allDocs) {
          final data = doc.data() as Map<String, dynamic>;
          final String subj = data['subject'] ?? 'Unknown';
          bySubject.putIfAbsent(subj, () => []).add(data);
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'My Grades',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.heading(context),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Your quiz results — each subject graded independently',
                style: TextStyle(
                    color: AppColors.body(context), fontSize: 13),
              ),
              const SizedBox(height: 24),
              ...List.generate(_subjects.length, (i) {
                final subj = _subjects[i];
                final String code = subj['code'] as String;
                final docs = bySubject[code] ?? [];

                double subScore = 0;
                double subTotal = 0;
                for (final d in docs) {
                  subScore += (d['score'] as num? ?? 0).toDouble();
                  subTotal +=
                      (d['totalQuestions'] as num? ?? 1).toDouble();
                }
                final double subPct =
                    subTotal > 0 ? (subScore / subTotal) * 100 : 0;
                final bool hasTaken = docs.isNotEmpty;
                final Color subjColor = subj['color'] as Color;

                return _subjectGradeCard(
                  subj: subj,
                  code: code,
                  docs: docs,
                  subPct: subPct,
                  hasTaken: hasTaken,
                  subjColor: subjColor,
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _subjectGradeCard({
    required Map<String, dynamic> subj,
    required String code,
    required List<Map<String, dynamic>> docs,
    required double subPct,
    required bool hasTaken,
    required Color subjColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: subjColor.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: hasTaken
                  ? _gradeColor(subPct).withValues(alpha: 0.06)
                  : AppColors.primary(context).withValues(alpha: 0.03),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: subj['bg'] as Color,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(subj['icon'] as IconData,
                      color: subjColor, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(code,
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: subjColor)),
                      Text(subj['name'] as String,
                          style: TextStyle(
                              color: AppColors.body(context),
                              fontSize: 11),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                if (hasTaken)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _gradeColor(subPct)
                              .withValues(alpha: 0.12),
                          border: Border.all(
                              color: _gradeColor(subPct)
                                  .withValues(alpha: 0.4)),
                        ),
                        child: Center(
                          child: Text(
                            _letterGrade(subPct),
                            style: TextStyle(
                              color: _gradeColor(subPct),
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${subPct.toStringAsFixed(1)}%',
                        style: TextStyle(
                          color: _gradeColor(subPct),
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.primary(context)
                          .withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('No quizzes',
                        style: TextStyle(
                            color: AppColors.body(context),
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                  ),
              ],
            ),
          ),
          if (hasTaken)
            ClipRRect(
              child: LinearProgressIndicator(
                value: subPct / 100,
                backgroundColor:
                    _gradeColor(subPct).withValues(alpha: 0.1),
                color: _gradeColor(subPct),
                minHeight: 5,
              ),
            ),
          Divider(height: 1, color: AppColors.divider(context)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: hasTaken
                ? Column(
                    children: [
                      ...docs.map((d) {
                        final int sc =
                            (d['score'] as num? ?? 0).toInt();
                        final int tot =
                            (d['totalQuestions'] as num? ?? 1).toInt();
                        final double pct =
                            tot > 0 ? (sc / tot) * 100 : 0;
                        final Color qc = _gradeColor(pct);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: qc.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(Icons.quiz_outlined,
                                    color: qc, size: 15),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      d['quizTitle'] ?? 'Quiz',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                        color: AppColors.text(context),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      '$sc / $tot items',
                                      style: TextStyle(
                                          color: AppColors.body(context),
                                          fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: qc.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color:
                                          qc.withValues(alpha: 0.3)),
                                ),
                                child: Text(
                                  '${pct.toStringAsFixed(0)}%',
                                  style: TextStyle(
                                    color: qc,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: qc.withValues(alpha: 0.12),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    _letterGrade(pct),
                                    style: TextStyle(
                                      color: qc,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CourseDetailScreen(
                              courseCode: code,
                              courseName: subj['name'] as String,
                              studentId: widget.studentId,
                            ),
                          ),
                        ),
                        child: Container(
                          width: double.infinity,
                          padding:
                              const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: subjColor.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: subjColor.withValues(alpha: 0.2)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.open_in_new,
                                  color: subjColor, size: 14),
                              const SizedBox(width: 6),
                              Text(
                                'View course stream & assignments',
                                style: TextStyle(
                                  color: subjColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Icon(Icons.info_outline,
                          color: AppColors.body(context), size: 16),
                      const SizedBox(width: 8),
                      Text(
                        'No quizzes submitted for this subject yet.',
                        style: TextStyle(
                            color: AppColors.body(context), fontSize: 13),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // HOME / INSTITUTION PAGE
  // ══════════════════════════════════════════════════════════════════
  Widget _buildInstitutionPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Good day,',
            style: TextStyle(
                fontSize: 14,
                color: AppColors.body(context),
                fontWeight: FontWeight.w500),
          ),
          Text(
            widget.studentName,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppColors.heading(context),
            ),
          ),
          const SizedBox(height: 20),

          // hero banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF3E2723),
                  Color(0xFF5D4037),
                  Color(0xFF795548)
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF5D4037).withValues(alpha: 0.35),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  right: -20,
                  bottom: -20,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFD600).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'LearnMate Platform',
                        style: TextStyle(
                          color: Color(0xFFFFD600),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Your Learning\nCompanion',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Check new quizzes and learning materials today.',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 13),
                    ),
                    const SizedBox(height: 20),
                    GestureDetector(
                      onTap: () => setState(() => _selectedIndex = 2),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD600),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'View Quizzes',
                              style: TextStyle(
                                color: Color(0xFF3E2723),
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            SizedBox(width: 6),
                            Icon(Icons.arrow_forward,
                                color: Color(0xFF3E2723), size: 16),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          // announcements section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Latest Announcements',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.heading(context),
                ),
              ),
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('announcements')
                    .snapshots(),
                builder: (context, snapshot) {
                  final count = snapshot.hasData
                      ? snapshot.data!.docs.length
                      : 0;
                  if (count == 0) return const SizedBox.shrink();
                  return Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary(context)
                          .withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$count new',
                      style: TextStyle(
                        color: AppColors.primary(context),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 14),

          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('announcements')
                .orderBy('dateCreated', descending: true)
                .limit(3)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(
                    child: CircularProgressIndicator(
                        color: AppColors.primary(context)));
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return _emptyCard(
                  icon: Icons.campaign_outlined,
                  message: 'No announcements yet.',
                );
              }
              return Column(
                children: snapshot.data!.docs.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  return _announcementCard(data, context);
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _announcementCard(Map<String, dynamic> data, BuildContext ctx) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary(context).withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            showDialog(
              context: ctx,
              builder: (c) => AlertDialog(
                backgroundColor: AppColors.card(c),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                title: Text(data['title'] ?? 'Announcement',
                    style: TextStyle(color: AppColors.heading(c))),
                content: Text(data['body'] ?? '',
                    style: TextStyle(color: AppColors.text(c))),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(c),
                    child: const Text('Close',
                        style: TextStyle(color: Color(0xFF5D4037))),
                  ),
                ],
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.campaign,
                      color: Colors.orange, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['title'] ?? 'Announcement',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: AppColors.text(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${data['subject'] ?? ''} • By ${data['teacherName'] ?? ''}',
                        style: TextStyle(
                            color: AppColors.body(context), fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right,
                    color: AppColors.body(context), size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _emptyCard({required IconData icon, required String message}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border(context), width: 1.5),
      ),
      child: Column(
        children: [
          Icon(icon, size: 40, color: AppColors.body(context)),
          const SizedBox(height: 10),
          Text(message,
              style: TextStyle(
                  color: AppColors.body(context), fontSize: 14)),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // COURSES PAGE
  // ══════════════════════════════════════════════════════════════════
  Widget _buildSubjectsPage() {
    final subjects = [
      {
        'code': 'CCE106L(3450)',
        'name': 'APPLICATION DEVELOPMENT AND EMERGING TECHNOLOGIES',
        'color': const Color(0xFF1565C0),
        'icon': Icons.code,
        'bg': const Color(0xFFE3F2FD),
      },
      {
        'code': 'IT12(5104)',
        'name': 'Information Technology 12',
        'color': const Color(0xFFE65100),
        'icon': Icons.computer,
        'bg': const Color(0xFFFBE9E7),
      },
      {
        'code': 'IT13(3449)',
        'name': 'Information Technology 13',
        'color': const Color(0xFF2E7D32),
        'icon': Icons.storage,
        'bg': const Color(0xFFE8F5E9),
      },
    ];

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'My Courses',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppColors.heading(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${subjects.length} enrolled courses',
            style: TextStyle(
                color: AppColors.body(context), fontSize: 13),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: ListView.builder(
              itemCount: subjects.length,
              itemBuilder: (context, index) {
                final s = subjects[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.card(context),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: (s['color'] as Color).withValues(alpha: 0.1),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CourseDetailScreen(
                              courseCode: s['code'] as String,
                              courseName: s['name'] as String,
                              studentId: widget.studentId,
                            ),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: s['bg'] as Color,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Icon(
                                s['icon'] as IconData,
                                color: s['color'] as Color,
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s['code'] as String,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                      color: s['color'] as Color,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    s['name'] as String,
                                    style: TextStyle(
                                      color: AppColors.body(context),
                                      fontSize: 12,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: (s['color'] as Color)
                                    .withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.arrow_forward_ios,
                                size: 14,
                                color: s['color'] as Color,
                              ),
                            ),
                          ],
                        ),
                      ),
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

  // ══════════════════════════════════════════════════════════════════
  // QUIZZES PAGE
  // ══════════════════════════════════════════════════════════════════
  Widget _buildQuizzesPage() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Available Quizzes',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppColors.heading(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Tap a quiz to begin. You can only take each quiz once.',
            style: TextStyle(
                color: AppColors.body(context), fontSize: 13),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('quizzes')
                  .snapshots(),
              builder: (context, quizzesSnapshot) {
                if (quizzesSnapshot.connectionState ==
                    ConnectionState.waiting) {
                  return Center(
                      child: CircularProgressIndicator(
                          color: AppColors.primary(context)));
                }
                if (!quizzesSnapshot.hasData ||
                    quizzesSnapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: AppColors.primary(context)
                                .withValues(alpha: 0.08),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.quiz_outlined,
                              size: 56,
                              color: AppColors.body(context)),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No Quizzes Available',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.body(context),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          "Your teacher hasn't posted any quizzes yet.",
                          style: TextStyle(
                              color: AppColors.body(context),
                              fontSize: 13),
                        ),
                      ],
                    ),
                  );
                }

                final quizzes = quizzesSnapshot.data!.docs;

                return StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('submitted_scores')
                      .where('studentId', isEqualTo: widget.studentId)
                      .snapshots(),
                  builder: (context, scoresSnapshot) {
                    if (scoresSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      return Center(
                          child: CircularProgressIndicator(
                              color: AppColors.primary(context)));
                    }

                    final scores = scoresSnapshot.data?.docs ?? [];

                    return ListView.builder(
                      itemCount: quizzes.length,
                      itemBuilder: (context, index) {
                        final quizData = quizzes[index].data()
                            as Map<String, dynamic>;
                        final String quizId = quizzes[index].id;
                        quizData['id'] = quizId;

                        DocumentSnapshot? existingScore;
                        for (var scoreDoc in scores) {
                          final d =
                              scoreDoc.data() as Map<String, dynamic>;
                          if (d['quizId'] == quizId) {
                            existingScore = scoreDoc;
                            break;
                          }
                        }

                        final bool isAlreadyTaken =
                            existingScore != null;
                        int score = 0;
                        int total = 1;

                        if (isAlreadyTaken) {
                          final d = existingScore.data()
                              as Map<String, dynamic>;
                          score = d['score'] ?? 0;
                          total = d['totalQuestions'] ?? 1;
                        }

                        // Check due date
                        final Timestamp? dueDateTs =
                            quizData['dueDate'] as Timestamp?;
                        final DateTime? dueDate =
                            dueDateTs?.toDate();
                        final bool isPastDue = dueDate != null &&
                            DateTime.now().isAfter(dueDate);

                        return _quizCard(
                          quizData: quizData,
                          isAlreadyTaken: isAlreadyTaken,
                          score: score,
                          total: total,
                          dueDate: dueDate,
                          isPastDue: isPastDue,
                        );
                      },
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

  Widget _quizCard({
    required Map<String, dynamic> quizData,
    required bool isAlreadyTaken,
    required int score,
    required int total,
    DateTime? dueDate,
    bool isPastDue = false,
  }) {
    final double pct =
        isAlreadyTaken ? (score / total) * 100 : 0;
    final Color statusColor = isPastDue && !isAlreadyTaken
        ? Colors.grey
        : isAlreadyTaken
            ? (pct >= 75 ? Colors.green : Colors.orange)
            : const Color(0xFF5D4037);

    final String dueDateLabel = dueDate != null
        ? 'Due: ${DateFormat('MMM d, y • h:mm a').format(dueDate)}'
        : '';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary(context).withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    isPastDue && !isAlreadyTaken
                        ? Icons.lock_clock
                        : isAlreadyTaken
                            ? Icons.check_circle
                            : Icons.quiz,
                    color: statusColor,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        quizData['title'] ?? 'Untitled Quiz',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: AppColors.text(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${quizData['subject'] ?? ''} • ${quizData['teacherName'] ?? ''}',
                        style: TextStyle(
                            color: AppColors.body(context),
                            fontSize: 12),
                      ),
                      if (dueDateLabel.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.access_time,
                              size: 12,
                              color: isPastDue && !isAlreadyTaken
                                  ? Colors.redAccent
                                  : AppColors.body(context),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isPastDue && !isAlreadyTaken
                                  ? 'Closed — $dueDateLabel'
                                  : dueDateLabel,
                              style: TextStyle(
                                fontSize: 11,
                                color: isPastDue && !isAlreadyTaken
                                    ? Colors.redAccent
                                    : AppColors.body(context),
                                fontWeight: isPastDue && !isAlreadyTaken
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (isAlreadyTaken) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: pct / 100,
                            backgroundColor:
                                statusColor.withValues(alpha: 0.1),
                            color: statusColor,
                            minHeight: 4,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                if (isAlreadyTaken)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '$score/$total',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: statusColor,
                        ),
                      ),
                      Text(
                        '${pct.toStringAsFixed(0)}%',
                        style: TextStyle(
                            fontSize: 11,
                            color: statusColor.withValues(alpha: 0.7)),
                      ),
                    ],
                  )
                else if (isPastDue)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: Colors.grey.withValues(alpha: 0.3)),
                    ),
                    child: const Text(
                      'Closed',
                      style: TextStyle(
                          color: Colors.grey,
                          fontWeight: FontWeight.w700,
                          fontSize: 12),
                    ),
                  )
                else
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4E342E),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 10),
                      elevation: 0,
                    ),
                    onPressed: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => QuizTakingScreen(
                            quizData: quizData,
                            studentId: widget.studentId,
                            studentName: widget.studentName,
                          ),
                        ),
                      );
                      if (result == 'view_grades') {
                        if (!mounted) return;
                        setState(() => _selectedIndex = 3);
                      }
                    },
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Start',
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13)),
                        SizedBox(width: 4),
                        Icon(Icons.play_arrow, size: 16),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

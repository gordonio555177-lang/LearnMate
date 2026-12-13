import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/account_seeder.dart';
import '../widgets/dark_mode_toggle.dart';
import '../services/app_colors.dart';
import 'login_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selectedIndex = 0;
  bool _isSeeding = false;

  // Display-only roster — mirrors what AccountSeeder creates
  static const List<Map<String, String>> _presetTeachers = [
    {
      'schoolId': 'TCH-001',
      'name': 'MICHAEL JORDAN',
      'email': 'teacher.michaeljordan@learnmate.edu.ph',
      'password': 'learnmate123',
      'subject': 'CCE106L(3450)',
    },
    {
      'schoolId': 'TCH-002',
      'name': 'LEBRON JAMES',
      'email': 'teacher.lebronjames@learnmate.edu.ph',
      'password': 'learnmate123',
      'subject': 'IT12(5104)',
    },
    {
      'schoolId': 'TCH-003',
      'name': 'STEPHEN CURRY',
      'email': 'teacher.stephencurry@learnmate.edu.ph',
      'password': 'learnmate123',
      'subject': 'IT13(3449)',
    },
  ];

  /// Re-runs the account seeder and shows a live result dialog.
  Future<void> _seedTeachers() async {
    setState(() => _isSeeding = true);

    // Run the seeder (creates missing accounts, repairs missing Firestore docs)
    await AccountSeeder.seed();

    if (!mounted) return;
    setState(() => _isSeeding = false);

    // Check which teachers now exist in Firestore and report
    final snap = await FirebaseFirestore.instance
        .collection('users')
        .where('role', isEqualTo: 'Teacher')
        .get();

    if (!mounted) return;

    final names = snap.docs
        .map((d) => (d.data()['name'] as String? ?? 'Unknown'))
        .toList();

    final allOk = names.length >= 3;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              allOk ? Icons.check_circle : Icons.warning_amber_rounded,
              color: allOk ? Colors.green : Colors.orange,
              size: 22,
            ),
            const SizedBox(width: 8),
            Text(
              allOk ? 'Teachers Ready' : 'Partial Result',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${names.length} teacher account${names.length == 1 ? '' : 's'} found in Firestore:',
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 10),
            ...names.map((n) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.person, size: 16, color: Color(0xFF5D4037)),
                      const SizedBox(width: 6),
                      Text(n, style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                )),
            if (!allOk) ...[
              const SizedBox(height: 12),
              const Text(
                'Some accounts may still be pending. Check the debug console for details, then try again.',
                style: TextStyle(color: Colors.orange, fontSize: 12),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK', style: TextStyle(color: Color(0xFF5D4037))),
          ),
        ],
      ),
    );
  }

  Future<void> _logout() async {
    try {
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not sign out: $error')));
    }
  }

  Widget _buildBody() {
    if (_selectedIndex == 0) return _buildDashboardTab();
    return _buildManageUsersTab();
  }

  // ── SIDEBAR ───────────────────────────────────────────────────────────────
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
          // ── Scrollable nav area ─────────────────────────────────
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
                          'Admin Portal',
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
                        Container(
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
                                  child: Icon(
                                      Icons.admin_panel_settings,
                                      color: AppColors.heading(context),
                                      size: 18),
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Administrator',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    'Super Admin',
                                    style: TextStyle(
                                      color: Color(0xFFFFD600),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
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
                  _buildSidebarItem(0, 'Dashboard',
                      Icons.dashboard_outlined, Icons.dashboard),
                  _buildSidebarItem(1, 'Manage Users',
                      Icons.people_outlined, Icons.people),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          // ── Pinned Sign Out ─────────────────────────────────────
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
      int index, String title, IconData outlined, IconData filled) {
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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                    isSelected ? filled : outlined,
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
                    fontWeight:
                        isSelected ? FontWeight.w700 : FontWeight.w400,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── TOP BAR ───────────────────────────────────────────────────────────────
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
                icon: const Icon(Icons.menu, color: Color(0xFF5D4037)),
                onPressed: () => Scaffold.of(ctx).openDrawer(),
              ),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surface(context),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.admin_panel_settings,
                    color: AppColors.primary(context), size: 16),
                const SizedBox(width: 6),
                Text(
                  'Admin Portal',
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
          IconButton(
            icon: const Icon(Icons.notifications_outlined,
                color: Color(0xFF5D4037), size: 22),
            onPressed: () {},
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
      drawer: !isWideScreen ? Drawer(child: _buildSidebarContent()) : null,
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

  // ── DASHBOARD TAB ─────────────────────────────────────────────────────────
  Widget _buildDashboardTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('users').snapshots(),
        builder: (context, snapshot) {
          int totalUsers = 0;
          int totalTeachers = 0;
          int totalStudents = 0;

          if (snapshot.hasData) {
            totalUsers = snapshot.data!.docs.length;
            for (var doc in snapshot.data!.docs) {
              final data = doc.data() as Map<String, dynamic>;
              if (data['role'] == 'Teacher') totalTeachers++;
              if (data['role'] == 'Student') totalStudents++;
            }
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'System Overview',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.heading(context),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Live statistics from the LearnMate database.',
                style: TextStyle(color: AppColors.body(context), fontSize: 13),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  _statCard('$totalUsers', 'Total Users',
                      Icons.people, Colors.blue),
                  const SizedBox(width: 14),
                  _statCard('$totalTeachers', 'Teachers',
                      Icons.school, Colors.orange),
                  const SizedBox(width: 14),
                  _statCard('$totalStudents', 'Students',
                      Icons.person, Colors.purple),
                ],
              ),

              const SizedBox(height: 28),

              // ── SEED TEACHERS SECTION ──────────────────────────────
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Subject Teachers',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.heading(context),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'One teacher is assigned per subject.',
                          style: TextStyle(
                              color: AppColors.body(context), fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  // Seed button
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4E342E),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                    ),
                    onPressed: _isSeeding ? null : _seedTeachers,
                    icon: _isSeeding
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.person_add, size: 16),
                    label: Text(
                      _isSeeding ? 'Creating…' : 'Create Teachers',
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Teacher roster cards
              ..._presetTeachers.map((t) {
                final colors = {
                  'CCE106L(3450)': Colors.blue,
                  'IT12(5104)': Colors.orange,
                  'IT13(3449)': Colors.green,
                };
                final color =
                    colors[t['subject']] ?? const Color(0xFF5D4037);
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: AppColors.card(context),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: 0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    leading: CircleAvatar(
                      backgroundColor: color.withValues(alpha: 0.15),
                      child: Text(
                        t['name']!
                            .split(' ')
                            .map((p) => p[0])
                            .take(2)
                            .join(),
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    title: Text(
                      t['name']!,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    subtitle: Text(
                      t['subject']!,
                      style: TextStyle(color: color, fontSize: 12),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Teacher',
                        style: TextStyle(
                          color: color,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                );
              }),

              const SizedBox(height: 28),

              // ── RECENT ACTIVITY ────────────────────────────────────
              Text(
                'Recent Activity',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.heading(context),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.card(context),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary(context).withValues(alpha: 0.06),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _activityTile(Icons.login, Colors.green,
                        'Admin logged in', 'Session active'),
                    Divider(
                        height: 1,
                        indent: 60,
                        color: AppColors.divider(context)),
                    _activityTile(
                      Icons.people,
                      Colors.blue,
                      '$totalUsers total accounts in system',
                      '$totalTeachers teachers · $totalStudents students',
                    ),
                    Divider(
                        height: 1,
                        indent: 60,
                        color: AppColors.divider(context)),
                    _activityTile(Icons.check_circle, Colors.teal,
                        'System is active',
                        'All services running normally'),
                  ],
                ),
              ),
            ],
          );
        },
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
            Text(label,
                style: const TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _activityTile(
      IconData icon, Color color, String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 14)),
              Text(subtitle,
                  style: const TextStyle(color: Colors.grey, fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }

  // ── MANAGE USERS TAB ──────────────────────────────────────────────────────
  Widget _buildManageUsersTab() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Manage Accounts',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppColors.heading(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'All registered teachers and students.',
            style: TextStyle(color: AppColors.body(context), fontSize: 13),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('users').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                      child: CircularProgressIndicator(
                          color: Color(0xFF5D4037)));
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text('No users registered yet.',
                        style: TextStyle(color: Colors.grey)),
                  );
                }

                List<Map<String, dynamic>> teachers = [];
                List<Map<String, dynamic>> students = [];

                for (var doc in snapshot.data!.docs) {
                  final data = doc.data() as Map<String, dynamic>;
                  if (data['role'] == 'Teacher') {
                    teachers.add(data);
                  } else if (data['role'] == 'Student') {
                    students.add(data);
                  }
                }

                return ListView(
                  children: [
                    _userSectionHeader(
                        'Teachers', teachers.length, Colors.orange),
                    const SizedBox(height: 10),
                    if (teachers.isEmpty)
                      _emptySection('No teachers registered yet.'),
                    ...teachers.map((t) => _userCard(
                        t, Colors.orange, Icons.school)),
                    const SizedBox(height: 20),
                    _userSectionHeader(
                        'Students', students.length, Colors.blue),
                    const SizedBox(height: 10),
                    if (students.isEmpty)
                      _emptySection('No students registered yet.'),
                    ...students.map((s) => _userCard(
                        s, Colors.blue, Icons.person)),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _userSectionHeader(String label, int count, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            label == 'Teachers' ? Icons.school : Icons.people,
            color: color,
            size: 16,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _userCard(Map<String, dynamic> user, Color color, IconData icon) {
    final String name = user['name'] ?? 'Unknown';
    final String init = name.isNotEmpty
        ? name.trim().split(' ').map((p) => p[0]).take(2).join().toUpperCase()
        : '?';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Text(
            init,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
        title: Text(name,
            style: const TextStyle(
                fontWeight: FontWeight.w700, fontSize: 14)),
        subtitle: Text(user['email'] ?? 'No email',
            style: const TextStyle(color: Colors.grey, fontSize: 12)),
        trailing: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            user['role'] ?? '',
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _emptySection(String msg) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(msg, style: const TextStyle(color: Colors.grey, fontSize: 13)),
    );
  }
}



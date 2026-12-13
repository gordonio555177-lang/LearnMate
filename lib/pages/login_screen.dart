import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/app_colors.dart';

import 'admin_dashboard.dart';
import 'register_screen.dart';
import 'student_dashboard.dart';
import 'teacher_dashboard.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isPasswordVisible = false;
  bool _isLoading = false;
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _goToRegister() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RegisterScreen(role: 'User')),
    );
  }

  // Known system accounts — used to auto-repair missing Firestore docs
  static const Map<String, Map<String, String>> _systemAccounts = {
    'admin@learnmate.edu.ph': {
      'schoolId': 'ADMIN-001',
      'name': 'Administrator',
      'role': 'Admin',
      'subject': '',
      'phone': '',
    },
    'teacher.michaeljordan@learnmate.edu.ph': {
      'schoolId': 'TCH-001',
      'name': 'MICHAEL JORDAN',
      'role': 'Teacher',
      'subject': 'CCE106L(3450)',
      'phone': '',
    },
    'teacher.lebronjames@learnmate.edu.ph': {
      'schoolId': 'TCH-002',
      'name': 'LEBRON JAMES',
      'role': 'Teacher',
      'subject': 'IT12(5104)',
      'phone': '',
    },
    'teacher.stephencurry@learnmate.edu.ph': {
      'schoolId': 'TCH-003',
      'name': 'STEPHEN CURRY',
      'role': 'Teacher',
      'subject': 'IT13(3449)',
      'phone': '',
    },
  };

  void _login() async {
    String email = _emailController.text.trim().toLowerCase();
    String password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showError('Please enter email and password');
      return;
    }

    setState(() => _isLoading = true);

    try {
      UserCredential userCredential =
          await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final uid = userCredential.user!.uid;

      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      // ── Auto-repair: Firestore doc missing but Auth account exists ──
      if (!userDoc.exists) {
        final knownAccount = _systemAccounts[email];
        if (knownAccount != null) {
          // Write the missing Firestore document now
          await FirebaseFirestore.instance.collection('users').doc(uid).set({
            'id': uid,
            'schoolId': knownAccount['schoolId'],
            'name': knownAccount['name'],
            'phone': knownAccount['phone'],
            'email': email,
            'role': knownAccount['role'],
            'subject': knownAccount['subject'],
            'createdAt': FieldValue.serverTimestamp(),
          });
          // Re-fetch the document we just wrote
          userDoc = await FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .get();
          debugPrint('[Login] Auto-repaired Firestore doc for $email');
        }
      }

      if (!mounted) return;
      if (!userDoc.exists) {
        setState(() => _isLoading = false);
        _showError('User data not found in database.');
        return;
      }

      final userData = userDoc.data() as Map<String, dynamic>;
      String role = userData['role'] ?? 'Student';
      String name = userData['name'] ?? 'User';
      String phone = userData['phone'] ?? '';

      setState(() => _isLoading = false);

      if (role == 'Student') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => StudentDashboard(
              studentId: uid,
              studentName: name,
              phone: phone,
              email: email,
            ),
          ),
        );
      } else if (role == 'Teacher') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => TeacherDashboard(
              teacherId: uid,
              teacherName: name,
              phone: phone,
              email: email,
            ),
          ),
        );
      } else if (role == 'Admin') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AdminDashboard()),
        );
      } else {
        _showError('Unknown role assigned.');
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      if (e.code == 'user-not-found') {
        _showError('No account exists for this email.');
      } else if (e.code == 'wrong-password') {
        _showError('Incorrect password.');
      } else {
        _showError(e.message ?? 'Authentication error occurred.');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError('An error occurred: $e');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: const Color(0xFFB71C1C),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final bool isWide = size.width > 800;

    return Scaffold(
      backgroundColor: AppColors.bg(context),
      body: isWide ? _buildWideLayout() : _buildNarrowLayout(),
    );
  }

  // ── WIDE (desktop/tablet) ──────────────────────────────────────────────────
  Widget _buildWideLayout() {
    return Row(
      children: [
        // LEFT PANEL
        Expanded(
          flex: 5,
          child: _buildLeftPanel(),
        ),
        // RIGHT PANEL
        Expanded(
          flex: 4,
          child: Container(
            color: AppColors.card(context),
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 32),
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: SlideTransition(
                    position: _slideAnim,
                    child: _buildFormCard(isWide: true),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── NARROW (mobile) ───────────────────────────────────────────────────────
  Widget _buildNarrowLayout() {
    return Stack(
      children: [
        // gradient background
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF3E2723), Color(0xFF5D4037)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        // top decorative circles
        Positioned(
          top: -60,
          right: -60,
          child: _decorCircle(180, Colors.white.withValues(alpha: 0.05)),
        ),
        Positioned(
          top: 60,
          left: -40,
          child: _decorCircle(120, Colors.white.withValues(alpha: 0.04)),
        ),
        SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const SizedBox(height: 20),
                // mini header
                Image.asset('assets/logo.png', height: 70, fit: BoxFit.contain),
                const SizedBox(height: 12),
                const Text(
                  'LearnMate',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Your Learning Companion',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 13,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 32),
                FadeTransition(
                  opacity: _fadeAnim,
                  child: SlideTransition(
                    position: _slideAnim,
                    child: _buildFormCard(isWide: false),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── LEFT DECORATIVE PANEL ─────────────────────────────────────────────────
  Widget _buildLeftPanel() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF2E1B10), Color(0xFF4E342E), Color(0xFF6D4C41)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          // Large decorative circles
          Positioned(
            top: -80,
            left: -80,
            child: _decorCircle(300, Colors.white.withValues(alpha: 0.03)),
          ),
          Positioned(
            bottom: -100,
            right: -60,
            child: _decorCircle(350, Colors.white.withValues(alpha: 0.04)),
          ),
          Positioned(
            top: 200,
            right: -40,
            child: _decorCircle(180, const Color(0xFFFFD600).withValues(alpha: 0.08)),
          ),
          Positioned(
            bottom: 200,
            left: 40,
            child: _decorCircle(100, Colors.white.withValues(alpha: 0.05)),
          ),
          // Content
          Padding(
            padding: const EdgeInsets.all(56),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset('assets/logo.png', height: 90, fit: BoxFit.contain),
                const SizedBox(height: 32),
                const Text(
                  'LearnMate',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 42,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: 48,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD600),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Your Learning Companion',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 16,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 48),
                _featurePill(Icons.quiz_outlined, 'Live quizzes & instant grades'),
                const SizedBox(height: 16),
                _featurePill(Icons.campaign_outlined, 'Real-time announcements'),
                const SizedBox(height: 16),
                _featurePill(Icons.people_outline, 'Multi-role: Student · Teacher · Admin'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _featurePill(IconData icon, String label) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFFFD600).withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: const Color(0xFFFFD600), size: 20),
        ),
        const SizedBox(width: 14),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.85),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _decorCircle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  // ── LOGIN FORM ─────────────────────────────────────────────────────────────
  Widget _buildFormCard({required bool isWide}) {
    return Container(
      constraints: BoxConstraints(maxWidth: isWide ? 420 : double.infinity),
      padding: EdgeInsets.all(isWide ? 0 : 32),
      decoration: isWide
          ? null
          : BoxDecoration(
              color: AppColors.card(context),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 30,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Welcome back',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: AppColors.text(context),
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Sign in to continue to LearnMate',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.body(context),
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 36),

          // Email field
          _buildLabel('Email Address'),
          const SizedBox(height: 8),
          _buildTextField(
            controller: _emailController,
            hint: 'name@learnmate.edu.ph',
            icon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 20),

          // Password field
          _buildLabel('Password'),
          const SizedBox(height: 8),
          _buildPasswordField(),
          const SizedBox(height: 36),

          // Login button
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4E342E),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              onPressed: _isLoading ? null : _login,
              child: _isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2.5),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Sign In',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward, size: 18),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 20),

          // Register link
          Center(
            child: TextButton(
              onPressed: _isLoading ? null : _goToRegister,
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF5D4037),
              ),
              child: RichText(
                text: TextSpan(
                  text: "Don't have an account? ",
                  style: TextStyle(
                      color: AppColors.body(context),
                      fontSize: 14,
                      fontWeight: FontWeight.w400),
                  children: const [
                    TextSpan(
                      text: 'Register here',
                      style: TextStyle(
                        color: Color(0xFF5D4037),
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                        decorationColor: Color(0xFF5D4037),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: Color(0xFF3E2723),
        letterSpacing: 0.3,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: TextStyle(fontSize: 15, color: AppColors.text(context)),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
        prefixIcon: Icon(icon, color: AppColors.body(context), size: 20),
        filled: true,
        fillColor: AppColors.inputFill(context),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.border(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.border(context)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              const BorderSide(color: Color(0xFF5D4037), width: 1.8),
        ),
      ),
    );
  }

  Widget _buildPasswordField() {
    return TextField(
      controller: _passwordController,
      obscureText: !_isPasswordVisible,
      style: TextStyle(fontSize: 15, color: AppColors.text(context)),
      decoration: InputDecoration(
        hintText: '••••••••',
        hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
        prefixIcon: Icon(Icons.lock_outline,
            color: AppColors.body(context), size: 20),
        suffixIcon: IconButton(
          icon: Icon(
            _isPasswordVisible
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            color: Colors.grey.shade400,
            size: 20,
          ),
          onPressed: () =>
              setState(() => _isPasswordVisible = !_isPasswordVisible),
        ),
        filled: true,
        fillColor: AppColors.inputFill(context),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.border(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.border(context)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              const BorderSide(color: Color(0xFF5D4037), width: 1.8),
        ),
      ),
    );
  }
}


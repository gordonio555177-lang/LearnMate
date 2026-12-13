import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/app_colors.dart';

class ProfileScreen extends StatefulWidget {
  final String userId; // Firebase Auth UID — used to fetch Firestore doc
  final String name;
  final String phone;
  final String email;
  final String role;

  const ProfileScreen({
    super.key,
    required this.userId,
    required this.name,
    required this.phone,
    required this.email,
    required this.role,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  /// The human-readable school ID (e.g. "2024-00001").
  /// Loaded from Firestore; falls back to a loading/unavailable state.
  String _schoolId = '';
  bool _loadingSchoolId = true;

  @override
  void initState() {
    super.initState();
    _fetchSchoolId();
  }

  Future<void> _fetchSchoolId() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .get();
      if (!mounted) return;
      final data = doc.data();
      setState(() {
        _schoolId = (data?['schoolId'] as String? ?? '').trim();
        _loadingSchoolId = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _schoolId = '';
        _loadingSchoolId = false;
      });
    }
  }

  String get _initials {
    final parts = widget.name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return widget.name.isNotEmpty ? widget.name[0].toUpperCase() : '?';
  }

  Color get _roleColor {
    switch (widget.role) {
      case 'Teacher':
        return const Color(0xFFE65100);
      case 'Admin':
        return const Color(0xFF1565C0);
      default:
        return const Color(0xFF2E7D32);
    }
  }

  IconData get _roleIcon {
    switch (widget.role) {
      case 'Teacher':
        return Icons.school;
      case 'Admin':
        return Icons.admin_panel_settings;
      default:
        return Icons.person;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg(context),
      body: CustomScrollView(
        slivers: [
          // ── HERO APP BAR ─────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            backgroundColor: const Color(0xFF4E342E),
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFF2E1B10),
                      Color(0xFF5D4037),
                      Color(0xFF6D4C41),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      top: -40,
                      right: -40,
                      child: _deco(
                          180, Colors.white.withValues(alpha: 0.04)),
                    ),
                    Positioned(
                      bottom: -30,
                      left: -30,
                      child: _deco(
                          140, Colors.white.withValues(alpha: 0.03)),
                    ),
                    Align(
                      alignment: Alignment.center,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 48),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // initials avatar
                            Container(
                              width: 90,
                              height: 90,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(0xFFFFD600),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black
                                        .withValues(alpha: 0.25),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Text(
                                  _initials,
                                  style: const TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF3E2723),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              widget.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 5),
                              decoration: BoxDecoration(
                                color: _roleColor.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: _roleColor
                                        .withValues(alpha: 0.5)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(_roleIcon,
                                      color: Colors.white
                                          .withValues(alpha: 0.9),
                                      size: 14),
                                  const SizedBox(width: 6),
                                  Text(
                                    widget.role.toUpperCase(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── INFO BODY ─────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),

                  _sectionHeader('Account Information'),
                  const SizedBox(height: 14),
                  _infoCard(
                    items: [
                      _InfoItem(
                        icon: Icons.badge_outlined,
                        iconColor: const Color(0xFF7B1FA2),
                        bgColor: const Color(0xFFF3E5F5),
                        label: 'School ID',
                        // Show the fetched schoolId, a loading
                        // placeholder, or a fallback if missing.
                        value: _loadingSchoolId
                            ? 'Loading…'
                            : _schoolId.isNotEmpty
                                ? _schoolId
                                : 'Not set',
                      ),
                      _InfoItem(
                        icon: Icons.person_outline,
                        iconColor: const Color(0xFF1565C0),
                        bgColor: const Color(0xFFE3F2FD),
                        label: 'Full Name',
                        value: widget.name,
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),
                  _sectionHeader('Contact Details'),
                  const SizedBox(height: 14),
                  _infoCard(
                    items: [
                      _InfoItem(
                        icon: Icons.phone_outlined,
                        iconColor: const Color(0xFF2E7D32),
                        bgColor: const Color(0xFFE8F5E9),
                        label: 'Phone Number',
                        value: widget.phone.isNotEmpty
                            ? widget.phone
                            : 'Not provided',
                      ),
                      _InfoItem(
                        icon: Icons.email_outlined,
                        iconColor: const Color(0xFFE65100),
                        bgColor: const Color(0xFFFBE9E7),
                        label: 'Email Address',
                        value: widget.email,
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),
                  _sectionHeader('Role & Access'),
                  const SizedBox(height: 14),
                  _infoCard(
                    items: [
                      _InfoItem(
                        icon: _roleIcon,
                        iconColor: _roleColor,
                        bgColor: _roleColor.withValues(alpha: 0.1),
                        label: 'System Role',
                        value: widget.role,
                      ),
                    ],
                  ),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.body(context),
        letterSpacing: 0.8,
      ),
    );
  }

  Widget _infoCard({required List<_InfoItem> items}) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary(context).withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: List.generate(items.length, (i) {
          final item = items[i];
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: item.bgColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(item.icon,
                          color: item.iconColor, size: 22),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.label,
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.body(context).withValues(alpha: 0.7),
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.value,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.text(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (i < items.length - 1)
                Divider(
                    height: 1,
                    indent: 60,
                    color: AppColors.divider(context)),
            ],
          );
        }),
      ),
    );
  }

  Widget _deco(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration:
          BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _InfoItem {
  final IconData icon;
  final Color iconColor;
  final Color bgColor;
  final String label;
  final String value;

  const _InfoItem({
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    required this.label,
    required this.value,
  });
}

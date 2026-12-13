import 'package:flutter/material.dart';
import '../main.dart';

/// Animated sun/moon toggle that rebuilds itself whenever [appTheme] changes.
/// Uses AnimatedBuilder so it always reflects the current theme state without
/// causing a full-page rebuild of its ancestors.
class DarkModeToggle extends StatelessWidget {
  const DarkModeToggle({super.key});

  @override
  Widget build(BuildContext context) {
    // AnimatedBuilder subscribes to appTheme (a ChangeNotifier).
    // Only this widget rebuilds on toggle — not the whole page.
    return AnimatedBuilder(
      animation: appTheme,
      builder: (context, _) {
        final bool isDark = appTheme.isDark;
        return Tooltip(
          message: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
          child: GestureDetector(
            onTap: appTheme.toggle,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeInOut,
              width: 52,
              height: 28,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: isDark
                    ? const Color(0xFF4E342E)
                    : const Color(0xFFE0D5CF),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFFFFD600).withValues(alpha: 0.5)
                      : const Color(0xFF8D6E63).withValues(alpha: 0.35),
                ),
              ),
              child: Stack(
                children: [
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeInOut,
                    left: isDark ? 26 : 2,
                    top: 2,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDark
                            ? const Color(0xFFFFD600)
                            : Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.18),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          isDark ? Icons.nights_stay : Icons.wb_sunny,
                          size: 13,
                          color: isDark
                              ? const Color(0xFF3E2723)
                              : const Color(0xFFE65100),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

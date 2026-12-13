import 'package:flutter/material.dart';

/// App-wide dark-mode toggle.
/// Wrap the widget tree with [AppThemeProvider] and read the current
/// mode anywhere with [AppTheme.of(context)].
class AppThemeNotifier extends ChangeNotifier {
  bool _isDark = false;

  bool get isDark => _isDark;

  void toggle() {
    _isDark = !_isDark;
    notifyListeners();
  }
}

/// InheritedWidget that makes [AppThemeNotifier] available to the whole tree.
class AppThemeProvider extends InheritedNotifier<AppThemeNotifier> {
  const AppThemeProvider({
    super.key,
    required AppThemeNotifier notifier,
    required super.child,
  }) : super(notifier: notifier);

  static AppThemeNotifier of(BuildContext context) {
    final provider =
        context.dependOnInheritedWidgetOfExactType<AppThemeProvider>();
    assert(provider != null, 'No AppThemeProvider found in widget tree');
    return provider!.notifier!;
  }
}

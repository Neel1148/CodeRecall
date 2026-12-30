import 'package:flutter/widgets.dart';

/// Measures foreground active time on a screen and pauses when backgrounded.
class ActiveTimeTracker with WidgetsBindingObserver {
  ActiveTimeTracker({
    required this.now,
    required this.onFlush,
  });

  final DateTime Function() now;
  final void Function(Duration elapsed) onFlush;

  DateTime? _activeStart;
  bool _attached = false;

  /// Begins observing app lifecycle and starts timing if in the foreground.
  void start() {
    if (!_attached) {
      WidgetsBinding.instance.addObserver(this);
      _attached = true;
    }
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle == null || lifecycle == AppLifecycleState.resumed) {
      _activeStart ??= now();
    }
  }

  /// Flushes any accumulated foreground duration and pauses until resumed.
  void flush() {
    final start = _activeStart;
    if (start == null) return;
    _activeStart = null;
    final elapsed = now().difference(start);
    if (elapsed > Duration.zero) {
      onFlush(elapsed);
    }
  }

  /// Flushes accumulated foreground duration while keeping timing active.
  void flushAndContinue() {
    if (_activeStart == null) return;
    flush();
    _activeStart = now();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _activeStart ??= now();
    } else {
      flush();
    }
  }

  /// Flushes remaining time and stops observing lifecycle events.
  void dispose() {
    flush();
    if (_attached) {
      WidgetsBinding.instance.removeObserver(this);
      _attached = false;
    }
  }
}

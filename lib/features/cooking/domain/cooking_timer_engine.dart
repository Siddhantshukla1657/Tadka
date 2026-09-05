import 'dart:async';
import 'package:flutter/foundation.dart';

class ActiveTimer {
  final String id;
  final String label;
  final int totalSeconds;
  int remainingSeconds;
  bool isRunning;
  bool isCompleted;

  ActiveTimer({
    required this.id,
    required this.label,
    required this.totalSeconds,
    required this.remainingSeconds,
    this.isRunning = false,
    this.isCompleted = false,
  });

  ActiveTimer copyWith({
    String? id,
    String? label,
    int? totalSeconds,
    int? remainingSeconds,
    bool? isRunning,
    bool? isCompleted,
  }) {
    return ActiveTimer(
      id: id ?? this.id,
      label: label ?? this.label,
      totalSeconds: totalSeconds ?? this.totalSeconds,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      isRunning: isRunning ?? this.isRunning,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

class CookingTimerEngine extends ChangeNotifier {
  final Map<String, ActiveTimer> _timers = {};
  Timer? _ticker;

  Map<String, ActiveTimer> get timers => Map.unmodifiable(_timers);
  List<ActiveTimer> get activeTimerList => _timers.values.toList();

  void startTimer({
    required String id,
    required String label,
    required int durationSeconds,
  }) {
    if (_timers.containsKey(id)) {
      _timers[id]!.isRunning = true;
    } else {
      _timers[id] = ActiveTimer(
        id: id,
        label: label,
        totalSeconds: durationSeconds,
        remainingSeconds: durationSeconds,
        isRunning: true,
        isCompleted: false,
      );
    }
    _ensureTickerRunning();
    notifyListeners();
  }

  void pauseTimer(String id) {
    if (_timers.containsKey(id)) {
      _timers[id]!.isRunning = false;
      notifyListeners();
    }
  }

  void resumeTimer(String id) {
    if (_timers.containsKey(id)) {
      _timers[id]!.isRunning = true;
      _ensureTickerRunning();
      notifyListeners();
    }
  }

  void addSeconds(String id, int extraSeconds) {
    if (_timers.containsKey(id)) {
      final t = _timers[id]!;
      t.remainingSeconds += extraSeconds;
      if (t.isCompleted && t.remainingSeconds > 0) {
        t.isCompleted = false;
        t.isRunning = true;
        _ensureTickerRunning();
      }
      notifyListeners();
    }
  }

  void resetTimer(String id) {
    if (_timers.containsKey(id)) {
      final t = _timers[id]!;
      t.remainingSeconds = t.totalSeconds;
      t.isRunning = false;
      t.isCompleted = false;
      notifyListeners();
    }
  }

  void deleteTimer(String id) {
    _timers.remove(id);
    notifyListeners();
  }

  void _ensureTickerRunning() {
    if (_ticker != null && _ticker!.isActive) return;
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      bool anyRunning = false;

      _timers.forEach((key, t) {
        if (t.isRunning) {
          anyRunning = true;
          if (t.remainingSeconds > 0) {
            t.remainingSeconds--;
            if (t.remainingSeconds == 0) {
              t.isRunning = false;
              t.isCompleted = true;
            }
          }
        }
      });

      if (!anyRunning) {
        _ticker?.cancel();
        _ticker = null;
      }

      notifyListeners();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}

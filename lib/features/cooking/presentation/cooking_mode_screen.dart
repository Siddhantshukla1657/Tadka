import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/recipe.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/cooking_timer_engine.dart';

class CookingModeScreen extends ConsumerStatefulWidget {
  final Recipe recipe;

  const CookingModeScreen({super.key, required this.recipe});

  @override
  ConsumerState<CookingModeScreen> createState() => _CookingModeScreenState();
}

class _CookingModeScreenState extends ConsumerState<CookingModeScreen> {
  int _currentStepIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentStepIndex = ref.read(activeCookingStepIndexProvider);
  }

  void _nextStep() {
    if (_currentStepIndex < widget.recipe.steps.length - 1) {
      setState(() => _currentStepIndex++);
      ref.read(activeCookingStepIndexProvider.notifier).state = _currentStepIndex;
    } else {
      _showCompletionDialog();
    }
  }

  void _prevStep() {
    if (_currentStepIndex > 0) {
      setState(() => _currentStepIndex--);
      ref.read(activeCookingStepIndexProvider.notifier).state = _currentStepIndex;
    }
  }

  void _showCompletionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        title: const Row(
          children: [
            Icon(Icons.restaurant, color: AppTheme.primaryLight, size: 26),
            SizedBox(width: 10),
            Text(
              'Bon Appétit!',
              style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'You have completed ${widget.recipe.title}!',
              style: const TextStyle(color: Colors.white70, fontSize: 16),
            ),
            const SizedBox(height: 16),
            const Text(
              'Hope you enjoy your freshly prepared meal! Tadka keeps your recipes and timings in sync.',
              style: TextStyle(color: Colors.white54, fontSize: 13),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryLight,
              foregroundColor: Colors.black,
            ),
            onPressed: () {
              ref.read(activeCookingRecipeProvider.notifier).state = null;
              ref.read(activeCookingStepIndexProvider.notifier).state = 0;
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Finish Cooking Session', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  String _formatTime(int totalSeconds) {
    final mins = (totalSeconds / 60).floor();
    final secs = totalSeconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final steps = widget.recipe.steps;
    final currentStep = steps[_currentStepIndex];
    final timerEngine = ref.watch(cookingTimerEngineProvider);
    final timerKey = 'step_${widget.recipe.id}_${currentStep.step}';
    final stepTimer = timerEngine.timers[timerKey];

    return Theme(
      data: AppTheme.darkCookingTheme,
      child: Scaffold(
        backgroundColor: AppTheme.bgDark,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            widget.recipe.title,
            style: const TextStyle(fontSize: 16, color: Colors.white70),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Text(
                  'Step ${_currentStepIndex + 1}/${steps.length}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryLight,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              // Progress indicator bar
              LinearProgressIndicator(
                value: (_currentStepIndex + 1) / steps.length,
                backgroundColor: Colors.grey.shade900,
                valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryLight),
                minHeight: 4,
              ),

              // Multi-Timer Drawer if background timers are ticking
              if (timerEngine.timers.length > 1) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  color: const Color(0xFF1E241E),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: timerEngine.timers.entries.map((e) {
                        final t = e.value;
                        return Container(
                          margin: const EdgeInsets.only(right: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: t.isCompleted ? Colors.red.shade900 : Colors.black45,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: t.isRunning ? AppTheme.accentLight : Colors.grey.shade700,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                t.isCompleted ? Icons.alarm_on : Icons.timer,
                                size: 14,
                                color: t.isCompleted ? Colors.white : AppTheme.accentLight,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${t.label}: ${_formatTime(t.remainingSeconds)}',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],

              // Main Instruction Center
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryContainer.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.primaryLight.withValues(alpha: 0.4)),
                        ),
                        child: Text(
                          'STEP ${_currentStepIndex + 1} OF ${steps.length}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primaryLight,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Builder(
                        builder: (ctx) {
                          final raw = currentStep.instruction;
                          final normalized =
                              raw.replaceAll(RegExp(r'  +'), ' ').trim();
                          final subSteps = normalized.length >= 120
                              ? normalized
                                  .split(RegExp(
                                      r'(?<=[\.!?])\s+(?=[A-Z\u0900-\u097F])'))
                                  .map((s) => s.trim())
                                  .where((s) => s.isNotEmpty)
                                  .toList()
                              : <String>[normalized];

                          if (subSteps.length <= 1) {
                            return Text(
                              normalized,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                                height: 1.45,
                              ),
                            );
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: subSteps.map((sentence) {
                              return Padding(
                                padding:
                                    const EdgeInsets.only(bottom: 10.0),
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    const Padding(
                                      padding: EdgeInsets.only(
                                          top: 10, right: 10),
                                      child: Icon(
                                        Icons.fiber_manual_record,
                                        size: 8,
                                        color: AppTheme.primaryLight,
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        sentence,
                                        style: const TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.white,
                                          height: 1.45,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          );
                        },
                      ),
                      const SizedBox(height: 36),

                      // Timer Widget if Step has timer or user initiated timer
                      if (currentStep.timerSec > 0 || stepTimer != null) ...[
                        _buildStepTimerCard(
                          timerKey: timerKey,
                          defaultSeconds: currentStep.timerSec > 0
                              ? currentStep.timerSec
                              : 180,
                          stepTimer: stepTimer,
                          timerEngine: timerEngine,
                        ),
                      ] else ...[
                        OutlinedButton.icon(
                          icon: const Icon(Icons.add_alarm),
                          label: const Text('Add 3-Minute Timer for this Step'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white70,
                            side: BorderSide(color: Colors.grey.shade700),
                          ),
                          onPressed: () {
                            timerEngine.startTimer(
                              id: timerKey,
                              label: 'Step ${_currentStepIndex + 1}',
                              durationSeconds: 180,
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // Bottom Big Buttons for Easy Tapping while Cooking
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: AppTheme.surfaceDark,
                  border: Border(top: BorderSide(color: Color(0xFF2B2E29))),
                ),
                child: Row(
                  children: [
                    if (_currentStepIndex > 0) ...[
                      Expanded(
                        flex: 2,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.grey),
                            minimumSize: const Size(0, 56),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _prevStep,
                          child: const Text('Back', style: TextStyle(fontSize: 16)),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      flex: 3,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryLight,
                          foregroundColor: Colors.black,
                          minimumSize: const Size(0, 56),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _nextStep,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _currentStepIndex == steps.length - 1
                                  ? 'Complete Dish'
                                  : 'Next Step',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              _currentStepIndex == steps.length - 1
                                  ? Icons.check_circle
                                  : Icons.arrow_forward,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepTimerCard({
    required String timerKey,
    required int defaultSeconds,
    required ActiveTimer? stepTimer,
    required CookingTimerEngine timerEngine,
  }) {
    final remaining = stepTimer?.remainingSeconds ?? defaultSeconds;
    final isRunning = stepTimer?.isRunning ?? false;
    final isCompleted = stepTimer?.isCompleted ?? false;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isCompleted ? Colors.red.shade900.withValues(alpha: 0.3) : AppTheme.cardDark,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isCompleted
              ? Colors.red
              : isRunning
                  ? AppTheme.accentLight
                  : AppTheme.borderDark,
          width: isRunning || isCompleted ? 2 : 1,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    isCompleted ? Icons.notifications_active : Icons.timer,
                    color: isCompleted ? Colors.red : AppTheme.accentLight,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isCompleted ? 'Timer Completed!' : 'Step Timer',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: isCompleted ? Colors.red.shade300 : AppTheme.accentLight,
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.replay, size: 20, color: Colors.grey),
                onPressed: () => timerEngine.resetTimer(timerKey),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _formatTime(remaining),
            style: TextStyle(
              fontSize: 54,
              fontWeight: FontWeight.w900,
              fontFamily: 'monospace',
              color: isCompleted
                  ? Colors.red
                  : isRunning
                      ? Colors.white
                      : Colors.white70,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                icon: Icon(isRunning ? Icons.pause : Icons.play_arrow),
                label: Text(isRunning ? 'Pause' : 'Start Timer'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isRunning ? Colors.grey.shade700 : AppTheme.accent,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(140, 48),
                ),
                onPressed: () {
                  if (stepTimer == null) {
                    timerEngine.startTimer(
                      id: timerKey,
                      label: 'Step ${_currentStepIndex + 1}',
                      durationSeconds: defaultSeconds,
                    );
                  } else if (isRunning) {
                    timerEngine.pauseTimer(timerKey);
                  } else {
                    timerEngine.resumeTimer(timerKey);
                  }
                },
              ),
              const SizedBox(width: 12),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.grey),
                  minimumSize: const Size(80, 48),
                ),
                onPressed: () {
                  timerEngine.addSeconds(timerKey, 30);
                },
                child: const Text('+30s'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

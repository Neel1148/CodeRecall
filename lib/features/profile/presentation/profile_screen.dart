import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_card.dart';
import '../../auth/state/auth_state.dart';
import '../../notifications/data/reminder_notification_service.dart';
import '../../progress/state/progress_state.dart';

/// Profile tab: account sign-in, onboarding preferences, live recall metrics,
/// due review cards, and submission history.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _permissionDenied = false;

  Future<void> _applyReminderUpdate({
    required bool enabled,
    required String time,
    required int dueCount,
  }) async {
    final notifier = ref.read(authProvider.notifier);
    final notifications = ref.read(reminderNotificationServiceProvider);

    if (!enabled) {
      await notifications.cancelDailyReminder();
      await notifier.updateReminderSettings(enabled: false, time: time);
      if (mounted) {
        setState(() => _permissionDenied = false);
      }
      return;
    }

    final status = await notifications.scheduleDailyReviewReminder(
      time: time,
      dueCount: dueCount,
    );
    if (!mounted) return;

    if (status == ReminderScheduleStatus.permissionDenied) {
      await notifier.updateReminderSettings(enabled: false, time: time);
      setState(() => _permissionDenied = true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Notification permission denied. Enable it in system settings.',
          ),
        ),
      );
      return;
    }

    setState(() => _permissionDenied = false);
    await notifier.updateReminderSettings(enabled: true, time: time);
  }

  Future<void> _pickCustomTime({
    required String currentTime,
    required int dueCount,
  }) async {
    final parsed = parseReminderTime(currentTime);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: parsed.hour, minute: parsed.minute),
    );
    if (picked == null || !mounted) return;
    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    await _applyReminderUpdate(
      enabled: true,
      time: formatted,
      dueCount: dueCount,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider).value ?? const AuthState();
    final progress = ref.watch(progressProvider).value ?? const UserProgress();
    final onboarding = auth.activeOnboarding;
    final dueCards = progress.dueOrWeakCards;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.accent.withValues(alpha: 0.2),
                  child: const Icon(
                    Icons.person_rounded,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        auth.isSignedIn ? auth.user!.name : 'Offline Developer',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        auth.isSignedIn
                            ? auth.user!.email
                            : 'Sign in to sync projects across devices',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (auth.isSignedIn)
                  TextButton(
                    onPressed: () => ref.read(authProvider.notifier).logout(),
                    child: const Text('Sign out'),
                  )
                else
                  ElevatedButton(
                    onPressed: () => context.push(AppRoutes.auth),
                    child: const Text('Sign in'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            onTap: () => context.push(AppRoutes.onboarding),
            child: Row(
              children: [
                const Icon(Icons.tune_rounded, color: AppColors.secondary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Learning Preferences',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${onboarding.experienceLevel} • ${onboarding.dailyTargetMinutes} min/day',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: AppColors.muted,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  label: 'Recall Accuracy',
                  value: '${progress.recallAccuracy}%',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricTile(
                  label: 'Independent',
                  value: '${progress.independentRate}%',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  label: 'Hint Usage',
                  value: '${progress.totalHintsUsed}',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricTile(
                  label: 'Retention',
                  value: '${progress.retentionRate}%',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AppCard(
            onTap: () => context.push(AppRoutes.progressDashboard),
            child: const Row(
              children: [
                Icon(Icons.insights_rounded, color: AppColors.accent),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Progress Dashboard',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.text,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Calendar heatmap, topic accuracy & weakest concepts',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: AppColors.muted,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'DUE FOR REVIEW',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          if (dueCards.isEmpty)
            AppCard(
              child: const Text(
                'No concepts due for review right now.',
                style: TextStyle(fontSize: 13, color: AppColors.muted),
              ),
            )
          else
            ...dueCards.map(
              (card) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.replay_rounded,
                        color: AppColors.secondary,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          card.title,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                      Text(
                        'Every ${card.intervalDays}d',
                        style: AppTheme.codeStyle(
                          fontSize: 11,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          const Text(
            'NOTIFICATION SETTINGS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Daily Recall Reminder',
                    style: TextStyle(fontSize: 14, color: AppColors.text),
                  ),
                  subtitle: Text(
                    onboarding.remindersEnabled
                        ? 'Scheduled daily at ${onboarding.reminderTime}'
                        : 'Reminders paused',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                  value: onboarding.remindersEnabled,
                  activeThumbColor: AppColors.accent,
                  onChanged: (val) => _applyReminderUpdate(
                    enabled: val,
                    time: onboarding.reminderTime,
                    dueCount: dueCards.length,
                  ),
                ),
                if (_permissionDenied)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Notifications are blocked. Allow permission in system settings to enable reminders.',
                      style: TextStyle(fontSize: 12, color: AppColors.error),
                    ),
                  ),
                if (onboarding.remindersEnabled) ...[
                  Wrap(
                    spacing: 8,
                    children: ['08:00', '12:00', '19:00', '21:00'].map((t) {
                      return ChoiceChip(
                        label: Text(t),
                        selected: onboarding.reminderTime == t,
                        onSelected: (_) => _applyReminderUpdate(
                          enabled: true,
                          time: t,
                          dueCount: dueCards.length,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: () => _pickCustomTime(
                      currentTime: onboarding.reminderTime,
                      dueCount: dueCards.length,
                    ),
                    icon: const Icon(Icons.access_time_rounded, size: 16),
                    label: Text('Custom time (${onboarding.reminderTime})'),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'RECENT HISTORY',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          if (progress.history.isEmpty)
            AppCard(
              child: const Text(
                'Complete a lesson check or Recall challenge to see your history.',
                style: TextStyle(fontSize: 13, color: AppColors.muted),
              ),
            )
          else
            ...progress.history.take(5).map(
              (h) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          h.title,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                      Text(
                        '${h.passed}/${h.total}',
                        style: AppTheme.codeStyle(
                          fontSize: 12,
                          color: h.passed == h.total
                              ? AppColors.success
                              : AppColors.secondary,
                          fontWeight: FontWeight.w600,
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
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

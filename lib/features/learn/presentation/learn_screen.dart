import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_card.dart';
import '../../progress/state/progress_state.dart';
import '../data/lesson_catalog.dart';

/// Learn tab in Neo-brutalism style: filter pills + 2-column course cards.
class LearnScreen extends ConsumerStatefulWidget {
  const LearnScreen({super.key});

  @override
  ConsumerState<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends ConsumerState<LearnScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(progressProvider).value ?? const UserProgress();
    final lessons = LessonCatalog.all.where((l) {
      if (_filter == 'all') return true;
      return l.category == _filter;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Learn')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: Row(
              children: [
                _FilterPill(
                  label: 'All (8)',
                  selected: _filter == 'all',
                  onTap: () => setState(() => _filter = 'all'),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'Flutter',
                  selected: _filter == 'flutter',
                  onTap: () => setState(() => _filter = 'flutter'),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'MERN',
                  selected: _filter == 'mern',
                  onTap: () => setState(() => _filter = 'mern'),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: lessons.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final lesson = lessons[index];
                final done = progress.completedLessonIds.contains(lesson.id);

                return AppCard(
                  onTap: () =>
                      context.push('${AppRoutes.lesson}?id=${lesson.id}'),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              lesson.trackTitle,
                              style: AppTheme.codeStyle(
                                fontSize: 11,
                                color: AppColors.accent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              lesson.title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.text,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (done)
                        const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.success,
                          size: 22,
                        )
                      else
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 18,
                          color: AppColors.text,
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppColors.accent,
      backgroundColor: AppColors.surface,
      side: const BorderSide(color: AppColors.border, width: 1.5),
      onSelected: (_) => onTap(),
    );
  }
}

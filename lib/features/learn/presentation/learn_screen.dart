import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_card.dart';
import '../../progress/state/progress_state.dart';
import '../data/lesson_catalog.dart';

/// Learn tab: filterable full courses (HTML & CSS, JS, Dart, Flutter, MERN)
/// with expandable chapters and per-course completion progress.
class LearnScreen extends ConsumerStatefulWidget {
  const LearnScreen({super.key});

  @override
  ConsumerState<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends ConsumerState<LearnScreen> {
  String _filter = 'all';
  final Set<String> _expandedCourseIds = {'html-css', 'flutter'};

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(progressProvider).value ?? const UserProgress();
    final courses = LessonCatalog.courses.where((course) {
      if (_filter == 'all') return true;
      return course.category == _filter;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Learn'),
        actions: [
          TextButton.icon(
            onPressed: () => context.push(AppRoutes.hierarchicalTutor),
            icon: const Icon(Icons.account_tree_rounded, size: 18),
            label: const Text('AI Tutor'),
          ),
          TextButton.icon(
            onPressed: () => context.push(AppRoutes.allCourses),
            icon: const Icon(Icons.school_rounded, size: 18),
            label: const Text('Academy'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterPill(
                    label: 'All (${LessonCatalog.courses.length})',
                    selected: _filter == 'all',
                    onTap: () => setState(() => _filter = 'all'),
                  ),
                  const SizedBox(width: 8),
                  _FilterPill(
                    label: 'Flutter & Dart',
                    selected: _filter == 'flutter',
                    onTap: () => setState(() => _filter = 'flutter'),
                  ),
                  const SizedBox(width: 8),
                  _FilterPill(
                    label: 'Web & MERN',
                    selected: _filter == 'mern',
                    onTap: () => setState(() => _filter = 'mern'),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: courses.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final course = courses[index];
                final doneCount = course.chapters
                    .where((c) => progress.completedLessonIds.contains(c.id))
                    .length;
                final totalCount = course.chapters.length;
                final ratio = totalCount > 0 ? doneCount / totalCount : 0.0;
                final isExpanded = _expandedCourseIds.contains(course.id);

                return AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        key: Key('course-${course.id}'),
                        onTap: () {
                          setState(() {
                            if (isExpanded) {
                              _expandedCourseIds.remove(course.id);
                            } else {
                              _expandedCourseIds.add(course.id);
                            }
                          });
                        },
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    course.category == 'flutter'
                                        ? 'FLUTTER TRACK'
                                        : 'WEB & MERN TRACK',
                                    style: AppTheme.codeStyle(
                                      fontSize: 10.5,
                                      color: AppColors.accent,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    course.title,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.text,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$doneCount of $totalCount chapters completed',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              isExpanded
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              color: AppColors.text,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: ratio.clamp(0.04, 1.0),
                          minHeight: 7,
                          backgroundColor: AppColors.trackBg,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.accent,
                          ),
                        ),
                      ),
                      if (isExpanded) ...[
                        const SizedBox(height: 12),
                        const Divider(color: AppColors.border, height: 1),
                        const SizedBox(height: 8),
                        ...course.chapters.map((lesson) {
                          final done = progress.completedLessonIds.contains(
                            lesson.id,
                          );
                          return InkWell(
                            key: Key('chapter-${lesson.id}'),
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => context.push(
                              '${AppRoutes.lesson}?id=${lesson.id}',
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 9,
                                horizontal: 4,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 24,
                                    height: 24,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: done
                                          ? AppColors.success
                                              .withValues(alpha: 0.2)
                                          : AppColors.surface,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: done
                                            ? AppColors.success
                                            : AppColors.border,
                                      ),
                                    ),
                                    child: Text(
                                      '${lesson.chapterNumber}',
                                      style: AppTheme.codeStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: done
                                            ? AppColors.success
                                            : AppColors.text,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          lesson.title,
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.text,
                                          ),
                                        ),
                                        if (lesson.chapterTitle.isNotEmpty)
                                          Text(
                                            lesson.chapterTitle,
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: AppColors.muted,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    done
                                        ? Icons.check_circle_rounded
                                        : Icons.arrow_forward_rounded,
                                    size: 18,
                                    color: done
                                        ? AppColors.success
                                        : AppColors.muted,
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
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

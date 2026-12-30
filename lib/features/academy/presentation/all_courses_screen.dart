import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../state/academy_state.dart';
import 'widgets/academy_widgets.dart';

/// B. All Courses Screen: search, difficulty filter, language filter, and rich course cards.
class AllCoursesScreen extends ConsumerStatefulWidget {
  const AllCoursesScreen({super.key});

  @override
  ConsumerState<AllCoursesScreen> createState() => _AllCoursesScreenState();
}

class _AllCoursesScreenState extends ConsumerState<AllCoursesScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _difficulty = 'all';
  String _language = 'all';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AcademyPalette.of(context);
    final coursesAsync = ref.watch(academyCoursesProvider);
    final progress = ref.watch(academyProgressProvider).value;
    final completedIds = progress?.completedLessonIds.toSet() ?? <String>{};

    return Scaffold(
      appBar: AppBar(
        title: const Text('All Courses'),
        actions: [
          IconButton(
            tooltip: 'Academy Progress',
            icon: const Icon(Icons.insights_rounded),
            onPressed: () => context.push(AppRoutes.academyProgress),
          ),
        ],
      ),
      body: coursesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Failed to load courses: $err'),
          ),
        ),
        data: (courses) {
          final query = _searchCtrl.text.trim().toLowerCase();
          final filtered = courses.where((c) {
            if (_difficulty != 'all' &&
                c.difficulty.toLowerCase() != _difficulty) {
              return false;
            }
            if (_language != 'all' && c.language.toLowerCase() != _language) {
              return false;
            }
            if (query.isNotEmpty) {
              final hay = '${c.title} ${c.description} ${c.language}'
                  .toLowerCase();
              if (!hay.contains(query)) return false;
            }
            return true;
          }).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search HTML, CSS, JS, MERN, Dart, Flutter...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() {});
                          },
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 12),

              // Difficulty filter
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final d in ['all', 'beginner', 'intermediate', 'advanced'])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(
                            d == 'all'
                                ? 'All Levels'
                                : d[0].toUpperCase() + d.substring(1),
                          ),
                          selected: _difficulty == d,
                          onSelected: (_) => setState(() => _difficulty = d),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // Language filter
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final lang in [
                      ('all', 'All'),
                      ('html', 'HTML'),
                      ('css', 'CSS'),
                      ('javascript', 'JavaScript'),
                      ('mern', 'MERN'),
                      ('dart', 'Dart'),
                      ('flutter', 'Flutter'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(lang.$2),
                          selected: _language == lang.$1,
                          onSelected: (_) =>
                              setState(() => _language = lang.$1),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (filtered.isEmpty)
                AcademyCard(
                  child: Column(
                    children: [
                      Icon(Icons.search_off_rounded, size: 36, color: p.muted),
                      const SizedBox(height: 8),
                      Text(
                        'No courses match your filters.',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: p.text,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...filtered.map((course) {
                  final done = course.allLessons
                      .where((l) => completedIds.contains(l.id))
                      .length;
                  final ratio = course.totalLessons > 0
                      ? done / course.totalLessons
                      : 0.0;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AcademyCard(
                      key: Key('academy-course-${course.slug}'),
                      onTap: () =>
                          context.push('${AppRoutes.courseDetail}?id=${course.id}'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              LanguageIconBadge(language: course.language),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        DifficultyPill(
                                          difficulty: course.difficulty,
                                        ),
                                        const Spacer(),
                                        Text(
                                          '${course.estimatedHours}h',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: p.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      course.title,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: p.text,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            course.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: p.muted,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Icon(
                                Icons.view_module_rounded,
                                size: 15,
                                color: p.accent,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${course.totalModules} modules',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: p.text,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Icon(
                                Icons.menu_book_rounded,
                                size: 15,
                                color: p.secondary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${course.totalLessons} lessons',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: p.text,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '$done/${course.totalLessons} done',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: p.accent,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 6,
                              backgroundColor: p.track,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                p.accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}

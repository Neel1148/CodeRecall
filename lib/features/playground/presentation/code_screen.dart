import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_card.dart';
import '../../auth/state/auth_state.dart';
import '../state/playground_state.dart';

/// Code tab hub: create new projects and manage locally saved projects.
class CodeScreen extends ConsumerWidget {
  const CodeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectsAsync = ref.watch(projectsProvider);
    final auth = ref.watch(authProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Code'),
        actions: [
          IconButton(
            tooltip: auth?.isSignedIn == true
                ? 'Sync projects with server'
                : 'Sign in to sync',
            icon: Icon(
              Icons.cloud_sync_outlined,
              color: auth?.isSignedIn == true
                  ? AppColors.secondary
                  : AppColors.muted,
            ),
            onPressed: () async {
              if (auth?.isSignedIn != true) {
                context.push(AppRoutes.auth);
                return;
              }
              try {
                final count = await ref
                    .read(projectsProvider.notifier)
                    .syncWithBackend();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Synced $count project(s)')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Sync failed: $e')),
                  );
                }
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final project = await ref
                        .read(projectsProvider.notifier)
                        .createProject();
                    if (context.mounted) {
                      context.push(
                        '${AppRoutes.playground}?projectId=${project.id}',
                      );
                    }
                  },
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('New Web'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final project = await ref
                        .read(projectsProvider.notifier)
                        .createProject(
                          name: 'React App',
                          projectType: 'react',
                        );
                    if (context.mounted) {
                      context.push(
                        '${AppRoutes.playground}?projectId=${project.id}',
                      );
                    }
                  },
                  icon: const Icon(
                    Icons.bolt_rounded,
                    size: 18,
                    color: AppColors.secondary,
                  ),
                  label: const Text('New React'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AppCard(
            onTap: () => context.push(AppRoutes.flutterStudio),
            borderColor: AppColors.secondary.withValues(alpha: 0.4),
            child: const Row(
              children: [
                Icon(Icons.flutter_dash_rounded, color: AppColors.secondary),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Flutter Studio',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.text,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Dart analysis, limited widget preview & isolated builds',
                        style: TextStyle(fontSize: 12, color: AppColors.muted),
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
          const SizedBox(height: 10),
          AppCard(
            onTap: () => context.push(AppRoutes.backendSandbox),
            borderColor: AppColors.accent.withValues(alpha: 0.4),
            child: const Row(
              children: [
                Icon(Icons.dns_rounded, color: AppColors.accent),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Node / Express / MongoDB Sandbox',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.text,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Run server routes & DB queries in isolated workers',
                        style: TextStyle(fontSize: 12, color: AppColors.muted),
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
          const SizedBox(height: 22),
          const Text(
            'SAVED PROJECTS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 10),
          projectsAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (err, _) => AppCard(
              child: Text(
                'Failed to load projects: $err',
                style: const TextStyle(color: AppColors.error),
              ),
            ),
            data: (projects) {
              if (projects.isEmpty) {
                return AppCard(
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'No saved projects yet',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.text,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Tap "New HTML/CSS/JS Project" to start coding offline. Your files autosave locally.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.muted,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: projects.map((project) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      onTap: () => context.push(
                        '${AppRoutes.playground}?projectId=${project.id}',
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.accent.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.code_rounded,
                              color: AppColors.accent,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  project.name,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.text,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  project.projectType == 'react'
                                      ? 'React (JSX) • index.html • style.css • App.jsx'
                                      : 'index.html • style.css • script.js',
                                  style: AppTheme.codeStyle(
                                    fontSize: 11,
                                    color: AppColors.secondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Turn into Recall Challenge',
                            icon: const Icon(
                              Icons.quiz_outlined,
                              color: AppColors.accent,
                              size: 20,
                            ),
                            onPressed: () => context.push(
                              '${AppRoutes.createChallenge}?projectId=${project.id}',
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete project',
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: AppColors.muted,
                              size: 20,
                            ),
                            onPressed: () => ref
                                .read(projectsProvider.notifier)
                                .deleteProject(project.id),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

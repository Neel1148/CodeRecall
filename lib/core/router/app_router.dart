import 'package:go_router/go_router.dart';
import '../../features/academy/presentation/academy_lesson_screen.dart';
import '../../features/academy/presentation/academy_progress_screen.dart';
import '../../features/academy/presentation/all_courses_screen.dart';
import '../../features/academy/presentation/course_detail_screen.dart';
import '../../features/academy/presentation/module_screen.dart';
import '../../features/academy/presentation/practice_screen.dart';
import '../../features/academy/presentation/quiz_screen.dart';
import '../../features/ai_mentor/presentation/ai_chat_screen.dart';
import '../../features/ai_mentor/presentation/explain_code_screen.dart';
import '../../features/auth/presentation/auth_screen.dart';
import '../../features/backend_sandbox/presentation/backend_sandbox_screen.dart';
import '../../features/flutter_studio/presentation/flutter_studio_screen.dart';
import '../../features/hierarchical_ai/presentation/hierarchical_tutor_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/learn/presentation/learn_screen.dart';
import '../../features/learn/presentation/lesson_detail_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/playground/presentation/code_screen.dart';
import '../../features/playground/presentation/playground_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/progress/presentation/progress_dashboard_screen.dart';
import '../../features/recall/presentation/create_challenge_screen.dart';
import '../../features/recall/presentation/due_review_screen.dart';
import '../../features/recall/presentation/recall_screen.dart';
import '../../features/recall/presentation/result_screen.dart';
import '../../shared/widgets/app_shell.dart';

/// Named route paths for CodeRecall.
abstract final class AppRoutes {
  static const String home = '/';
  static const String learn = '/learn';
  static const String code = '/code';
  static const String recall = '/recall';
  static const String profile = '/profile';
  static const String playground = '/playground';
  static const String result = '/result';
  static const String dueReview = '/due-review';
  static const String createChallenge = '/create-challenge';
  static const String progressDashboard = '/progress-dashboard';
  static const String explainCode = '/explain-code';
  static const String aiChat = '/ai-chat';
  static const String auth = '/auth';
  static const String onboarding = '/onboarding';
  static const String lesson = '/lesson';
  static const String allCourses = '/academy/courses';
  static const String courseDetail = '/academy/course';
  static const String academyModule = '/academy/module';
  static const String academyLesson = '/academy/lesson';
  static const String academyPractice = '/academy/practice';
  static const String academyQuiz = '/academy/quiz';
  static const String academyProgress = '/academy/progress';
  static const String flutterStudio = '/flutter-studio';
  static const String backendSandbox = '/backend-sandbox';
  static const String hierarchicalTutor = '/hierarchical-tutor';
}

/// Central GoRouter configuration with a 5-tab StatefulShellRoute.
final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.home,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          AppShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.home,
              builder: (context, state) => const HomeScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.learn,
              builder: (context, state) => const LearnScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.code,
              builder: (context, state) => const CodeScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.recall,
              builder: (context, state) {
                final targetId = state.uri.queryParameters['id'];
                return RecallScreen(targetId: targetId);
              },
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.profile,
              builder: (context, state) => const ProfileScreen(),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: AppRoutes.playground,
      builder: (context, state) {
        final projectId = state.uri.queryParameters['projectId'];
        return PlaygroundScreen(projectId: projectId);
      },
    ),
    GoRoute(
      path: AppRoutes.result,
      builder: (context, state) {
        final targetId = state.uri.queryParameters['id'];
        return ResultScreen(targetId: targetId);
      },
    ),
    GoRoute(
      path: AppRoutes.dueReview,
      builder: (context, state) => const DueReviewScreen(),
    ),
    GoRoute(
      path: AppRoutes.createChallenge,
      builder: (context, state) {
        final projectId = state.uri.queryParameters['projectId'] ?? '';
        return CreateChallengeScreen(projectId: projectId);
      },
    ),
    GoRoute(
      path: AppRoutes.progressDashboard,
      builder: (context, state) => const ProgressDashboardScreen(),
    ),
    GoRoute(
      path: AppRoutes.explainCode,
      builder: (context, state) => const ExplainCodeScreen(),
    ),
    GoRoute(
      path: AppRoutes.aiChat,
      builder: (context, state) {
        final extra = state.extra is Map<String, dynamic>
            ? state.extra as Map<String, dynamic>
            : null;
        return AiChatScreen(
          initialTopic: extra?['topic'] as String?,
          initialCode: extra?['code'] as String?,
          initialLanguage: (extra?['language'] as String?) ?? 'auto',
          initialPrompt: extra?['prompt'] as String?,
        );
      },
    ),
    GoRoute(
      path: AppRoutes.auth,
      builder: (context, state) => const AuthScreen(),
    ),
    GoRoute(
      path: AppRoutes.onboarding,
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: AppRoutes.lesson,
      builder: (context, state) {
        final id = state.uri.queryParameters['id'];
        return LessonDetailScreen(lessonId: id);
      },
    ),
    GoRoute(
      path: AppRoutes.flutterStudio,
      builder: (context, state) => const FlutterStudioScreen(),
    ),
    GoRoute(
      path: AppRoutes.backendSandbox,
      builder: (context, state) => const BackendSandboxScreen(),
    ),
    GoRoute(
      path: AppRoutes.hierarchicalTutor,
      builder: (context, state) => const HierarchicalTutorScreen(),
    ),
    GoRoute(
      path: AppRoutes.allCourses,
      builder: (context, state) => const AllCoursesScreen(),
    ),
    GoRoute(
      path: AppRoutes.courseDetail,
      builder: (context, state) {
        final id = state.uri.queryParameters['id'] ?? 'course-html';
        return CourseDetailScreen(courseId: id);
      },
    ),
    GoRoute(
      path: AppRoutes.academyModule,
      builder: (context, state) {
        final courseId = state.uri.queryParameters['courseId'] ?? 'course-html';
        final moduleId = state.uri.queryParameters['moduleId'] ?? 'html-mod-1';
        return ModuleScreen(courseId: courseId, moduleId: moduleId);
      },
    ),
    GoRoute(
      path: AppRoutes.academyLesson,
      builder: (context, state) {
        final id = state.uri.queryParameters['id'] ?? 'html-1-1';
        return AcademyLessonScreen(lessonId: id);
      },
    ),
    GoRoute(
      path: AppRoutes.academyPractice,
      builder: (context, state) {
        final lessonId = state.uri.queryParameters['lessonId'] ?? 'html-1-1';
        return PracticeScreen(lessonId: lessonId);
      },
    ),
    GoRoute(
      path: AppRoutes.academyQuiz,
      builder: (context, state) {
        final lessonId = state.uri.queryParameters['lessonId'] ?? 'html-1-1';
        return QuizScreen(lessonId: lessonId);
      },
    ),
    GoRoute(
      path: AppRoutes.academyProgress,
      builder: (context, state) => const AcademyProgressScreen(),
    ),
  ],
);

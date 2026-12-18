import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/attendance/presentation/attendance_screen.dart';
import '../../features/homework/data/models/homework.dart';
import '../../features/homework/presentation/homework_screen.dart';
import '../../features/exams/presentation/exam_list_screen.dart';
import '../../features/exams/presentation/admit_card_screen.dart';
import '../../features/exams/presentation/report_card_view_screen.dart';
import '../../features/timetable/presentation/timetable_screen.dart';
import '../../features/notices/data/models/notice.dart';
import '../../features/notices/presentation/notice_screen.dart';
import '../../features/notices/presentation/events_screen.dart';
import '../../features/fees/presentation/fee_screen.dart';
import '../../features/fees/presentation/payment_history_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/profile/presentation/change_password_screen.dart';
import '../../features/transport/presentation/transport_screen.dart';
import '../../features/study_center/presentation/study_center_screen.dart';
import '../../features/syllabus/presentation/syllabus_screen.dart';
import '../../features/live_classes/presentation/live_classes_screen.dart';
import '../../features/online_exam/presentation/online_exam_list_screen.dart';
import '../../features/online_exam/presentation/active_exam_screen.dart';
import '../../features/online_exam/presentation/exam_result_screen.dart';
import '../../features/chatbot/presentation/chatbot_screen.dart';
import '../../shared/presentation/content_viewer_screen.dart';
import '../../shared/presentation/maintenance_screen.dart';
import '../storage/secure_storage_service.dart';
import '../auth/auth_notifier.dart';
import '../../features/communication_history/presentation/communication_history_screen.dart';
import '../../features/health/presentation/health_screen.dart';
import '../../features/cbc/presentation/cbc_screen.dart';
import '../../features/cbc/presentation/cbc_report_view_screen.dart';
import '../../features/assessment/presentation/assessment_screen.dart';
import '../../features/school_visits/presentation/school_visit_screen.dart';
import '../../features/school_visits/presentation/schedule_visit_screen.dart';
import '../../features/gallery/presentation/gallery_list_screen.dart';
import '../../features/gallery/presentation/gallery_details_screen.dart';
import '../../features/library/presentation/library_screen.dart';
import '../../features/calendar/presentation/calendar_screen.dart';
import '../../features/ptm/presentation/ptm_list_screen.dart';
import '../../features/ptm/presentation/ptm_detail_screen.dart';
import '../../features/digital_evaluation/presentation/osm_list_screen.dart';
import '../../features/lesson_planner/presentation/lesson_plan_list_screen.dart';
import '../../features/lesson_planner/presentation/lesson_plan_detail_screen.dart';
import '../../features/lesson_planner/data/models/lesson_plan.dart';
import '../../features/classwork/presentation/classwork_screen.dart';
import '../../features/notifications/presentation/notification_screen.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    refreshListenable: AuthNotifier.instance,
    redirect: (context, state) async {
      // The splash screen shows the branded launch animation and decides
      // where to navigate next, so let it render without interference.
      if (state.matchedLocation == '/splash') {
        return null;
      }

      final storage = SecureStorageService();
      final token = await storage.readToken();

      // Check if the user is currently on or trying to go to the login page
      final isLoggingIn = state.matchedLocation == '/login';

      // If there's no token and the user is not on the login page, redirect to login
      if (token == null && !isLoggingIn) {
        return '/login';
      }

      // If there is a token and the user is on the login page, redirect to dashboard
      if (token != null && isLoggingIn) {
        return '/dashboard';
      }

      // No redirection needed
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/maintenance',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return MaintenanceScreen(
            message: extra?['message'],
            schoolName: extra?['school_name'],
          );
        },
      ),
      // --- ALL AUTHENTICATED ROUTES ARE NOW NESTED UNDER DASHBOARD ---
      GoRoute(
        path: '/dashboard',
        builder: (context, state) => const DashboardScreen(),
        routes: [
          GoRoute(
            path: 'attendance', // Path is now relative, not '/attendance'
            builder: (context, state) => const AttendanceScreen(),
          ),
          GoRoute(
            path: 'homework',
            builder: (context, state) => const HomeworkScreen(),
            routes: [
              GoRoute(
                path: 'detail',
                builder: (context, state) {
                  final homework = state.extra as Homework?;
                  if (homework == null) return const Scaffold(body: Center(child: Text('Homework not found.')));
                  return HomeworkDetailScreen(homework: homework);
                },
              ),
            ],
          ),
          GoRoute(
            path: 'exams',
            builder: (context, state) => const ExamListScreen(),
            routes: [
              GoRoute(
                path: 'report-card/:id',
                builder: (context, state) {
                  final id = int.parse(state.pathParameters['id']!);
                  return ReportCardViewScreen(setupId: id);
                },
              ),
              GoRoute(
                path: 'admit-card/:id',
                builder: (context, state) {
                  final id = int.parse(state.pathParameters['id']!);
                  return AdmitCardScreen(examId: id);
                },
              ),
            ],
          ),
          GoRoute(
            path: 'timetable',
            builder: (context, state) => const TimetableScreen(),
          ),
          GoRoute(
            path: 'notices',
            builder: (context, state) => const NoticeScreen(),
            routes: [
              GoRoute(
                path: 'detail',
                builder: (context, state) {
                  final notice = state.extra as Notice?;
                  if (notice == null) return const Scaffold(body: Center(child: Text('Notice not found.')));
                  return NoticeDetailScreen(notice: notice);
                },
              ),
            ],
          ),
          GoRoute(
            path: 'events',
            builder: (context, state) => const EventsScreen(),
          ),
          GoRoute(
            path: 'notifications',
            builder: (context, state) => const NotificationScreen(),
          ),
GoRoute(
  path: 'fees',
  builder: (context, state) => const FeeScreen(),
  routes: [ // ✅ Add this sub-route
    GoRoute(
      path: 'history',
      builder: (context, state) => const PaymentHistoryScreen(),
    ),
  ]
),
          GoRoute(
            path: 'profile',
            builder: (context, state) => const ProfileScreen(),
            routes: [
              GoRoute(
                path: 'change-password',
                builder: (context, state) => const ChangePasswordScreen(),
              ),
            ],
          ),
          GoRoute(
            path: 'transport',
            builder: (context, state) => const TransportScreen(),
          ),
          GoRoute(
            path: 'syllabus',
            builder: (context, state) => const SyllabusScreen(),
          ),
          GoRoute(
            path: 'live-classes',
            builder: (context, state) => const LiveClassesScreen(),
          ),
          GoRoute(
            path: 'cbc',
            builder: (context, state) => const CbcScreen(),
            routes: [
              GoRoute(
                path: 'report-card',
                builder: (context, state) => const CbcReportViewScreen(),
              ),
            ],
          ),
          GoRoute(
            path: 'assessment',
            builder: (context, state) => const AssessmentScreen(),
          ),
          GoRoute(
            path: 'communication-history',
            builder: (context, state) => const CommunicationHistoryScreen(),
          ),
          GoRoute(
            path: 'sms-history',
            builder: (context, state) => const SingleChannelHistoryScreen(channel: 'sms', title: 'SMS History'),
          ),
          GoRoute(
            path: 'whatsapp-history',
            builder: (context, state) => const SingleChannelHistoryScreen(channel: 'whatsapp', title: 'WhatsApp History'),
          ),
          GoRoute(
            path: 'email-history',
            builder: (context, state) => const SingleChannelHistoryScreen(channel: 'mail', title: 'Email History'),
          ),
          GoRoute(
            path: 'health',
            builder: (context, state) => const HealthScreen(),
          ),
          GoRoute(
            path: 'school-visits',
            builder: (context, state) => const SchoolVisitScreen(),
            routes: [
              GoRoute(
                path: 'schedule',
                builder: (context, state) => const ScheduleVisitScreen(),
              ),
            ],
          ),
          GoRoute(
            path: 'gallery',
            builder: (context, state) => const GalleryListScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) {
                  final id = int.parse(state.pathParameters['id']!);
                  return GalleryDetailsScreen(albumId: id);
                },
              ),
            ],
          ),
          GoRoute(
            path: 'library',
            builder: (context, state) => const LibraryScreen(),
          ),
          GoRoute(
            path: 'calendar',
            builder: (context, state) => const CalendarScreen(),
          ),
          GoRoute(
            path: 'evaluated-sheets',
            builder: (context, state) => const OsmListScreen(),
          ),
          GoRoute(
            path: 'lesson-plans',
            builder: (context, state) => const LessonPlanListScreen(),
            routes: [
              GoRoute(
                path: 'detail',
                builder: (context, state) {
                  final plan = state.extra as LessonPlanItem?;
                  if (plan == null) {
                    return const Scaffold(body: Center(child: Text('Lesson plan not found.')));
                  }
                  return LessonPlanDetailScreen(plan: plan);
                },
              ),
            ],
          ),
          GoRoute(
            path: 'ptm',
            builder: (context, state) => const PtmListScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) {
                  final id = int.tryParse(state.pathParameters['id'] ?? '');
                  if (id == null) {
                    return const Scaffold(body: Center(child: Text('Invalid meeting.')));
                  }
                  return PtmDetailScreen(meetingId: id);
                },
              ),
            ],
          ),
          GoRoute(
            path: 'study-center',
            builder: (context, state) => const StudyCenterScreen(),
          ),
          GoRoute(
            path: 'classwork',
            builder: (context, state) => const ClassworkScreen(),
          ),
          GoRoute(
            path: 'online-exams',
            builder: (context, state) => const OnlineExamListScreen(),
            routes: [
              GoRoute(
                path: 'take/:examId',
                builder: (context, state) {
                  final examId = int.tryParse(state.pathParameters['examId'] ?? '');
                  if (examId == null) return const Text('Invalid Exam ID');
                  return ActiveExamScreen(examId: examId);
                },
              ),
              GoRoute(
                path: 'result/:attemptId',
                builder: (context, state) {
                  final attemptId = int.tryParse(state.pathParameters['attemptId'] ?? '');
                  if (attemptId == null) return const Text('Invalid Attempt ID');
                  return ExamResultScreen(attemptId: attemptId);
                },
              ),
            ],
          ),
          GoRoute(
            path: 'chatbot',
            builder: (context, state) => const ChatbotScreen(),
          ),
          GoRoute(
            path: 'content-viewer',
            builder: (context, state) {
              final extra = state.extra as Map<String, String>?;
              return ContentViewerScreen(
                title: extra?['title'] ?? 'Viewer',
                content: extra?['content'] ?? '',
                type: extra?['type'] ?? 'link',
              );
            },
          ),
        ],
      ),
    ],
    // A routing miss is almost always a transient auth transition — e.g. the
    // deep route being torn down on logout while the async redirect resolves.
    // Instead of flashing GoRouter's default "page not found" screen, show a
    // calm loader and re-resolve through the auth guard: heading to /login
    // self-corrects to /dashboard for a still-logged-in user (the redirect
    // sends token-present users away from /login).
    errorBuilder: (context, state) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go('/login');
      });
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    },
    initialLocation: '/splash',
  );
}
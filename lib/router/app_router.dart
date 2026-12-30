import 'package:go_router/go_router.dart';
import '../models/order.dart';
import '../screens/attendance/attendance_screen.dart';
import '../screens/auth/splash_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/doctor/doctor_screen.dart';
import '../screens/doctor/doctor_detail_screen.dart';
import '../screens/doctor/add_edit_doctor_screen.dart';
import '../screens/appointment/my_appointment_screen.dart';
import '../screens/appointment/schedule_edit_appointment_screen.dart';
import '../screens/chemist_shop/my_chemist_shop_screen.dart';
import '../screens/chemist_shop/chemist_shop_detail_screen.dart';
import '../screens/chemist_shop/add_edit_chemist_shop_screen.dart';
import '../screens/distributor/my_distributor_screen.dart';
import '../screens/distributor/distributor_detail_screen.dart';
import '../screens/order/edit_order_screen.dart';
import '../screens/order/my_order_screen.dart';
import '../screens/order/create_order_screen.dart';
import '../screens/gift/gift_screen.dart';
import '../screens/gift/send_edit_gift_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/profile/update_profile_screen.dart';
import '../screens/about_us/about_us_screen.dart';
import '../screens/notification/notification_screen.dart';
import '../screens/month_plan/month_plan_screen.dart';
import '../screens/visual_ads/visual_ads_screen.dart';
import '../models/doctor.dart';
import '../models/chemist_shop.dart';
import '../models/team.dart';
import '../screens/team/my_team_screen.dart';
import '../screens/team/team_member_details_screen.dart';
import 'package:material_ui/material_ui.dart';

class AppRouter {
  static const String splash = '/';
  static const String login = '/login';
  static const String home = '/home';
  static const String doctor = '/mr/doctor';
  static const String appointments = '/mr/appointments';
  static const String orders = '/mr/orders';
  static const String chemist = '/mr/chemist';
  static const String distributor = '/mr/distributor';
  static const String gifts = '/gifts';
  static const String profile = '/profile';
  static const String aboutUs = '/about-us';
  static const String notifications = '/notifications';
  static const String monthPlan = '/month-plan';
  static const String visualAds = '/visual-ads';
  static const String attendance = '/attendance';

  static final GoRouter router = GoRouter(
    initialLocation: splash,
    routes: [
      GoRoute(
        path: splash,
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: login,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: home,
        name: 'home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: doctor,
        name: 'doctor',
        builder: (context, state) => const MyDoctorScreen(),
        routes: [
          GoRoute(
            path: 'add',
            name: 'doctorAdd',
            builder: (context, state) => const AddEditDoctorScreen(),
          ),
          GoRoute(
            path: ':id',
            name: 'doctorDetail',
            builder: (context, state) {
              final doctorId = state.pathParameters['id']!;
              return DoctorDetailScreen(doctorId: doctorId);
            },
          ),
          GoRoute(
            path: 'edit/:id',
            name: 'doctorEdit',
            builder: (context, state) {
              final doctorId = state.pathParameters['id']!;
              final extra = state.extra;

              Doctor? doctor;
              if (extra is Doctor) {
                doctor = extra;
              } else if (extra is Map<String, dynamic>) {
                doctor = Doctor.fromJson(extra);
              }

              if (doctor == null || doctor.id != doctorId) {
                return const Scaffold(
                  body: Center(
                    child: Text(
                      'Could not load doctor. Go back and open the doctor again.',
                    ),
                  ),
                );
              }

              return AddEditDoctorScreen(doctor: doctor);
            },
          ),
        ],
      ),
      GoRoute(
        path: appointments,
        name: 'appointments',
        builder: (context, state) => const MyAppointmentScreen(),
        routes: [
          GoRoute(
            path: 'schedule',
            name: 'appointmentSchedule',
            builder: (context, state) {
              final doctorId = state.uri.queryParameters['doctorId'];
              return ScheduleEditAppointmentScreen(initialDoctorId: doctorId);
            },
          ),
          GoRoute(
            path: 'edit/:id',
            name: 'appointmentEdit',
            builder: (context, state) {
              final appointmentId = state.pathParameters['id']!;
              return ScheduleEditAppointmentScreen(
                appointmentId: appointmentId,
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: orders,
        name: 'orders',
        builder: (context, state) => const OrderScreen(),
        routes: [
          GoRoute(
            path: 'create',
            name: 'orderCreate',
            builder: (context, state) => const CreateNewOrderScreen(),
          ),
          GoRoute(
            path: 'edit/:id',
            name: 'orderEdit',
            builder: (context, state) {
              final orderId = state.pathParameters['id']!;
              final extra = state.extra;

              Order? order;

              if (extra is Order) {
                order = extra;
              } else if (extra is Map<String, dynamic>) {
                order = Order.fromJson(extra);
              }

              if (order == null || order.id != orderId) {
                return const Scaffold(
                  body: Center(
                    child: Text(
                      'Could not load order. Go back and open the order again.',
                    ),
                  ),
                );
              }

              return EditOrderScreen(order: order);
            },
          ),
        ],
      ),
      GoRoute(
        path: chemist,
        name: 'chemist',
        builder: (context, state) => const MyChemistShopScreen(),
        routes: [
          GoRoute(
            path: 'add',
            name: 'chemistAdd',
            builder: (context, state) => const AddEditChemistShopScreen(),
          ),
          GoRoute(
            path: ':id',
            name: 'chemistDetail',
            builder: (context, state) {
              final shopId = state.pathParameters['id']!;
              return ChemistShopDetailScreen(shopId: shopId);
            },
          ),
          GoRoute(
            path: 'edit/:id',
            name: 'chemistEdit',
            builder: (context, state) {
              final shopId = state.pathParameters['id']!;
              final extra = state.extra;

              ChemistShop? shop;

              if (extra is ChemistShop) {
                shop = extra;
              } else if (extra is Map<String, dynamic>) {
                shop = ChemistShop.fromJson(extra);
              }

              if (shop == null || shop.id.toString() != shopId) {
                return const Scaffold(
                  body: Center(
                    child: Text(
                      'Could not load chemist shop. Go back and open the shop again.',
                    ),
                  ),
                );
              }

              return AddEditChemistShopScreen(shop: shop);
            },
          ),
        ],
      ),
      GoRoute(
        path: distributor,
        name: 'distributor',
        builder: (context, state) => const DistributorScreen(),
        routes: [
          GoRoute(
            path: ':id',
            name: 'distributorDetail',
            builder: (context, state) {
              final distributorId = state.pathParameters['id']!;
              return DistributorDetailScreen(distributorId: distributorId);
            },
          ),
        ],
      ),
      GoRoute(
        path: profile,
        name: 'profile',
        builder: (context, state) => const ProfileScreen(),
        routes: [
          GoRoute(
            path: 'update',
            name: 'profileUpdate',
            builder: (context, state) => const UpdateProfileScreen(),
          ),
        ],
      ),
      GoRoute(
        path: aboutUs,
        name: 'aboutUs',
        builder: (context, state) => const AboutUsScreen(),
      ),
      GoRoute(
        path: notifications,
        name: 'notifications',
        builder: (context, state) => const NotificationScreen(),
      ),
      GoRoute(
        path: gifts,
        name: 'gifts',
        builder: (context, state) => const GiftScreen(),
        routes: [
          GoRoute(
            path: 'send',
            name: 'giftSend',
            builder: (context, state) => const SendEditGiftScreen(),
          ),
          GoRoute(
            path: 'edit/:id',
            name: 'giftEdit',
            builder: (context, state) {
              final giftId = state.pathParameters['id'];
              return SendEditGiftScreen(giftId: giftId);
            },
          ),
        ],
      ),
      GoRoute(
        path: monthPlan,
        name: 'monthPlan',
        builder: (context, state) => const MonthPlanScreen(),
      ),
      GoRoute(
        path: visualAds,
        name: 'visualAds',
        builder: (context, state) {
          final adIdsParam = state.uri.queryParameters['adIds'];
          Set<String>? onlyAdIds;
          if (adIdsParam != null && adIdsParam.isNotEmpty) {
            onlyAdIds = adIdsParam.split(',').toSet();
          }
          return VisualAdsScreen(onlyAdIds: onlyAdIds);
        },
      ),
      GoRoute(
        path: attendance,
        name: 'attendance',
        builder: (context, state) => const AttendanceScreen(),
      ),
      GoRoute(
        path: '/mr/team',
        name: 'myTeam',
        builder: (context, state) {
          // You may need to pass mrId from auth/provider
          final mrId = state.uri.queryParameters['mrId'] ?? '';
          return MyTeamScreen(mrId: mrId);
        },
        routes: [
          GoRoute(
            path: 'members',
            name: 'teamMembers',
            builder: (context, state) {
              // You may need to pass team members via state.extra
              final members = state.extra as List<TeamMember>? ?? [];
              return TeamMemberDetailsScreen(members: members);
            },
          ),
        ],
      ),
    ],
  );
}

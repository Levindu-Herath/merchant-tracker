import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/data/auth_remote_data_source.dart';
import '../../features/auth/data/auth_repository_impl.dart';
import '../../features/auth/domain/auth_repository.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/cubit/forgot_password_cubit.dart';
import '../../features/dashboard/data/dashboard_remote_data_source.dart';
import '../../features/dashboard/data/dashboard_repository_impl.dart';
import '../../features/dashboard/domain/dashboard_repository.dart';
import '../../features/dashboard/presentation/cubit/dashboard_cubit.dart';
import '../../features/dashboard/presentation/cubit/status_stats_cubit.dart';
import '../../features/notifications/data/notification_data_source.dart';
import '../../features/notifications/data/notification_repository_impl.dart';
import '../../features/notifications/data/push_messages.dart';
import '../../features/notifications/data/push_primer_store.dart';
import '../../features/notifications/data/push_token_registrar.dart';
import '../../features/notifications/domain/notification_repository.dart';
import '../../features/notifications/domain/push_primer.dart';
import '../../features/notifications/domain/push_registry.dart';
import '../../features/notifications/presentation/cubit/notifications_cubit.dart';
import '../../features/notifications/presentation/cubit/push_setup_cubit.dart';
import '../../features/notifications/presentation/cubit/unread_count_cubit.dart';
import '../../features/orders/data/export_data_source.dart';
import '../../features/orders/data/export_repository_impl.dart';
import '../../features/orders/data/order_live_data_source.dart';
import '../../features/orders/data/order_remote_data_source.dart';
import '../../features/orders/data/order_repository_impl.dart';
import '../../features/orders/data/orders_workbook.dart';
import '../../features/orders/domain/export_repository.dart';
import '../../features/orders/domain/order_repository.dart';
import '../../features/orders/presentation/bloc/order_list_bloc.dart';
import '../../features/orders/presentation/cubit/export_cubit.dart';
import '../../features/orders/presentation/cubit/exports_cubit.dart';
import '../../features/orders/presentation/cubit/invoice_history_cubit.dart';
import '../../features/orders/presentation/cubit/order_details_cubit.dart';
import '../../features/orders/presentation/cubit/order_history_cubit.dart';
import '../../features/orders/presentation/cubit/order_summary_cubit.dart';
import '../../features/remarks/data/remark_data_source.dart';
import '../../features/remarks/data/remark_repository_impl.dart';
import '../../features/remarks/domain/remark_repository.dart';
import '../../features/remarks/presentation/cubit/remarks_cubit.dart';
import '../../features/tracking/data/tracking_remote_data_source.dart';
import '../../features/tracking/data/tracking_repository_impl.dart';
import '../../features/tracking/domain/tracking_repository.dart';
import '../../features/tracking/presentation/cubit/tracking_cubit.dart';
import '../config/env.dart';
import '../error/result.dart';
import '../network/dio_client.dart';
import '../network/mock_response.dart';
import '../services/deep_links.dart';
import '../services/file_service.dart';
import '../services/notification_service.dart';
import '../services/remember_me_store.dart';
import '../services/system_settings.dart';

/// The app's service locator.
final GetIt getIt = GetIt.instance;

/// Registers every dependency. Call once, after Firebase is initialised.
///
/// Singletons: Firebase clients, Dio, data sources, repositories, services
/// and [AuthBloc] (the app-wide session). Screen Cubits are registered with
/// `registerFactory` as features arrive.
void configureDependencies() {
  getIt
    // Firebase
    ..registerLazySingleton<FirebaseAuth>(() => FirebaseAuth.instance)
    ..registerLazySingleton<FirebaseFirestore>(() => FirebaseFirestore.instance)
    ..registerLazySingleton<FirebaseMessaging>(() => FirebaseMessaging.instance)
    // Auth
    ..registerLazySingleton<AuthRemoteDataSource>(
      () => FirebaseAuthRemoteDataSource(
        getIt<FirebaseAuth>(),
        getIt<FirebaseFirestore>(),
      ),
    )
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(getIt<AuthRemoteDataSource>()),
    )
    ..registerLazySingleton<RememberMeStore>(
      () => RememberMeStore(SharedPreferencesAsync()),
    )
    ..registerLazySingleton<AuthBloc>(
      () => AuthBloc(
        repository: getIt<AuthRepository>(),
        rememberMe: getIt<RememberMeStore>(),
        push: getIt<PushRegistry>(),
      ),
    )
    ..registerFactory<ForgotPasswordCubit>(
      () => ForgotPasswordCubit(getIt<AuthRepository>()),
    )
    // Network
    ..registerLazySingleton<MockResponseSettings>(MockResponseSettings.new)
    ..registerLazySingleton<Dio>(
      () => createDio(
        baseUrl: Env.mockBaseUrl,
        tokenProvider: ({bool forceRefresh = false}) async {
          final result = await getIt<AuthRepository>().currentIdToken(
            forceRefresh: forceRefresh,
          );
          return switch (result) {
            Ok(:final value) => value,
            Err() => null,
          };
        },
        onSessionExpired: () {
          // A simulated 401 ends the session; clear it so the next login
          // is not sent straight back out.
          if (kDebugMode) {
            getIt<MockResponseSettings>().value = SimulatedResponse.none;
          }
          getIt<AuthBloc>().add(const SessionExpired());
        },
        mockResponses: kDebugMode ? getIt<MockResponseSettings>() : null,
      ),
    )
    // Dashboard
    ..registerLazySingleton<DashboardRemoteDataSource>(
      () => DioDashboardRemoteDataSource(getIt<Dio>()),
    )
    ..registerLazySingleton<DashboardRepository>(
      () => DashboardRepositoryImpl(getIt<DashboardRemoteDataSource>()),
    )
    ..registerFactory<DashboardCubit>(
      () => DashboardCubit(getIt<DashboardRepository>()),
    )
    ..registerFactory<StatusStatsCubit>(
      () => StatusStatsCubit(
        getIt<DashboardRepository>(),
        getIt<OrderRepository>(),
      ),
    )
    // Orders
    ..registerLazySingleton<OrderRemoteDataSource>(
      () => DioOrderRemoteDataSource(getIt<Dio>()),
    )
    ..registerLazySingleton<OrderLiveDataSource>(
      () => FirestoreOrderLiveDataSource(getIt<FirebaseFirestore>()),
    )
    ..registerLazySingleton<OrderRepository>(
      () => OrderRepositoryImpl(
        remote: getIt<OrderRemoteDataSource>(),
        live: getIt<OrderLiveDataSource>(),
      ),
    )
    ..registerFactory<OrderSummaryCubit>(
      () => OrderSummaryCubit(getIt<OrderRepository>()),
    )
    ..registerFactory<OrderListBloc>(
      () => OrderListBloc(getIt<OrderRepository>()),
    )
    ..registerFactory<OrderDetailsCubit>(
      () => OrderDetailsCubit(getIt<OrderRepository>()),
    )
    ..registerFactory<OrderHistoryCubit>(
      () => OrderHistoryCubit(getIt<OrderRepository>()),
    )
    ..registerFactory<InvoiceHistoryCubit>(
      () => InvoiceHistoryCubit(getIt<OrderRepository>()),
    )
    // Excel export
    ..registerLazySingleton<FileService>(DeviceFileService.new)
    ..registerLazySingleton<ExportDataSource>(
      () => FirestoreExportDataSource(getIt<FirebaseFirestore>()),
    )
    ..registerLazySingleton<ExportRepository>(
      () => ExportRepositoryImpl(getIt<ExportDataSource>()),
    )
    // The signed-in user's uid is the parameter: exports are backed up
    // under users/{uid}.
    ..registerFactoryParam<ExportCubit, String?, void>(
      (uid, _) => ExportCubit(
        orders: getIt<OrderRepository>(),
        exports: getIt<ExportRepository>(),
        files: getIt<FileService>(),
        buildWorkbook: OrdersWorkbook.build,
        uid: uid,
      ),
    )
    ..registerFactory<ExportsCubit>(
      () => ExportsCubit(getIt<ExportRepository>(), getIt<FileService>()),
    )
    // Remarks
    ..registerLazySingleton<RemarkDataSource>(
      () => FirestoreRemarkDataSource(getIt<FirebaseFirestore>()),
    )
    ..registerLazySingleton<RemarkRepository>(
      () => RemarkRepositoryImpl(getIt<RemarkDataSource>()),
    )
    ..registerFactory<RemarksCubit>(
      () => RemarksCubit(getIt<RemarkRepository>()),
    )
    // Tracking
    ..registerLazySingleton<TrackingRemoteDataSource>(
      () => DioTrackingRemoteDataSource(getIt<Dio>()),
    )
    ..registerLazySingleton<TrackingRepository>(
      () => TrackingRepositoryImpl(getIt<TrackingRemoteDataSource>()),
    )
    ..registerFactory<TrackingCubit>(
      () =>
          TrackingCubit(getIt<TrackingRepository>(), getIt<OrderRepository>()),
    )
    // Notifications
    ..registerLazySingleton<PushRegistry>(
      () => PushTokenRegistrar(
        getIt<FirebaseMessaging>(),
        getIt<FirebaseFirestore>(),
      ),
    )
    ..registerLazySingleton<PushPrimer>(
      () => PushPrimerStore(SharedPreferencesAsync()),
    )
    ..registerLazySingleton<NotificationDataSource>(
      () => FirestoreNotificationDataSource(getIt<FirebaseFirestore>()),
    )
    ..registerLazySingleton<NotificationRepository>(
      () => NotificationRepositoryImpl(getIt<NotificationDataSource>()),
    )
    ..registerLazySingleton<PushMessages>(
      () => PushMessages(
        onMessage: FirebaseMessaging.onMessage,
        onMessageOpenedApp: FirebaseMessaging.onMessageOpenedApp,
        initialMessage: getIt<FirebaseMessaging>().getInitialMessage,
        notifications: getIt<NotificationService>(),
        links: getIt<DeepLinks>(),
      ),
    )
    ..registerFactory<NotificationsCubit>(
      () => NotificationsCubit(
        getIt<NotificationRepository>(),
        getIt<PushRegistry>(),
        getIt<SystemSettings>(),
      ),
    )
    // App-wide, created once by App: the bell badge and push setup.
    ..registerFactory<UnreadCountCubit>(
      () => UnreadCountCubit(getIt<NotificationRepository>()),
    )
    ..registerFactory<PushSetupCubit>(
      () => PushSetupCubit(getIt<PushRegistry>(), getIt<PushPrimer>()),
    )
    // Services
    ..registerLazySingleton<NotificationService>(
      () => NotificationService(FlutterLocalNotificationsPlugin()),
    )
    ..registerLazySingleton<DeepLinks>(DeepLinks.new)
    ..registerLazySingleton<SystemSettings>(DeviceSystemSettings.new);
}

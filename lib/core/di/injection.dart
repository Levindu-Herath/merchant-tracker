import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get_it/get_it.dart';

import '../../app/session_cubit.dart';
import '../config/env.dart';
import '../network/dio_client.dart';
import '../services/notification_service.dart';

/// The app's service locator.
final GetIt getIt = GetIt.instance;

/// Registers every dependency. Call once, after Firebase is initialised.
///
/// Singletons: Firebase clients, Dio, services and the app-wide session.
/// Screen Cubits are registered with `registerFactory` as features arrive.
void configureDependencies() {
  getIt
    ..registerLazySingleton<FirebaseAuth>(() => FirebaseAuth.instance)
    ..registerLazySingleton<FirebaseFirestore>(() => FirebaseFirestore.instance)
    ..registerLazySingleton<FirebaseMessaging>(() => FirebaseMessaging.instance)
    ..registerLazySingleton<Dio>(
      () => createDio(
        baseUrl: Env.mockBaseUrl,
        tokenProvider: ({bool forceRefresh = false}) async =>
            getIt<FirebaseAuth>().currentUser?.getIdToken(forceRefresh),
      ),
    )
    ..registerLazySingleton<NotificationService>(
      () => NotificationService(FlutterLocalNotificationsPlugin()),
    )
    ..registerLazySingleton<SessionCubit>(SessionCubit.new);
}

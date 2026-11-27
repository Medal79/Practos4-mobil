import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cubit/catalog_cubit.dart';
import 'interceptors/network_interceptor.dart';
import 'services/animal_service.dart';
import 'widgets/animal_catalog.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  setupService();
  final cubit = getIt<CatalogCubit>();
  await cubit.initialize();
  runApp(BlocProvider(create: (_) => cubit, child: const FaunaApp()));
}

final getIt = GetIt.instance;

void setupService() {
  getIt.registerLazySingleton<ApiSession>(() => ApiSession());
  getIt.registerLazySingleton<NetworkInterceptor>(
    () => NetworkInterceptor(getIt<ApiSession>()),
  );
  getIt.registerLazySingleton<Dio>(() {
    final dio = Dio(
      BaseOptions(
        baseUrl: 'https://api.api-ninjas.com/v1',
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
        sendTimeout: const Duration(seconds: 15),
        headers: {'Accept': 'application/json'},
      ),
    );
    dio.interceptors.add(getIt<NetworkInterceptor>());
    dio.interceptors.add(
      PrettyDioLogger(
        requestHeader: false,
        requestBody: false,
        responseHeader: false,
        responseBody: true,
        error: true,
        compact: true,
        enabled: kDebugMode,
      ),
    );
    return dio;
  }, dispose: (dio) => dio.close(force: true));
  getIt.registerLazySingleton<AnimalService>(() => AnimalService(getIt<Dio>()));
  getIt.registerLazySingleton<SharedPreferencesAsync>(
    () => SharedPreferencesAsync(),
  );
  getIt.registerLazySingleton<CatalogStorage>(
    () => PreferencesCatalogStorage(getIt<SharedPreferencesAsync>()),
  );
  getIt.registerFactory<CatalogCubit>(
    () => CatalogCubit(
      getIt<AnimalService>(),
      getIt<CatalogStorage>(),
      getIt<ApiSession>(),
    ),
  );
}

class FaunaApp extends StatelessWidget {
  const FaunaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Мир животных',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF176B51),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F8F4),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
      home: const CatalogPage(),
    );
  }
}

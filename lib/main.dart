import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

import 'interceptors/logging_interceptor.dart';
import 'services/cat_service.dart';
import 'widgets/cat_list.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  setupService();
  runApp(const CatApp());
}

void setupService() {
  GetIt.instance.registerLazySingleton<Dio>(
    () =>
        Dio(
            BaseOptions(
              baseUrl: 'https://api.api-ninjas.com/v1/',
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 15),
            ),
          )
          ..interceptors.addAll([
            LoggingInterceptor(const String.fromEnvironment('API_NINJAS_KEY')),
            PrettyDioLogger(
              requestHeader: false,
              requestBody: false,
              responseBody: true,
              enabled: kDebugMode,
            ),
          ]),
  );
  GetIt.instance.registerLazySingleton<CatService>(() => CatService());
}

class CatApp extends StatelessWidget {
  const CatApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Кошачья тетрадка',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF657656)),
      scaffoldBackgroundColor: const Color(0xFFFAF8F3),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
    ),
    home: const Scaffold(body: SafeArea(child: CatList())),
  );
}

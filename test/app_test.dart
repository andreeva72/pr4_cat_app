import 'dart:typed_data';

import 'package:cat_app/interceptors/logging_interceptor.dart';
import 'package:cat_app/main.dart';
import 'package:cat_app/services/cat_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

class TestAdapter implements HttpClientAdapter {
  RequestOptions? request;
  int status = 200;
  String body =
      '[{"name":"Siberian","origin":"Russia","playfulness":5},'
      '{"name":"Persian","origin":"Iran","playfulness":2}]';
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    return ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late TestAdapter adapter;
  setUp(() {
    adapter = TestAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://api.api-ninjas.com/v1/'));
    dio.httpClientAdapter = adapter;
    dio.interceptors.add(LoggingInterceptor('test-key'));
    GetIt.instance.registerSingleton<Dio>(dio);
    GetIt.instance.registerSingleton<CatService>(CatService());
  });
  tearDown(() async => GetIt.instance.reset());

  test('Токен и путь запроса проходят через Dio', () async {
    final cats = await CatService().fetchCats(' Siberian ');
    expect(cats.length, 2);
    expect(
      adapter.request!.uri.toString(),
      'https://api.api-ninjas.com/v1/cats?name=Siberian',
    );
    expect(adapter.request!.headers['X-Api-Key'], 'test-key');
  });
  test('Пустой ключ не отправляется в сеть', () async {
    final dio = GetIt.instance<Dio>();
    dio.interceptors.clear();
    dio.interceptors.add(LoggingInterceptor(''));
    await expectLater(
      CatService().fetchCats('Siberian'),
      throwsA(isA<CatException>()),
    );
    expect(adapter.request, isNull);
  });
  test('Ошибки доступа и лимита отличаются от пустого ответа', () async {
    for (final status in [401, 403, 429, 500]) {
      adapter.status = status;
      adapter.body = '{}';
      await expectLater(
        CatService().fetchCats('Siberian'),
        throwsA(isA<CatException>()),
      );
    }
    adapter.status = 200;
    adapter.body = '[]';
    expect(await CatService().fetchCats('Unknown'), isEmpty);
  });
  testWidgets('Поиск, фильтрация, подробности и избранное', (tester) async {
    tester.view.resetPhysicalSize();
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const CatApp());
    await tester.pumpAndSettle();
    expect(find.text('Persian'), findsOneWidget);
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(find.text('Persian'), findsNothing);
    await tester.tap(find.byTooltip('В избранное'));
    await tester.pumpAndSettle();
    expect(find.text('3. Мои любимые (1)'), findsOneWidget);
    await tester.tap(find.text('Siberian').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Игривость: 5 / 5'), findsWidgets);
    await tester.enterText(find.byType(TextField), 'Unknown');
    adapter.body = '[]';
    await tester.tap(find.text('Найти'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ничего не найдено.'), findsOneWidget);
    expect(find.text('3. Мои любимые (1)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Узкий экран не переполняется', (tester) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const CatApp());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets('Запуск без ключа и ввод ключа в приложении', (tester) async {
    final interceptor = GetIt.instance<Dio>().interceptors
        .whereType<LoggingInterceptor>()
        .single;
    interceptor.token = '';
    await tester.pumpWidget(const CatApp());
    await tester.pumpAndSettle();
    expect(adapter.request, isNull);
    await tester.tap(find.text('Ключ API'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Ваш API-ключ'),
      'new-test-key',
    );
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(adapter.request!.headers['X-Api-Key'], 'new-test-key');
    expect(tester.takeException(), isNull);
  });
}

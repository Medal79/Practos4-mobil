import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fauna_guide/cubit/catalog_cubit.dart';
import 'package:fauna_guide/services/animal_service.dart';
import 'package:fauna_guide/main.dart';
import 'package:fauna_guide/interceptors/network_interceptor.dart';

import 'support.dart';

void main() {
  testWidgets(
    'Phone flow: configure key, search, open details, save favorite',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final adapter = RecordingAdapter();
      final session = ApiSession()..setKey('');
      final dio = Dio()..httpClientAdapter = adapter;
      dio.interceptors.add(NetworkInterceptor(session));
      final cubit = CatalogCubit(AnimalService(dio), MemoryStorage(), session);
      await cubit.initialize();
      await tester.pumpWidget(
        BlocProvider(create: (_) => cubit, child: const FaunaApp()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ввести API-ключ'), findsOneWidget);
      await tester.tap(find.text('Ввести API-ключ'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'test-key');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Подключить'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'fox');
      await tester.tap(find.text('Найти животных'));
      await tester.pumpAndSettle();
      expect(adapter.lastRequest!.headers['X-Api-Key'], 'test-key');

      await tester.ensureVisible(find.text('Red Fox').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Red Fox').first);
      await tester.pumpAndSettle();
      expect(find.text('Особенности вида'), findsOneWidget);
      await tester.tap(find.byTooltip('В избранное').first);
      await tester.pumpAndSettle();
      expect(cubit.state.favorites.single.name, 'Red Fox');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Избранное'));
      await tester.pumpAndSettle();
      expect(find.text('Твоя коллекция'), findsOneWidget);
      expect(find.text('Red Fox'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      dio.close(force: true);
    },
  );
}

// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:vegetable_product_delivery_app/src/configs/injector/injector_conf.dart';
import 'package:vegetable_product_delivery_app/src/routes/app_route_conf.dart';

void main() {
  setUpAll(() async {
    await GetIt.I.reset();
    configureDepedencies();
  });

  tearDownAll(() async {
    await GetIt.I.reset();
  });

  test('AppRouteConf is registered during dependency configuration', () {
    expect(GetIt.I.isRegistered<AppRouteConf>(), isTrue);
    expect(GetIt.I<AppRouteConf>().router, isNotNull);
  });
}

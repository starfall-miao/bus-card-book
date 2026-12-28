import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bus_card_book/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('首页渲染并可展开分组', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1400, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({
      'busData_v9': jsonEncode([
        {
          'id': '1',
          'idCode': 'A1234',
          'plate': '粤A12345',
          'route': '101路',
          'model': '测试车型',
          'company': '广州巴士集团有限公司',
          'region': '广州',
          'remark': '',
          'status': '未拍',
          'adInfo': '',
        },
      ]),
    });

    await tester.pumpWidget(const BusCardBookApp());
    await tester.pumpAndSettle();

    expect(find.text('总数 1'), findsOneWidget);
    expect(find.text('展开全部'), findsOneWidget);

    await tester.tap(find.text('展开全部'));
    await tester.pumpAndSettle();

    expect(find.text('粤A12345'), findsOneWidget);
    expect(find.text('101路'), findsWidgets);
  });
}

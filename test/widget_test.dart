// Flutter 阅读器 App 的基本测试

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:read_app/app.dart';

void main() {
  testWidgets('App 启动测试', (WidgetTester tester) async {
    // 构建应用并触发一帧
    await tester.pumpWidget(const MyApp());

    // 验证书架页标题存在
    expect(find.text('我的书架'), findsOneWidget);
    
    // 验证至少有一本示例书籍显示
    expect(find.text('三体'), findsOneWidget);
  });
}

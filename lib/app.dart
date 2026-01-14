import 'package:flutter/material.dart';
import 'routes.dart';

/// 主应用组件
/// 这是整个应用的根组件
class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // 应用标题（在任务管理器中显示）
      title: 'Flutter 阅读器',
      
      // 主题配置 - 使用浅色主题
      theme: ThemeData(
        // 使用浅色模式
        brightness: Brightness.light,
        // 主色调 - 蓝色
        primarySwatch: Colors.blue,
        // 使用 Material 3 设计规范
        useMaterial3: true,
      ),
      
      // 初始路由 - 启动时显示书架页
      initialRoute: routeBookshelf,
      
      // 路由生成器 - 使用 routes.dart 中定义的路由
      onGenerateRoute: onGenerateRoute,
      
      // 关闭右上角的 DEBUG 标签（在发布版本中）
      debugShowCheckedModeBanner: false,
    );
  }
}

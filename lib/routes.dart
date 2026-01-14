import 'package:flutter/material.dart';
import 'models/book.dart';
import 'pages/bookshelf_page.dart';
import 'pages/reader_page.dart';

/// 路由名称常量
/// 使用常量可以避免拼写错误
const String routeBookshelf = '/bookshelf';
const String routeReader = '/reader';

/// 路由生成器函数
/// 
/// 这个函数会在每次导航时被调用
/// 根据路由名称返回对应的页面
Route<dynamic> onGenerateRoute(RouteSettings settings) {
  switch (settings.name) {
    // 书架页面路由
    case routeBookshelf:
      return MaterialPageRoute(
        builder: (context) => const BookshelfPage(),
      );
    
    // 阅读页面路由
    case routeReader:
      // 从 arguments 中获取传递的 Book 对象
      final book = settings.arguments as Book;
      return MaterialPageRoute(
        builder: (context) => ReaderPage(book: book),
      );
    
    // 默认路由 - 如果没有匹配的路由，返回书架页
    default:
      return MaterialPageRoute(
        builder: (context) => const BookshelfPage(),
      );
  }
}

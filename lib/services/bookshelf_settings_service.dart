import 'package:shared_preferences/shared_preferences.dart';

/// 书架排序模式枚举
enum BookshelfSortMode {
  /// 按最近阅读时间排序（最新的在前）
  recentRead,
  
  /// 按书名字典序排序
  title,
  
  /// 按添加时间排序（最新的在前）
  addedTime,
}

/// 书架设置服务
/// 
/// 负责持久化书架的显示设置（如排序模式）
class BookshelfSettingsService {
  /// 存储键 - 排序模式
  static const String _keySortMode = 'bookshelf_sort_mode';

  /// 加载排序模式
  /// 
  /// 返回：保存的排序模式，默认为 recentRead
  static Future<BookshelfSortMode> loadSortMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final modeString = prefs.getString(_keySortMode);

      if (modeString == null) {
        print('[BookshelfSettings] 未找到排序模式，使用默认值: recentRead');
        return BookshelfSortMode.recentRead;
      }

      // 解析枚举
      final mode = BookshelfSortMode.values.firstWhere(
        (e) => e.name == modeString,
        orElse: () => BookshelfSortMode.recentRead,
      );

      print('[BookshelfSettings] ✓ 加载排序模式: ${mode.name}');
      return mode;
    } catch (e) {
      print('[BookshelfSettings] 加载排序模式失败: $e');
      return BookshelfSortMode.recentRead;
    }
  }

  /// 保存排序模式
  /// 
  /// 参数：
  /// - [mode]: 要保存的排序模式
  static Future<void> saveSortMode(BookshelfSortMode mode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keySortMode, mode.name);
      print('[BookshelfSettings] ✓ 保存排序模式: ${mode.name}');
    } catch (e) {
      print('[BookshelfSettings] ✗ 保存排序模式失败: $e');
    }
  }
}

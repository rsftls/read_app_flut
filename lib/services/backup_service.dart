import 'dart:convert';
import '../models/app_backup.dart';
import '../models/book.dart';
import '../models/bookmark.dart';
import '../models/reading_progress.dart';
import '../models/reader_settings.dart';
import '../services/book_service.dart';
import '../services/bookmark_service.dart';
import '../services/bookshelf_settings_service.dart';
import '../services/reader_settings_service.dart';
import '../services/reading_progress_service.dart';

/// 备份服务
/// 
/// 负责导出和导入应用数据
class BackupService {
  /// 构建完整的备份数据
  /// 
  /// 从各个服务收集数据并组装成 AppBackup 对象
  static Future<AppBackup> buildBackup() async {
    print('[BackupService] 开始构建备份数据...');

    // 1. 加载所有书籍
    final books = await BookService.loadBooks();
    print('[BackupService] 加载书籍: ${books.length} 本');

    // 2. 加载每本书的阅读进度
    final progressMap = <String, ReadingProgress>{};
    for (final book in books) {
      final progress = await ReadingProgressService.loadProgress(book.id);
      if (progress != null) {
        progressMap[book.id] = progress;
      }
    }
    print('[BackupService] 加载阅读进度: ${progressMap.length} 条');

    // 3. 加载每本书的书签
    final bookmarksMap = <String, List<Bookmark>>{};
    for (final book in books) {
      final bookmarks = await BookmarkService.loadBookmarks(book.id);
      if (bookmarks.isNotEmpty) {
        bookmarksMap[book.id] = bookmarks;
      }
    }
    final totalBookmarks = bookmarksMap.values.fold<int>(
      0,
      (sum, list) => sum + list.length,
    );
    print('[BackupService] 加载书签: $totalBookmarks 个');

    // 4. 加载阅读设置
    final readerSettings = await ReaderSettingsService.loadSettings();
    print('[BackupService] 加载阅读设置: ${readerSettings.theme.name}');

    // 5. 加载书架排序模式
    final sortMode = await BookshelfSettingsService.loadSortMode();
    print('[BackupService] 加载排序模式: ${sortMode.name}');

    // 6. 组装备份数据
    final backup = AppBackup(
      version: 1,
      exportedAt: DateTime.now(),
      books: books,
      readingProgress: progressMap,
      bookmarks: bookmarksMap,
      readerSettings: readerSettings,
      sortMode: sortMode,
    );

    print('[BackupService] ✓ 备份数据构建完成');
    return backup;
  }

  /// 导出备份数据为 JSON 字符串
  /// 
  /// 返回格式化的 JSON 字符串
  static Future<String> exportBackupAsJson() async {
    print('[BackupService] 开始导出 JSON...');

    // 构建备份数据
    final backup = await buildBackup();

    // 序列化为 JSON 字符串（格式化输出，便于阅读）
    final jsonMap = backup.toJson();
    final jsonString = const JsonEncoder.withIndent('  ').convert(jsonMap);

    print('[BackupService] ✓ JSON 导出完成，大小: ${jsonString.length} 字符');
    return jsonString;
  }

  /// 从 JSON 字符串导入备份数据（预留用于将来）
  /// 
  /// 注意：本次迭代不实现导入逻辑，仅提供解析功能
  static AppBackup importBackupFromJson(String jsonString) {
    print('[BackupService] 解析 JSON 备份数据...');

    final jsonMap = jsonDecode(jsonString) as Map<String, dynamic>;
    final backup = AppBackup.fromJson(jsonMap);

    print('[BackupService] ✓ JSON 解析完成');
    return backup;
  }

  /// 尝试解析备份 JSON
  /// 
  /// 返回：成功则返回 AppBackup 对象，失败则返回 null
  static AppBackup? tryParseBackup(String jsonString) {
    try {
      print('[BackupService] 尝试解析备份 JSON...');

      if (jsonString.trim().isEmpty) {
        print('[BackupService] ✗ JSON 字符串为空');
        return null;
      }

      final jsonMap = jsonDecode(jsonString) as Map<String, dynamic>;
      final backup = AppBackup.fromJson(jsonMap);

      // 检查版本号是否支持
      if (backup.version != 1) {
        print('[BackupService] ✗ 不支持的备份版本: ${backup.version}');
        return null;
      }

      print('[BackupService] ✓ 解析成功: ${backup.books.length} 本书');
      return backup;
    } catch (e) {
      print('[BackupService] ✗ 解析失败: $e');
      return null;
    }
  }

  /// 恢复备份数据
  /// 
  /// 将备份数据写入本地存储，覆盖当前数据
  static Future<void> restoreBackup(AppBackup backup) async {
    print('[BackupService] 开始恢复备份数据...');

    try {
      // 1. 恢复书架（Book 列表）
      print('[BackupService] 恢复书架: ${backup.books.length} 本书');
      await BookService.saveBooks(backup.books);

      // 2. 恢复阅读进度
      print('[BackupService] 恢复阅读进度: ${backup.readingProgress.length} 条');
      for (final entry in backup.readingProgress.entries) {
        await ReadingProgressService.saveProgress(entry.value);
      }

      // 3. 恢复书签
      final totalBookmarks = backup.bookmarks.values.fold<int>(
        0,
        (sum, list) => sum + list.length,
      );
      print('[BackupService] 恢复书签: $totalBookmarks 个');
      for (final entry in backup.bookmarks.entries) {
        final bookId = entry.key;
        final bookmarks = entry.value;

        // 先清空该书的旧书签
        await BookmarkService.clearBookmarks(bookId);

        // 逐个添加新书签
        for (final bookmark in bookmarks) {
          await BookmarkService.addBookmark(bookmark);
        }
      }

      // 4. 恢复阅读设置
      print('[BackupService] 恢复阅读设置: ${backup.readerSettings.theme.name}');
      await ReaderSettingsService.saveSettings(backup.readerSettings);

      // 5. 恢复书架排序模式
      if (backup.sortMode != null) {
        print('[BackupService] 恢复排序模式: ${backup.sortMode!.name}');
        await BookshelfSettingsService.saveSortMode(backup.sortMode!);
      }

      print('[BackupService] ✓ 备份数据恢复完成');
    } catch (e) {
      print('[BackupService] ✗ 恢复失败: $e');
      rethrow; // 重新抛出异常，让调用方知道失败了
    }
  }

  /// 获取备份数据的统计信息
  /// 
  /// 用于显示给用户
  static Future<Map<String, dynamic>> getBackupStats() async {
    final backup = await buildBackup();

    final totalBookmarks = backup.bookmarks.values.fold<int>(
      0,
      (sum, list) => sum + list.length,
    );

    return {
      'booksCount': backup.books.length,
      'progressCount': backup.readingProgress.length,
      'bookmarksCount': totalBookmarks,
      'hasSettings': true,
      'sortMode': backup.sortMode?.name ?? 'unknown',
    };
  }

  /// 获取备份统计信息（从 AppBackup 对象）
  /// 
  /// 用于在导入前预览备份内容
  static Map<String, dynamic> getBackupStatsFromBackup(AppBackup backup) {
    final totalBookmarks = backup.bookmarks.values.fold<int>(
      0,
      (sum, list) => sum + list.length,
    );

    return {
      'booksCount': backup.books.length,
      'progressCount': backup.readingProgress.length,
      'bookmarksCount': totalBookmarks,
      'hasSettings': true,
      'sortMode': backup.sortMode?.name ?? 'unknown',
      'version': backup.version,
      'exportedAt': backup.exportedAt.toIso8601String(),
    };
  }
}

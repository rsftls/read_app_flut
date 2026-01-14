import '../models/book.dart';
import '../models/bookmark.dart';
import '../models/reading_progress.dart';
import '../models/reader_settings.dart';
import '../services/bookshelf_settings_service.dart';

/// 应用备份数据模型
/// 
/// 用于导出/导入应用的所有数据
class AppBackup {
  /// 备份版本号（用于未来兼容升级）
  final int version;

  /// 导出时间
  final DateTime exportedAt;

  /// 书架中的所有书籍
  final List<Book> books;

  /// 阅读进度（bookId -> ReadingProgress）
  final Map<String, ReadingProgress> readingProgress;

  /// 书签（bookId -> Bookmark 列表）
  final Map<String, List<Bookmark>> bookmarks;

  /// 阅读设置
  final ReaderSettings readerSettings;

  /// 书架排序模式
  final BookshelfSortMode? sortMode;

  /// 构造函数
  AppBackup({
    required this.version,
    required this.exportedAt,
    required this.books,
    required this.readingProgress,
    required this.bookmarks,
    required this.readerSettings,
    this.sortMode,
  });

  /// 序列化为 JSON
  Map<String, dynamic> toJson() {
    return {
      'version': version,
      'exportedAt': exportedAt.toIso8601String(),
      'books': books.map((book) => book.toJson()).toList(),
      'readingProgress': readingProgress.map(
        (key, value) => MapEntry(key, value.toJson()),
      ),
      'bookmarks': bookmarks.map(
        (key, value) => MapEntry(
          key,
          value.map((bookmark) => bookmark.toJson()).toList(),
        ),
      ),
      'readerSettings': readerSettings.toJson(),
      'sortMode': sortMode?.name,
    };
  }

  /// 从 JSON 反序列化（预留用于将来导入功能）
  factory AppBackup.fromJson(Map<String, dynamic> json) {
    // 解析书籍列表
    final booksList = (json['books'] as List<dynamic>)
        .map((item) => Book.fromJson(item as Map<String, dynamic>))
        .toList();

    // 解析阅读进度
    final progressMap = <String, ReadingProgress>{};
    final progressJson = json['readingProgress'] as Map<String, dynamic>?;
    if (progressJson != null) {
      progressJson.forEach((key, value) {
        progressMap[key] = ReadingProgress.fromJson(value as Map<String, dynamic>);
      });
    }

    // 解析书签
    final bookmarksMap = <String, List<Bookmark>>{};
    final bookmarksJson = json['bookmarks'] as Map<String, dynamic>?;
    if (bookmarksJson != null) {
      bookmarksJson.forEach((key, value) {
        final bookmarkList = (value as List<dynamic>)
            .map((item) => Bookmark.fromJson(item as Map<String, dynamic>))
            .toList();
        bookmarksMap[key] = bookmarkList;
      });
    }

    // 解析阅读设置
    final settings = ReaderSettings.fromJson(
      json['readerSettings'] as Map<String, dynamic>,
    );

    // 解析排序模式
    BookshelfSortMode? sortMode;
    final sortModeString = json['sortMode'] as String?;
    if (sortModeString != null) {
      try {
        sortMode = BookshelfSortMode.values.firstWhere(
          (e) => e.name == sortModeString,
          orElse: () => BookshelfSortMode.recentRead,
        );
      } catch (e) {
        sortMode = BookshelfSortMode.recentRead;
      }
    }

    return AppBackup(
      version: json['version'] as int? ?? 1,
      exportedAt: DateTime.parse(json['exportedAt'] as String),
      books: booksList,
      readingProgress: progressMap,
      bookmarks: bookmarksMap,
      readerSettings: settings,
      sortMode: sortMode,
    );
  }

  @override
  String toString() {
    return 'AppBackup(version: $version, exportedAt: $exportedAt, '
        'books: ${books.length}, readingProgress: ${readingProgress.length}, '
        'bookmarks: ${bookmarks.length}, sortMode: ${sortMode?.name})';
  }
}

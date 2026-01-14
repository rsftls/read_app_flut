import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/bookmark.dart';

/// 书签服务
/// 
/// 负责书签的持久化存储和读取
/// 使用 SharedPreferences 保存书签数据
/// 
/// 存储格式说明：
/// - Key 格式：bookmarks_<bookId>
/// - Value 格式：JSON 数组字符串，例如：
///   [
///     {"id": "xxx", "bookId": "yyy", "offset": 123.0, "createdAt": "2026-01-12T...", "previewText": "..."},
///     {"id": "zzz", "bookId": "yyy", "offset": 456.0, "createdAt": "2026-01-12T...", "previewText": "..."}
///   ]
class BookmarkService {
  /// 存储键前缀
  /// 完整的键格式：bookmarks_<bookId>
  static const String _keyPrefix = 'bookmarks_';

  /// 加载指定书籍的所有书签
  /// 
  /// 参数：
  /// - [bookId]: 书籍的唯一 ID
  /// 
  /// 返回：
  /// - 书签列表，如果没有保存过则返回空列表
  /// - 列表按创建时间倒序排列（最新的在前）
  static Future<List<Bookmark>> loadBookmarks(String bookId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _keyPrefix + bookId;
      final jsonString = prefs.getString(key);

      if (jsonString == null) {
        print('[BookmarkService] 未找到书签: $key');
        return [];
      }

      // 反序列化 JSON 数组
      final List<dynamic> jsonList = jsonDecode(jsonString);
      final bookmarks = jsonList
          .map((json) => Bookmark.fromJson(json as Map<String, dynamic>))
          .toList();

      // 按创建时间倒序排列
      bookmarks.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      print('[BookmarkService] ✓ 加载书签成功: $key，共 ${bookmarks.length} 个');
      return bookmarks;
    } catch (e) {
      print('[BookmarkService] 加载书签失败: $e');
      return [];
    }
  }

  /// 保存指定书籍的书签列表
  /// 
  /// 参数：
  /// - [bookId]: 书籍的唯一 ID
  /// - [bookmarks]: 书签列表
  static Future<void> saveBookmarks(String bookId, List<Bookmark> bookmarks) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _keyPrefix + bookId;

      // 序列化为 JSON 数组字符串
      final jsonList = bookmarks.map((bookmark) => bookmark.toJson()).toList();
      final jsonString = jsonEncode(jsonList);

      // 保存到 SharedPreferences
      await prefs.setString(key, jsonString);

      print('[BookmarkService] ✓ 保存书签成功: $key，共 ${bookmarks.length} 个');
    } catch (e) {
      print('[BookmarkService] ✗ 保存书签失败: $e');
    }
  }

  /// 添加单个书签
  /// 
  /// 参数：
  /// - [bookmark]: 要添加的书签对象
  static Future<void> addBookmark(Bookmark bookmark) async {
    // 1. 加载现有书签
    final bookmarks = await loadBookmarks(bookmark.bookId);

    // 2. 添加新书签到列表
    bookmarks.add(bookmark);

    // 3. 保存更新后的列表
    await saveBookmarks(bookmark.bookId, bookmarks);

    print('[BookmarkService] ✓ 添加书签: ${bookmark.formattedTime}, offset=${bookmark.offset}');
  }

  /// 删除指定书签
  /// 
  /// 参数：
  /// - [bookId]: 书籍的唯一 ID
  /// - [bookmarkId]: 书签的唯一 ID
  static Future<void> deleteBookmark(String bookId, String bookmarkId) async {
    // 1. 加载现有书签
    final bookmarks = await loadBookmarks(bookId);

    // 2. 移除指定书签
    bookmarks.removeWhere((bookmark) => bookmark.id == bookmarkId);

    // 3. 保存更新后的列表
    await saveBookmarks(bookId, bookmarks);

    print('[BookmarkService] ✓ 删除书签: $bookmarkId');
  }

  /// 清除指定书籍的所有书签
  /// 
  /// 参数：
  /// - [bookId]: 书籍的唯一 ID
  static Future<void> clearBookmarks(String bookId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _keyPrefix + bookId;
      await prefs.remove(key);
      print('[BookmarkService] ✓ 清除所有书签: $key');
    } catch (e) {
      print('[BookmarkService] ✗ 清除书签失败: $e');
    }
  }
}

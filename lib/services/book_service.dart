import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/book.dart';
import 'bookmark_service.dart';

/// 书架服务
/// 
/// 负责书架书籍列表的持久化存储和管理
/// 使用 SharedPreferences 保存用户导入的书籍
/// 
/// 存储格式说明：
/// - Key：bookshelf_books
/// - Value：JSON 数组字符串，仅包含用户导入的书籍（isBuiltIn = false）
///   示例书（isBuiltIn = true）由代码固定提供，不存储到 SharedPreferences
class BookService {
  /// 存储键
  static const String _key = 'bookshelf_books';
  
  /// 阅读进度百分比映射存储键（用于示例书和导入书）
  static const String _readingProgressPercentKey = 'reading_progress_percent_map';

  /// 加载所有书籍
  /// 
  /// 返回：内置示例书 + 用户导入书籍的合并列表
  static Future<List<Book>> loadBooks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_key);

      // 从内置示例书开始
      final List<Book> books = [...Book.sampleBooks()];

      // 加载用户导入的书籍
      if (jsonString != null) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        final importedBooks = jsonList
            .map((json) => Book.fromJson(json as Map<String, dynamic>))
            .toList();

        // 添加到列表
        books.addAll(importedBooks);

        print('[BookService] ✓ 加载书架成功: 示例书 ${Book.sampleBooks().length} 本，导入书 ${importedBooks.length} 本');
      } else {
        print('[BookService] 未找到导入书籍记录，仅显示示例书');
      }

      // 加载阅读进度百分比映射
      final percentMap = await _loadReadingProgressPercentMap();
      
      // 应用阅读进度到所有书籍（包括示例书）
      final booksWithProgress = books.map((book) {
        final percent = percentMap[book.id];
        if (percent != null) {
          print('[BookService] 应用阅读进度: ${book.title} -> ${(percent * 100).toInt()}%');
          return book.copyWith(readingProgressPercent: percent);
        }
        return book;
      }).toList();

      return booksWithProgress;
    } catch (e) {
      print('[BookService] 加载书架失败: $e，返回示例书');
      return [...Book.sampleBooks()];
    }
  }

  /// 保存书架书籍列表
  /// 
  /// 仅保存用户导入的书籍（isBuiltIn = false）
  /// 示例书由代码固定提供，不需要持久化
  /// 
  /// 参数：
  /// - [books]: 完整的书架列表（包含示例书和导入书）
  static Future<void> saveBooks(List<Book> books) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // 过滤出用户导入的书籍
      final importedBooks = books.where((book) => !book.isBuiltIn).toList();

      // 序列化为 JSON 数组
      final jsonList = importedBooks.map((book) => book.toJson()).toList();
      final jsonString = jsonEncode(jsonList);

      // 保存到 SharedPreferences
      await prefs.setString(_key, jsonString);

      print('[BookService] ✓ 保存书架成功: 导入书 ${importedBooks.length} 本');
    } catch (e) {
      print('[BookService] ✗ 保存书架失败: $e');
    }
  }

  /// 添加单本书籍
  /// 
  /// 参数：
  /// - [book]: 要添加的书籍（通常是用户导入的）
  static Future<void> addBook(Book book) async {
    // 1. 加载现有书架
    final books = await loadBooks();

    // 2. 检查是否已存在（避免重复）
    if (books.any((b) => b.id == book.id)) {
      print('[BookService] 书籍已存在: ${book.title}');
      return;
    }

    // 3. 添加新书
    books.add(book);

    // 4. 保存更新后的书架
    await saveBooks(books);

    print('[BookService] ✓ 添加书籍: ${book.title}');
  }

  /// 删除单本书籍
  /// 
  /// 参数：
  /// - [book]: 要删除的书籍
  /// 
  /// 返回：是否删除成功
  static Future<bool> removeBook(Book book) async {
    try {
      // 1. 检查是否为内置书籍
      if (book.isBuiltIn) {
        print('[BookService] ⚠️ 不能删除内置示例书: ${book.title}');
        return false;
      }

      // 2. 加载现有书架
      final books = await loadBooks();

      // 3. 检查书籍是否存在
      final bookExists = books.any((b) => b.id == book.id);
      if (!bookExists) {
        print('[BookService] 书籍不存在: ${book.title}');
        return false;
      }

      // 4. 移除指定书籍
      books.removeWhere((b) => b.id == book.id);

      // 5. 保存更新后的书架
      await saveBooks(books);

      // 6. 可选：清理相关数据（阅读进度和书签）
      await _cleanupBookData(book.id);

      print('[BookService] ✓ 删除书籍: ${book.title}');
      return true;
    } catch (e) {
      print('[BookService] ✗ 删除书籍失败: $e');
      return false;
    }
  }

  /// 清理书籍相关数据
  /// 
  /// 删除书籍时，同步清理该书的阅读进度和书签
  /// 
  /// 参数：
  /// - [bookId]: 书籍 ID
  static Future<void> _cleanupBookData(String bookId) async {
    try {
      // 清理阅读进度
      final progressKey = 'reading_progress_$bookId';
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(progressKey);

      // 清理书签
      await BookmarkService.clearBookmarks(bookId);

      print('[BookService] ✓ 清理书籍数据: $bookId');
    } catch (e) {
      print('[BookService] 清理书籍数据失败: $e');
    }
  }

  /// 更新书籍的最后阅读时间
  /// 
  /// 参数：
  /// - [bookId]: 书籍 ID
  /// - [time]: 最后阅读时间（默认为当前时间）
  static Future<void> updateLastReadAt(String bookId, [DateTime? time]) async {
    try {
      final readTime = time ?? DateTime.now();
      
      // 1. 加载现有书架
      final books = await loadBooks();
      
      // 2. 找到对应书籍并更新
      final index = books.indexWhere((b) => b.id == bookId);
      if (index == -1) {
        print('[BookService] 未找到书籍: $bookId');
        return;
      }
      
      // 3. 更新最后阅读时间
      books[index] = books[index].copyWith(lastReadAt: readTime);
      
      // 4. 保存更新后的书架
      await saveBooks(books);
      
      print('[BookService] ✓ 更新最后阅读时间: ${books[index].title} -> ${readTime.toIso8601String()}');
    } catch (e) {
      print('[BookService] ✗ 更新最后阅读时间失败: $e');
    }
  }

  /// 更新书籍的阅读进度百分比
  /// 
  /// 参数：
  /// - [bookId]: 书籍 ID
  /// - [percent]: 阅读进度百分比 (0.0 ~ 1.0)
  /// 
  /// 用于在阅读时保存当前阅读进度百分比
  static Future<void> updateReadingProgressPercent(String bookId, double percent) async {
    try {
      // 确保百分比在有效范围内
      final validPercent = percent.clamp(0.0, 1.0);

      // 1. 加载现有书架并更新导入书列表（保持兼容性）
      final books = await loadBooks();
      
      // 2. 找到对应书籍并更新
      final index = books.indexWhere((b) => b.id == bookId);
      if (index != -1) {
        books[index] = books[index].copyWith(readingProgressPercent: validPercent);
        // 保存更新后的书架（只会保存导入书）
        await saveBooks(books);
      }
      
      // 3. 无论是否导入书，都更新独立的百分比映射（这样示例书也能保存进度）
      final percentMap = await _loadReadingProgressPercentMap();
      percentMap[bookId] = validPercent;
      await _saveReadingProgressPercentMap(percentMap);
      
      print('[BookService] ✓ 更新阅读进度: bookId=$bookId, percent=${(validPercent * 100).toInt()}%');
    } catch (e) {
      print('[BookService] ✗ 更新阅读进度失败: $e');
    }
  }

  /// 加载阅读进度百分比映射
  /// 
  /// 返回 Map<bookId, percent>
  static Future<Map<String, double>> _loadReadingProgressPercentMap() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_readingProgressPercentKey);
      
      if (jsonString == null || jsonString.isEmpty) {
        print('[BookService] 未找到阅读百分比映射，使用空映射');
        return {};
      }
      
      final Map<String, dynamic> jsonMap = jsonDecode(jsonString);
      final result = <String, double>{};
      
      jsonMap.forEach((key, value) {
        if (value is num) {
          result[key] = value.toDouble();
        }
      });
      
      print('[BookService] 加载阅读百分比映射: ${result.length} 本书');
      return result;
    } catch (e) {
      print('[BookService] 解析阅读百分比映射失败: $e');
      return {};
    }
  }

  /// 保存阅读进度百分比映射
  /// 
  /// 参数：
  /// - [map]: Map<bookId, percent>
  static Future<void> _saveReadingProgressPercentMap(Map<String, double> map) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = jsonEncode(map);
      await prefs.setString(_readingProgressPercentKey, jsonString);
      print('[BookService] 保存阅读百分比映射: ${map.length} 本书');
    } catch (e) {
      print('[BookService] 保存阅读百分比映射失败: $e');
    }
  }

  /// 更新书籍信息（书名和作者）
  /// 
  /// 参数：
  /// - [bookId]: 书籍 ID
  /// - [newTitle]: 新书名
  /// - [newAuthor]: 新作者名
  /// 
  /// 注意：仅对导入书生效，示例书会被忽略
  static Future<void> updateBookInfo({
    required String bookId,
    required String newTitle,
    required String newAuthor,
  }) async {
    try {
      // 加载当前书架
      final books = await loadBooks();
      final updated = <Book>[];

      for (final book in books) {
        if (book.id == bookId) {
          if (book.isBuiltIn) {
            // 示例书：保持不变，仅打印日志
            print('[BookService] 忽略示例书的编辑请求: ${book.title}');
            updated.add(book);
          } else {
            // 导入书：更新信息
            final trimmedTitle = newTitle.trim();
            final trimmedAuthor = newAuthor.trim();
            final changed = book.copyWith(
              title: trimmedTitle.isEmpty ? book.title : trimmedTitle,
              author: trimmedAuthor,
            );
            print('[BookService] 更新书籍信息: "${book.title}" -> "${changed.title}", 作者: "${book.author}" -> "${changed.author}"');
            updated.add(changed);
          }
        } else {
          updated.add(book);
        }
      }

      // 保存更新后的书架
      await saveBooks(updated);
      print('[BookService] ✓ 保存书架成功（编辑信息后）');
    } catch (e) {
      print('[BookService] ✗ 更新书籍信息失败: $e');
      rethrow;
    }
  }

  /// 清空所有导入的书籍（保留示例书）
  /// 
  /// 用于测试或重置
  static Future<void> clearImportedBooks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
      print('[BookService] ✓ 清空所有导入书籍');
    } catch (e) {
      print('[BookService] ✗ 清空失败: $e');
    }
  }
}

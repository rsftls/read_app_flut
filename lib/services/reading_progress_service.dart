import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/reading_progress.dart';

/// 阅读进度服务类
/// 负责保存和加载阅读进度
/// 
/// 使用 SharedPreferences 进行持久化存储
/// 支持 Web 和移动端平台
class ReadingProgressService {
  /// 存储键前缀
  /// 完整的键格式：reading_progress_<bookId>
  static const String _keyPrefix = 'reading_progress_';

  /// 保存阅读进度
  /// 
  /// 将进度数据序列化为 JSON 并保存到 SharedPreferences
  /// 
  /// 参数：
  /// - [progress]: 要保存的阅读进度对象
  /// 
  /// 返回：Future<void>，异步操作无返回值
  static Future<void> saveProgress(ReadingProgress progress) async {
    try {
      // 获取 SharedPreferences 实例
      final prefs = await SharedPreferences.getInstance();

      // 生成存储键
      final key = _keyPrefix + progress.bookId;

      // 将进度对象序列化为 JSON 字符串
      final jsonString = jsonEncode(progress.toJson());

      // 保存到 SharedPreferences
      await prefs.setString(key, jsonString);

      print('保存阅读进度成功: $key -> offset: ${progress.offset}');
    } catch (e) {
      print('保存阅读进度失败: $e');
      // 不抛出异常，静默失败，避免影响用户体验
    }
  }

  /// 加载阅读进度
  /// 
  /// 从 SharedPreferences 读取指定书籍的进度数据
  /// 
  /// 参数：
  /// - [bookId]: 书籍的唯一 ID
  /// 
  /// 返回：
  /// - 如果存在进度记录，返回 ReadingProgress 对象
  /// - 如果不存在，返回 null
  static Future<ReadingProgress?> loadProgress(String bookId) async {
    try {
      // 获取 SharedPreferences 实例
      final prefs = await SharedPreferences.getInstance();

      // 生成存储键
      final key = _keyPrefix + bookId;

      // 从 SharedPreferences 读取 JSON 字符串
      final jsonString = prefs.getString(key);

      // 如果不存在，返回 null
      if (jsonString == null) {
        print('未找到阅读进度: $key');
        return null;
      }

      // 反序列化 JSON
      final json = jsonDecode(jsonString) as Map<String, dynamic>;
      final progress = ReadingProgress.fromJson(json);

      print('加载阅读进度成功: $key -> offset: ${progress.offset}');
      return progress;
    } catch (e) {
      print('加载阅读进度失败: $e');
      // 出错时返回 null，从头开始阅读
      return null;
    }
  }

  /// 删除阅读进度（可选功能）
  /// 
  /// 删除指定书籍的进度记录
  /// 
  /// 参数：
  /// - [bookId]: 书籍的唯一 ID
  static Future<void> deleteProgress(String bookId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _keyPrefix + bookId;
      await prefs.remove(key);
      print('删除阅读进度成功: $key');
    } catch (e) {
      print('删除阅读进度失败: $e');
    }
  }

  /// 清除所有阅读进度（可选功能）
  /// 
  /// 删除所有书籍的进度记录
  static Future<void> clearAllProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys();
      
      // 过滤出所有进度相关的键
      final progressKeys = keys.where((key) => key.startsWith(_keyPrefix));
      
      // 逐个删除
      for (final key in progressKeys) {
        await prefs.remove(key);
      }
      
      print('清除所有阅读进度成功，共 ${progressKeys.length} 条记录');
    } catch (e) {
      print('清除阅读进度失败: $e');
    }
  }
}

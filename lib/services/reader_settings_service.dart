import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/reader_settings.dart';

/// 阅读设置服务
/// 
/// 负责阅读设置的持久化存储和读取
/// 使用 SharedPreferences 保存设置
class ReaderSettingsService {
  /// 存储键
  /// 使用单个 key 存储整个设置对象的 JSON
  static const String _key = 'reader_settings';

  /// 加载阅读设置
  /// 
  /// 从 SharedPreferences 读取设置
  /// 如果没有保存过，返回默认设置
  /// 
  /// 返回：ReaderSettings 对象
  static Future<ReaderSettings> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_key);

      if (jsonString == null) {
        print('[ReaderSettingsService] 未找到保存的设置，使用默认值');
        return ReaderSettings.defaultSettings();
      }

      // 反序列化 JSON
      final json = jsonDecode(jsonString) as Map<String, dynamic>;
      final settings = ReaderSettings.fromJson(json);

      print('[ReaderSettingsService] ✓ 加载设置成功: $settings');
      return settings;
    } catch (e) {
      print('[ReaderSettingsService] 加载设置失败: $e，使用默认值');
      return ReaderSettings.defaultSettings();
    }
  }

  /// 保存阅读设置
  /// 
  /// 将设置序列化为 JSON 并保存到 SharedPreferences
  /// 
  /// 参数：
  /// - [settings]: 要保存的设置对象
  static Future<void> saveSettings(ReaderSettings settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // 序列化为 JSON 字符串
      final jsonString = jsonEncode(settings.toJson());
      
      // 保存到 SharedPreferences
      await prefs.setString(_key, jsonString);

      print('[ReaderSettingsService] ✓ 保存设置成功: $settings');
    } catch (e) {
      print('[ReaderSettingsService] ✗ 保存设置失败: $e');
    }
  }

  /// 清除保存的设置（可选功能）
  /// 
  /// 用于测试或重置设置
  static Future<void> clearSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
      print('[ReaderSettingsService] ✓ 清除设置成功');
    } catch (e) {
      print('[ReaderSettingsService] ✗ 清除设置失败: $e');
    }
  }
}

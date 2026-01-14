/// 阅读主题枚举
/// 
/// 定义三种阅读主题：日间、护眼纸张、夜间
enum ReaderTheme {
  /// 日间模式 - 白底黑字
  day,
  
  /// 护眼纸张模式 - 微黄色背景 + 深色文字
  paper,
  
  /// 夜间模式 - 黑底灰白字
  night,
}

/// 阅读设置数据模型
/// 
/// 用于管理阅读器的字体大小和主题设置
class ReaderSettings {
  /// 字体大小（单位：逻辑像素）
  /// 推荐范围：14.0 ~ 24.0
  final double fontSize;

  /// 当前选择的阅读主题
  final ReaderTheme theme;

  /// 构造函数
  ReaderSettings({
    required this.fontSize,
    required this.theme,
  });

  /// 默认设置
  /// 
  /// 字体大小：16.0
  /// 主题：日间模式
  factory ReaderSettings.defaultSettings() {
    return ReaderSettings(
      fontSize: 16.0,
      theme: ReaderTheme.day,
    );
  }

  /// 序列化为 JSON
  /// 
  /// 用于保存到 SharedPreferences
  Map<String, dynamic> toJson() {
    return {
      'fontSize': fontSize,
      'theme': theme.name, // 使用枚举的 name 属性（'day', 'paper', 'night'）
    };
  }

  /// 从 JSON 反序列化
  /// 
  /// 用于从 SharedPreferences 读取设置
  factory ReaderSettings.fromJson(Map<String, dynamic> json) {
    // 解析主题，默认为 day
    ReaderTheme parsedTheme = ReaderTheme.day;
    final themeString = json['theme'] as String?;
    if (themeString != null) {
      try {
        parsedTheme = ReaderTheme.values.firstWhere(
          (e) => e.name == themeString,
          orElse: () => ReaderTheme.day,
        );
      } catch (e) {
        print('解析主题失败，使用默认值: $e');
      }
    }

    return ReaderSettings(
      fontSize: (json['fontSize'] as num?)?.toDouble() ?? 16.0,
      theme: parsedTheme,
    );
  }

  /// 复制并修改某些字段
  /// 
  /// 用于在不改变原对象的情况下创建新设置
  ReaderSettings copyWith({
    double? fontSize,
    ReaderTheme? theme,
  }) {
    return ReaderSettings(
      fontSize: fontSize ?? this.fontSize,
      theme: theme ?? this.theme,
    );
  }

  @override
  String toString() {
    return 'ReaderSettings(fontSize: $fontSize, theme: ${theme.name})';
  }
}

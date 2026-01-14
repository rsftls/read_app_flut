/// 阅读进度数据模型
/// 用于表示单本书的阅读进度
class ReadingProgress {
  /// 书籍 ID
  /// 对应 Book.id，用于关联进度和书籍
  final String bookId;

  /// 滚动偏移量（像素）
  /// 表示用户阅读到的位置
  final double offset;

  /// 最后更新时间
  /// 记录进度保存的时间，便于以后实现"最近阅读"等功能
  final DateTime updatedAt;

  /// 构造函数 - 创建一个 ReadingProgress 对象
  /// 
  /// 参数：
  /// - [bookId]: 书籍的唯一 ID
  /// - [offset]: 滚动偏移量（像素）
  /// - [updatedAt]: 更新时间（可选，默认为当前时间）
  ReadingProgress({
    required this.bookId,
    required this.offset,
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now();

  /// 序列化为 JSON
  /// 用于保存到 SharedPreferences
  /// 
  /// 返回：包含所有字段的 Map
  Map<String, dynamic> toJson() {
    return {
      'bookId': bookId,
      'offset': offset,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// 从 JSON 反序列化
  /// 用于从 SharedPreferences 读取数据
  /// 
  /// 参数：
  /// - [json]: 包含进度数据的 Map
  /// 
  /// 返回：ReadingProgress 对象
  factory ReadingProgress.fromJson(Map<String, dynamic> json) {
    return ReadingProgress(
      bookId: json['bookId'] as String,
      offset: (json['offset'] as num).toDouble(),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  @override
  String toString() {
    return 'ReadingProgress(bookId: $bookId, offset: $offset, updatedAt: $updatedAt)';
  }
}

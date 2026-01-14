/// 书签数据模型
/// 
/// 用于保存用户在阅读过程中标记的位置
class Bookmark {
  /// 书签的唯一标识符
  /// 使用时间戳生成，确保唯一性
  final String id;

  /// 所属书籍的 ID
  final String bookId;

  /// 滚动位置（像素偏移量）
  /// 对应 ScrollController.offset
  final double offset;

  /// 创建时间
  /// 用于排序和显示
  final DateTime createdAt;

  /// 预览文本（可选）
  /// 从书签位置附近截取的一小段文本
  final String? previewText;

  /// 构造函数
  Bookmark({
    required this.id,
    required this.bookId,
    required this.offset,
    required this.createdAt,
    this.previewText,
  });

  /// 工厂构造函数 - 创建新书签
  /// 
  /// 自动生成 ID 和创建时间
  factory Bookmark.create({
    required String bookId,
    required double offset,
    String? previewText,
  }) {
    return Bookmark(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      bookId: bookId,
      offset: offset,
      createdAt: DateTime.now(),
      previewText: previewText,
    );
  }

  /// 序列化为 JSON
  /// 
  /// 用于保存到 SharedPreferences
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'bookId': bookId,
      'offset': offset,
      'createdAt': createdAt.toIso8601String(),
      'previewText': previewText,
    };
  }

  /// 从 JSON 反序列化
  /// 
  /// 用于从 SharedPreferences 读取书签
  factory Bookmark.fromJson(Map<String, dynamic> json) {
    return Bookmark(
      id: json['id'] as String,
      bookId: json['bookId'] as String,
      offset: (json['offset'] as num).toDouble(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      previewText: json['previewText'] as String?,
    );
  }

  /// 获取格式化的创建时间
  /// 
  /// 格式：MM-DD HH:mm
  String get formattedTime {
    final month = createdAt.month.toString().padLeft(2, '0');
    final day = createdAt.day.toString().padLeft(2, '0');
    final hour = createdAt.hour.toString().padLeft(2, '0');
    final minute = createdAt.minute.toString().padLeft(2, '0');
    return '$month-$day $hour:$minute';
  }

  @override
  String toString() {
    return 'Bookmark(id: $id, bookId: $bookId, offset: $offset, createdAt: $createdAt)';
  }
}

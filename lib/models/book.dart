/// 书籍格式枚举
/// 
/// 定义支持的书籍格式类型
enum BookFormat {
  /// TXT 格式 - 纯文本
  txt,
  
  /// EPUB 格式 - 电子书标准格式
  epub,
}

/// Book 数据模型类
/// 用于表示一本书的基本信息
class Book {
  /// 书籍唯一标识符
  final String id;
  
  /// 书名
  final String title;
  
  /// 作者
  final String author;

  /// TXT 文件路径或标识符（可选）
  /// - 移动端：完整文件路径
  /// - Web 端：内存缓存的 key
  /// - 示例书：null
  final String? filePath;

  /// 是否为内置书籍
  /// - true: 示例书（内置，不可删除）
  /// - false: 用户导入的书籍（可删除）
  final bool isBuiltIn;

  /// 书籍格式
  /// - BookFormat.txt: TXT 纯文本格式
  /// - BookFormat.epub: EPUB 电子书格式
  final BookFormat format;

  /// 最后一次阅读时间
  /// - null: 从未阅读过
  /// - 有值: 上次打开该书的时间
  final DateTime? lastReadAt;

  /// 加入书架的时间
  /// - 导入书：导入时的时间
  /// - 示例书：固定时间
  final DateTime? addedAt;

  /// 阅读进度百分比
  /// - 0.0 ~ 1.0: 已读进度
  /// - null: 未开始阅读或未知
  final double? readingProgressPercent;

  /// 构造函数 - 创建一个 Book 对象
  /// 
  /// 参数：
  /// - [id]: 书籍的唯一ID
  /// - [title]: 书名
  /// - [author]: 作者名
  /// - [filePath]: 文件路径或标识符（可选）
  /// - [isBuiltIn]: 是否为内置书籍，默认 false
  /// - [format]: 书籍格式，默认 txt
  /// - [lastReadAt]: 最后阅读时间，默认 null
  /// - [addedAt]: 添加时间，默认 null
  /// - [readingProgressPercent]: 阅读进度百分比，默认 null
  Book({
    required this.id,
    required this.title,
    required this.author,
    this.filePath,
    this.isBuiltIn = false,
    this.format = BookFormat.txt,
    this.lastReadAt,
    this.addedAt,
    this.readingProgressPercent,
  });

  /// 工厂构造函数 - 从 TXT 文件创建书籍
  /// 
  /// 用于导入 TXT 文件时创建新书
  /// 
  /// 参数：
  /// - [title]: 书名（通常从文件名提取）
  /// - [filePath]: 文件路径或标识符
  /// 
  /// 返回：新的 Book 对象，作者默认为"未知作者"，isBuiltIn 为 false，format 为 txt
  factory Book.fromTxtFile({
    required String title,
    required String filePath,
  }) {
    // 使用时间戳生成唯一 ID
    final now = DateTime.now();
    final id = now.millisecondsSinceEpoch.toString();
    
    return Book(
      id: id,
      title: title,
      author: '未知作者',
      filePath: filePath,
      isBuiltIn: false,
      format: BookFormat.txt,
      lastReadAt: null,
      addedAt: now,
    );
  }

  /// 工厂构造函数 - 从 EPUB 文件创建书籍
  /// 
  /// 用于导入 EPUB 文件时创建新书
  /// 
  /// 参数：
  /// - [title]: 书名（通常从文件名提取）
  /// - [filePath]: 文件路径或标识符
  /// 
  /// 返回：新的 Book 对象，作者默认为"未知作者"，isBuiltIn 为 false，format 为 epub
  factory Book.fromEpubFile({
    required String title,
    required String filePath,
  }) {
    // 使用时间戳生成唯一 ID
    final now = DateTime.now();
    final id = now.millisecondsSinceEpoch.toString();
    
    return Book(
      id: id,
      title: title,
      author: '未知作者',
      filePath: filePath,
      isBuiltIn: false,
      format: BookFormat.epub,
      lastReadAt: null,
      addedAt: now,
    );
  }

  /// 创建副本，可选择更新某些字段
  /// 
  /// 用于更新书籍的某些属性（如最后阅读时间）
  Book copyWith({
    String? id,
    String? title,
    String? author,
    String? filePath,
    bool? isBuiltIn,
    BookFormat? format,
    DateTime? lastReadAt,
    DateTime? addedAt,
    double? readingProgressPercent,
  }) {
    return Book(
      id: id ?? this.id,
      title: title ?? this.title,
      author: author ?? this.author,
      filePath: filePath ?? this.filePath,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
      format: format ?? this.format,
      lastReadAt: lastReadAt ?? this.lastReadAt,
      addedAt: addedAt ?? this.addedAt,
      readingProgressPercent: readingProgressPercent ?? this.readingProgressPercent,
    );
  }

  /// 序列化为 JSON
  /// 
  /// 用于保存到 SharedPreferences
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'author': author,
      'filePath': filePath,
      'isBuiltIn': isBuiltIn,
      'format': format.name,
      'lastReadAt': lastReadAt?.toIso8601String(),
      'addedAt': addedAt?.toIso8601String(),
      'readingProgressPercent': readingProgressPercent,
    };
  }

  /// 从 JSON 反序列化
  /// 
  /// 用于从 SharedPreferences 读取书籍
  /// 兼容旧数据：如果没有某些字段，使用默认值
  factory Book.fromJson(Map<String, dynamic> json) {
    // 解析格式，默认为 txt（兼容旧数据）
    BookFormat format = BookFormat.txt;
    final formatString = json['format'] as String?;
    if (formatString != null) {
      try {
        format = BookFormat.values.firstWhere(
          (e) => e.name == formatString,
          orElse: () => BookFormat.txt,
        );
      } catch (e) {
        print('解析书籍格式失败，使用默认值 txt: $e');
      }
    }

    // 解析最后阅读时间
    DateTime? lastReadAt;
    final lastReadAtString = json['lastReadAt'] as String?;
    if (lastReadAtString != null) {
      try {
        lastReadAt = DateTime.parse(lastReadAtString);
      } catch (e) {
        print('解析最后阅读时间失败: $e');
      }
    }

    // 解析添加时间
    DateTime? addedAt;
    final addedAtString = json['addedAt'] as String?;
    if (addedAtString != null) {
      try {
        addedAt = DateTime.parse(addedAtString);
      } catch (e) {
        print('解析添加时间失败: $e');
      }
    }

    // 解析阅读进度百分比（兼容旧数据）
    double? readingProgressPercent;
    final percentValue = json['readingProgressPercent'];
    if (percentValue != null) {
      if (percentValue is double) {
        readingProgressPercent = percentValue;
      } else if (percentValue is int) {
        readingProgressPercent = percentValue.toDouble();
      }
    }

    return Book(
      id: json['id'] as String,
      title: json['title'] as String,
      author: json['author'] as String,
      filePath: json['filePath'] as String?,
      isBuiltIn: json['isBuiltIn'] as bool? ?? false,
      format: format,
      lastReadAt: lastReadAt,
      addedAt: addedAt,
      readingProgressPercent: readingProgressPercent,
    );
  }

  /// 示例书籍列表（静态单例）
  /// 
  /// 使用 static final 确保示例书对象只创建一次
  /// 这样可以保证每次调用 sampleBooks() 返回的是同一批对象
  /// 从而确保 id 的稳定性
  static final List<Book> _sampleBooksList = [
    Book(
      id: 'sample_santi',
      title: '三体',
      author: '刘慈欣',
      isBuiltIn: true,
      format: BookFormat.txt,
      addedAt: DateTime(2024, 1, 1), // 固定时间
    ),
    Book(
      id: 'sample_liulang',
      title: '流浪地球',
      author: '刘慈欣',
      isBuiltIn: true,
      format: BookFormat.txt,
      addedAt: DateTime(2024, 1, 1),
    ),
    Book(
      id: 'sample_qiuzhuang',
      title: '球状闪电',
      author: '刘慈欣',
      isBuiltIn: true,
      format: BookFormat.txt,
      addedAt: DateTime(2024, 1, 1),
    ),
  ];

  /// 静态方法：返回示例书籍列表
  /// 
  /// 返回的是预先创建好的示例书对象列表
  /// 确保每次调用返回的是同一批对象，id 稳定
  static List<Book> sampleBooks() {
    return _sampleBooksList;
  }

  /// 格式化最后阅读时间为可读字符串
  /// 
  /// 返回：
  /// - 如果 lastReadAt 为 null，返回 "尚未阅读"
  /// - 否则返回格式化的时间字符串
  String get formattedLastReadAt {
    if (lastReadAt == null) {
      return '尚未阅读';
    }
    final dt = lastReadAt!;
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Book && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'Book(id: $id, title: $title, author: $author, format: ${format.name}, isBuiltIn: $isBuiltIn)';
  }
}

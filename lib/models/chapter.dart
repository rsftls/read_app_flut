/// 章节模型
/// 
/// 表示书籍中的一个章节
class Chapter {
  /// 章节在全文中的起始字符索引
  final int index;

  /// 章节标题
  final String title;

  /// 章节序号（从 1 开始）
  final int number;

  /// 构造函数
  Chapter({
    required this.index,
    required this.title,
    required this.number,
  });

  @override
  String toString() {
    return 'Chapter(number: $number, title: $title, index: $index)';
  }
}

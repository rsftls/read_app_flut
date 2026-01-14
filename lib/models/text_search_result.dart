/// 文本搜索结果模型
/// 
/// 表示在书籍内容中找到的一个匹配位置
class TextSearchResult {
  /// 匹配在全文中的起始字符索引
  final int index;

  /// 摘要文本（包含匹配位置前后的上下文）
  final String snippet;

  /// 构造函数
  TextSearchResult({
    required this.index,
    required this.snippet,
  });

  @override
  String toString() {
    return 'TextSearchResult(index: $index, snippet: $snippet)';
  }
}

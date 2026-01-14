import 'package:flutter/material.dart';
import '../models/book.dart';

/// BookItem 组件
/// 用于在书架列表中显示单本书
/// 支持点击和长按操作
class BookItem extends StatelessWidget {
  /// 要显示的书籍对象
  final Book book;
  
  /// 点击时的回调函数
  final VoidCallback onTap;

  /// 长按时的回调函数（可选）
  final VoidCallback? onLongPress;

  /// 构造函数
  /// 
  /// 参数：
  /// - [book]: 书籍数据
  /// - [onTap]: 点击时执行的函数
  /// - [onLongPress]: 长按时执行的函数（可选）
  const BookItem({
    Key? key,
    required this.book,
    required this.onTap,
    this.onLongPress,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      // 为卡片添加阴影和圆角
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: InkWell(
        // InkWell 提供点击效果（水波纹）
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // 封面占位 - 使用渐变色的方块
              Container(
                width: 60,
                height: 90,
                decoration: BoxDecoration(
                  // 根据书籍 ID 的哈希值选择不同颜色
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: _getCoverColors(book.id),
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.book,
                        color: Colors.white70,
                        size: 32,
                      ),
                      // 如果是内置书籍，显示标签
                      if (book.isBuiltIn)
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            '示例',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // 书籍信息
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 书名 - 使用较大字体和加粗
                    Text(
                      book.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // 作者 - 使用灰色小字
                    Text(
                      '作者：${book.author}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                    // 如果是导入的书籍，显示提示
                    if (!book.isBuiltIn) ...[
                      const SizedBox(height: 4),
                      Text(
                        '长按可删除',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[400],
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              // 右侧箭头图标
              Icon(
                Icons.chevron_right,
                color: Colors.grey[400],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 根据书籍 ID 生成不同的封面颜色
  /// 这样每本书的封面颜色都不同
  List<Color> _getCoverColors(String id) {
    // 简单的哈希方法：根据 ID 的第一个字符决定颜色
    int hash = id.hashCode % 5;
    switch (hash) {
      case 0:
        return [Colors.blue[400]!, Colors.blue[700]!];
      case 1:
        return [Colors.purple[400]!, Colors.purple[700]!];
      case 2:
        return [Colors.teal[400]!, Colors.teal[700]!];
      case 3:
        return [Colors.orange[400]!, Colors.orange[700]!];
      default:
        return [Colors.pink[400]!, Colors.pink[700]!];
    }
  }
}

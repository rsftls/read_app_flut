import 'package:flutter/material.dart';
import '../models/book.dart';
import '../models/reader_settings.dart';

/// EPUB 阅读器占位组件
/// 
/// Android 版本暂不支持 EPUB 阅读，显示友好提示
/// 用户可以使用 TXT 格式或其他平台阅读 EPUB
class EpubReader extends StatelessWidget {
  /// 要阅读的书籍
  final Book book;

  /// 阅读设置（字体、主题等）
  final ReaderSettings settings;

  const EpubReader({
    Key? key,
    required this.book,
    required this.settings,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.book_outlined,
              size: 100,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 32),
            const Text(
              '当前版本暂不支持 EPUB 阅读',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              '请使用以下方式阅读 EPUB 电子书：',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            _buildSuggestionCard(
              icon: Icons.phone_android,
              title: '使用专业 EPUB 阅读器',
              description: '推荐使用 Google Play 图书、静读天下等应用',
            ),
            const SizedBox(height: 16),
            _buildSuggestionCard(
              icon: Icons.text_snippet,
              title: '转换为 TXT 格式',
              description: '使用在线工具将 EPUB 转换为 TXT 后导入',
            ),
            const SizedBox(height: 16),
            _buildSuggestionCard(
              icon: Icons.laptop,
              title: '使用 Web 版本',
              description: '在电脑浏览器中访问 Web 版本可能支持更多格式',
            ),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Colors.blue[700],
                    size: 24,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '当前书籍：${book.title}',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.blue[700],
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (book.author.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      '作者：${book.author}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.blue[600],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建建议卡片
  Widget _buildSuggestionCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 32,
            color: Colors.blue[700],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

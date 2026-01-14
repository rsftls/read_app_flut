import 'package:flutter/material.dart';
import '../models/book.dart';
import '../models/bookmark.dart';
import '../models/chapter.dart';
import '../models/reading_progress.dart';
import '../models/reader_settings.dart';
import '../models/text_search_result.dart';
import '../services/bookmark_service.dart';
import '../services/book_service.dart';
import '../services/file_service.dart';
import '../services/reading_progress_service.dart';
import '../services/reader_settings_service.dart';
import '../widgets/epub_reader.dart';

/// 阅读页面
/// 显示书籍的详细内容（正文）
/// 支持阅读进度保存和恢复、阅读设置（字体大小 + 主题）、书签功能
class ReaderPage extends StatefulWidget {
  /// 要显示的书籍
  final Book book;

  const ReaderPage({
    Key? key,
    required this.book,
  }) : super(key: key);

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  /// 书籍内容
  String? _content;

  /// 是否正在加载
  bool _isLoading = true;

  /// 滚动控制器
  late ScrollController _scrollController;

  /// 保存的滚动偏移量（从 SharedPreferences 加载）
  double? _savedOffset;

  /// 是否已经尝试过恢复进度
  bool _hasRestoredProgress = false;

  /// 阅读设置
  late ReaderSettings _settings;

  /// 书签列表
  List<Bookmark> _bookmarks = [];

  /// 搜索结果列表
  List<TextSearchResult> _searchResults = [];

  /// 章节列表（仅 TXT/示例书）
  List<Chapter> _chapters = [];

  /// 是否已解析章节
  bool _chaptersParsed = false;

  @override
  void initState() {
    super.initState();
    
    print('[ReaderPage] 初始化: bookId=${widget.book.id}, title=${widget.book.title}');

    // 初始化滚动控制器
    _scrollController = ScrollController();

    // 添加滚动监听器（用于调试和实时计算进度）
    _scrollController.addListener(_onScroll);

    // 初始化默认设置（在异步加载完成前使用）
    _settings = ReaderSettings.defaultSettings();

    // 开始加载（进度 + 内容 + 设置 + 书签）
    _initialize();
  }

  @override
  void deactivate() {
    print('[ReaderPage] deactivate: 开始保存进度...');
    
    // 在 deactivate 中保存进度和进度百分比
    _saveReadingProgress();
    
    // 计算并保存阅读进度百分比（仅 TXT 书籍）
    if (widget.book.format == BookFormat.txt && _scrollController.hasClients) {
      final position = _scrollController.position;
      final max = position.maxScrollExtent;
      final current = position.pixels;
      
      double percent = 0.0;
      if (max > 0) {
        percent = (current / max).clamp(0.0, 1.0);
      }
      
      print('[ReaderPage] 保存进度百分比: bookId=${widget.book.id}, offset=$current, max=$max, percent=${(percent * 100).toStringAsFixed(1)}%');
      
      // 更新书籍的阅读进度百分比
      BookService.updateReadingProgressPercent(widget.book.id, percent);
    }
    
    // 更新最后阅读时间
    BookService.updateLastReadAt(widget.book.id);
    
    super.deactivate();
  }

  @override
  void dispose() {
    // 移除监听器
    _scrollController.removeListener(_onScroll);
    // 释放滚动控制器
    _scrollController.dispose();
    super.dispose();
  }

  /// 初始化：加载设置、进度、内容和书签
  Future<void> _initialize() async {
    // 1. 先加载阅读设置
    await _loadSettings();

    // 2. 再加载阅读进度
    await _loadReadingProgress();

    // 3. 然后加载内容
    await _loadContent();

    // 4. 加载书签
    await _loadBookmarks();

    // 5. 标记加载完成
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }

    // 6. 在下一帧恢复滚动位置
    if (mounted && _savedOffset != null) {
     _scheduleScrollRestoration();
    }
  }

  /// 加载阅读设置
  Future<void> _loadSettings() async {
    final settings = await ReaderSettingsService.loadSettings();
    if (mounted) {
      setState(() {
        _settings = settings;
      });
    }
  }

  /// 加载阅读进度
  Future<void> _loadReadingProgress() async {
    try {
      final progress = await ReadingProgressService.loadProgress(widget.book.id);
      
      if (progress != null) {
        _savedOffset = progress.offset;
        print('[ReaderPage] ✓ 加载进度成功: bookId=${widget.book.id}, offset=$_savedOffset');
      } else {
        print('[ReaderPage] 未找到进度记录: bookId=${widget.book.id}');
      }
    } catch (e) {
      print('[ReaderPage] 加载进度失败: $e');
    }
  }

  /// 加载内容
  Future<void> _loadContent() async {
    if (widget.book.filePath != null) {
      // 导入的 TXT 书籍
      try {
        final content = await FileService.readFileContent(widget.book.filePath!);
        _content = content;
        print('[ReaderPage] ✓ 加载 TXT 内容成功');
      } catch (e) {
        _content = '文件读取失败：$e';
        print('[ReaderPage] ✗ 加载 TXT 内容失败: $e');
      }
    } else {
      // 示例书，使用假内容
      _content = null;
      print('[ReaderPage] 示例书使用默认内容');
    }

    setState(() {
      _isLoading = false;
    });

    // 对于 TXT/示例书，解析章节
    if (widget.book.format == BookFormat.txt && _content != null) {
      _parseChapters();
    }
  }

  /// 解析章节（仅 TXT/示例书）
  /// 
  /// 从内容中识别章节标题并生成章节列表
  void _parseChapters() {
    if (_chaptersParsed || _content == null || _content!.isEmpty) {
      return;
    }

    print('[ReaderPage] 开始解析章节...');

    final lines = _content!.split('\n');
    // 匹配常见中文小说章节标题：第XX章/回/节/卷/部
    final chapterPattern = RegExp(r'^第[一二三四五六七八九十百千0-9]+[章节回卷部]\s*.*');
    final chapters = <Chapter>[];

    int charIndex = 0;
    int chapterNumber = 1;

    for (final line in lines) {
      final trimmed = line.trim();
      if (chapterPattern.hasMatch(trimmed)) {
        chapters.add(Chapter(
          index: charIndex,
          title: trimmed,
          number: chapterNumber++,
        ));
      }
      // +1 代表换行符（简单近似）
      charIndex += line.length + 1;
    }

    // 如果没有检测到章节，添加一个"全文"章节
    if (chapters.isEmpty) {
      print('[ReaderPage] 未检测到章节标题，添加默认"全文"章节');
      chapters.add(Chapter(
        index: 0,
        title: '全文',
        number: 1,
      ));
    } else {
      print('[ReaderPage] ✓ 检测到 ${chapters.length} 个章节');
    }

    setState(() {
      _chapters = chapters;
      _chaptersParsed = true;
    });
  }

  /// 加载书签
  Future<void> _loadBookmarks() async {
    final bookmarks = await BookmarkService.loadBookmarks(widget.book.id);
    if (mounted) {
      setState(() {
        _bookmarks = bookmarks;
      });
    }
  }

  /// 安排滚动位置恢复
  void _scheduleScrollRestoration() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _attemptScrollRestoration();
    });
  }

  /// 尝试恢复滚动位置
  void _attemptScrollRestoration() {
    if (!mounted || _savedOffset == null || _hasRestoredProgress) {
      return;
    }

    if (!_scrollController.hasClients) {
      print('[ReaderPage] ScrollController 未 attached，延迟 100ms 后重试');
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) {
          _attemptScrollRestoration();
        }
      });
      return;
    }

    try {
      final maxScroll = _scrollController.position.maxScrollExtent;
      final targetOffset = _savedOffset!.clamp(0.0, maxScroll);

      _scrollController.jumpTo(targetOffset);
      _hasRestoredProgress = true;

      print('[ReaderPage] ✓ 成功恢复滚动位置: offset=$targetOffset (max=$maxScroll)');
    } catch (e) {
      print('[ReaderPage] ✗ 恢复滚动位置失败: $e');
    }
  }

  /// 保存阅读进度
  void _saveReadingProgress() {
    try {
      if (!_scrollController.hasClients) {
        print('[ReaderPage] ⚠️ 保存进度时 ScrollController 没有 clients');
        return;
      }

      final currentOffset = _scrollController.offset;

      final progress = ReadingProgress(
        bookId: widget.book.id,
        offset: currentOffset,
      );

      ReadingProgressService.saveProgress(progress);

      print('[ReaderPage] ✓ 保存进度: bookId=${widget.book.id}, offset=${currentOffset.toStringAsFixed(1)}');
    } catch (e) {
      print('[ReaderPage] ✗ 保存进度失败: $e');
    }
  }

  /// 添加书签
  Future<void> _addBookmark() async {
    try {
      // 获取当前滚动位置
      if (!_scrollController.hasClients) {
        _showMessage('无法添加书签：页面未就绪');
        return;
      }

      final currentOffset = _scrollController.offset;

      // 从当前内容中截取预览文本
      String? previewText;
      final contentText = _content ?? _getSampleContent();
      if (contentText.isNotEmpty) {
        // 简单截取：从 offset 对应位置开始的一小段文字
        // 注意：offset 是像素，不是字符位置，这里只是粗略估计
        final estimatedCharIndex = (currentOffset / 20).round().clamp(0, contentText.length - 1);
        final start = estimatedCharIndex.clamp(0, contentText.length - 1);
        final end = (start + 30).clamp(0, contentText.length);
        previewText = contentText.substring(start, end);
        // 移除换行符，保持单行
        previewText = previewText.replaceAll('\n', ' ').trim();
        if (previewText.length > 30) {
          previewText = '${previewText.substring(0, 30)}...';
        }
      }

      // 创建书签
      final bookmark = Bookmark.create(
        bookId: widget.book.id,
        offset: currentOffset,
        previewText: previewText,
      );

      // 保存书签
      await BookmarkService.addBookmark(bookmark);

      // 更新本地列表
      final updatedBookmarks = await BookmarkService.loadBookmarks(widget.book.id);
      if (mounted) {
        setState(() {
          _bookmarks = updatedBookmarks;
        });
      }

      // 显示提示
      _showMessage('书签已添加');

      print('[ReaderPage] ✓ 添加书签成功: offset=$currentOffset');
    } catch (e) {
      print('[ReaderPage] ✗ 添加书签失败: $e');
      _showMessage('添加书签失败');
    }
  }

  /// 显示书签列表
  void _showBookmarks() {
    showModalBottomSheet(
      context: context,
      builder: (context) => _BookmarkListSheet(
        bookmarks: _bookmarks,
        onBookmarkTap: (bookmark) {
          // 关闭 bottom sheet
          Navigator.pop(context);
          // 跳转到书签位置
          _jumpToBookmark(bookmark);
        },
        onBookmarkDelete: (bookmark) async {
          // 删除书签
          await BookmarkService.deleteBookmark(widget.book.id, bookmark.id);
          // 更新列表
          final updatedBookmarks = await BookmarkService.loadBookmarks(widget.book.id);
          if (mounted) {
            setState(() {
              _bookmarks = updatedBookmarks;
            });
          }
          // 关闭 bottom sheet 并重新打开（刷新显示）
          Navigator.pop(context);
          _showMessage('书签已删除');
        },
      ),
    );
  }

  /// 跳转到书签位置
  void _jumpToBookmark(Bookmark bookmark) {
    if (!_scrollController.hasClients) {
      _showMessage('无法跳转：页面未就绪');
      return;
    }

    // 使用 postFrameCallback 确保跳转在下一帧执行
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;

      try {
        final maxScroll = _scrollController.position.maxScrollExtent;
        final targetOffset = bookmark.offset.clamp(0.0, maxScroll);

        // 使用动画滚动，用户体验更好
        _scrollController.animateTo(
          targetOffset,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );

        print('[ReaderPage] ✓ 跳转到书签: offset=$targetOffset');
      } catch (e) {
        print('[ReaderPage] ✗ 跳转失败: $e');
        _showMessage('跳转失败');
      }
    });
  }

  /// 显示提示消息
  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// 打开搜索面板
  /// 
  /// 仅对 TXT 格式书籍有效
  void _openSearchPanel() {
    // 检查内容是否已加载
    if (_content == null || _content!.isEmpty) {
      _showMessage('内容未加载，无法搜索');
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _SearchPanel(
        content: _content!,
        onResultTap: (result) {
          // 关闭搜索面板
          Navigator.pop(context);
          // 跳转到搜索结果位置
          _jumpToSearchResult(result);
        },
      ),
    );
  }

  /// 跳转到搜索结果位置
  /// 
  /// 使用字符索引比例估算滚动位置
  void _jumpToSearchResult(TextSearchResult result) {
    if (!_scrollController.hasClients || _content == null || _content!.isEmpty) {
      return;
    }

    // 计算字符位置占全文的比例
    final ratio = result.index / _content!.length.clamp(1, _content!.length);
    final maxScroll = _scrollController.position.maxScrollExtent;
    final targetOffset = (maxScroll * ratio).clamp(0.0, maxScroll);

    // 使用 postFrameCallback 确保滚动视图已就绪
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          targetOffset,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  /// 显示章节目录
  /// 
  /// 弹出底部 Sheet 展示章节列表
  void _showChaptersSheet() {
    // 如果还没解析章节，先解析
    if (!_chaptersParsed && widget.book.format == BookFormat.txt) {
      _parseChapters();
    }

    // 如果没有章节，提示用户
    if (_chapters.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('未检测到章节')),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.3,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
              child: Column(
                children: [
                  // 标题栏
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: Colors.grey[300]!),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.list),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '章节目录（共 ${_chapters.length} 章）',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                  // 章节列表
                  Expanded(
                    child: ListView.builder(
                      controller: scrollController,
                      itemCount: _chapters.length,
                      itemBuilder: (context, index) {
                        final chapter = _chapters[index];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
                            child: Text(
                              '${chapter.number}',
                              style: TextStyle(
                                color: Theme.of(context).primaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Text(
                            chapter.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () {
                            Navigator.pop(context); // 关闭目录
                            _jumpToChapter(chapter);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// 跳转到指定章节
  /// 
  /// 使用章节起始索引比例估算滚动位置
  void _jumpToChapter(Chapter chapter) {
    if (!_scrollController.hasClients || _content == null || _content!.isEmpty) {
      return;
    }

    print('[ReaderPage] 跳转到章节: ${chapter.title}');

    // 计算章节起始位置占全文的比例
    final ratio = chapter.index / _content!.length.clamp(1, _content!.length);
    final maxScroll = _scrollController.position.maxScrollExtent;
    final targetOffset = (maxScroll * ratio).clamp(0.0, maxScroll);

    // 使用 jumpTo 直接跳转（不使用动画，更快）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(targetOffset);
      }
    });
  }

  /// 打开阅读设置面板
  void _openSettings() {
    showModalBottomSheet(
      context: context,
      builder: (context) => _ReaderSettingsSheet(
        currentSettings: _settings,
        onSettingsChanged: (newSettings) {
          setState(() {
            _settings = newSettings;
          });
          ReaderSettingsService.saveSettings(newSettings);
        },
      ),
    );
  }

  /// 滚动监听回调
  /// 
  /// 实时计算并打印阅读进度百分比
  void _onScroll() {
    if (!_scrollController.hasClients) {
      return;
    }

    final position = _scrollController.position;
    final offset = position.pixels;
    final max = position.maxScrollExtent;
    
    if (max <= 0) {
      // 内容太短，无法滚动
      return;
    }

    final progress = (offset / max).clamp(0.0, 1.0);
    
    // 打印详细的滚动信息
    print('[ReaderPage] 滚动中: offset=${offset.toStringAsFixed(1)}, max=${max.toStringAsFixed(1)}, progress=${(progress * 100).toStringAsFixed(1)}%');
  }

  /// 获取当前阅读进度百分比
  /// 
  /// 返回 0.0 ~ 1.0 的值，表示当前滚动位置占总长度的百分比
  double _getCurrentProgressPercent() {
    if (!_scrollController.hasClients) {
      return 0.0;
    }

    final position = _scrollController.position;
    final max = position.maxScrollExtent;
    
    if (max <= 0) {
      return 0.0;
    }

    final current = position.pixels;
    return (current / max).clamp(0.0, 1.0);
  }

  /// 根据当前主题获取颜色配置
  _ThemeColors _getThemeColors() {
    switch (_settings.theme) {
      case ReaderTheme.day:
        return _ThemeColors(
          background: Colors.white,
          text: Colors.black87,
          secondaryText: Colors.grey[600]!,
        );
      case ReaderTheme.paper:
        return _ThemeColors(
          background: const Color(0xFFF5ECD2),
          text: const Color(0xFF5D4037),
          secondaryText: const Color(0xFF795548),
        );
      case ReaderTheme.night:
        return _ThemeColors(
          background: const Color(0xFF121212),
          text: Colors.grey[200]!,
          secondaryText: Colors.grey[400]!,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    // EPUB 格式使用专用阅读器
    if (widget.book.format == BookFormat.epub) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.book.title),
          centerTitle: true,
          elevation: 0,
        ),
        body: EpubReader(
          book: widget.book,
          settings: _settings,
        ),
      );
    }

    // TXT 格式使用原有逻辑
    final colors = _getThemeColors();

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        foregroundColor: colors.text,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                widget.book.title,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            // 显示当前阅读进度百分比
            if (_scrollController.hasClients)
              Padding(
                padding: const EdgeInsets.only(left: 8.0),
                child: Text(
                  '${(_getCurrentProgressPercent() * 100).toInt()}%',
                  style: TextStyle(
                    fontSize: 14,
                    color: colors.secondaryText,
                  ),
                ),
              ),
          ],
        ),
        centerTitle: true,
        elevation: 0,
        actions: [
          // 添加书签按钮
          IconButton(
            icon: const Icon(Icons.bookmark_add),
            tooltip: '添加书签',
            onPressed: _addBookmark,
          ),
          // 查看书签列表按钮
          IconButton(
            icon: Badge(
              label: Text(_bookmarks.isEmpty ? '' : '${_bookmarks.length}'),
              isLabelVisible: _bookmarks.isNotEmpty,
              child: const Icon(Icons.bookmarks),
            ),
            tooltip: '查看书签',
            onPressed: _showBookmarks,
          ),
          // 章节目录按钮（仅 TXT 格式）
          if (widget.book.format == BookFormat.txt)
            IconButton(
              icon: const Icon(Icons.list),
              tooltip: '章节目录',
              onPressed: _showChaptersSheet,
            ),
          // 书内搜索按钮（仅 TXT 格式）
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: '搜索',
            onPressed: _openSearchPanel,
          ),
          // 阅读设置按钮
          IconButton(
            icon: const Icon(Icons.text_fields),
            tooltip: '阅读设置',
            onPressed: _openSettings,
          ),
        ],
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                color: colors.text,
              ),
            )
          : SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildBookInfo(colors),
                  const SizedBox(height: 24),
                  Divider(color: colors.secondaryText.withOpacity(0.3)),
                  const SizedBox(height: 24),
                  _buildContent(colors),
                ],
              ),
            ),
    );
  }

  /// 构建书籍信息
  Widget _buildBookInfo(_ThemeColors colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.book.title,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: colors.text,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '作者：${widget.book.author}',
          style: TextStyle(
            fontSize: 16,
            color: colors.secondaryText,
          ),
        ),
        if (widget.book.filePath != null) ...[
          const SizedBox(height: 4),
          Text(
            '来源：本地导入',
            style: TextStyle(
              fontSize: 14,
              color: colors.secondaryText,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ],
    );
  }

  /// 构建正文内容
  Widget _buildContent(_ThemeColors colors) {
    final contentText = _content ?? _getSampleContent();

    return Text(
      contentText,
      style: TextStyle(
        fontSize: _settings.fontSize,
        height: 1.8,
        letterSpacing: 0.5,
        color: colors.text,
      ),
    );
  }

  /// 获取示例正文
  String _getSampleContent() {
    return '''
这是《${widget.book.title}》的正文内容。

在遥远的未来，人类文明已经发展到了星际时代。太空探索不再是梦想，而是日常生活的一部分。科技的进步让人们能够在不同的星球之间自由穿梭。

然而，随着文明的扩张，新的挑战也随之而来。未知的宇宙深处，隐藏着许多秘密和危险。探险家们不断向外探索，寻找新的家园和资源。

在这个时代，每个人都可能成为英雄。勇气、智慧和团结是生存的关键。无数的故事在浩瀚的宇宙中上演，每一个都充满了惊险和感动。

第一章：启程

主人公是一位年轻的科学家，对未知世界充满好奇。从小就梦想着能够探索宇宙的奥秘，揭开那些隐藏在星辰背后的真相。

一天，一个神秘的信号从遥远的星系传来。这个信号包含着一种前所未见的能量特征，引起了科学界的极大关注。主人公所在的研究团队被选中去调查这个现象。

经过数月的准备，探险队终于踏上了征程。飞船缓缓离开地球轨道，向着那个神秘的信号源飞去。船员们既兴奋又紧张，因为他们知道这次任务可能会改变人类对宇宙的认知。

第二章：未知的领域

旅程并不平坦。在穿越小行星带时，飞船遭遇了意外的陨石雨。虽然防护系统及时启动，但还是受到了一些损伤。船员们必须进行紧急维修，以确保能够继续前进。

在修复过程中，他们发现了一些奇特的矿物。这些矿物散发着微弱的光芒，似乎蕴含着某种未知的能量。科学家们立即对其进行分析，希望能够了解更多信息。

随着飞船深入宇宙深处，周围的环境变得越来越陌生。星空中出现了许多从未见过的天体现象，美丽而又神秘。每一次发现都让团队成员感到振奋。

第三章：真相的碎片

终于，他们到达了信号的源头 — 一颗被浓密气体云包围的行星。这颗行星表面覆盖着奇异的晶体结构，在星光的照射下闪烁着七彩光芒。

当探测器降落到行星表面时，团队发现了令人震惊的景象：这里曾经存在过高度发达的文明。巨大的建筑废墟散落各处，墙壁上刻满了古老的文字和图案。

通过对这些遗迹的研究，科学家们逐渐拼凑出这个文明的历史。他们曾经拥有超越人类的科技，但最终因为某种灾难而消亡。而那个神秘的信号，正是他们留下的警告。

第四章：选择

面对这些发现，探险队陷入了沉思。这个已经消失的文明给人类留下了宝贵的教训：科技的发展必须伴随着智慧的成长，否则终将走向毁灭。

主人公意识到，这次任务的意义远超过了最初的预期。他们不仅要将发现带回地球，更要思考人类文明的未来方向。

在返航的路上，每个人都沉默不语。星空依旧璀璨，但他们的心中多了一份责任和敬畏。宇宙如此广阔，充满了无限可能，但也潜藏着无数危险。

尾声

当飞船重新进入地球轨道时，主人公望着那颗蓝色的星球，心中充满了感慨。这次旅程让他明白，探索的真正意义不在于征服，而在于理解和学习。

人类的未来还有很长的路要走，但只要保持谦逊和好奇心，就一定能够在浩瀚的宇宙中找到自己的位置。

故事还在继续，冒险永不停歇...

（以上为示例正文，实际阅读器中这里会显示真实的书籍内容。现在你可以尝试上下滚动这个页面，体验阅读效果。）
''';
  }
}

/// 主题颜色配置
class _ThemeColors {
  final Color background;
  final Color text;
  final Color secondaryText;

  _ThemeColors({
    required this.background,
    required this.text,
    required this.secondaryText,
  });
}

/// 阅读设置面板
class _ReaderSettingsSheet extends StatefulWidget {
  final ReaderSettings currentSettings;
  final ValueChanged<ReaderSettings> onSettingsChanged;

  const _ReaderSettingsSheet({
    required this.currentSettings,
    required this.onSettingsChanged,
  });

  @override
  State<_ReaderSettingsSheet> createState() => _ReaderSettingsSheetState();
}

class _ReaderSettingsSheetState extends State<_ReaderSettingsSheet> {
  late ReaderSettings _settings;

  @override
  void initState() {
    super.initState();
    _settings = widget.currentSettings;
  }

  void _updateSettings(ReaderSettings newSettings) {
    setState(() {
      _settings = newSettings;
    });
    widget.onSettingsChanged(newSettings);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '阅读设置',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            '字体大小',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text('A', style: TextStyle(fontSize: 14)),
              Expanded(
                child: Slider(
                  value: _settings.fontSize,
                  min: 14.0,
                  max: 24.0,
                  divisions: 10,
                  label: _settings.fontSize.toStringAsFixed(0),
                  onChanged: (value) {
                    _updateSettings(_settings.copyWith(fontSize: value));
                  },
                ),
              ),
              const Text('A', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Text(
                _settings.fontSize.toStringAsFixed(0),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            '阅读主题',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ThemeButton(
                  label: '日间',
                  theme: ReaderTheme.day,
                  currentTheme: _settings.theme,
                  backgroundColor: Colors.white,
                  textColor: Colors.black87,
                  onTap: () {
                    _updateSettings(_settings.copyWith(theme: ReaderTheme.day));
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ThemeButton(
                  label: '护眼',
                  theme: ReaderTheme.paper,
                  currentTheme: _settings.theme,
                  backgroundColor: const Color(0xFFF5ECD2),
                  textColor: const Color(0xFF5D4037),
                  onTap: () {
                    _updateSettings(_settings.copyWith(theme: ReaderTheme.paper));
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ThemeButton(
                  label: '夜间',
                  theme: ReaderTheme.night,
                  currentTheme: _settings.theme,
                  backgroundColor: const Color(0xFF121212),
                  textColor: Colors.grey[200]!,
                  onTap: () {
                    _updateSettings(_settings.copyWith(theme: ReaderTheme.night));
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

/// 主题按钮
class _ThemeButton extends StatelessWidget {
  final String label;
  final ReaderTheme theme;
  final ReaderTheme currentTheme;
  final Color backgroundColor;
  final Color textColor;
  final VoidCallback onTap;

  const _ThemeButton({
    required this.label,
    required this.theme,
    required this.currentTheme,
    required this.backgroundColor,
    required this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = theme == currentTheme;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 60,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? Colors.blue : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: textColor,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }
}

/// 书签列表面板
class _BookmarkListSheet extends StatelessWidget {
  final List<Bookmark> bookmarks;
  final ValueChanged<Bookmark> onBookmarkTap;
  final ValueChanged<Bookmark> onBookmarkDelete;

  const _BookmarkListSheet({
    required this.bookmarks,
    required this.onBookmarkTap,
    required this.onBookmarkDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '书签列表',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '共 ${bookmarks.length} 个',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (bookmarks.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  '暂无书签\n滚动到想要标记的位置，点击"添加书签"按钮',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
              ),
            )
          else
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.5,
              ),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: bookmarks.length,
                itemBuilder: (context, index) {
                  final bookmark = bookmarks[index];
                  return _BookmarkItem(
                    bookmark: bookmark,
                    index: index + 1,
                    onTap: () => onBookmarkTap(bookmark),
                    onDelete: () => onBookmarkDelete(bookmark),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// 书签列表项
class _BookmarkItem extends StatelessWidget {
  final Bookmark bookmark;
  final int index;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _BookmarkItem({
    required this.bookmark,
    required this.index,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          child: Text('$index'),
        ),
        title: Text(
          '书签 $index',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              bookmark.formattedTime,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
            if (bookmark.previewText != null && bookmark.previewText!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  bookmark.previewText!,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[700],
                    fontStyle: FontStyle.italic,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, color: Colors.red),
          onPressed: onDelete,
        ),
        onTap: onTap,
      ),
    );
  }
}

/// 搜索面板 Widget
/// 
/// 显示搜索输入框和搜索结果列表
class _SearchPanel extends StatefulWidget {
  final String content;
  final Function(TextSearchResult) onResultTap;

  const _SearchPanel({
    required this.content,
    required this.onResultTap,
  });

  @override
  State<_SearchPanel> createState() => _SearchPanelState();
}

class _SearchPanelState extends State<_SearchPanel> {
  final TextEditingController _searchController = TextEditingController();
  List<TextSearchResult> _results = [];
  bool _isSearching = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// 执行搜索
  void _performSearch(String query) {
    if (query.trim().isEmpty) {
      setState(() {
        _results = [];
        _isSearching = false;
      });
      return;
    }

    setState(() {
      _isSearching = true;
    });

    // 转换为小写以实现大小写不敏感搜索
    final lowerContent = widget.content.toLowerCase();
    final lowerQuery = query.toLowerCase();

    final results = <TextSearchResult>[];
    int start = 0;

    // 查找所有匹配位置
    while (true) {
      final index = lowerContent.indexOf(lowerQuery, start);
      if (index == -1) break;

      // 生成摘要
      final snippet = _buildSnippet(index, query.length);
      results.add(TextSearchResult(
        index: index,
        snippet: snippet,
      ));

      start = index + lowerQuery.length;
    }

    setState(() {
      _results = results;
      _isSearching = false;
    });
  }

  /// 生成搜索结果摘要
  /// 
  /// 从匹配位置前后各取一段文字
  String _buildSnippet(int index, int queryLength) {
    const contextLength = 30; // 前后各取30个字符

    final start = (index - contextLength).clamp(0, widget.content.length);
    final end = (index + queryLength + contextLength).clamp(0, widget.content.length);

    var snippet = widget.content.substring(start, end);

    // 移除换行符，使其显示为单行
    snippet = snippet.replaceAll('\n', ' ').replaceAll('\r', '');

    // 添加省略号
    if (start > 0) snippet = '...$snippet';
    if (end < widget.content.length) snippet = '$snippet...';

    return snippet;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        children: [
          // 标题栏
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                const Icon(Icons.search),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    '书内搜索',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          // 搜索输入框
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: '输入搜索关键词...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _results = [];
                          });
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: (value) {
                setState(() {}); // 更新清除按钮显示
              },
              onSubmitted: _performSearch,
            ),
          ),
          // 结果统计
          if (_results.isNotEmpty || _isSearching)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                _isSearching
                    ? '搜索中...'
                    : '找到 ${_results.length} 个结果',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ),
          const SizedBox(height: 8),
          // 搜索结果列表
          Expanded(
            child: _isSearching
                ? const Center(child: CircularProgressIndicator())
                : _results.isEmpty
                    ? Center(
                        child: Text(
                          _searchController.text.isEmpty
                              ? '输入关键词并按回车搜索'
                              : '未找到匹配结果',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      )
                    : ListView.builder(
                        itemCount: _results.length,
                        itemBuilder: (context, index) {
                          final result = _results[index];
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
                              child: Text(
                                '${index + 1}',
                                style: TextStyle(
                                  color: Theme.of(context).primaryColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            title: Text(
                              result.snippet,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () => widget.onResultTap(result),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

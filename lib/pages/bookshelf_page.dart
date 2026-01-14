import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/book.dart';
import '../services/backup_service.dart';
import '../services/book_service.dart';
import '../services/bookshelf_settings_service.dart';
import '../widgets/book_item.dart';
import '../routes.dart';
import '../services/file_service.dart';

/// 书架页面
/// 显示所有书籍的列表（内置示例书 + 用户导入书）
/// 支持书架持久化、删除书籍、搜索和排序功能
class BookshelfPage extends StatefulWidget {
  const BookshelfPage({Key? key}) : super(key: key);

  @override
  State<BookshelfPage> createState() => _BookshelfPageState();
}

class _BookshelfPageState extends State<BookshelfPage> {
  /// 所有书籍（真实数据）
  List<Book> _allBooks = [];

  /// 当前显示的书籍（经过搜索和排序后）
  List<Book> _visibleBooks = [];

  /// 是否正在加载
  bool _isLoading = true;

  /// 搜索关键字
  String _searchQuery = '';

  /// 排序模式
  BookshelfSortMode _sortMode = BookshelfSortMode.recentRead;

  /// 最近阅读的书（用于"继续阅读"卡片）
  Book? _lastReadBook;

  @override
  void initState() {
    super.initState();
    // 加载书架
    _loadBookshelf();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 从阅读页返回时重新加载，以更新最后阅读时间
    if (!_isLoading && _allBooks.isNotEmpty) {
      _reloadBookshelf();
    }
  }

  /// 加载书架
  /// 
  /// 从 BookService 加载所有书籍（示例书 + 导入书）
  Future<void> _loadBookshelf() async {
    print('[BookshelfPage] 开始加载书架...');
    setState(() {
      _isLoading = true;
    });

    try {
      // 加载书籍列表
      final books = await BookService.loadBooks();
      print('[BookshelfPage] 加载到 ${books.length} 本书');
      for (final book in books) {
        print('[BookshelfPage] 书籍详情: id=${book.id}, title=${book.title}, progress=${book.readingProgressPercent}');
      }
      
      // 加载排序模式
      final sortMode = await BookshelfSettingsService.loadSortMode();

      if (mounted) {
        setState(() {
          _allBooks = books;
          _sortMode = sortMode;
          _isLoading = false;
        });
        
        // 更新最近阅读的书
        _updateLastReadBook();
        
        // 应用过滤和排序
        _applyFilterAndSort();
      }
    } catch (e) {
      print('[BookshelfPage] 加载书架失败: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  /// 更新最近阅读的书
  /// 
  /// 从所有书中找出 lastReadAt 最新的一本
  void _updateLastReadBook() {
    Book? lastRead;
    
    for (final book in _allBooks) {
      final t = book.lastReadAt;
      if (t == null) continue;
      
      if (lastRead == null || (lastRead.lastReadAt != null && t.isAfter(lastRead.lastReadAt!))) {
        lastRead = book;
      }
    }
    
    setState(() {
      _lastReadBook = lastRead;
    });
    
    if (lastRead != null) {
      print('[BookshelfPage] 最近阅读的书: ${lastRead.title}, 上次阅读: ${lastRead.lastReadAt}');
    } else {
      print('[BookshelfPage] 没有最近阅读的书');
    }
  }

  /// 重新加载书架（保持搜索和排序状态）
  Future<void> _reloadBookshelf() async {
    try {
      final books = await BookService.loadBooks();
      if (mounted) {
        setState(() {
          _allBooks = books;
        });
        _applyFilterAndSort();
      }
    } catch (e) {
      print('[BookshelfPage] 重新加载失败: $e');
    }
  }

  /// 应用过滤和排序
  /// 
  /// 根据当前搜索关键字和排序模式更新可见列表
  void _applyFilterAndSort() {
    // 1. 过滤
    List<Book> filtered = _allBooks;
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = _allBooks.where((book) {
        return book.title.toLowerCase().contains(query) ||
            book.author.toLowerCase().contains(query);
      }).toList();
    }

    // 2. 排序
    switch (_sortMode) {
      case BookshelfSortMode.recentRead:
        // 按最近阅读排序：lastReadAt 越新越靠前，null 排在最后
        filtered.sort((a, b) {
          if (a.lastReadAt == null && b.lastReadAt == null) return 0;
          if (a.lastReadAt == null) return 1; // a 排后面
          if (b.lastReadAt == null) return -1; // b 排后面
          return b.lastReadAt!.compareTo(a.lastReadAt!); // 倒序
        });
        break;
      case BookshelfSortMode.title:
        // 按书名字典序排序
        filtered.sort((a, b) => a.title.compareTo(b.title));
        break;
      case BookshelfSortMode.addedTime:
        // 按添加时间排序：最新的在前
        filtered.sort((a, b) {
          if (a.addedAt == null && b.addedAt == null) return 0;
          if (a.addedAt == null) return 1;
          if (b.addedAt == null) return -1;
          return b.addedAt!.compareTo(a.addedAt!); // 倒序
        });
        break;
    }

    setState(() {
      _visibleBooks = filtered;
    });
  }

  /// 导入 TXT 文件
  /// 
  /// 1. 打开文件选择器
  /// 2. 用户选择 TXT 文件
  /// 3. 保存文件并创建新书
  /// 4. 使用 BookService 持久化
  /// 5. 刷新界面显示新书
  Future<void> _importTxtFile() async {
    // 调用文件服务选择并保存文件
    final result = await FileService.pickAndSaveTxtFile();

    // 用户取消或失败
    if (result == null) {
      return;
    }

    // 从文件名提取书名（去掉 .txt 后缀）
    String bookTitle = result['filename']!;
    if (bookTitle.toLowerCase().endsWith('.txt')) {
      bookTitle = bookTitle.substring(0, bookTitle.length - 4);
    }

    // 创建新书
    final newBook = Book.fromTxtFile(
      title: bookTitle,
      filePath: result['identifier']!,
    );

    // 使用 BookService 添加书籍（自动持久化）
    await BookService.addBook(newBook);

    // 重新加载书架（确保数据同步）
    await _reloadBookshelf();

    // 显示成功提示
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('成功导入《$bookTitle》'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  /// 导入 EPUB 文件
  /// 
  /// 1. 打开文件选择器
  /// 2. 用户选择 EPUB 文件
  /// 3. 保存文件并创建新书
  /// 4. 使用 BookService 持久化
  /// 5. 刷新界面显示新书
  Future<void> _importEpubFile() async {
    // 调用文件服务选择并保存 EPUB 文件
    final result = await FileService.pickAndSaveEpubFile();

    // 用户取消或失败
    if (result == null) {
      return;
    }

    // 从文件名提取书名（去掉 .epub 后缀）
    String bookTitle = result['filename']!;
    if (bookTitle.toLowerCase().endsWith('.epub')) {
      bookTitle = bookTitle.substring(0, bookTitle.length - 5);
    }

    // 创建新书
    final newBook = Book.fromEpubFile(
      title: bookTitle,
      filePath: result['identifier']!,
    );

    // 使用 BookService 添加书籍（自动持久化）
    await BookService.addBook(newBook);

    // 重新加载书架（确保数据同步）
    await _reloadBookshelf();

    // 显示成功提示
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('成功导入《$bookTitle》'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  /// 删除书籍
  /// 
  /// 参数：
  /// - [book]: 要删除的书籍
  Future<void> _deleteBook(Book book) async {
    // 如果是内置示例书，不允许删除
    if (book.isBuiltIn) {
      _showMessage('示例书不可删除');
      return;
    }

    // 显示确认对话框
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定要删除《${book.title}》吗？\n\n删除后将无法恢复，相关的阅读进度和书签也会被清除。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('删除'),
          ),
        ],
      ),
    );

    // 用户取消
    if (confirmed != true) {
      return;
    }

    // 执行删除
    final success = await BookService.removeBook(book);

    if (success) {
      // 重新加载书架
      await _reloadBookshelf();

      // 显示提示
      if (mounted) {
        _showMessage('已删除《${book.title}》');
      }
    } else {
      if (mounted) {
        _showMessage('删除失败');
      }
    }
  }

  /// 显示排序菜单
  void _showSortMenu() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('排序方式', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            const Divider(height: 1),
            _buildSortOption(
              mode: BookshelfSortMode.recentRead,
              icon: Icons.access_time,
              title: '按最近阅读',
            ),
            _buildSortOption(
              mode: BookshelfSortMode.title,
              icon: Icons.sort_by_alpha,
              title: '按书名',
            ),
            _buildSortOption(
              mode: BookshelfSortMode.addedTime,
              icon: Icons.add_circle_outline,
              title: '按添加时间',
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  /// 构建排序选项
  Widget _buildSortOption({
    required BookshelfSortMode mode,
    required IconData icon,
    required String title,
  }) {
    final isSelected = _sortMode == mode;
    return ListTile(
      leading: Icon(icon, color: isSelected ? Theme.of(context).primaryColor : null),
      title: Text(
        title,
        style: TextStyle(
          color: isSelected ? Theme.of(context).primaryColor : null,
          fontWeight: isSelected ? FontWeight.bold : null,
        ),
      ),
      trailing: isSelected ? const Icon(Icons.check, color: Colors.green) : null,
      onTap: () async {
        Navigator.pop(context);
        setState(() {
          _sortMode = mode;
        });
        // 保存排序模式
        await BookshelfSettingsService.saveSortMode(mode);
        // 重新排序
        _applyFilterAndSort();
      },
    );
  }

  /// 导出数据为 JSON 到剪贴板
  /// 
  /// 收集所有应用数据并复制为 JSON 格式到剪贴板
  Future<void> _exportDataAsJson() async {
    try {
      // 显示加载对话框
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('正在导出数据...'),
                ],
              ),
            ),
          ),
        ),
      );

      // 导出数据为 JSON
      final jsonString = await BackupService.exportBackupAsJson();

      // 复制到剪贴板
      await Clipboard.setData(ClipboardData(text: jsonString));

      // 关闭加载对话框
      if (mounted) {
        Navigator.of(context).pop();
      }

      // 显示成功提示
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '数据已导出到剪贴板！\n共 ${jsonString.length} 字符，可粘贴保存为 JSON 文件',
            ),
            duration: const Duration(seconds: 3),
            action: SnackBarAction(
              label: '确定',
              onPressed: () {},
            ),
          ),
        );
      }
    } catch (e) {
      print('[BookshelfPage] 导出数据失败: $e');

      // 关闭加载对话框
      if (mounted) {
        Navigator.of(context).pop();
      }

      // 显示错误提示
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('导出失败: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  /// 显示导入数据对话框
  /// 
  /// 让用户粘贴备份 JSON 并恢复数据
  Future<void> _showImportDialog() async {
    final TextEditingController jsonController = TextEditingController();

    // 显示输入对话框
    final shouldProceed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('导入数据'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '请粘贴备份的 JSON 数据：',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: jsonController,
                maxLines: 10,
                decoration: const InputDecoration(
                  hintText: '粘贴 JSON 数据...',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('下一步'),
          ),
        ],
      ),
    );

    // 用户取消
    if (shouldProceed != true) {
      jsonController.dispose();
      return;
    }

    final jsonText = jsonController.text;
    jsonController.dispose();

    // 尝试解析 JSON
    final backup = BackupService.tryParseBackup(jsonText);

    if (backup == null) {
      // 解析失败
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('导入失败'),
            content: const Text(
              'JSON 格式不正确或版本不支持。\n\n'
              '请确保粘贴的是完整的备份数据。',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('确定'),
              ),
            ],
          ),
        );
      }
      return;
    }

    // 解析成功，显示确认对话框
    final stats = BackupService.getBackupStatsFromBackup(backup);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认导入'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '⚠️ 此操作将用备份数据覆盖当前所有数据！',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
            const SizedBox(height: 16),
            Text('备份信息：'),
            Text('• 书籍：${stats['booksCount']} 本'),
            Text('• 阅读进度：${stats['progressCount']} 条'),
            Text('• 书签：${stats['bookmarksCount']} 个'),
            Text('• 排序模式：${stats['sortMode']}'),
            Text('• 导出时间：${stats['exportedAt']}'),
            const SizedBox(height: 16),
            const Text(
              '是否继续？',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('确认导入'),
          ),
        ],
      ),
    );

    // 用户取消
    if (confirmed != true) {
      return;
    }

    // 执行恢复
    try {
      // 显示加载对话框
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('正在恢复数据...'),
                  ],
                ),
              ),
            ),
          ),
        );
      }

      // 恢复备份数据
      await BackupService.restoreBackup(backup);

      // 关闭加载对话框
      if (mounted) {
        Navigator.of(context).pop();
      }

      // 重新加载书架
      await _loadBookshelf();

      // 显示成功提示
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('数据导入成功！'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      print('[BookshelfPage] 导入数据失败: $e');

      // 关闭加载对话框
      if (mounted) {
        Navigator.of(context).pop();
      }

      // 显示错误提示
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('导入失败'),
            content: Text('恢复数据时发生错误：\n\n$e'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('确定'),
              ),
            ],
          ),
        );
      }
    }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 顶部导航栏
      appBar: AppBar(
        title: const Text('我的书架'),
        centerTitle: true,
        elevation: 0,
        // 添加导入和排序按钮
        actions: [
          IconButton(
            icon: const Icon(Icons.text_snippet),
            tooltip: '导入 TXT',
            onPressed: _importTxtFile,
          ),
          IconButton(
            icon: const Icon(Icons.book),
            tooltip: '导入 EPUB',
            onPressed: _importEpubFile,
          ),
          IconButton(
            icon: const Icon(Icons.sort),
            tooltip: '排序',
            onPressed: _showSortMenu,
          ),
          // 更多菜单
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            tooltip: '更多选项',
            onSelected: (value) {
              if (value == 'export') {
                _exportDataAsJson();
              } else if (value == 'import') {
                _showImportDialog();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'export',
                child: Row(
                  children: [
                    Icon(Icons.upload_file),
                    SizedBox(width: 12),
                    Text('导出数据（JSON）'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'import',
                child: Row(
                  children: [
                    Icon(Icons.download),
                    SizedBox(width: 12),
                    Text('导入数据（JSON）'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      // 主体内容
      body: Column(
        children: [
          // 搜索框
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: '搜索书名或作者...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _searchQuery = '';
                          });
                          _applyFilterAndSort();
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey[100],
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
                _applyFilterAndSort();
              },
            ),
          ),
          // 继续阅读卡片
          if (_lastReadBook != null)
            _buildContinueReadingCard(_lastReadBook!),
          // 书籍列表
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : _visibleBooks.isEmpty
                    ? Center(
                        child: Text(
                          _searchQuery.isNotEmpty
                              ? '未找到匹配的书籍'
                              : '书架空空如也，点击右上角导入 TXT 或 EPUB 文件吧',
                          textAlign: TextAlign.center,
                        ),
                      )
                    : ListView.builder(
                        // itemCount 指定列表项数量
                        itemCount: _visibleBooks.length,
                        // itemBuilder 构建每一项
                        itemBuilder: (context, index) {
                          final book = _visibleBooks[index];
                          
                          // 打印日志查看书籍进度
                          print('[BookshelfPage] 渲染书籍: id=${book.id}, title=${book.title}, progress=${book.readingProgressPercent}');
                          
                          return Column(
                            children: [
                              // 书籍卡片 + 更多菜单
                              Stack(
                                children: [
                                  BookItem(
                                    book: book,
                                    // 点击时导航到阅读页
                                    onTap: () {
                                      // 使用命名路由导航，并传递 Book 对象
                                      Navigator.pushNamed(
                                        context,
                                        routeReader,
                                        arguments: book, // 将选中的书传递给阅读页
                                      );
                                    },
                                    // 长按时显示删除选项
                                    onLongPress: () {
                                      _deleteBook(book);
                                    },
                                  ),
                                  // 更多操作菜单（右上角）
                                  Positioned(
                                    right: 0,
                                    top: 0,
                                    child: PopupMenuButton<String>(
                                      onSelected: (value) {
                                        if (value == 'edit') {
                                          if (book.isBuiltIn) {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              const SnackBar(content: Text('示例书暂不支持修改信息')),
                                            );
                                          } else {
                                            _showEditBookDialog(book);
                                          }
                                        }
                                      },
                                      itemBuilder: (BuildContext context) {
                                        return [
                                          const PopupMenuItem<String>(
                                            value: 'edit',
                                            child: Row(
                                              children: [
                                                Icon(Icons.edit, size: 20),
                                                SizedBox(width: 8),
                                                Text('编辑信息'),
                                              ],
                                            ),
                                          ),
                                        ];
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              // 显示最后阅读时间
                              if (book.lastReadAt != null || !book.isBuiltIn)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    left: 92,
                                    right: 16,
                                    bottom: 4,
                                  ),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      '上次阅读：${book.formattedLastReadAt}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ),
                                ),
                              // 显示阅读进度
                              if (book.readingProgressPercent != null)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    left: 92,
                                    right: 16,
                                    bottom: 8,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: LinearProgressIndicator(
                                          value: book.readingProgressPercent!,
                                          backgroundColor: Colors.grey[300],
                                          valueColor: AlwaysStoppedAnimation<Color>(
                                            Theme.of(context).primaryColor,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${(book.readingProgressPercent! * 100).toInt()}%',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Theme.of(context).primaryColor,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  /// 构建"继续阅读"卡片
  /// 
  /// 显示最近阅读的书籍，包括书名、进度和上次阅读时间
  Widget _buildContinueReadingCard(Book book) {
    // 计算进度文本
    final percent = book.readingProgressPercent ?? 0.0;
    final percentInt = (percent * 100).clamp(0, 100).toInt();
    String progressText;
    if (percentInt <= 0) {
      progressText = '还没有开始阅读';
    } else if (percentInt >= 100) {
      progressText = '已读完';
    } else {
      progressText = '已读 $percentInt%';
    }

    // 格式化最后阅读时间
    String lastReadText = '';
    if (book.lastReadAt != null) {
      final dt = book.lastReadAt!;
      lastReadText = '上次阅读：${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      child: InkWell(
        onTap: () {
          print('[BookshelfPage] 点击继续阅读: ${book.title}');
          // 使用命名路由导航到阅读页
          Navigator.pushNamed(
            context,
            routeReader,
            arguments: book,
          );
        },
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 标题
              Row(
                children: [
                  Icon(
                    Icons.menu_book,
                    color: Theme.of(context).primaryColor,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '继续阅读',
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context).primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // 书名
              Text(
                book.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              // 作者
              Text(
                book.author,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 8),
              // 进度条和百分比
              if (percentInt > 0)
                Row(
                  children: [
                    Expanded(
                      child: LinearProgressIndicator(
                        value: percent,
                        backgroundColor: Colors.grey[300],
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Theme.of(context).primaryColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      progressText,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              // 最后阅读时间
              if (lastReadText.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  lastReadText,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// 显示编辑书籍信息对话框
  /// 
  /// 参数：
  /// - [book]: 要编辑的书籍
  void _showEditBookDialog(Book book) {
    final titleController = TextEditingController(text: book.title);
    final authorController = TextEditingController(text: book.author);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('编辑书籍信息'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: '书名',
                  border: OutlineInputBorder(),
                ),
                autofocus: true,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: authorController,
                decoration: const InputDecoration(
                  labelText: '作者（可选）',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                titleController.dispose();
                authorController.dispose();
                Navigator.of(context).pop();
              },
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () async {
                final newTitle = titleController.text.trim();
                final newAuthor = authorController.text.trim();

                if (newTitle.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('书名不能为空')),
                  );
                  return;
                }

                titleController.dispose();
                authorController.dispose();
                Navigator.of(context).pop(); // 先关闭对话框

                try {
                  print('[BookshelfPage] 开始更新书籍信息: bookId=${book.id}');
                  
                  // 调用 BookService 更新持久化数据
                  await BookService.updateBookInfo(
                    bookId: book.id,
                    newTitle: newTitle,
                    newAuthor: newAuthor,
                  );

                  // 更新当前页面内存中的列表
                  setState(() {
                    _allBooks = _allBooks.map((b) {
                      if (b.id == book.id) {
                        return b.copyWith(
                          title: newTitle,
                          author: newAuthor,
                        );
                      }
                      return b;
                    }).toList();

                    // 同步更新可见书籍列表
                    _visibleBooks = _visibleBooks.map((b) {
                      if (b.id == book.id) {
                        return b.copyWith(
                          title: newTitle,
                          author: newAuthor,
                        );
                      }
                      return b;
                    }).toList();
                  });

                  print('[BookshelfPage] ✓ 书籍信息更新成功: ${book.title} -> $newTitle');

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('已保存修改'),
                        backgroundColor: Colors.green,
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                } catch (e) {
                  print('[BookshelfPage] ✗ 编辑书籍信息失败: $e');
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('保存失败，请稍后重试'),
                        backgroundColor: Colors.red,
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                }
              },
              child: const Text('保存'),
            ),
          ],
        );
      },
    );
  }
}

import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path_provider/path_provider.dart';

/// 文件服务类
/// 负责文件的选择、保存和读取
class FileService {
  // Web 端使用静态 Map 存储文件内容（因为 Web 没有文件系统）
  static final Map<String, String> _webFileCache = {};
  // Web 端 EPUB 文件路径缓存（存储路径，但实际无法读取）
  static final Map<String, String> _webEpubPathCache = {};

  /// 选择并保存 TXT 文件
  /// 
  /// 返回值：
  /// - 成功：返回包含 'identifier' 和 'filename' 的 Map
  ///   - identifier: 文件标识符（移动端是路径，Web 端是唯一 key）
  ///   - filename: 原始文件名
  /// - 失败/取消：返回 null
  static Future<Map<String, String>?> pickAndSaveTxtFile() async {
    try {
      // 打开文件选择器，只允许选择 .txt 文件
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt'],
        withData: kIsWeb, // Web 端需要读取文件数据
        withReadStream: !kIsWeb, // 移动端使用流读取
      );

      // 用户取消选择
      if (result == null || result.files.isEmpty) {
        return null;
      }

      final pickedFile = result.files.first;
      final filename = pickedFile.name;

      if (kIsWeb) {
        // Web 平台处理
        return _handleWebPlatform(pickedFile, filename);
      } else {
        // 移动端平台处理
        return await _handleMobilePlatform(pickedFile, filename);
      }
    } catch (e) {
      print('文件选择出错: $e');
      return null;
    }
  }

  /// 选择并保存 EPUB 文件
  /// 
  /// 返回值：
  /// - 成功：返回包含 'identifier' 和 'filename' 的 Map
  ///   - identifier: 文件标识符（移动端是路径，Web 端是唯一 key）
  ///   - filename: 原始文件名
  /// - 失败/取消：返回 null
  /// 
  /// 注意：Web 平台只保存元数据，无法真正读取 EPUB 文件
  static Future<Map<String, String>?> pickAndSaveEpubFile() async {
    try {
      // 打开文件选择器，只允许选择 .epub 文件
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['epub'],
        withData: false, // EPUB 文件通常较大，Web 端不读取数据
        withReadStream: !kIsWeb,
      );

      // 用户取消选择
      if (result == null || result.files.isEmpty) {
        return null;
      }

      final pickedFile = result.files.first;
      final filename = pickedFile.name;

      if (kIsWeb) {
        // Web 平台处理：只保存元数据
        final identifier = 'web_epub_${DateTime.now().millisecondsSinceEpoch}';
        _webEpubPathCache[identifier] = filename;
        
        return {
          'identifier': identifier,
          'filename': filename,
        };
      } else {
        // 移动端平台处理：复制文件到应用目录
        return await _handleMobilePlatform(pickedFile, filename);
      }
    } catch (e) {
      print('EPUB 文件选择出错: $e');
      return null;
    }
  }

  /// Web 平台处理逻辑
  /// 将文件内容存储在内存中
  static Map<String, String>? _handleWebPlatform(
    PlatformFile pickedFile,
    String filename,
  ) {
    // 读取文件的字节数据
    final bytes = pickedFile.bytes;
    if (bytes == null) {
      print('Web 端无法读取文件数据');
      return null;
    }

    // 将字节转换为字符串（假设是 UTF-8 编码）
    final content = String.fromCharCodes(bytes);

    // 生成唯一标识符（使用时间戳）
    final identifier = 'web_${DateTime.now().millisecondsSinceEpoch}';

    // 存储到静态 Map 中
    _webFileCache[identifier] = content;

    return {
      'identifier': identifier,
      'filename': filename,
    };
  }

  /// 移动端平台处理逻辑
  /// 将文件复制到应用文档目录
  static Future<Map<String, String>?> _handleMobilePlatform(
    PlatformFile pickedFile,
    String filename,
  ) async {
    try {
      // 获取源文件路径
      final sourcePath = pickedFile.path;
      if (sourcePath == null) {
        print('移动端无法获取文件路径');
        return null;
      }

      // 获取应用文档目录
      final appDocDir = await getApplicationDocumentsDirectory();

      // 创建 books 子目录
      final booksDir = Directory('${appDocDir.path}/books');
      if (!await booksDir.exists()) {
        await booksDir.create(recursive: true);
      }

      // 生成目标文件路径（使用时间戳避免重名）
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final targetPath = '${booksDir.path}/${timestamp}_$filename';

      // 复制文件
      final sourceFile = File(sourcePath);
      await sourceFile.copy(targetPath);

      return {
        'identifier': targetPath,
        'filename': filename,
      };
    } catch (e) {
      print('移动端文件保存出错: $e');
      return null;
    }
  }

  /// 读取文件内容
  /// 
  /// 参数：
  /// - [identifier]: 文件标识符（移动端是路径，Web 端是 key）
  /// 
  /// 返回：文件内容字符串
  static Future<String> readFileContent(String identifier) async {
    try {
      if (kIsWeb) {
        // Web 平台：从内存 Map 中读取
        final content = _webFileCache[identifier];
        if (content == null) {
          return '文件内容不存在（可能已清除缓存）';
        }
        return content;
      } else {
        // 移动端：从文件系统读取
        final file = File(identifier);
        if (!await file.exists()) {
          return '文件不存在';
        }
        return await file.readAsString();
      }
    } catch (e) {
      print('读取文件出错: $e');
      return '文件读取失败：$e';
    }
  }

  /// 检查 EPUB 文件路径是否存在（用于 Web 平台判断）
  /// 
  /// 参数：
  /// - [identifier]: 文件标识符
  /// 
  /// 返回：Web 平台返回 false（无法真正访问），移动端检查文件是否存在
  static Future<bool> epubFileExists(String identifier) async {
    if (kIsWeb) {
      // Web 平台无法真正访问 EPUB 文件
      return false;
    } else {
      try {
        final file = File(identifier);
        return await file.exists();
      } catch (e) {
        return false;
      }
    }
  }
}

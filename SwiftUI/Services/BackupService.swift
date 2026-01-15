import Foundation

/// Backup service for exporting and importing app data
class BackupService {
    /// Export all app data as JSON
    static func exportBackupAsJson() async -> String {
        // Collect all data
        let books = await BookViewModel.shared.loadBooks()
        let importedBooks = books.filter { !$0.isBuiltIn }
        
        // Load reading progress for all books
        var progressMap: [String: ReadingProgress] = [:]
        for book in books {
            if let progress = UserDefaultsService.load(ReadingProgress.self, forKey: "reading_progress_\(book.id)") {
                progressMap[book.id] = progress
            }
        }
        
        // Load bookmarks for all books
        var bookmarksMap: [String: [Bookmark]] = [:]
        for book in books {
            if let bookmarks = UserDefaultsService.load([Bookmark].self, forKey: "bookmarks_\(book.id)") {
                bookmarksMap[book.id] = bookmarks
            }
        }
        
        // Load reader settings
        let readerSettings = UserDefaultsService.load(ReaderSettings.self, forKey: "reader_settings") ?? .defaultSettings()
        
        // Load sort mode
        let sortMode = UserDefaultsService.loadString(forKey: "bookshelf_sort_mode") ?? "recentRead"
        
        // Load reading progress percent map
        let percentMap = UserDefaultsService.load([String: Double].self, forKey: "reading_progress_percent_map") ?? [:]
        
        // Create backup object
        let backup = AppBackup(
            version: 1,
            exportedAt: Date(),
            books: importedBooks,
            readingProgressMap: progressMap,
            bookmarksMap: bookmarksMap,
            readerSettings: readerSettings,
            sortMode: sortMode,
            readingProgressPercentMap: percentMap
        )
        
        // Convert to JSON
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = .prettyPrinted
            let data = try encoder.encode(backup)
            let jsonString = String(data: data, encoding: .utf8) ?? "{}"
            print("[BackupService] ✓ Exported backup: \(jsonString.count) characters")
            return jsonString
        } catch {
            print("[BackupService] ✗ Export failed: \(error)")
            return "{}"
        }
    }
    
    /// Try to parse backup JSON
    static func tryParseBackup(_ jsonString: String) -> AppBackup? {
        guard let data = jsonString.data(using: .utf8) else {
            print("[BackupService] Invalid JSON string")
            return nil
        }
        
        do {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let backup = try decoder.decode(AppBackup.self, from: data)
            print("[BackupService] ✓ Parsed backup successfully")
            return backup
        } catch {
            print("[BackupService] ✗ Failed to parse backup: \(error)")
            return nil
        }
    }
    
    /// Restore from backup
    static func restoreBackup(_ backup: AppBackup) async {
        // Clear existing data
        UserDefaultsService.remove(forKey: "bookshelf_books")
        
        // Save books
        UserDefaultsService.save(backup.books, forKey: "bookshelf_books")
        
        // Save reading progress
        for (bookId, progress) in backup.readingProgressMap {
            UserDefaultsService.save(progress, forKey: "reading_progress_\(bookId)")
        }
        
        // Save bookmarks
        for (bookId, bookmarks) in backup.bookmarksMap {
            UserDefaultsService.save(bookmarks, forKey: "bookmarks_\(bookId)")
        }
        
        // Save reader settings
        UserDefaultsService.save(backup.readerSettings, forKey: "reader_settings")
        
        // Save sort mode
        UserDefaultsService.saveString(backup.sortMode, forKey: "bookshelf_sort_mode")
        
        // Save reading progress percent map
        UserDefaultsService.save(backup.readingProgressPercentMap, forKey: "reading_progress_percent_map")
        
        print("[BackupService] ✓ Restored backup successfully")
    }
    
    /// Get backup stats from backup object
    static func getBackupStats(_ backup: AppBackup) -> [String: String] {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        
        return [
            "booksCount": "\(backup.books.count)",
            "progressCount": "\(backup.readingProgressMap.count)",
            "bookmarksCount": "\(backup.bookmarksMap.values.flatMap { $0 }.count)",
            "sortMode": backup.sortMode,
            "exportedAt": formatter.string(from: backup.exportedAt)
        ]
    }
}

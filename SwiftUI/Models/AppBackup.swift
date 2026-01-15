import Foundation

/// App backup data model
///
/// Contains all app data for export/import
struct AppBackup: Codable {
    /// Version of the backup format
    let version: Int
    
    /// Export timestamp
    let exportedAt: Date
    
    /// List of books (imported books only, built-in books are excluded)
    let books: [Book]
    
    /// Reading progress map (bookId -> ReadingProgress)
    let readingProgressMap: [String: ReadingProgress]
    
    /// Bookmarks map (bookId -> [Bookmark])
    let bookmarksMap: [String: [Bookmark]]
    
    /// Reader settings
    let readerSettings: ReaderSettings
    
    /// Bookshelf sort mode
    let sortMode: String
    
    /// Reading progress percent map (bookId -> percent)
    let readingProgressPercentMap: [String: Double]
    
    init(
        version: Int = 1,
        exportedAt: Date = Date(),
        books: [Book] = [],
        readingProgressMap: [String: ReadingProgress] = [:],
        bookmarksMap: [String: [Bookmark]] = [:],
        readerSettings: ReaderSettings = .defaultSettings(),
        sortMode: String = "recentRead",
        readingProgressPercentMap: [String: Double] = [:]
    ) {
        self.version = version
        self.exportedAt = exportedAt
        self.books = books
        self.readingProgressMap = readingProgressMap
        self.bookmarksMap = bookmarksMap
        self.readerSettings = readerSettings
        self.sortMode = sortMode
        self.readingProgressPercentMap = readingProgressPercentMap
    }
}

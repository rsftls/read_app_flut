import Foundation

/// Book data model
/// Represents basic information about a book
struct Book: Identifiable, Codable, Equatable {
    /// Unique identifier for the book
    let id: String
    
    /// Book title
    let title: String
    
    /// Author name
    let author: String
    
    /// TXT file path or identifier (optional)
    /// - Mobile: full file path
    /// - Web: memory cache key
    /// - Sample books: nil
    let filePath: String?
    
    /// Whether this is a built-in book
    /// - true: sample book (built-in, cannot be deleted)
    /// - false: user-imported book (can be deleted)
    let isBuiltIn: Bool
    
    /// Book format
    /// - .txt: TXT plain text format
    /// - .epub: EPUB electronic book format
    let format: BookFormat
    
    /// Last read time
    /// - nil: never read
    /// - value: last time the book was opened
    let lastReadAt: Date?
    
    /// Time added to bookshelf
    /// - imported books: import time
    /// - sample books: fixed time
    let addedAt: Date?
    
    /// Reading progress percentage
    /// - 0.0 ~ 1.0: reading progress
    /// - nil: not started or unknown
    let readingProgressPercent: Double?
    
    /// Initialize a Book
    init(
        id: String,
        title: String,
        author: String,
        filePath: String? = nil,
        isBuiltIn: Bool = false,
        format: BookFormat = .txt,
        lastReadAt: Date? = nil,
        addedAt: Date? = nil,
        readingProgressPercent: Double? = nil
    ) {
        self.id = id
        self.title = title
        self.author = author
        self.filePath = filePath
        self.isBuiltIn = isBuiltIn
        self.format = format
        self.lastReadAt = lastReadAt
        self.addedAt = addedAt
        self.readingProgressPercent = readingProgressPercent
    }
    
    /// Create a book from a TXT file
    static func fromTxtFile(title: String, filePath: String) -> Book {
        let now = Date()
        let id = "\(Int(now.timeIntervalSince1970 * 1000))"
        
        return Book(
            id: id,
            title: title,
            author: "未知作者",
            filePath: filePath,
            isBuiltIn: false,
            format: .txt,
            lastReadAt: nil,
            addedAt: now,
            readingProgressPercent: nil
        )
    }
    
    /// Create a book from an EPUB file
    static func fromEpubFile(title: String, filePath: String) -> Book {
        let now = Date()
        let id = "\(Int(now.timeIntervalSince1970 * 1000))"
        
        return Book(
            id: id,
            title: title,
            author: "未知作者",
            filePath: filePath,
            isBuiltIn: false,
            format: .epub,
            lastReadAt: nil,
            addedAt: now,
            readingProgressPercent: nil
        )
    }
    
    /// Create a copy with optional field updates
    func copyWith(
        id: String? = nil,
        title: String? = nil,
        author: String? = nil,
        filePath: String? = nil,
        isBuiltIn: Bool? = nil,
        format: BookFormat? = nil,
        lastReadAt: Date? = nil,
        addedAt: Date? = nil,
        readingProgressPercent: Double? = nil
    ) -> Book {
        return Book(
            id: id ?? self.id,
            title: title ?? self.title,
            author: author ?? self.author,
            filePath: filePath ?? self.filePath,
            isBuiltIn: isBuiltIn ?? self.isBuiltIn,
            format: format ?? self.format,
            lastReadAt: lastReadAt ?? self.lastReadAt,
            addedAt: addedAt ?? self.addedAt,
            readingProgressPercent: readingProgressPercent ?? self.readingProgressPercent
        )
    }
    
    /// Sample books list (static singleton)
    static let sampleBooks: [Book] = [
        Book(
            id: "sample_santi",
            title: "三体",
            author: "刘慈欣",
            isBuiltIn: true,
            format: .txt,
            addedAt: Date(timeIntervalSince1970: 1704067200) // 2024-01-01
        ),
        Book(
            id: "sample_liulang",
            title: "流浪地球",
            author: "刘慈欣",
            isBuiltIn: true,
            format: .txt,
            addedAt: Date(timeIntervalSince1970: 1704067200)
        ),
        Book(
            id: "sample_qiuzhuang",
            title: "球状闪电",
            author: "刘慈欣",
            isBuiltIn: true,
            format: .txt,
            addedAt: Date(timeIntervalSince1970: 1704067200)
        )
    ]
    
    /// Formatted last read time
    var formattedLastReadAt: String {
        guard let lastReadAt = lastReadAt else {
            return "尚未阅读"
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter.string(from: lastReadAt)
    }
    
    static func == (lhs: Book, rhs: Book) -> Bool {
        return lhs.id == rhs.id
    }
}

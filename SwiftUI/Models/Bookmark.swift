import Foundation

/// Bookmark data model
///
/// Used to save user-marked positions during reading
struct Bookmark: Identifiable, Codable {
    /// Unique identifier for the bookmark
    let id: String
    
    /// ID of the book this bookmark belongs to
    let bookId: String
    
    /// Scroll position (pixel offset)
    /// Corresponds to ScrollView offset
    let offset: Double
    
    /// Creation time
    let createdAt: Date
    
    /// Preview text (optional)
    /// A small snippet of text from near the bookmark position
    let previewText: String?
    
    /// Initialize a bookmark
    init(
        id: String,
        bookId: String,
        offset: Double,
        createdAt: Date,
        previewText: String? = nil
    ) {
        self.id = id
        self.bookId = bookId
        self.offset = offset
        self.createdAt = createdAt
        self.previewText = previewText
    }
    
    /// Create a new bookmark
    /// Automatically generates ID and creation time
    static func create(
        bookId: String,
        offset: Double,
        previewText: String? = nil
    ) -> Bookmark {
        let now = Date()
        let id = "\(Int(now.timeIntervalSince1970 * 1000))"
        
        return Bookmark(
            id: id,
            bookId: bookId,
            offset: offset,
            createdAt: now,
            previewText: previewText
        )
    }
    
    /// Formatted creation time
    /// Format: MM-dd HH:mm
    var formattedTime: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd HH:mm"
        return formatter.string(from: createdAt)
    }
}

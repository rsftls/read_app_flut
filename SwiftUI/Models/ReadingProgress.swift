import Foundation

/// Reading progress data model
///
/// Saves the reading position (scroll offset) for a book
struct ReadingProgress: Codable {
    /// Book ID
    let bookId: String
    
    /// Scroll position (pixel offset)
    let offset: Double
    
    init(bookId: String, offset: Double) {
        self.bookId = bookId
        self.offset = offset
    }
}

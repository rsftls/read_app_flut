import Foundation
import Combine

/// Bookmark view model
///
/// Manages bookmarks for a specific book
class BookmarkViewModel: ObservableObject {
    @Published var bookmarks: [Bookmark] = []
    
    private let bookId: String
    private var bookmarksKey: String {
        "bookmarks_\(bookId)"
    }
    
    init(bookId: String) {
        self.bookId = bookId
        loadBookmarks()
    }
    
    /// Load bookmarks for the book
    func loadBookmarks() {
        if let loaded = UserDefaultsService.load([Bookmark].self, forKey: bookmarksKey) {
            bookmarks = loaded.sorted { $0.createdAt > $1.createdAt } // Newest first
            print("[BookmarkViewModel] ✓ Loaded \(bookmarks.count) bookmarks for book \(bookId)")
        } else {
            bookmarks = []
            print("[BookmarkViewModel] No bookmarks found for book \(bookId)")
        }
    }
    
    /// Save bookmarks
    private func saveBookmarks() {
        UserDefaultsService.save(bookmarks, forKey: bookmarksKey)
        print("[BookmarkViewModel] ✓ Saved \(bookmarks.count) bookmarks for book \(bookId)")
    }
    
    /// Add a bookmark
    func addBookmark(offset: Double, previewText: String?) {
        let bookmark = Bookmark.create(
            bookId: bookId,
            offset: offset,
            previewText: previewText
        )
        bookmarks.insert(bookmark, at: 0) // Insert at beginning
        saveBookmarks()
        print("[BookmarkViewModel] ✓ Added bookmark at offset \(offset)")
    }
    
    /// Delete a bookmark
    func deleteBookmark(_ bookmark: Bookmark) {
        bookmarks.removeAll { $0.id == bookmark.id }
        saveBookmarks()
        print("[BookmarkViewModel] ✓ Deleted bookmark \(bookmark.id)")
    }
    
    /// Clear all bookmarks for the book
    func clearBookmarks() {
        bookmarks = []
        UserDefaultsService.remove(forKey: bookmarksKey)
        print("[BookmarkViewModel] ✓ Cleared all bookmarks for book \(bookId)")
    }
}

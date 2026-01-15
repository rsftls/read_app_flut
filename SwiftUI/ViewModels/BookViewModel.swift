import Foundation
import Combine

/// Sort mode for bookshelf
enum BookshelfSortMode: String, CaseIterable {
    case recentRead = "recentRead"
    case title = "title"
    case addedTime = "addedTime"
    
    var displayName: String {
        switch self {
        case .recentRead: return "按最近阅读"
        case .title: return "按书名"
        case .addedTime: return "按添加时间"
        }
    }
}

/// Book view model
///
/// Manages the bookshelf: loading, saving, adding, and removing books
class BookViewModel: ObservableObject {
    static let shared = BookViewModel()
    
    @Published var books: [Book] = []
    @Published var isLoading = false
    
    private let booksKey = "bookshelf_books"
    private let progressPercentKey = "reading_progress_percent_map"
    
    private init() {}
    
    /// Load all books (sample books + imported books)
    @MainActor
    func loadBooks() async -> [Book] {
        isLoading = true
        defer { isLoading = false }
        
        // Start with sample books
        var allBooks = Book.sampleBooks
        
        // Load imported books
        if let importedBooks = UserDefaultsService.load([Book].self, forKey: booksKey) {
            allBooks.append(contentsOf: importedBooks)
            print("[BookViewModel] ✓ Loaded \(Book.sampleBooks.count) sample books + \(importedBooks.count) imported books")
        } else {
            print("[BookViewModel] No imported books found")
        }
        
        // Load reading progress percent map
        let percentMap = UserDefaultsService.load([String: Double].self, forKey: progressPercentKey) ?? [:]
        
        // Apply reading progress to all books
        allBooks = allBooks.map { book in
            if let percent = percentMap[book.id] {
                return book.copyWith(readingProgressPercent: percent)
            }
            return book
        }
        
        books = allBooks
        return allBooks
    }
    
    /// Save books (only imported books)
    private func saveBooks() {
        let importedBooks = books.filter { !$0.isBuiltIn }
        UserDefaultsService.save(importedBooks, forKey: booksKey)
        print("[BookViewModel] ✓ Saved \(importedBooks.count) imported books")
    }
    
    /// Add a book
    @MainActor
    func addBook(_ book: Book) async {
        // Check if already exists
        if books.contains(where: { $0.id == book.id }) {
            print("[BookViewModel] Book already exists: \(book.title)")
            return
        }
        
        books.append(book)
        saveBooks()
        print("[BookViewModel] ✓ Added book: \(book.title)")
    }
    
    /// Remove a book
    @MainActor
    func removeBook(_ book: Book) async -> Bool {
        // Cannot remove built-in books
        if book.isBuiltIn {
            print("[BookViewModel] ⚠️ Cannot remove built-in book: \(book.title)")
            return false
        }
        
        // Remove from list
        books.removeAll { $0.id == book.id }
        saveBooks()
        
        // Clean up related data
        UserDefaultsService.remove(forKey: "reading_progress_\(book.id)")
        UserDefaultsService.remove(forKey: "bookmarks_\(book.id)")
        
        print("[BookViewModel] ✓ Removed book: \(book.title)")
        return true
    }
    
    /// Update last read time
    @MainActor
    func updateLastReadAt(_ bookId: String) async {
        guard let index = books.firstIndex(where: { $0.id == bookId }) else {
            print("[BookViewModel] Book not found: \(bookId)")
            return
        }
        
        books[index] = books[index].copyWith(lastReadAt: Date())
        saveBooks()
        print("[BookViewModel] ✓ Updated last read time: \(books[index].title)")
    }
    
    /// Update reading progress percent
    @MainActor
    func updateReadingProgressPercent(_ bookId: String, percent: Double) async {
        let validPercent = min(max(percent, 0.0), 1.0)
        
        // Update in books array
        if let index = books.firstIndex(where: { $0.id == bookId }) {
            books[index] = books[index].copyWith(readingProgressPercent: validPercent)
            saveBooks()
        }
        
        // Save to percent map (for sample books too)
        var percentMap = UserDefaultsService.load([String: Double].self, forKey: progressPercentKey) ?? [:]
        percentMap[bookId] = validPercent
        UserDefaultsService.save(percentMap, forKey: progressPercentKey)
        
        print("[BookViewModel] ✓ Updated reading progress: bookId=\(bookId), percent=\(Int(validPercent * 100))%")
    }
    
    /// Update book info (title and author)
    @MainActor
    func updateBookInfo(bookId: String, title: String, author: String) async {
        guard let index = books.firstIndex(where: { $0.id == bookId }) else {
            print("[BookViewModel] Book not found: \(bookId)")
            return
        }
        
        // Cannot edit built-in books
        if books[index].isBuiltIn {
            print("[BookViewModel] Cannot edit built-in book")
            return
        }
        
        books[index] = books[index].copyWith(
            title: title.isEmpty ? books[index].title : title,
            author: author
        )
        saveBooks()
        print("[BookViewModel] ✓ Updated book info: \(books[index].title)")
    }
}

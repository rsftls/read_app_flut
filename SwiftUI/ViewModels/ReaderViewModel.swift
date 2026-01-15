import Foundation
import Combine

/// Reader view model
///
/// Manages reader state including content, settings, progress, bookmarks, and search
class ReaderViewModel: ObservableObject {
    @Published var content: String = ""
    @Published var settings: ReaderSettings
    @Published var isLoading = true
    @Published var chapters: [Chapter] = []
    @Published var searchResults: [TextSearchResult] = []
    
    let book: Book
    let bookmarkVM: BookmarkViewModel
    
    private var savedOffset: Double?
    private let settingsKey = "reader_settings"
    private var progressKey: String { "reading_progress_\(book.id)" }
    
    init(book: Book) {
        self.book = book
        self.settings = UserDefaultsService.load(ReaderSettings.self, forKey: settingsKey) ?? .defaultSettings()
        self.bookmarkVM = BookmarkViewModel(bookId: book.id)
    }
    
    /// Initialize: load content, progress, and parse chapters
    @MainActor
    func initialize() async {
        isLoading = true
        
        // Load reading progress
        if let progress = UserDefaultsService.load(ReadingProgress.self, forKey: progressKey) {
            savedOffset = progress.offset
            print("[ReaderViewModel] ✓ Loaded progress: offset=\(progress.offset)")
        }
        
        // Load content
        await loadContent()
        
        // Parse chapters (for TXT books only)
        if book.format == .txt && !content.isEmpty {
            parseChapters()
        }
        
        isLoading = false
    }
    
    /// Load book content
    @MainActor
    private func loadContent() async {
        if let filePath = book.filePath {
            // Imported book - read from file
            do {
                content = try await FileService.readFileContent(filePath)
                print("[ReaderViewModel] ✓ Loaded content from file")
            } catch {
                content = "文件读取失败：\(error)"
                print("[ReaderViewModel] ✗ Failed to load content: \(error)")
            }
        } else {
            // Sample book - use sample content
            content = FileService.getSampleContent(for: book.id)
            print("[ReaderViewModel] Using sample content")
        }
    }
    
    /// Parse chapters from TXT content
    @MainActor
    private func parseChapters() {
        print("[ReaderViewModel] Parsing chapters...")
        
        let lines = content.split(separator: "\n", omittingEmptySubsequences: false)
        
        // Match common Chinese chapter patterns
        let pattern = #"^第[一二三四五六七八九十百千0-9]+[章节回卷部]\s*.*"#
        let regex = try? NSRegularExpression(pattern: pattern, options: [])
        
        var parsedChapters: [Chapter] = []
        var charIndex = 0
        var chapterNumber = 1
        
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            let range = NSRange(trimmed.startIndex..., in: trimmed)
            
            if let _ = regex?.firstMatch(in: trimmed, range: range) {
                parsedChapters.append(Chapter(
                    index: charIndex,
                    title: trimmed,
                    number: chapterNumber
                ))
                chapterNumber += 1
            }
            
            charIndex += line.count + 1 // +1 for newline
        }
        
        // If no chapters detected, add a default "全文" chapter
        if parsedChapters.isEmpty {
            parsedChapters.append(Chapter(index: 0, title: "全文", number: 1))
            print("[ReaderViewModel] No chapters detected, added default chapter")
        } else {
            print("[ReaderViewModel] ✓ Detected \(parsedChapters.count) chapters")
        }
        
        chapters = parsedChapters
    }
    
    /// Save reading progress
    func saveProgress(offset: Double) {
        let progress = ReadingProgress(bookId: book.id, offset: offset)
        UserDefaultsService.save(progress, forKey: progressKey)
        print("[ReaderViewModel] ✓ Saved progress: offset=\(offset)")
    }
    
    /// Save settings
    func saveSettings() {
        UserDefaultsService.save(settings, forKey: settingsKey)
        print("[ReaderViewModel] ✓ Saved reader settings")
    }
    
    /// Search in content
    @MainActor
    func search(query: String) {
        guard !query.isEmpty else {
            searchResults = []
            return
        }
        
        var results: [TextSearchResult] = []
        let lowercased = content.lowercased()
        let searchQuery = query.lowercased()
        
        var searchRange = lowercased.startIndex..<lowercased.endIndex
        
        while let range = lowercased.range(of: searchQuery, range: searchRange) {
            let index = lowercased.distance(from: lowercased.startIndex, to: range.lowerBound)
            
            // Extract snippet (30 chars before and after)
            let snippetStart = content.index(range.lowerBound, offsetBy: -30, limitedBy: content.startIndex) ?? content.startIndex
            let snippetEnd = content.index(range.upperBound, offsetBy: 30, limitedBy: content.endIndex) ?? content.endIndex
            let snippet = String(content[snippetStart..<snippetEnd])
                .replacingOccurrences(of: "\n", with: " ")
                .trimmingCharacters(in: .whitespaces)
            
            results.append(TextSearchResult(index: index, snippet: snippet))
            
            // Continue searching after this match
            searchRange = range.upperBound..<lowercased.endIndex
            
            // Limit results to avoid performance issues
            if results.count >= 100 {
                break
            }
        }
        
        searchResults = results
        print("[ReaderViewModel] ✓ Found \(results.count) search results for '\(query)'")
    }
    
    /// Get saved scroll offset
    func getSavedOffset() -> Double? {
        return savedOffset
    }
}

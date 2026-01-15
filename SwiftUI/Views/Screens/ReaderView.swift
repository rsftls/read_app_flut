import SwiftUI

/// Reader view (reading screen)
///
/// Displays book content with scrolling, bookmarks, search, and settings
struct ReaderView: View {
    let book: Book
    
    @StateObject private var readerVM: ReaderViewModel
    @State private var scrollOffset: CGFloat = 0
    @State private var showingBookmarks = false
    @State private var showingSettings = false
    @State private var showingSearch = false
    @State private var showingChapters = false
    
    init(book: Book) {
        self.book = book
        _readerVM = StateObject(wrappedValue: ReaderViewModel(book: book))
    }
    
    var themeColors: ThemeColors {
        ThemeColors.forTheme(readerVM.settings.theme)
    }
    
    var body: some View {
        ZStack {
            themeColors.background.ignoresSafeArea()
            
            if readerVM.isLoading {
                ProgressView()
                    .tint(themeColors.text)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        Text(readerVM.content)
                            .font(.system(size: readerVM.settings.fontSize))
                            .foregroundColor(themeColors.text)
                            .padding()
                            .id("content")
                    }
                    .onAppear {
                        // Restore scroll position
                        if let savedOffset = readerVM.getSavedOffset() {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                // TODO(cloud-migrate): SwiftUI ScrollView position restoration
                                // is different from Flutter. This is a simplified approach.
                                // A more accurate implementation would track the actual
                                // scroll offset using a preference key.
                                print("[ReaderView] Saved offset: \(savedOffset)")
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(book.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(themeColors.background, for: .navigationBar)
        .toolbarColorScheme(readerVM.settings.theme == .night ? .dark : .light, for: .navigationBar)
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                // Add bookmark
                Button(action: addBookmark) {
                    Image(systemName: "bookmark.fill")
                }
                .foregroundColor(themeColors.text)
                
                // View bookmarks
                Button(action: { showingBookmarks = true }) {
                    Image(systemName: "book.closed")
                }
                .foregroundColor(themeColors.text)
                .badge(readerVM.bookmarkVM.bookmarks.count)
                
                // Chapter list (TXT only)
                if book.format == .txt && !readerVM.chapters.isEmpty {
                    Button(action: { showingChapters = true }) {
                        Image(systemName: "list.bullet")
                    }
                    .foregroundColor(themeColors.text)
                }
                
                // Search
                Button(action: { showingSearch = true }) {
                    Image(systemName: "magnifyingglass")
                }
                .foregroundColor(themeColors.text)
                
                // Settings
                Button(action: { showingSettings = true }) {
                    Image(systemName: "textformat.size")
                }
                .foregroundColor(themeColors.text)
            }
        }
        .task {
            await readerVM.initialize()
        }
        .onDisappear {
            // Save progress when leaving
            saveProgress()
            saveLastReadTime()
        }
        .sheet(isPresented: $showingBookmarks) {
            BookmarkListSheet(
                bookmarks: readerVM.bookmarkVM.bookmarks,
                onBookmarkTap: { bookmark in
                    // TODO(cloud-migrate): Jump to bookmark offset
                    print("[ReaderView] Jump to bookmark at offset: \(bookmark.offset)")
                    showingBookmarks = false
                },
                onBookmarkDelete: { bookmark in
                    readerVM.bookmarkVM.deleteBookmark(bookmark)
                }
            )
        }
        .sheet(isPresented: $showingSettings) {
            ReaderSettingsSheet(
                settings: $readerVM.settings,
                onSave: {
                    readerVM.saveSettings()
                }
            )
        }
        .sheet(isPresented: $showingSearch) {
            SearchPanel(
                content: readerVM.content,
                onResultTap: { result in
                    // TODO(cloud-migrate): Jump to search result
                    print("[ReaderView] Jump to search result at index: \(result.index)")
                    showingSearch = false
                }
            )
        }
        .sheet(isPresented: $showingChapters) {
            chapterListSheet
        }
    }
    
    private var chapterListSheet: some View {
        NavigationView {
            List(readerVM.chapters) { chapter in
                Button(action: {
                    // TODO(cloud-migrate): Jump to chapter
                    print("[ReaderView] Jump to chapter: \(chapter.title)")
                    showingChapters = false
                }) {
                    HStack {
                        Text("\(chapter.number)")
                            .font(.caption)
                            .foregroundColor(.white)
                            .frame(width: 30, height: 30)
                            .background(Color.blue)
                            .cornerRadius(15)
                        
                        Text(chapter.title)
                            .font(.body)
                        
                        Spacer()
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("章节目录 (共 \(readerVM.chapters.count) 章)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") {
                        showingChapters = false
                    }
                }
            }
        }
    }
    
    private func addBookmark() {
        // Get current scroll offset (simplified - actual implementation needs preference keys)
        let offset = scrollOffset
        
        // Extract preview text
        let previewText = String(readerVM.content.prefix(100))
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespaces)
        
        readerVM.bookmarkVM.addBookmark(offset: offset, previewText: previewText)
        
        print("[ReaderView] ✓ 书签已添加")
    }
    
    private func saveProgress() {
        // TODO(cloud-migrate): SwiftUI doesn't have direct ScrollController equivalent
        // This would require implementing a PreferenceKey to track scroll offset
        readerVM.saveProgress(offset: scrollOffset)
        
        // Save progress percentage
        // For a more accurate implementation, calculate based on actual scroll position
        let percent = min(scrollOffset / 1000.0, 1.0) // Simplified
        Task {
            await BookViewModel.shared.updateReadingProgressPercent(book.id, percent: percent)
        }
    }
    
    private func saveLastReadTime() {
        Task {
            await BookViewModel.shared.updateLastReadAt(book.id)
        }
    }
}

// TODO(cloud-migrate): Scroll position tracking in SwiftUI
// To properly track scroll position in SwiftUI, you need to:
// 1. Create a PreferenceKey to track the scroll offset
// 2. Use .background(GeometryReader) to measure position
// 3. Pass this data up via onPreferenceChange
//
// Example:
//
// struct ScrollOffsetPreferenceKey: PreferenceKey {
//     static var defaultValue: CGFloat = 0
//     static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
//         value = nextValue()
//     }
// }
//
// Then in the ScrollView:
//   .background(
//     GeometryReader { geometry in
//       Color.clear.preference(
//         key: ScrollOffsetPreferenceKey.self,
//         value: geometry.frame(in: .named("scroll")).minY
//       )
//     }
//   )
//   .onPreferenceChange(ScrollOffsetPreferenceKey.self) { value in
//     scrollOffset = -value
//   }

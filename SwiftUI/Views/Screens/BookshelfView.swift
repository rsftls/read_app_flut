import SwiftUI

/// Bookshelf view (main screen)
///
/// Displays all books with search, sort, and import functionality
struct BookshelfView: View {
    @StateObject private var bookVM = BookViewModel.shared
    @State private var searchQuery = ""
    @State private var sortMode: BookshelfSortMode = .recentRead
    @State private var showingSortMenu = false
    @State private var showingImportOptions = false
    @State private var showingExportDialog = false
    @State private var showingImportDialog = false
    @State private var importJsonText = ""
    @State private var selectedBook: Book?
    @State private var showingDeleteConfirmation = false
    @State private var bookToDelete: Book?
    
    var filteredAndSortedBooks: [Book] {
        var books = bookVM.books
        
        // Filter by search query
        if !searchQuery.isEmpty {
            let query = searchQuery.lowercased()
            books = books.filter {
                $0.title.lowercased().contains(query) ||
                $0.author.lowercased().contains(query)
            }
        }
        
        // Sort
        switch sortMode {
        case .recentRead:
            books.sort { a, b in
                if a.lastReadAt == nil && b.lastReadAt == nil { return false }
                if a.lastReadAt == nil { return false }
                if b.lastReadAt == nil { return true }
                return a.lastReadAt! > b.lastReadAt!
            }
        case .title:
            books.sort { $0.title < $1.title }
        case .addedTime:
            books.sort { a, b in
                if a.addedAt == nil && b.addedAt == nil { return false }
                if a.addedAt == nil { return false }
                if b.addedAt == nil { return true }
                return a.addedAt! > b.addedAt!
            }
        }
        
        return books
    }
    
    var lastReadBook: Book? {
        bookVM.books
            .filter { $0.lastReadAt != nil }
            .max { ($0.lastReadAt ?? .distantPast) < ($1.lastReadAt ?? .distantPast) }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    
                    TextField("搜索书名或作者...", text: $searchQuery)
                        .textFieldStyle(PlainTextFieldStyle())
                    
                    if !searchQuery.isEmpty {
                        Button(action: { searchQuery = "" }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
                .padding()
                
                // Continue reading card
                if let lastBook = lastReadBook {
                    continueReadingCard(lastBook)
                }
                
                // Books list
                if bookVM.isLoading {
                    Spacer()
                    ProgressView()
                    Spacer()
                } else if filteredAndSortedBooks.isEmpty {
                    Spacer()
                    Text(searchQuery.isEmpty ?
                         "书架空空如也，点击右上角导入 TXT 或 EPUB 文件吧" :
                         "未找到匹配的书籍")
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding()
                    Spacer()
                } else {
                    ScrollView {
                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ], spacing: 16) {
                            ForEach(filteredAndSortedBooks) { book in
                                NavigationLink(value: book) {
                                    BookItemView(
                                        book: book,
                                        onTap: { selectedBook = book },
                                        onDelete: {
                                            bookToDelete = book
                                            showingDeleteConfirmation = true
                                        }
                                    )
                                }
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("我的书架")
            .navigationDestination(for: Book.self) { book in
                if book.format == .epub {
                    EPubReaderView(book: book)
                } else {
                    ReaderView(book: book)
                }
            }
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    // Import button
                    Button(action: { showingImportOptions = true }) {
                        Image(systemName: "plus.circle")
                    }
                    
                    // Sort button
                    Button(action: { showingSortMenu = true }) {
                        Image(systemName: "arrow.up.arrow.down")
                    }
                    
                    // More menu
                    Menu {
                        Button(action: { exportData() }) {
                            Label("导出数据 (JSON)", systemImage: "square.and.arrow.up")
                        }
                        Button(action: { showingImportDialog = true }) {
                            Label("导入数据 (JSON)", systemImage: "square.and.arrow.down")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .task {
                await bookVM.loadBooks()
                loadSortMode()
            }
            .confirmationDialog("导入书籍", isPresented: $showingImportOptions) {
                Button("导入 TXT 文件") {
                    // TODO(cloud-migrate): Implement file picker
                    print("Import TXT - requires UIDocumentPickerViewController")
                }
                Button("导入 EPUB 文件") {
                    // TODO(cloud-migrate): Implement file picker
                    print("Import EPUB - requires UIDocumentPickerViewController")
                }
                Button("取消", role: .cancel) {}
            }
            .confirmationDialog("排序方式", isPresented: $showingSortMenu) {
                ForEach(BookshelfSortMode.allCases, id: \.self) { mode in
                    Button(mode.displayName) {
                        sortMode = mode
                        saveSortMode()
                    }
                }
                Button("取消", role: .cancel) {}
            }
            .alert("确认删除", isPresented: $showingDeleteConfirmation, presenting: bookToDelete) { book in
                Button("取消", role: .cancel) {}
                Button("删除", role: .destructive) {
                    Task {
                        _ = await bookVM.removeBook(book)
                    }
                }
            } message: { book in
                Text("确定要删除《\(book.title)》吗？\n\n删除后将无法恢复，相关的阅读进度和书签也会被清除。")
            }
            .alert("导入数据", isPresented: $showingImportDialog) {
                TextField("粘贴 JSON 数据...", text: $importJsonText, axis: .vertical)
                    .lineLimit(5...10)
                Button("取消", role: .cancel) {
                    importJsonText = ""
                }
                Button("导入") {
                    Task {
                        await importData()
                        importJsonText = ""
                    }
                }
            } message: {
                Text("请粘贴备份的 JSON 数据")
            }
        }
    }
    
    private func continueReadingCard(_ book: Book) -> some View {
        NavigationLink(value: book) {
            HStack {
                VStack(alignment: .leading, spacing: 8) {
                    Text("继续阅读")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Text(book.title)
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    if let progress = book.readingProgressPercent {
                        Text("进度: \(Int(progress * 100))%")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .foregroundColor(.secondary)
            }
            .padding()
            .background(Color.blue.opacity(0.1))
            .cornerRadius(12)
            .padding(.horizontal)
            .padding(.bottom, 8)
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private func loadSortMode() {
        if let modeString = UserDefaultsService.loadString(forKey: "bookshelf_sort_mode"),
           let mode = BookshelfSortMode(rawValue: modeString) {
            sortMode = mode
        }
    }
    
    private func saveSortMode() {
        UserDefaultsService.saveString(sortMode.rawValue, forKey: "bookshelf_sort_mode")
    }
    
    private func exportData() {
        Task {
            let jsonString = await BackupService.exportBackupAsJson()
            UIPasteboard.general.string = jsonString
            
            // Show success message
            print("✓ 数据已导出到剪贴板: \(jsonString.count) 字符")
        }
    }
    
    private func importData() async {
        guard let backup = BackupService.tryParseBackup(importJsonText) else {
            print("✗ JSON 格式不正确")
            return
        }
        
        let stats = BackupService.getBackupStats(backup)
        print("导入数据: \(stats)")
        
        await BackupService.restoreBackup(backup)
        await bookVM.loadBooks()
        
        print("✓ 数据导入成功")
    }
}

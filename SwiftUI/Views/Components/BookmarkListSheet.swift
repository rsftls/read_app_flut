import SwiftUI

/// Bookmark list sheet
///
/// Bottom sheet showing all bookmarks for a book
struct BookmarkListSheet: View {
    let bookmarks: [Bookmark]
    let onBookmarkTap: (Bookmark) -> Void
    let onBookmarkDelete: (Bookmark) -> Void
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            List {
                if bookmarks.isEmpty {
                    Text("暂无书签")
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .listRowBackground(Color.clear)
                } else {
                    ForEach(bookmarks) { bookmark in
                        Button(action: {
                            onBookmarkTap(bookmark)
                        }) {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Image(systemName: "bookmark.fill")
                                        .foregroundColor(.blue)
                                    Text(bookmark.formattedTime)
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                                
                                if let preview = bookmark.previewText {
                                    Text(preview)
                                        .font(.body)
                                        .foregroundColor(.primary)
                                        .lineLimit(2)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                onBookmarkDelete(bookmark)
                            } label: {
                                Label("删除", systemImage: "trash")
                            }
                        }
                    }
                }
            }
            .navigationTitle("书签 (\(bookmarks.count))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") {
                        dismiss()
                    }
                }
            }
        }
    }
}

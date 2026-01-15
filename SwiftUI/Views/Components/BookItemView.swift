import SwiftUI

/// Book item view component
///
/// Displays a single book card with title, author, and progress
struct BookItemView: View {
    let book: Book
    let onTap: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 12) {
                // Book icon
                HStack {
                    Image(systemName: book.format == .txt ? "doc.text.fill" : "book.fill")
                        .font(.system(size: 40))
                        .foregroundColor(.blue)
                    
                    Spacer()
                    
                    // Delete button (only for non-built-in books)
                    if !book.isBuiltIn {
                        Button(action: onDelete) {
                            Image(systemName: "trash")
                                .foregroundColor(.red)
                        }
                        .buttonStyle(BorderlessButtonStyle())
                    }
                }
                
                // Title
                Text(book.title)
                    .font(.headline)
                    .foregroundColor(.primary)
                    .lineLimit(2)
                
                // Author
                Text(book.author)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                
                // Reading progress bar (if available)
                if let progress = book.readingProgressPercent {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("阅读进度")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("\(Int(progress * 100))%")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        GeometryReader { geometry in
                            ZStack(alignment: .leading) {
                                // Background
                                Rectangle()
                                    .fill(Color.gray.opacity(0.2))
                                
                                // Progress
                                Rectangle()
                                    .fill(Color.blue)
                                    .frame(width: geometry.size.width * CGFloat(progress))
                            }
                        }
                        .frame(height: 4)
                        .cornerRadius(2)
                    }
                }
                
                // Last read time
                Text(book.formattedLastReadAt)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

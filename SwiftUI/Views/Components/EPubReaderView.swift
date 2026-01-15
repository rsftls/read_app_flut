import SwiftUI

/// EPUB Reader placeholder view
///
/// Displays a friendly message that EPUB reading is not implemented
struct EPubReaderView: View {
    let book: Book
    
    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                Image(systemName: "book")
                    .font(.system(size: 100))
                    .foregroundColor(.gray.opacity(0.4))
                
                Text("当前版本暂不支持 EPUB 阅读")
                    .font(.title2)
                    .fontWeight(.bold)
                    .multilineTextAlignment(.center)
                
                Text("请使用以下方式阅读 EPUB 电子书：")
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                
                VStack(spacing: 16) {
                    suggestionCard(
                        icon: "iphone",
                        title: "使用专业 EPUB 阅读器",
                        description: "推荐使用 Apple Books 或其他专业阅读 App"
                    )
                    
                    suggestionCard(
                        icon: "doc.text",
                        title: "转换为 TXT 格式",
                        description: "使用在线工具将 EPUB 转换为 TXT 后导入"
                    )
                    
                    suggestionCard(
                        icon: "laptopcomputer",
                        title: "Web 版本",
                        description: "在电脑浏览器中访问 Web 版本可能支持更多格式"
                    )
                }
                
                // Book info
                VStack(spacing: 8) {
                    HStack {
                        Image(systemName: "info.circle")
                        Text("当前书籍")
                            .fontWeight(.bold)
                    }
                    .foregroundColor(.blue)
                    
                    Text(book.title)
                        .font(.headline)
                    
                    if !book.author.isEmpty {
                        Text("作者：\(book.author)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
                .padding()
                .background(Color.blue.opacity(0.1))
                .cornerRadius(12)
            }
            .padding(32)
        }
        .navigationTitle(book.title)
        .navigationBarTitleDisplayMode(.inline)
    }
    
    private func suggestionCard(icon: String, title: String, description: String) -> some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 32))
                .foregroundColor(.blue)
                .frame(width: 40)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                
                Text(description)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

// TODO(cloud-migrate): To properly support EPUB reading on iOS, you need to:
// 1. Use a library like EPUBKit or FolioReaderKit
// 2. Parse the EPUB file structure (it's a ZIP containing HTML/XHTML files)
// 3. Extract chapters and content
// 4. Render HTML content in a WKWebView or native SwiftUI views
// 5. Implement navigation between chapters
// 6. Handle images and styles
//
// This is a complex feature that requires significant additional code.

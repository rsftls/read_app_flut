import SwiftUI

/// Search panel
///
/// Text search UI for finding content in books
struct SearchPanel: View {
    let content: String
    let onResultTap: (TextSearchResult) -> Void
    
    @State private var searchQuery = ""
    @State private var searchResults: [TextSearchResult] = []
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            VStack {
                // Search field
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    
                    TextField("搜索书中内容...", text: $searchQuery)
                        .textFieldStyle(PlainTextFieldStyle())
                        .onChange(of: searchQuery) { _, newValue in
                            performSearch(query: newValue)
                        }
                    
                    if !searchQuery.isEmpty {
                        Button(action: {
                            searchQuery = ""
                            searchResults = []
                        }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(10)
                .padding()
                
                // Results list
                if searchResults.isEmpty && !searchQuery.isEmpty {
                    Text("未找到匹配结果")
                        .foregroundColor(.secondary)
                        .frame(maxHeight: .infinity)
                } else if searchResults.isEmpty {
                    Text("输入关键词开始搜索")
                        .foregroundColor(.secondary)
                        .frame(maxHeight: .infinity)
                } else {
                    List(searchResults) { result in
                        Button(action: {
                            onResultTap(result)
                        }) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(result.snippet)
                                    .font(.body)
                                    .foregroundColor(.primary)
                                    .lineLimit(2)
                                
                                Text("位置: 第 \(result.index) 字符")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .listStyle(PlainListStyle())
                }
                
                if !searchResults.isEmpty {
                    Text("找到 \(searchResults.count) 个结果")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.bottom, 8)
                }
            }
            .navigationTitle("搜索")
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
    
    private func performSearch(query: String) {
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
            
            searchRange = range.upperBound..<lowercased.endIndex
            
            // Limit to 100 results
            if results.count >= 100 {
                break
            }
        }
        
        searchResults = results
    }
}

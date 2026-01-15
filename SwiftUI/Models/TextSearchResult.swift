import Foundation

/// Text search result model
///
/// Represents a single match in a full-text search
struct TextSearchResult: Identifiable {
    /// Character index in the full text
    let index: Int
    
    /// Matched text snippet
    let snippet: String
    
    var id: Int { index }
    
    init(index: Int, snippet: String) {
        self.index = index
        self.snippet = snippet
    }
}

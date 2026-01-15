import Foundation

/// Chapter model
///
/// Represents a chapter in a book
struct Chapter: Identifiable {
    /// Chapter's starting character index in the full text
    let index: Int
    
    /// Chapter title
    let title: String
    
    /// Chapter number (starts from 1)
    let number: Int
    
    var id: Int { index }
    
    init(index: Int, title: String, number: Int) {
        self.index = index
        self.title = title
        self.number = number
    }
}

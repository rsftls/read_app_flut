import Foundation

/// Book format enumeration
///
/// Defines supported book format types
enum BookFormat: String, Codable, CaseIterable {
    /// TXT format - plain text
    case txt
    
    /// EPUB format - electronic publication standard
    case epub
}

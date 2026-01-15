# Swift/SwiftUI Migration

This directory contains the migrated Swift/SwiftUI version of the Flutter reading app.

## Files Created: 22 Swift Files

### Models (8 files)
- `BookFormat.swift` - Book format enum (TXT/EPUB)
- `Book.swift` - Main book model with sample books
- `Bookmark.swift` - Bookmark model
- `Chapter.swift` - Chapter model
- `ReaderSettings.swift` - Reading settings + themes
- `ReadingProgress.swift` - Progress tracking
- `TextSearchResult.swift` - Search results
- `AppBackup.swift` - Backup data structure

### Services (3 files)
- `UserDefaultsService.swift` - Persistent storage wrapper
- `FileService.swift` - File import/reading (⚠️ needs file picker implementation)
- `BackupService.swift` - Export/import data as JSON

### ViewModels (3 files)
- `BookViewModel.swift` - Manages bookshelf
- `BookmarkViewModel.swift` - Manages bookmarks per book
- `ReaderViewModel.swift` - Manages reader state

### Views/Components (5 files)
- `BookItemView.swift` - Book card component
- `BookmarkListSheet.swift` - Bookmark list sheet
- `ReaderSettingsSheet.swift` - Settings sheet
- `SearchPanel.swift` - Search UI
- `EPubReaderView.swift` - EPUB placeholder (⚠️ not implemented)

### Views/Screens (2 files)
- `BookshelfView.swift` - Main bookshelf screen
- `ReaderView.swift` - Reading screen (⚠️ scroll tracking simplified)

### App (1 file)
- `ReadingApp.swift` - Main app entry point

## Quick Start

### 1. Create Xcode Project
```bash
# File -> New -> Project -> iOS App
# Name: ReadingApp
# Interface: SwiftUI
# Language: Swift
```

### 2. Add Swift Files
Drag all files from `SwiftUI/` into your Xcode project.

### 3. Build and Run
Press ⌘R to build and run in iOS Simulator.

## Known Issues / TODOs

⚠️ **File Picking** (HIGH priority)
- File import buttons are placeholders
- Need to implement `UIDocumentPickerViewController`
- See `FileService.swift` for implementation guide

⚠️ **Scroll Position** (MEDIUM priority)  
- Reader scroll tracking is simplified
- Need `PreferenceKey` for accurate offset
- See `ReaderView.swift` for example code

⚠️ **EPUB Reading** (OPTIONAL)
- Currently shows "not supported" placeholder
- Need EPUBKit or custom parser
- See `EPubReaderView.swift` for details

## Migration Notes

- All Flutter code remains untouched in `lib/` directory
- Swift code uses same data structures and logic
- UserDefaults replaces SharedPreferences
- NavigationStack replaces Navigator
- @Published/@StateObject for reactive UI

See `migration_walkthrough.md` in the artifacts directory for full details.

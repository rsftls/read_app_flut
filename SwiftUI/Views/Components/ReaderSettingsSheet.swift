import SwiftUI

/// Reader settings sheet
///
/// Bottom sheet for adjusting font size and theme
struct ReaderSettingsSheet: View {
    @Binding var settings: ReaderSettings
    let onSave: () -> Void
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            Form {
                // Font size section
                Section(header: Text("字体大小")) {
                    VStack(spacing: 16) {
                        HStack {
                            Text("A")
                                .font(.system(size: 14))
                            
                            Slider(value: Binding(
                                get: { settings.fontSize },
                                set: { newValue in
                                    settings = settings.copyWith(fontSize: newValue)
                                }
                            ), in: 14...24, step: 1)
                            
                            Text("A")
                                .font(.system(size: 24))
                        }
                        
                        Text("当前大小: \(Int(settings.fontSize))")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        // Preview text
                        Text("预览文字 Preview Text")
                            .font(.system(size: settings.fontSize))
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color(.systemGray6))
                            .cornerRadius(8)
                    }
                    .padding(.vertical, 8)
                }
                
                // Theme section
                Section(header: Text("阅读主题")) {
                    ForEach(ReaderTheme.allCases, id: \.self) { theme in
                        Button(action: {
                            settings = settings.copyWith(theme: theme)
                        }) {
                            HStack {
                                // Theme preview
                                let colors = ThemeColors.forTheme(theme)
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(colors.background)
                                    .overlay(
                                        Text("Aa")
                                            .font(.headline)
                                            .foregroundColor(colors.text)
                                    )
                                    .frame(width: 60, height: 40)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                                    )
                                
                                // Theme name
                                Text(themeDisplayName(theme))
                                    .foregroundColor(.primary)
                                
                                Spacer()
                                
                                // Selection indicator
                                if settings.theme == theme {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("阅读设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") {
                        onSave()
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func themeDisplayName(_ theme: ReaderTheme) -> String {
        switch theme {
        case .day: return "日间模式"
        case .paper: return "护眼纸张"
        case .night: return "夜间模式"
        }
    }
}

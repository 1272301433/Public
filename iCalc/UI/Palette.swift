import SwiftUI

/// 全局色板：深炭底 + 单一琥珀强调色
enum Palette {
    static let background   = Color(red: 0.071, green: 0.067, blue: 0.059) // #12110F
    static let digitKey     = Color(red: 0.137, green: 0.133, blue: 0.118) // #23221E
    static let functionKey  = Color(red: 0.200, green: 0.192, blue: 0.169) // #33312B
    static let operatorKey  = Color(red: 0.290, green: 0.267, blue: 0.212) // #4A4436
    static let accent       = Color(red: 0.878, green: 0.627, blue: 0.235) // #E0A03C
    static let primaryText  = Color(red: 0.961, green: 0.945, blue: 0.910) // #F5F1E8
    static let secondaryText = Color(red: 0.549, green: 0.529, blue: 0.486) // #8C877C
    static let inkOnAccent  = Color(red: 0.094, green: 0.086, blue: 0.071) // #181614
}
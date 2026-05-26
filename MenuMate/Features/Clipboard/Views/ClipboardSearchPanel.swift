import SwiftUI

struct ClipboardSearchPanel: View {
    let onPick: () -> Void
    @StateObject private var vm = ClipboardViewModel()

    var body: some View {
        ClipboardListView(vm: vm, showSearch: true, onPick: onPick)
            .frame(width: 520, height: 480)
    }
}

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var context

    //CLI stuff
    @State private var isPlayerPresented = ProcessInfo.processInfo.arguments.contains("-playTestMedia")

    private let navigation = LibraryNavigation.shared

    var body: some View {
        Group {
            if navigation.isShowingSetup {
                SetupWizardView {
                    navigation.isShowingSetup = false
                } onFinish: { wantsReview in
                    navigation.wantsReviewFilter = wantsReview
                    navigation.isShowingSetup = false
                }
            } else {
                TvNav()
            }
        }
        .fullScreenCover(isPresented: $isPlayerPresented) {
            PlayerTestView()
        }
        .task { await scanOnLaunch() }
    }


    private func scanOnLaunch() async {
        guard let source = try? context.fetch(FetchDescriptor<LibrarySource>()).first else {
            // No library yet: open setup, whose first screen also offers the demo.
            navigation.isShowingSetup = true
            return
        }
        guard ChocoPanSettings.shared(in: context).autoScanOnLaunch else { return }
        await LibraryRescanner.shared.rescan(source, mode: .episodes, context: context)
    }
}

#Preview {
    ContentView()
        .modelContainer(ChocoPanModelContainer.preview)
}

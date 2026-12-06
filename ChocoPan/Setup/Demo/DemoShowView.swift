import SwiftUI

/// A hardcoded show page for trying ChocoPan without an SMB share. Nothing here is saved to the library.
struct DemoShowView: View {
    let onConnect: () -> Void
    let onBack: () -> Void

    @State private var library = DemoLibrary()
    @State private var isPlaying = false
    @Namespace private var focusScope

    private static let posterWidth: CGFloat = 300
    private var posterHeight: CGFloat { Self.posterWidth * 3 / 2 }

    var body: some View {
        SetupStepScaffold(
            title: "Try ChocoPan",
            subtitle: "A sample show, streamed from the internet. Your own library plays from your SMB share."
        ) {
            HStack(alignment: .top, spacing: 36) {
                Image(DemoContent.posterImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: Self.posterWidth, height: posterHeight)
                    .clipShape(.rect(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 8) {
                    Text(DemoContent.title)
                        .font(.largeTitle)
                        .fontWeight(.bold)

                    Text(DemoContent.detailLine)
                        .font(.title3)
                    Text("Studios: \(DemoContent.studio)")
                        .font(.title3)

                    Text(DemoContent.synopsis)
                        .font(.body)
                        .padding(20)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.regularMaterial, in: .rect(cornerRadius: 12))
                        .padding(.top, 8)

                    Text(DemoContent.credit)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                DemoEpisodeCard(focusScope: focusScope) { isPlaying = true }
            }
            // The card sits far right of the buttons, so moving up from them finds nothing
            // directly above. A full-width focus section sends focus to the card.
            .frame(maxWidth: .infinity, alignment: .leading)
            .focusSection()
        } actions: {
            HStack(spacing: 24) {
                Button("Connect Your Library", action: onConnect)
                    .buttonStyle(.borderedProminent)
                Button("Back", action: onBack)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .focusSection()
        }
        .focusScope(focusScope)
        .fullScreenCover(isPresented: $isPlaying) {
            DemoPlayerView(library: library)
        }
    }
}

#Preview {
    DemoShowView(onConnect: {}, onBack: {})
}

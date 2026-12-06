import SwiftUI

/// The demo's single episode, styled like `EpisodeCard` but driven by `DemoContent` instead of SwiftData.
struct DemoEpisodeCard: View {
    /// When given, the card takes focus first inside this scope.
    var focusScope: Namespace.ID? = nil
    let onPlay: () -> Void

    private var height: CGFloat { EpisodeCard.width * 9 / 16 }

    var body: some View {
        VStack(spacing: 10) {
            playButton

            Text("\(DemoContent.episodeLabel) | \(FormatDuration(seconds: DemoContent.runtimeSeconds))")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .frame(width: EpisodeCard.width)
    }

    @ViewBuilder
    private var playButton: some View {
        if let focusScope {
            button.prefersDefaultFocus(in: focusScope)
        } else {
            button
        }
    }

    private var button: some View {
        Button(action: onPlay) {
            Image(DemoContent.thumbnailImage)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: EpisodeCard.width, height: height)
                .clipShape(.rect(cornerRadius: 10))
                .overlay {
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 64))
                        .foregroundStyle(.white.opacity(0.9))
                        .shadow(radius: 8)
                }
        }
        .buttonStyle(.card)
    }
}

#Preview {
    DemoEpisodeCard {}
}

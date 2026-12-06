import SwiftUI

struct PlayerProgressBar: View {
    let position: Double
    let duration: Double
    var isFocused = false
    var pending: Double?

    /// Minimum space kept between the elapsed and total labels before the total is hidden.
    private static let labelGap: CGFloat = 24

    @State private var elapsedWidth: CGFloat = 0
    @State private var totalWidth: CGFloat = 0

    private var shown: Double { pending ?? position }

    private var fraction: Double {
        guard duration > 0, shown.isFinite else { return 0 }
        return min(max(shown / duration, 0), 1)
    }

    private var trackHeight: CGFloat { isFocused ? 10 : 6 }
    private var tickHeight: CGFloat { isFocused ? 30 : 18 }

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let playhead = width * fraction

            VStack(spacing: 10) {
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(.white.opacity(0.28))
                        .frame(height: trackHeight)

                    Capsule()
                        .fill(.white)
                        .frame(width: playhead, height: trackHeight)

                    RoundedRectangle(cornerRadius: 2)
                        .fill(.white)
                        .frame(width: 4, height: tickHeight)
                        .offset(x: playhead - 2)
                        .shadow(color: .black.opacity(0.5), radius: 3)
                }
                .frame(height: tickHeight)

                let elapsedX = min(max(playhead - elapsedWidth / 2, 0), max(0, width - elapsedWidth))
                let showsTotal = elapsedX + elapsedWidth + Self.labelGap <= width - totalWidth

                ZStack(alignment: .topLeading) {
                    Text(FormatDuration(seconds: shown))
                        .fixedSize()
                        .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { elapsedWidth = $0 }
                        .offset(x: elapsedX)

                    Text(FormatDuration(seconds: duration))
                        .fixedSize()
                        .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { totalWidth = $0 }
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .opacity(showsTotal ? 1 : 0)
                        .animation(.easeOut(duration: 0.18), value: showsTotal)
                }
                .frame(height: 26)
            }
            .frame(maxHeight: .infinity, alignment: .center)
        }
        .frame(height: 72)
        .font(.callout)
        .monospacedDigit()
        .foregroundStyle(.white)
        .opacity(isFocused ? 1 : 0.75)
        .shadow(color: .black.opacity(0.35), radius: 4, y: 1)
        .animation(.easeOut(duration: 0.18), value: isFocused)
    }
}

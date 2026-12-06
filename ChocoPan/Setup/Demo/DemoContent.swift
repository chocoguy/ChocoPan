import Foundation

/// Hardcoded details for the setup demo. Big Buck Bunny is © 2008 Blender Foundation, licensed CC BY 3.0.
nonisolated enum DemoContent {
    static let title = "Big Buck Bunny"
    static let year = 2008
    static let studio = "Blender Foundation"
    static let format = "Short Film"
    static let runtimeSeconds: Double = 596
    static let synopsis = """
        A gentle giant of a rabbit just wants to enjoy a quiet morning in the meadow. \
        When three mischievous rodents start bullying the forest's smaller creatures, \
        and then make the mistake of picking on him, Big Buck hatches a plan of his own.
        """
    static let credit = "© 2008 Blender Foundation · www.bigbuckbunny.org · Licensed under CC BY 3.0"

    /// Streamed over HTTPS from our own server. The file must be an MP4 with its index at the front
    /// (`-movflags +faststart`), served with HTTP Range support so seeking works.
    static let videoURL = URL(string: "https://vanillacoffeesoft.net/Assets/BigBuckBunny.mov")!

    static let posterImage = "DemoPoster"
    static let thumbnailImage = "DemoThumbnail"

    static let episodeLabel = "Episode 1"
    static let episodeFileName = "big_buck_bunny_1080p.mp4"

    static var detailLine: String {
        "\(FormatYear(year: year)) - \(format) - \(FormatDuration(seconds: runtimeSeconds))"
    }
}

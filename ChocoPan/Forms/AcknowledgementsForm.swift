import SwiftUI

/// One open-source component bundled in ChocoPan and the license it ships under.
nonisolated struct Acknowledgement: Identifiable, Hashable, Sendable {
    let name: String
    let notice: String
    let license: String
    let url: String
    /// License text files in the app bundle (Licenses/), shown in order.
    let licenseFiles: [String]

    var id: String { name }

    static let lgpl21 = ["License-LGPL-2.1"]
    static let lgpl3 = ["License-LGPL-3.0", "License-GPL-3.0"]
    static let apache = ["License-Apache-2.0"]

    static let all: [Acknowledgement] = [
        .init(name: "Big Buck Bunny (demo video)", notice: DemoContent.credit, license: "CC BY 3.0",
              url: "https://peach.blender.org", licenseFiles: ["License-CC-BY-3.0"]),
        .init(name: "Anime4K", notice: "Copyright (c) 2019-2021 bloc97", license: "MIT",
              url: "https://github.com/bloc97/Anime4K", licenseFiles: ["License-Anime4K"]),
        .init(name: "AMSMB2", notice: "Copyright (c) Amir Abbas Mousavian", license: "LGPL-2.1",
              url: "https://github.com/amosavian/AMSMB2", licenseFiles: lgpl21),
        .init(name: "libsmb2", notice: "Copyright (c) Ronnie Sahlberg", license: "LGPL-2.1",
              url: "https://github.com/sahlberg/libsmb2", licenseFiles: lgpl21),
        .init(name: "MPVKit", notice: "Copyright (c) MPVKit contributors", license: "LGPL-3.0",
              url: "https://github.com/mpvkit/MPVKit", licenseFiles: lgpl3),
        .init(name: "mpv", notice: "Copyright (c) mpv developers. Built in its LGPL configuration.",
              license: "LGPL-2.1 or later", url: "https://github.com/mpv-player/mpv", licenseFiles: lgpl21),
        .init(name: "FFmpeg", notice: "Copyright (c) FFmpeg developers. Built in its LGPL configuration.",
              license: "LGPL-2.1 or later", url: "https://ffmpeg.org", licenseFiles: lgpl21),
        .init(name: "libplacebo", notice: "Copyright (c) Niklas Haas and libplacebo contributors",
              license: "LGPL-2.1 or later", url: "https://code.videolan.org/videolan/libplacebo", licenseFiles: lgpl21),
        .init(name: "libbluray", notice: "Copyright (c) VideoLAN and libbluray authors",
              license: "LGPL-2.1 or later", url: "https://code.videolan.org/videolan/libbluray", licenseFiles: lgpl21),
        .init(name: "GNU FriBidi", notice: "Copyright (c) FriBidi contributors",
              license: "LGPL-2.1 or later", url: "https://github.com/fribidi/fribidi", licenseFiles: lgpl21),
        .init(name: "uchardet", notice: "Copyright (c) uchardet contributors. Used under the LGPL option of its MPL/GPL/LGPL tri-license.",
              license: "LGPL-2.1", url: "https://www.freedesktop.org/wiki/Software/uchardet/", licenseFiles: lgpl21),
        .init(name: "GnuTLS", notice: "Copyright (c) Free Software Foundation, Inc. and GnuTLS contributors",
              license: "LGPL-2.1 or later", url: "https://gnutls.org", licenseFiles: lgpl21),
        .init(name: "Nettle", notice: "Copyright (c) Niels Möller and Nettle contributors. Used under the LGPL-3.0 option of its dual license.",
              license: "LGPL-3.0 or later", url: "https://www.lysator.liu.se/~nisse/nettle/", licenseFiles: lgpl3),
        .init(name: "GNU MP", notice: "Copyright (c) Free Software Foundation, Inc. Used under the LGPL-3.0 option of its dual license.",
              license: "LGPL-3.0 or later", url: "https://gmplib.org", licenseFiles: lgpl3),
        .init(name: "OpenSSL", notice: "Copyright (c) 1998-2025 The OpenSSL Project Authors\nCopyright (c) 1995-1998 Eric A. Young, Tim J. Hudson",
              license: "Apache-2.0", url: "https://www.openssl.org", licenseFiles: apache),
        .init(name: "MoltenVK", notice: "Copyright (c) The Brenwill Workshop Ltd. and The Khronos Group Inc.",
              license: "Apache-2.0", url: "https://github.com/KhronosGroup/MoltenVK", licenseFiles: apache),
        .init(name: "shaderc, glslang & SPIRV-Tools", notice: "Copyright (c) Google LLC and The Khronos Group Inc.",
              license: "Apache-2.0 and others", url: "https://github.com/google/shaderc",
              licenseFiles: ["License-Apache-2.0", "License-glslang"]),
        .init(name: "libass", notice: "Copyright (C) 2006-2016 libass contributors", license: "ISC",
              url: "https://github.com/libass/libass", licenseFiles: ["License-libass"]),
        .init(name: "FreeType",
              notice: "Portions of this software are copyright © 2025 The FreeType Project (www.freetype.org). All rights reserved.",
              license: "FreeType License", url: "https://freetype.org", licenseFiles: ["License-FreeType"]),
        .init(name: "HarfBuzz", notice: "Copyright © HarfBuzz contributors", license: "MIT (Old)",
              url: "https://github.com/harfbuzz/harfbuzz", licenseFiles: ["License-HarfBuzz"]),
        .init(name: "libunibreak", notice: "Copyright (C) Wu Yongwei and libunibreak contributors", license: "zlib",
              url: "https://github.com/adah1972/libunibreak", licenseFiles: ["License-libunibreak"]),
        .init(name: "libdovi", notice: "Copyright (c) quietvoid", license: "MIT",
              url: "https://github.com/quietvoid/dovi_tool", licenseFiles: ["License-libdovi"]),
        .init(name: "Little CMS", notice: "Copyright (c) Marti Maria Saguer", license: "MIT",
              url: "https://www.littlecms.com", licenseFiles: ["License-LittleCMS"]),
        .init(name: "dav1d", notice: "Copyright © 2018-2025, VideoLAN and dav1d authors", license: "BSD-2-Clause",
              url: "https://code.videolan.org/videolan/dav1d", licenseFiles: ["License-dav1d"]),
        .init(name: "uavs3d", notice: "Copyright (c) 2018-2022 Peking University Shenzhen Graduate School, Peng Cheng Laboratory, and Guangdong Bohua UHD Innovation Corporation",
              license: "BSD-3-Clause", url: "https://github.com/uavs3/uavs3d", licenseFiles: ["License-uavs3d"]),
    ]

    /// Reads a bundled license file and splits it into paragraphs, so each can take focus and the page scrolls.
    static func paragraphs(of file: String) -> [String] {
        guard let url = Bundle.main.url(forResource: file, withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8) else {
            return ["License text missing from the app bundle (\(file).txt)."]
        }
        return text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .components(separatedBy: "\n\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
}

struct AcknowledgementsForm: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 40) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Acknowledgements")
                            .font(.largeTitle)
                            .fontWeight(.semibold)
                        Text(Self.intro)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 520), spacing: 40)], spacing: 40) {
                        ForEach(Acknowledgement.all) { item in
                            NavigationLink(value: item) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(item.name).font(.headline)
                                    Text(item.license)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(8)
                            }
                        }
                    }
                }
                .padding(80)
            }
            .navigationDestination(for: Acknowledgement.self) { LicenseDetail(item: $0) }
        }
        // fullScreenCover draws no background on tvOS, so Settings would show through.
        .background {
            LinearGradient(
                colors: [Color(white: 0.16), Color(white: 0.07)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        }
    }

    private static let intro = """
        ChocoPan is built with the open-source software below. Libraries under the GNU LGPL \
        are linked into the app; their source code is available at each project's website. \
        To get the ChocoPan object files needed to relink the app against a modified version \
        of an LGPL library, contact the developer at vanillacoffeesoft.net.
        """
}

private struct LicenseDetail: View {
    let item: Acknowledgement
    private let paragraphs: [String]

    init(item: Acknowledgement) {
        self.item = item
        self.paragraphs = item.licenseFiles.flatMap { Acknowledgement.paragraphs(of: $0) }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 20) {
                Text(item.name)
                    .font(.largeTitle)
                    .fontWeight(.semibold)
                Text(item.notice).font(.headline)
                Text("\(item.license) · \(item.url)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                ForEach(Array(paragraphs.enumerated()), id: \.offset) { _, paragraph in
                    // Plain text can't take focus on tvOS; making each paragraph focusable lets the remote scroll.
                    Text(paragraph)
                        .font(.caption)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .focusable()
                }
            }
            .padding(80)
        }
    }
}

#Preview {
    AcknowledgementsForm()
}

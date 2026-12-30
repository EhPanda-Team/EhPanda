import AppComponents
import ApplicationClient
import AppModels
import AppTools
import ComposableArchitecture
import Kingfisher
import Resources
import SwiftUI

struct TagDetailView: View {
    private let detail: TagDetail
    private let embedsNavigationStack: Bool

    init(detail: TagDetail, embedsNavigationStack: Bool = true) {
        self.detail = detail
        self.embedsNavigationStack = embedsNavigationStack
    }

    @ContentBuilder var body: some View {
        if embedsNavigationStack {
            NavigationStack {
                detailContent
            }
        } else {
            detailContent
        }
    }

    private var detailContent: some View {
        ScrollView {
            VStack {
                #if os(macOS)
                if !embedsNavigationStack {
                    Text(detail.title.emojisRipped)
                        .font(.headline)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal)
                        .accessibilityAddTraits(.isHeader)
                }
                #endif
                if !detail.description.isEmpty {
                    TagDescriptionSection(description: detail.description)
                }
                if !detail.imageURLs.isEmpty {
                    ImagesSection(imageURLs: detail.imageURLs).padding(.vertical)
                }
                if !detail.links.isEmpty {
                    LinksSection(links: detail.links).padding(.vertical)
                }
            }
            .padding(.top, embedsNavigationStack ? 0 : 12)
        }
        .scrollIndicators(.hidden)
        #if os(macOS)
        .background(embedsNavigationStack ? Color.clear : GalleryInspectorView.inspectorSurfaceBackground)
        #endif
        .platformScrollEdgeEffect(.soft, for: .top)
        .navigationTitle(detail.title.emojisRipped)
    }
}

private struct TagDescriptionSection: View {
    private let description: String

    init(description: String) {
        self.description = description
    }

    var body: some View {
        Text(description)
            .foregroundStyle(.secondary)
            .font(.headline)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal)
    }
}

private struct ImagesSection: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private let imageURLs: [URL]

    init(imageURLs: [URL]) {
        self.imageURLs = imageURLs
    }

    private var width: CGFloat {
        #if os(macOS)
        160
        #else
        GalleryLayout.previewWidth(regular: horizontalSizeClass == .regular)
        #endif
    }
    private var height: CGFloat {
        width / Defaults.ImageSize.previewAspect
    }

    var body: some View {
        SubSection(title: .images, showAll: false) {
            if imageURLs.isEmpty {
                ErrorView(error: .notFound)
                    .padding()
            } else {
                ScrollView(.horizontal) {
                    LazyHStack {
                        ForEach(imageURLs, id: \.self) { imageURL in
                            KFImage(imageURL)
                                .placeholder {
                                    Placeholder(style: .activity(
                                        ratio: Defaults.ImageSize.previewAspect
                                    ))
                                }
                                .defaultModifier()
                                .scaledToFit()
                                .frame(width: width, height: height)
                        }
                        .withHorizontalSpacing(height: height)
                    }
                }
                .scrollIndicators(.hidden)
            }
        }
        .animation(.default, value: imageURLs)
    }
}

private struct LinksSection: View {
    @Dependency(\.applicationClient) private var applicationClient

    private let links: [URL]

    init(links: [URL]) {
        self.links = links
    }

    var body: some View {
        SubSection(title: .links, showAll: false) {
            if links.isEmpty {
                ErrorView(error: .notFound)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal)
            } else {
                VStack(alignment: .leading) {
                    ForEach(links, id: \.self) { url in
                        Button {
                            applicationClient.openExternalLink(url)
                        } label: {
                            Text(url.absoluteString)
                                .multilineTextAlignment(.leading)
                                .font(.callout.bold())
                                .tint(.secondary)
                        }
                        .interactiveHover(.highlight, in: HoverTextCapsule())
                    }
                }
                .padding(.vertical)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal)
            }
        }
        .animation(.default, value: links)
    }
}

#Preview("Loaded") {
    Color.clear
        .sheet(isPresented: .constant(true)) {
            TagDetailView(
                detail: .init(
                    title: "Some name",
                    description: "blablablablablablablablablablablablablablablablablablablablablablablabla~",
                    imageURLs: .init(), links: [Defaults.URL.ehentai, Defaults.URL.exhentai]
                )
            )
        }
}

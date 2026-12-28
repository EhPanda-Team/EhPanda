public enum TabBarItemType: Int, CaseIterable, Identifiable, Sendable {
    public var id: Int { rawValue }

    case home
    case library
    case search
    case setting
}

public enum MacSidebarItem: String, CaseIterable, Hashable, Identifiable, Sendable {
    public var id: String { rawValue }

    case home
    case search
    case frontPage
    case popular
    case watched
    case toplists
    case history
    case favorites
    case downloads
}

public enum LibraryGroup: Codable, Hashable, Sendable {
    case favorites(Int)
    case downloads(DownloadFolderFilter)
}

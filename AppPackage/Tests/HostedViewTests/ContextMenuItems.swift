import Foundation
import UIKit

/// The titles of the context menu a hosted SwiftUI view offers at a point, as UIKit would build it for a long press.
///
/// A `List` row's menu comes from its collection view's delegate, and any other view's from a
/// `UIContextMenuInteraction` on one of its UIKit views. Either way the menu is asked for exactly as the long press
/// asks for it, so the titles are the ones a person would see at that moment, not a copy the test built.
@MainActor
enum ContextMenuItems {
    private typealias ActionProvider = @convention(block) ([UIMenuElement]) -> UIMenu?

    /// The titles of the menu offered at `point` (in `root`'s coordinates), each submenu's own items after its title,
    /// or `nil` when nothing there offers a menu.
    static func titles(in root: UIView, at point: CGPoint) -> [String]? {
        if let configuration = listConfiguration(in: root, at: point) ?? interactionConfiguration(in: root, at: point) {
            return menu(of: configuration).map(flattenedTitles(of:))
        }
        return nil
    }

    private static func listConfiguration(in root: UIView, at point: CGPoint) -> UIContextMenuConfiguration? {
        for collectionView in views(of: UICollectionView.self, under: root) {
            let local = root.convert(point, to: collectionView)
            guard collectionView.bounds.contains(local),
                  let indexPath = collectionView.indexPathForItem(at: local),
                  let delegate = collectionView.delegate
            else { continue }
            return delegate.collectionView?(
                collectionView, contextMenuConfigurationForItemsAt: [indexPath], point: local
            )
        }
        return nil
    }

    private static func interactionConfiguration(in root: UIView, at point: CGPoint) -> UIContextMenuConfiguration? {
        let candidates = views(of: UIView.self, under: root).reversed()
        for view in candidates {
            let local = root.convert(point, to: view)
            guard view.bounds.contains(local) else { continue }
            for case let interaction as UIContextMenuInteraction in view.interactions {
                if let configuration = interaction.delegate?.contextMenuInteraction(
                    interaction, configurationForMenuAtLocation: local
                ) {
                    return configuration
                }
            }
        }
        return nil
    }

    /// The menu the configuration's action provider builds. UIKit keeps the provider private, so it is read by key,
    /// as the system's own long press reads it.
    private static func menu(of configuration: UIContextMenuConfiguration) -> UIMenu? {
        let key = "actionProvider"
        guard configuration.responds(to: NSSelectorFromString(key)),
              let block = configuration.value(forKey: key) as AnyObject?
        else { return nil }
        let provider = unsafeBitCast(block, to: ActionProvider.self)
        return provider([])
    }

    private static func flattenedTitles(of menu: UIMenu) -> [String] {
        menu.children.flatMap { element -> [String] in
            if let submenu = element as? UIMenu {
                return submenu.title.isEmpty ? flattenedTitles(of: submenu) : [submenu.title]
            }
            if let action = element as? UIAction {
                return [action.title]
            }
            if let command = element as? UICommand {
                return [command.title]
            }
            return []
        }
    }

    private static func views<View: UIView>(of type: View.Type, under root: UIView) -> [View] {
        var found = [View]()
        var queue = [root]
        while !queue.isEmpty {
            let view = queue.removeFirst()
            if let match = view as? View {
                found.append(match)
            }
            queue.append(contentsOf: view.subviews)
        }
        return found
    }
}

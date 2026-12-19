public import AppModels
import AppTools
import Resources
import SFSafeSymbols
public import SwiftUI

/// Native sheet listing the user's 10 favorite categories for VoiceOver Actions rotor selection.
public struct FavoriteCategoryPickerSheet: View {
    public enum SelectionBehavior: Equatable, Hashable, Sendable {
        case add
        case changeDisablingCurrent(Int?)
        case changeAllowingRemoval(Int?)

        public func isSelected(slot: Int) -> Bool {
            switch self {
            case .add:
                false
            case .changeDisablingCurrent(let currentSlot), .changeAllowingRemoval(let currentSlot):
                currentSlot == slot && (0...9).contains(slot)
            }
        }

        public func isDisabled(slot: Int) -> Bool {
            switch self {
            case .add, .changeAllowingRemoval:
                false
            case .changeDisablingCurrent(let currentSlot):
                currentSlot == slot && (0...9).contains(slot)
            }
        }
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private let user: User
    private let behavior: SelectionBehavior
    private let onSelect: (Int) -> Void

    public init(
        user: User,
        behavior: SelectionBehavior,
        onSelect: @escaping (Int) -> Void
    ) {
        self.user = user
        self.behavior = behavior
        self.onSelect = onSelect
    }

    public var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(0..<10, id: \.self) { slot in
                        categoryRow(for: slot)
                    }
                }
            }
            .platformInsetGroupedListStyle()
            .navigationTitle(.RLocalizable.chooseFavoriteCategory)
            .toolbarTitleDisplayMode(.inline)
            .platformScrollEdgeEffect(.soft, for: .top)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close, action: dismiss.callAsFunction)
                }
            }
        }
        .modifier(CompactFavoriteCategoryDetentsModifier(horizontalSizeClass: horizontalSizeClass))
    }

    private func categoryRow(for slot: Int) -> some View {
        let selected = behavior.isSelected(slot: slot)
        let disabled = behavior.isDisabled(slot: slot)
        return Button {
            onSelect(slot)
            dismiss()
        } label: {
            HStack(spacing: 12) {
                Text(user.getFavoriteCategory(index: slot))
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                if selected {
                    Image(systemSymbol: .checkmark)
                        .foregroundStyle(Color.accentColor)
                        .fontWeight(.semibold)
                        .accessibilityHidden(true)
                }
            }
        }
        .cellRowHover()
        // A button in a list row draws its label in the tint. The category names are plain text (24-UI-SPEC section
        // 4), so the tint is the primary colour, and the system still dims the disabled current category.
        .tint(Color.primary)
        .disabled(disabled)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct CompactFavoriteCategoryDetentsModifier: ViewModifier {
    let horizontalSizeClass: UserInterfaceSizeClass?

    func body(content: Content) -> some View {
        #if os(iOS)
        if horizontalSizeClass == .compact {
            content.presentationDetents([.medium, .large])
        } else {
            content
        }
        #else
        content
        #endif
    }
}

import AppComponents
import AppModels
import AppTools
public import ComposableArchitecture
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
public import SwiftUI

public struct FolderManagerView: View {
    @Bindable private var store: StoreOf<FolderManagerReducer>
    @FocusState private var focusedField: FolderManagerReducer.EditingField?
    #if os(macOS)
    @FocusState private var focusedFolder: String?
    #endif
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dismiss) private var dismiss

    public init(store: StoreOf<FolderManagerReducer>) {
        self.store = store
    }

    /// Folders come and go as whole rows, and `editingField == .newFolder` inserts the new-folder
    /// row at the top, pushing every folder row down — position motion, instant under Reduce Motion
    /// (D-29). The rename swap is in place, but it rides the same keyed animation, so it goes with it.
    private var listAnimation: Animation? {
        reduceMotion ? nil : .default
    }

    public var body: some View {
        NavigationStack {
            List {
                if store.editingField == .newFolder {
                    newFolderRow
                        .padding(5)
                }
                ForEach(store.folders, id: \.self) { folder in
                    folderRow(folder)
                        .padding(5)
                        .swipeActions(edge: .trailing) {
                            Button {
                                store.send(.deleteButtonTapped(folder))
                            } label: {
                                Label(.RLocalizable.delete, systemSymbol: .trash)
                                    .labelStyle(.iconOnly)
                            }
                            .tint(.red)

                            Button {
                                store.send(.setEditingField(.renameFolder(folder)))
                            } label: {
                                Label(.renameFolder, systemSymbol: .squareAndPencil)
                                    .labelStyle(.iconOnly)
                            }
                        }
                        // On the row whose Delete was tapped, so the iPad's popover points at that row (C7).
                        .confirmationDialog(
                            $store.scope(\.[deleteConfirmationFor: folder], action: \.confirmationDialog)
                        )
                }
            }
            #if os(macOS)
            .onDeleteCommand {
                guard store.editingField == nil, store.confirmationDialog == nil,
                      let focusedFolder, store.folders.contains(focusedFolder)
                else { return }
                store.send(.deleteButtonTapped(focusedFolder))
            }
            .onExitCommand {
                if store.editingField != nil {
                    store.send(.setEditingField(nil))
                } else {
                    dismiss()
                }
            }
            #endif
            .platformScrollEdgeEffect(.soft, for: .top)
            .overlay(content: { stateOverlay })
            .animation(listAnimation, value: store.folders)
            .animation(listAnimation, value: store.editingField)
            .synchronize($store.editingField, $focusedField)
            .toolbar(content: toolbar)
            #if os(macOS)
            .navigationTitle(.RLocalizable.manageFolders)
            #else
            .navigationTitle(.folders)
            #endif
            .toolbarTitleDisplayMode(.inline)
        }
    }

    static func showsSkeleton(foldersIsEmpty: Bool, loadingState: LoadingState) -> Bool {
        foldersIsEmpty && loadingState == .loading
    }

    @ContentBuilder private var stateOverlay: some View {
        if Self.showsSkeleton(foldersIsEmpty: store.folders.isEmpty, loadingState: store.loadingState) {
            FolderManagerSkeletonView()
        } else {
            switch store.loadingState {
            case .failed(let error):
                ErrorView(error: error) {
                    store.send(.fetchFolders)
                }

            case .idle, .loading:
                if store.folders.isEmpty && store.editingField != .newFolder {
                    ContentUnavailableView {
                        Label(.emptyFolders, systemSymbol: .folder)
                    }
                }
            }
        }
    }

    private var newFolderRow: some View {
        Label {
            editingTextField(.newFolder)
        } icon: {
            Image(systemSymbol: .folderBadgePlus)
        }
        .labelStyle(FolderRowLabelStyle())
    }

    @ContentBuilder private func folderRow(_ folder: String) -> some View {
        if store.editingField == .renameFolder(folder) {
            Label {
                editingTextField(.renameFolder(folder))
            } icon: {
                Image(systemSymbol: .folder)
            }
            .labelStyle(FolderRowLabelStyle())
        } else {
            Label(folder, systemSymbol: .folder)
                .labelStyle(FolderRowLabelStyle())
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
                .contextMenu {
                    Button {
                        store.send(.setEditingField(.renameFolder(folder)))
                    } label: {
                        Label(.renameFolder, systemSymbol: .squareAndPencil)
                    }
                    Button(role: .destructive) {
                        store.send(.deleteButtonTapped(folder))
                    } label: {
                        Label(.RLocalizable.delete, systemSymbol: .trash)
                    }
                }
                #if os(macOS)
                .focusable()
                .focused($focusedFolder, equals: folder)
                .onKeyPress(keys: [.delete, .deleteForward]) { _ in
                    guard store.editingField == nil, store.confirmationDialog == nil else { return .ignored }
                    store.send(.deleteButtonTapped(folder))
                    return .handled
                }
                #endif
        }
    }

    private func editingTextField(_ field: FolderManagerReducer.EditingField) -> some View {
        TextField(
            .folderName,
            text: $store.editingFolderName
        )
        .autocorrectionDisabled(true)
        .submitLabel(.done)
        .focused($focusedField, equals: field)
        .onSubmit {
            store.send(.submitEditingField)
        }
    }

    private func toolbar() -> some ToolbarContent {
        Group {
            #if os(macOS)
            ToolbarItem(placement: .cancellationAction) {
                Button {
                    store.send(.setEditingField(.newFolder))
                } label: {
                    Label(.newFolder, systemSymbol: .plus)
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(role: .confirm, action: dismiss.callAsFunction)
            }
            #else
            ToolbarItem(placement: .cancellationAction) {
                Button(role: .close, action: dismiss.callAsFunction)
            }
            ToolbarItemGroup(placement: .platformTopBarTrailing) {
                Button {
                    store.send(.setEditingField(.newFolder))
                } label: {
                    Label(.newFolder, systemSymbol: .plus)
                }
            }
            #endif
        }
    }
}

private struct FolderRowLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.icon
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
            configuration.title
        }
    }
}

#Preview("Initial") {
    FolderManagerView(
        store: .init(
            initialState: {
                var state = FolderManagerReducer.State()
                state.folders = ["Favorites", "To Read", "Archive"]
                return state
            }(),
            reducer: FolderManagerReducer.init
        )
    )
}

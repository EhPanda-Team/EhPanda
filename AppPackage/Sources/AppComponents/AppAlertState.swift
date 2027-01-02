public import AppModels
import AppTools
public import ComposableArchitecture
import Resources
public import SwiftUI

/// The app's single presentation-state type. It backs both button dialogs and toasts, so a
/// feature models any transient presentation with one `@ObservableState` value:
///
/// - ``Style/alert`` renders through ``SwiftUICore/View/appAlert(_:)`` as a **native** system alert,
///   with `buttons` wired to your reducer's actions (mirroring `AlertState`'s ergonomics).
/// - ``Style/toast(icon:autoHide:)`` renders through `View.toast(_:)` (in `SystemNotification`)
///   as a bottom Liquid Glass toast; the button-less toast factories live on `AppAlertState<Never>`.
///
/// Its alert initializer mirrors `AlertState` exactly — a `title`, a `ButtonStateBuilder` of
/// `actions`, and an optional `message` — so migrating an alert call site is a pure rename. It reuses
/// TCA's `TextState`/`ButtonState`, so localized keys and button roles behave identically. It isn't
/// `AlertState` itself because it is rendered by a consumer view rather than the framework, so it
/// must be `@ObservableState` for the presentation store to expose its content.
@ObservableState
public struct AppAlertState<Action>: Identifiable {
    /// How a value is presented. See ``AppAlertState`` for which modifier renders each style.
    public enum Style: Equatable, Hashable, Sendable {
        case alert
        case toast(icon: ToastIcon, autoHide: Bool)
    }

    /// The glyph a ``Style/toast(icon:autoHide:)`` presentation shows.
    public enum ToastIcon: Equatable, Hashable, Sendable {
        case loading, success, error
    }

    public let id: UUID
    public var style: Style
    public var title: TextState
    public var message: TextState?
    public var errorInfo: ErrorInfo?
    public var textField: AppAlertTextFieldState?
    public var buttons: [ButtonState<Action>]

    public init(
        title: () -> TextState,
        @ButtonStateBuilder<Action> actions: () -> [ButtonState<Action>] = { [] },
        message: (() -> TextState)? = nil
    ) {
        self.id = UUID()
        self.style = .alert
        self.title = title()
        self.buttons = actions()
        self.message = message?()
    }

    /// Builds an alert that includes a single text field. `textField` sits between `title` and
    /// `actions` so the trailing `actions`/`message` closures read exactly like the plain alert init.
    public init(
        title: () -> TextState,
        textField: AppAlertTextFieldState,
        @ButtonStateBuilder<Action> actions: () -> [ButtonState<Action>] = { [] },
        message: (() -> TextState)? = nil
    ) {
        self.init(title: title, actions: actions, message: message)
        self.textField = textField
    }

    // Builds a button-less toast presentation; used by the `Action == Never` factories below.
    init(
        style: Style,
        title: TextState,
        message: TextState? = nil,
        errorInfo: ErrorInfo? = nil
    ) {
        self.id = UUID()
        self.style = style
        self.title = title
        self.message = message
        self.errorInfo = errorInfo
        self.buttons = []
    }
}

extension AppAlertState: Equatable where Action: Equatable {
    // Mirrors `AlertState`: identity is excluded so two states with equal content compare equal,
    // which keeps reducer tests asserting on freshly-constructed states straightforward.
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.style == rhs.style
            && lhs.title == rhs.title
            && lhs.message == rhs.message
            && lhs.errorInfo == rhs.errorInfo
            && lhs.textField == rhs.textField
            && lhs.buttons == rhs.buttons
    }
}

extension AppAlertState: Hashable where Action: Hashable {
    public func hash(into hasher: inout Hasher) {
        hasher.combine(style)
        hasher.combine(title)
        hasher.combine(message)
        hasher.combine(errorInfo)
        hasher.combine(textField)
        hasher.combine(buttons)
    }
}

extension AppAlertState: Sendable where Action: Sendable {}

// Marks the dialog as ephemeral, exactly as `AlertState`/`ConfirmationDialogState` do, so a plain
// `.ifLet(_:action:)` (no child reducer) drives it and it auto-dismisses when a button is tapped.
extension AppAlertState: _EphemeralState {}

/// Describes a single text field shown inside an ``AppAlertState`` alert. The field's *value* is not
/// stored here: it binds to the host reducer's own state, supplied at the call site through
/// ``SwiftUICore/View/appAlert(_:text:)``. That keeps the alert ephemeral — keystrokes never have to
/// round-trip through a reducer — while still letting a feature declare the field declaratively. It's a
/// top-level type (not nested in ``AppAlertState``) because it's independent of the alert's `Action`.
public struct AppAlertTextFieldState: Equatable, Hashable, Sendable {
    /// The kind of keyboard the field raises. Kept host-agnostic (no `UIKit` type) so the state stays
    /// `Sendable`; ``SwiftUICore/View/appAlert(_:text:)`` maps it to a `UIKeyboardType`.
    public enum Keyboard: Equatable, Hashable, Sendable {
        case `default`, numberPad
    }

    public var placeholder: TextState
    public var keyboard: Keyboard
    /// Holds every button but the cancel one while the field's text, trimmed of whitespace and newlines, is empty.
    ///
    /// For an alert whose action means nothing without a value, such as naming a new tag set (N-3 of quick
    /// 261126-pfh). A native alert cannot check its own field, and any button closes it: a button the reducer would
    /// only refuse would close the alert with nothing done and no word why. Off by default, so an alert that takes
    /// any text keeps every button enabled; the page jump checks its number itself.
    public var requiresText: Bool
    /// The value the field edits, for an alert that changes one, such as a tag set's name (W-1 of quick 261126-wzf);
    /// nil for an alert that asks for a value afresh.
    ///
    /// The host starts the field with it, unselected, for the user to edit (W-1). The alert holds every button but
    /// Cancel while the trimmed text is still this value: such a button would change nothing, and the reducer would
    /// only refuse it, closing the alert with no word why.
    public var editedValue: String?

    public init(
        placeholder: TextState,
        keyboard: Keyboard = .default,
        requiresText: Bool = false,
        editedValue: String? = nil
    ) {
        self.placeholder = placeholder
        self.keyboard = keyboard
        self.requiresText = requiresText
        self.editedValue = editedValue
    }

    /// Whether a button of `role` can be tapped while the field holds `text`: Cancel always; any other button unless
    /// the field `requiresText` and `text` holds nothing but whitespace and newlines, or `text`, trimmed of them, is
    /// still the `editedValue`.
    public func enablesButton(role: ButtonStateRole?, text: String) -> Bool {
        guard role != .cancel else { return true }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if requiresText, trimmed.isEmpty {
            return false
        }
        return trimmed != editedValue
    }
}

/// Identifies which favorites mutation failed so the toast title and diagnostic context name it accurately.
public enum FavoriteMutationKind: Equatable, Hashable, Sendable {
    case add
    case changeCategory
    case remove

    /// The title of the failure toast. Adding and removing two or more galleries have a title of their own; a
    /// change of category reads the same for any number.
    public func failureToastTitle(galleryCount: Int) -> LocalizedStringResource {
        switch self {
        case .add: galleryCount > 1 ? .RLocalizable.favoritesAddBatchFailed : .RLocalizable.favoritesAddFailed
        case .changeCategory: .RLocalizable.favoritesChangeCategoryFailed
        case .remove:
            galleryCount > 1 ? .RLocalizable.favoritesRemoveBatchFailed : .RLocalizable.favoritesRemoveFailed
        }
    }

    public var contextActionTitle: LocalizedStringResource {
        switch self {
        case .add: .RLocalizable.addToFavorites
        case .changeCategory: .RLocalizable.changeCategory
        case .remove: .RLocalizable.removeFromFavorites
        }
    }
}

// MARK: - Toast presentations
// Button-less toast presentations. `SystemNotification` maps `ToastIcon` + `title`/`message`
// onto the rendered Liquid Glass toast content.
extension AppAlertState where Action == Never {
    public static func loading(title: LocalizedStringResource? = nil) -> Self {
        .init(
            style: .toast(icon: .loading, autoHide: false),
            title: TextState(localized: title ?? .toastLoading)
        )
    }
    public static var communicating: Self {
        .init(
            style: .toast(icon: .loading, autoHide: false),
            title: TextState(localized: .sendingRequest)
        )
    }
    // `caption` has two overloads: a `LocalizedStringResource` one for captions that come from a
    // localized key (the applicable end of a chain), and a `String?` one for captions carrying a
    // dynamic runtime value — a server response or a pre-formatted error message — that genuinely
    // isn't a localization key and must not be looked up as one.
    public static func error(caption: LocalizedStringResource) -> Self {
        .init(
            style: .toast(icon: .error, autoHide: true),
            title: TextState(localized: .error),
            message: TextState(localized: caption)
        )
    }
    public static func error(title: LocalizedStringResource, caption: LocalizedStringResource) -> Self {
        .init(
            style: .toast(icon: .error, autoHide: true),
            title: TextState(localized: title),
            message: TextState(localized: caption)
        )
    }
    public static func error(caption: String? = nil) -> Self {
        .init(
            style: .toast(icon: .error, autoHide: true),
            title: TextState(localized: .error),
            message: caption.map({ TextState($0) })
        )
    }
    public static func error(_ errorInfo: ErrorInfo) -> Self {
        .init(
            style: .toast(icon: .error, autoHide: false),
            title: TextState(localized: .error),
            message: TextState(errorInfo.error.alertText),
            errorInfo: errorInfo
        )
    }
    public static func error(title: LocalizedStringResource, _ errorInfo: ErrorInfo) -> Self {
        let reason = errorInfo.error.alertText.isEmpty
            ? errorInfo.error.localizedDescription
            : errorInfo.error.alertText
        return .init(
            style: .toast(icon: .error, autoHide: false),
            title: TextState(localized: title),
            message: TextState(reason),
            errorInfo: errorInfo
        )
    }
    public static func favoritesFailure(
        _ kind: FavoriteMutationKind,
        gid: String,
        error: AppError,
        galleryCount: Int = 1
    ) -> Self {
        let reason = error.alertText.isEmpty ? error.localizedDescription : error.alertText
        let context = Context.favoritesFailure(
            gid: gid,
            action: String(localized: kind.contextActionTitle),
            reason: reason
        )
        return .error(
            title: kind.failureToastTitle(galleryCount: galleryCount),
            ErrorInfo(error: error, context: context)
        )
    }
    public static func success(caption: LocalizedStringResource) -> Self {
        .init(
            style: .toast(icon: .success, autoHide: true),
            title: TextState(localized: .success),
            message: TextState(localized: caption)
        )
    }
    public static func success(caption: String? = nil) -> Self {
        .init(
            style: .toast(icon: .success, autoHide: true),
            title: TextState(localized: .success),
            message: caption.map({ TextState($0) })
        )
    }

    /// A success toast whose title names the change, for one the app made on its own, where the plain Success title
    /// would not say what happened. The caption says why.
    public static func success(title: LocalizedStringResource, caption: LocalizedStringResource) -> Self {
        .init(
            style: .toast(icon: .success, autoHide: true),
            title: TextState(localized: title),
            message: TextState(localized: caption)
        )
    }
    public static var savedToPhotoLibrary: Self {
        .success(caption: .savedToPhotoLibrary)
    }
    public static var saved: Self {
        .success(caption: .saved)
    }
    public static var copiedToClipboardSucceeded: Self {
        .success(caption: .copiedToClipboard)
    }
}

extension AppAlertState {
    /// A native alert for a request that failed, with no buttons of its own (the system adds OK): `title` names what
    /// failed, `message` is the site's reason or the error's text.
    public static func failure(title: LocalizedStringResource, message: String) -> Self {
        Self(title: { TextState(localized: title) }, message: { TextState(message) })
    }
}

// MARK: - Native alert presentation
extension View {
    /// Presents a **native** system alert when presentation state held in a store becomes non-`nil`,
    /// mirroring TCA's `.alert(_:)`. Drive it with a presented store scope:
    ///
    /// ```swift
    /// .appAlert($store.scope(state: \.alert, action: \.alert))
    /// ```
    ///
    /// Tapping a button sends that button's action through the presentation store and dismisses the
    /// alert automatically — ``AppAlertState`` is ephemeral, just like a system alert. With no
    /// buttons, SwiftUI adds its own system-localized "OK".
    @MainActor
    public func appAlert<Action>(
        _ item: Binding<Store<AppAlertState<Action>, Action>?>
    ) -> some View {
        modifier(AppAlertViewModifier(item: item, text: nil))
    }

    /// Same as ``appAlert(_:)`` but also renders the alert's ``AppAlertState/TextFieldState`` (if any),
    /// binding it to `text` and auto-focusing it so the keyboard is up the moment the alert appears —
    /// native `.alert` no longer focuses its first field on its own. `text` lives in the host reducer's
    /// state, e.g. `.appAlert($store.scope(state: \.alert, action: \.alert), text: $store.pageIndex)`.
    /// A field that ``AppAlertTextFieldState/requiresText`` holds every button but Cancel until `text` has some, and
    /// one with an ``AppAlertTextFieldState/editedValue`` holds them while `text` is still that value.
    @MainActor
    public func appAlert<Action>(
        _ item: Binding<Store<AppAlertState<Action>, Action>?>,
        text: Binding<String>
    ) -> some View {
        modifier(AppAlertViewModifier(item: item, text: text))
    }
}

private struct AppAlertViewModifier<Action>: ViewModifier {
    @Binding var item: Store<AppAlertState<Action>, Action>?
    let text: Binding<String>?
    @FocusState private var isFieldFocused: Bool

    func body(content: Content) -> some View {
        // Read here, in the modifier's own body, so the field's text is a dependency of this view: each keystroke
        // renders the alert again, its buttons held or released by the field (`requiresText`).
        let fieldText = text?.wrappedValue
        content.alert(
            item.map({ Text($0.title) }) ?? Text(verbatim: ""),
            isPresented: Binding($item),
            presenting: item,
            actions: { store in
                if let textField = store.textField, let text {
                    TextField(String(state: textField.placeholder), text: text)
                        .platformKeyboardType(textField.keyboard == .numberPad ? .numberPad : .default)
                        .focused($isFieldFocused)
                        // D-02 exception candidate: the field isn't in the responder chain the
                        // instant it appears, so a synchronous focus is dropped; the hop to the
                        // next runloop is what makes it stick. The alert's actions builder is
                        // rendered into a separate presentation container the host view cannot
                        // observe, so no reducer action or value change marks the moment the field
                        // is installed. `.defaultFocus` was considered and rejected: whether it is
                        // honoured inside an alert presentation container is not something the
                        // build gate can prove, and a silent regression here means the keyboard
                        // never comes up on the page-jump alert.
                        // reason: alert action text field focus requires post-appearance runloop hop.
                        // swiftlint:disable:next lifecycle_modifiers
                        .onAppear {
                            DispatchQueue.main.async { isFieldFocused = true }
                        }
                }
                ForEach(store.buttons) { button in
                    Button(role: button.role.map(ButtonRole.init)) {
                        button.withAction { action in
                            if let action { store.send(action) }
                        }
                    } label: {
                        Text(button.label)
                    }
                    .disabled(!Self.enables(button, field: store.textField, text: fieldText))
                }
            },
            message: { store in
                if let message = store.message {
                    Text(message)
                }
            }
        )
    }

    /// Whether `button` can be tapped while the bound field holds `text`; with no bound field none is shown, and
    /// nothing is held.
    private static func enables(
        _ button: ButtonState<Action>,
        field: AppAlertTextFieldState?,
        text: String?
    ) -> Bool {
        guard let field, let text else { return true }
        return field.enablesButton(role: button.role, text: text)
    }
}

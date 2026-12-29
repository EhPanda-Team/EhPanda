import AppComponents
import AppModels
import AppTools
import ComposableArchitecture
import Resources
import SFSafeSymbols
import Sharing
import SwiftUI

struct AppearanceSettingView: View {
    private let store: StoreOf<AppearanceSettingReducer>
    @Shared(.setting) private var setting: Setting

    init(store: StoreOf<AppearanceSettingReducer>) {
        self.store = store
    }

    var body: some View {
        Form {
            Section {
                themePicker

                #if !os(macOS)
                Button(.appIcon) {
                    store.send(.delegate(.pushAppIcon))
                }
                .foregroundStyle(.primary)
                .withArrow()
                .cellRowHover()
                #endif

                #if os(macOS)
                LabeledContent(.privacyMask) {
                    HStack(spacing: 8) {
                        Image(systemSymbol: .eye)
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                        Slider(value: Binding($setting.privacyMaskIntensity), in: 0...100, step: 10)
                            .labelsHidden()
                            .frame(minWidth: 140, idealWidth: 180, maxWidth: 200)
                            .accessibilityLabel(.privacyMask)
                        Image(systemSymbol: .eyeSlash)
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                    }
                    .interactiveHover(.highlight, in: SliderHoverShape())
                }
                #else
                VStack(alignment: .leading) {
                    Text(.privacyMask)
                    HStack {
                        Image(systemSymbol: .eye)
                            .accessibilityHidden(true)
                        Slider(value: Binding($setting.privacyMaskIntensity), in: 0...100, step: 10)
                            .accessibilityLabel(.privacyMask)
                        Image(systemSymbol: .eyeSlash)
                            .accessibilityHidden(true)
                    }
                    // The eyes are the slider's end marks: on the Slider alone, the highlight ran into them.
                    .interactiveHover(.highlight, in: SliderHoverShape())
                }
                #endif
            } footer: {
                #if os(macOS)
                Text(.privacyMaskFooterMacos)
                #else
                Text(.privacyMaskFooter)
                #endif
            }
            Section(.list) {
                AppToggle(isOn: Binding($setting.showTagsInList)) {
                    Text(.showTagsInList)
                }

                Picker(
                    .maximumNumberOfTags,
                    selection: Binding($setting.listTagsNumberMaximum)
                ) {
                    Text(.noLimit)
                        .tag(0)

                    ForEach(Array(stride(from: 5, through: 20, by: 5)), id: \.self) { num in
                        Text(num, format: .number)
                            .tag(num)
                    }
                }
                .pickerStyle(.menu)
                .cellRowHover()
                .disabled(!setting.showTagsInList)
            }
            Section(.gallery) {
                AppToggle(
                    .showJapaneseTitles,
                    isOn: Binding($setting.displayJapaneseTitle)
                )
            }
        }
        .platformScrollEdgeEffect(.soft, for: .top)
        .navigationTitle(.appearance)
        .onChange(of: setting.preferredColorScheme) { _, newValue in
            store.send(.preferredColorSchemeChanged(newValue))
        }
    }

    private var themePicker: some View {
        Picker(
            .theme,
            selection: Binding($setting.preferredColorScheme)
        ) {
            ForEach(PreferredColorScheme.allCases) { colorScheme in
                Text(colorScheme.value)
                    .tag(colorScheme)
            }
        }
        .pickerStyle(.menu)
        .cellRowHover()
    }
}

// MARK: SelectAppIconView
struct AppIconView: View {
    private let store: StoreOf<AppIconReducer>

    init(store: StoreOf<AppIconReducer>) {
        self.store = store
    }

    var body: some View {
        Form {
            Section {
                ForEach(AppIconType.allCases) { icon in
                    AppIconRow(
                        iconName: icon.name,
                        filename: icon.filename,
                        isSelected: icon == store.setting.appIconType
                    ) {
                        store.send(.appIconTypeChanged(icon))
                    }
                }
            }
        }
        .platformScrollEdgeEffect(.soft, for: .top)
        .navigationTitle(.appIcon)
    }
}

// MARK: AppIconRow
/// One selectable icon: an unhighlighted `Button` so the row is a real control — it has the button
/// role, the icon's name as its label and Voice Control name, and the current choice as the
/// `.isSelected` trait. The trailing checkmark is the sighted rendering of that same trait, so it
/// is kept out of the accessibility tree rather than announced a second time as "Selected".
private struct AppIconRow: View {
    private let iconName: LocalizedStringResource
    private let filename: String
    private let isSelected: Bool
    private let action: () -> Void

    init(iconName: LocalizedStringResource, filename: String, isSelected: Bool, action: @escaping () -> Void) {
        self.iconName = iconName
        self.filename = filename
        self.isSelected = isSelected
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 20) {
                PlatformImage(named: filename, in: .main)
                    .map(Image.init(platformImage:))?
                    .resizable()
                    .scaledToFit()
                    .frame(width: 60, height: 60)
                    .clipShape(.rect(cornerRadius: 15))
                    .padding(.vertical, 10)

                Text(iconName)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemSymbol: .checkmarkCircleFill)
                    .opacity(isSelected ? 1 : 0)
                    .accessibilityHidden(true)
                    .foregroundStyle(.tint)
                    .imageScale(.large)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.unhighlighted)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .cellRowHover()
    }
}

#Preview("Initial") {
    NavigationStack {
        AppearanceSettingView(
            store: .init(initialState: .init(), reducer: AppearanceSettingReducer.init)
        )
    }
}

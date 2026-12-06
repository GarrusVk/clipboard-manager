import ClipCore
import SwiftUI

struct SettingsScreen: View {
    @EnvironmentObject private var c: Controller
    @EnvironmentObject private var store: ClipStore
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider1()
            if c.isSnapshot {
                sections.frame(minHeight: 0, maxHeight: .infinity, alignment: .top).clipped()
            } else {
                ScrollView { sections }.scrollIndicators(.never)
            }
        }
    }

    private var header: some View {
        HStack(spacing: 6) {
            Button { c.screen = .list } label: {
                Image(systemName: "chevron.left").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.textSecondary).frame(width: 22, height: 22)
            }
            .buttonStyle(.plain)
            Text("Settings").font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.textPrimary)
            Spacer()
            Button("Done") { c.screen = .list }
                .buttonStyle(.plain)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.accent)
        }
        .padding(.leading, 10)
        .padding(.trailing, 16)
        .padding(.vertical, 12)
    }

    private var sections: some View {
        VStack(alignment: .leading, spacing: 16) {
            group("Keep history") {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 2) {
                        ForEach(AppSettings.retentionChoices, id: \.self) { days in
                            let on = settings.retentionDays == days
                            Button { settings.retentionDays = days } label: {
                                Text(days == 1 ? "1 day" : "\(days) days")
                                    .font(.system(size: 12, weight: on ? .semibold : .regular))
                                    .foregroundStyle(on ? Theme.textPrimary : Theme.textSecondary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 6)
                                    .background(on ? Theme.raised : .clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(on ? Theme.strokeStrong : .clear))
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(3)
                    Text("Favorites are never removed.").font(.system(size: 11)).foregroundStyle(Theme.textTertiary).padding(.horizontal, 6)
                }
                .padding(10)
            }

            group("Shortcut") {
                row("Open clipboard", subtitle: c.recordingShortcut ? "Press the new shortcut, or esc to cancel" : "Click to record a new shortcut") {
                    Button { c.recordingShortcut.toggle() } label: {
                        if c.recordingShortcut {
                            Text("Recording…").font(.system(size: 12, weight: .medium)).foregroundStyle(Theme.accent)
                                .padding(.horizontal, 8).padding(.vertical, 4)
                                .background(Theme.accentSoft, in: RoundedRectangle(cornerRadius: 6))
                        } else {
                            HStack(spacing: 4) { ForEach(settings.hotKey.symbols, id: \.self) { Keycap(label: $0, size: 24) } }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }

            group("Magnification") {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Hover to enlarge an item").font(.system(size: 13)).foregroundStyle(Theme.textPrimary)
                        Spacer()
                        Text(settings.magnification < 1.05 ? "Off" : String(format: "%.1f×", settings.magnification))
                            .font(Theme.label(11)).foregroundStyle(Theme.textSecondary)
                    }
                    HStack(spacing: 10) {
                        Image(systemName: "photo").font(.system(size: 10)).foregroundStyle(Theme.textTertiary)
                        Slider(value: $settings.magnification, in: AppSettings.magnificationRange)
                            .tint(Theme.accent)
                            .controlSize(.small)
                        Image(systemName: "photo").font(.system(size: 15)).foregroundStyle(Theme.textTertiary)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
            }

            group("What to keep") {
                toggleRow("Text", $settings.keepText)
                line
                toggleRow("Images and screenshots", $settings.keepImages)
                line
                toggleRow("Links", $settings.keepLinks)
                line
                toggleRow("Files", $settings.keepFiles)
                line
                toggleRow("Colors", $settings.keepColors)
            }

            group("General") {
                row("Launch at login") {
                    Toggle("", isOn: Binding(get: { settings.launchAtLogin }, set: { settings.launchAtLogin = $0 }))
                        .toggleStyle(PillToggleStyle())
                }
                line
                toggleRow("Sound when copying", $settings.copySound)
                line
                row("Show link titles and icons", subtitle: "Loads each copied link once") {
                    Toggle("", isOn: $settings.fetchLinkPreviews).toggleStyle(PillToggleStyle())
                }
                line
                row("Paste with ⏎", subtitle: Paster.canPaste ? "Allowed" : "Needs Accessibility access") {
                    if !Paster.canPaste {
                        Button("Allow") { Paster.requestAccess() }
                            .buttonStyle(.plain)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Theme.accent)
                    } else {
                        Image(systemName: "checkmark").font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.accent)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    SectionLabel(title: "Clear history")
                    Spacer()
                    Text("Favorites stay").font(.system(size: 11)).foregroundStyle(Theme.textTertiary)
                }
                HoldToClearButton(count: store.items.filter { !$0.pinned }.count) { c.clearHistory() }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
    }

    private var line: some View { Rectangle().fill(Theme.strokeSubtle).frame(height: 1) }

    private func group(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(title: title)
            VStack(spacing: 0) { content() }
                .background(Theme.selected, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private func row(_ title: String, subtitle: String? = nil, @ViewBuilder control: () -> some View) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 13)).foregroundStyle(Theme.textPrimary)
                if let subtitle { Text(subtitle).font(.system(size: 11)).foregroundStyle(Theme.textTertiary) }
            }
            Spacer()
            control()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    private func toggleRow(_ title: String, _ binding: Binding<Bool>) -> some View {
        row(title) {
            Toggle("", isOn: binding).toggleStyle(PillToggleStyle())
        }
    }
}

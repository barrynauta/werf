import AppKit
import SwiftUI
import WerfCore

/// All about what is selected: the size, the facts and what Spotlight knows (US-26, SC15).
struct InfoView: View {
    let app: AppModel
    let area: Area
    @State private var pointed: String?

    var body: some View {
        let info = app.info
        let texts = app.texts
        ScrollViewReader { reader in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if info.count > 0 {
                        if !info.name.isEmpty { Line(info.name, Theme.bodyMedium).lineLimit(2).truncationMode(.middle).key("info.name") }
                        size
                        ForEach(app.infoRows) { row($0) }
                        if info.count == 1 { metadata }
                    } else {
                        Line(texts["look.nothing"], isDim: true).key("look.nothing")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Theme.Space.edge)
            }
            .onChange(of: app.hand) { _, hand in
                let all = app.controls[area] ?? []
                if app.area == area, all.indices.contains(hand) { reader.scrollTo(all[hand].id) }
            }
        }
        .background(Color.theme.window)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(texts["info.tab"])
        .key("info")
        .controls(app, area)
    }

    private var size: some View {
        let texts = app.texts
        let row = InfoModel.Row(field: "size", label: texts["info.size"], value: app.infoSize)
        return HStack(alignment: .firstTextBaseline, spacing: Theme.Space.normal) {
            Line(row.value, Theme.large).lineLimit(1).minimumScaleFactor(0.5).key("info.value:size")
            if app.info.isCounting, app.info.size != nil { Line(texts["item.counting"], isDim: true).key("item.counting") }
            Spacer(minLength: 0)
            copy(row, isEnabled: app.info.size != nil)
        }
        .padding(.vertical, Theme.Space.small)
        .onHover { pointed = $0 ? row.field : pointed == row.field ? nil : pointed }
    }

    private func row(_ row: InfoModel.Row) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Theme.Space.normal) {
            Line(row.label, isDim: true).lineLimit(1).frame(width: Theme.Size.infoLabel, alignment: .leading)
            // An empty value stays there for VoiceOver.
            Line(row.value.isEmpty ? " " : row.value).lineLimit(row.field == "path" ? 4 : 2).truncationMode(.middle).frame(maxWidth: .infinity, alignment: .leading)
                .help(row.value).key("info.value:\(row.field)")
            if row.field == "tags" {
                WButton(
                    id: "info:cmd.tags", name: app.texts["cmd.tags"], isEnabled: app.obstacle(.tags) == nil, look: .plain,
                    act: { [app] in app.openTags() }
                ) { Symbol(icon: .tag) }
            }
            copy(row, isEnabled: !row.value.isEmpty)
        }
        .frame(minHeight: Theme.Size.toolbarButton)
        .onHover { pointed = $0 ? row.field : pointed == row.field ? nil : pointed }
    }

    /// It shows itself when the pointer or the keyboard is on its row.
    private func copy(_ row: InfoModel.Row, isEnabled: Bool) -> some View {
        CopyButton(app: app, row: row, isEnabled: isEnabled, isPointed: pointed == row.field).id("info.copy:\(row.field)")
    }

    @ViewBuilder private var metadata: some View {
        let texts = app.texts
        let info = app.info
        WButton(
            id: "info.meta", name: texts["info.meta"], state: texts[info.isMetaOpen ? "state.on" : "state.off"], look: .plain,
            act: { info.isMetaOpen.toggle() }
        ) {
            HStack(spacing: Theme.Space.small) {
                Image(systemName: info.isMetaOpen ? "chevron.down" : "chevron.right").accessibilityHidden(true)
                Text(verbatim: texts["info.meta"])
            }
        }
        .id("info.meta")
        if info.isMetaOpen {
            switch info.metadata {
            case nil: Line(texts["common.loading"], isDim: true).key("common.loading")
            case .notIndexed: Line(texts["info.noIndex"], isDim: true).fixedSize(horizontal: false, vertical: true).key("info.noIndex")
            case .values(let values) where values.isEmpty: Line(texts["info.noMeta"], isDim: true).key("info.noMeta")
            case .values: ForEach(app.metaRows) { row($0) }
            }
        }
    }
}

private struct CopyButton: View {
    let app: AppModel
    let row: InfoModel.Row
    let isEnabled: Bool
    let isPointed: Bool
    @Environment(\.hand) private var hand

    var body: some View {
        let id = "info.copy:\(row.field)"
        WButton(
            id: id, name: app.texts["info.copy.aria", ["field": row.label]], isEnabled: isEnabled, look: .plain,
            act: { [app, row] in app.copyInfo(row) }
        ) { Symbol(icon: .copy) }
        .opacity(isPointed || hand == id ? 1 : 0.001)
    }
}

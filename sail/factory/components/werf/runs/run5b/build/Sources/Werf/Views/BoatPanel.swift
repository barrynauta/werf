import SwiftUI
import WerfCore

/// What is on the boat, item by item (SC10).
struct BoatPanel: View {
    let app: AppModel

    var body: some View {
        let texts = app.texts
        let items = app.boat.items
        VStack(alignment: .leading, spacing: Theme.Space.normal) {
            Title(text: texts["boat.title"], id: "boat.title")
            Line(texts["boat.intro"], isDim: true).key("boat.intro")
            if items.isEmpty { Line(texts["boat.empty"], isDim: true).frame(maxWidth: .infinity, minHeight: 60).key("boat.empty") }
            ScrollView {
                LazyVStack(spacing: 1) { ForEach(items) { row($0) } }
            }
            .frame(maxHeight: min(CGFloat(items.count) * 41, 380))
            HStack {
                Line(texts[app.boatLine], isDim: true).key(app.boatLine.key)
                Spacer()
                WButton("common.close", texts) { [app] in app.closePanel() }
            }
        }
        .accessibilityElement(children: .contain)
        .key("boat.panel").accessibilityLabel(texts["boat.title"])
    }

    private func row(_ item: BoatItem) -> some View {
        let texts = app.texts
        let name = ItemName.visible(item.path.name)
        let isMissing = app.boat.missing.contains(item.path)
        let size = app.boat.sizes[item.path]
        let id = "boat.item:\(item.path.name)"
        let facts = [isMissing ? texts["boat.missing"] : size.map(texts.size) ?? texts["item.counting"], item.isByClaude ? texts["boat.byClaude"] : nil]
        return HStack(spacing: Theme.Space.normal) {
            HStack(spacing: Theme.Space.normal) {
                VStack(alignment: .leading, spacing: 1) {
                    Line(name).strikethrough(isMissing).lineLimit(1).truncationMode(.middle)
                    Line(app.name(of: item.path.parent), Theme.small, isDim: true).lineLimit(1).truncationMode(.middle)
                }
                Spacer(minLength: Theme.Space.normal)
                if item.isByClaude {
                    Text(verbatim: texts["boat.byClaude"])
                        .font(Font(Theme.small as CTFont)).foregroundStyle(Color.theme.onAccent)
                        .padding(.horizontal, 6).background(Color.theme.accent, in: .capsule)
                        .key("boat.byClaude")
                }
                Line(facts[0] ?? "", isDim: true).key(isMissing ? "boat.missing" : "boat.size")
            }
            .overlay { ClickArea { [app] in app.show(item.path) } }
            WButton(id: "\(id):takeOff", name: texts["boat.takeOff.aria", ["name": name]], look: .plain, act: { [app] in app.takeOff([item.path]) }) {
                Symbol(icon: .close)
            }
        }
        .padding(.horizontal, Theme.Space.normal)
        .frame(height: Theme.Size.boatRow)
        .help(ItemName.visible(item.path.absolute))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(name)
        .accessibilityValue(facts.compactMap { $0 }.joined(separator: ", "))
        .accessibilityAction { app.show(item.path) }
        .key(id)
    }
}

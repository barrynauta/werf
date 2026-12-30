import SwiftUI
import WerfCore

/// What a session did to the files, and the way back (SC13).
struct ChangesPanel: View {
    let app: AppModel

    var body: some View {
        let texts = app.texts
        let changes = app.changes
        let session = changes.session ?? ""
        let rows = changes.rows
        VStack(alignment: .leading, spacing: Theme.Space.normal) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Title(text: texts["chg.title", ["session": app.name(ofChanges: session)]], id: "chg.title")
                    Line(texts["chg.intro", ["days": texts.number(app.preferences.changeDays), "folder": folder(session)]], isDim: true)
                        .lineLimit(1).truncationMode(.middle).key("chg.intro")
                }
                Spacer()
                WButton(
                    id: "chg.which", name: texts["chg.which"], state: app.name(ofChanges: session), isEnabled: changes.book.sessions.count > 1,
                    act: { [app] in app.mainWindow?.showMenu(.changes) }
                ) {
                    HStack(spacing: Theme.Space.small) {
                        Text(verbatim: texts["chg.which"])
                        Image(systemName: "chevron.down").accessibilityHidden(true)
                    }
                }
            }
            Rectangle().fill(Color.theme.line).frame(height: 1)
            if rows.isEmpty {
                Line(texts[app.noChanges], isDim: true).frame(maxWidth: .infinity, minHeight: Theme.Size.panelEmpty).key("chg.empty")
            } else {
                HStack(alignment: .top, spacing: Theme.Space.edge) {
                    list(rows).frame(width: Theme.Size.changesList)
                    Rectangle().fill(Color.theme.line).frame(width: 1)
                    LinesView(app: app).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
            }
            HStack(spacing: Theme.Space.normal) {
                let left = changes.left
                if !left.isEmpty {
                    Line(texts["chg.cannot", ["n": texts.number(left.count), "m": texts.number(changes.open.count)]], isDim: true)
                        .help(left.prefix(30).map { ItemName.visible($0.path.name) }.joined(separator: "\n")).key("chg.cannot")
                }
                Spacer()
                WButton("common.close", texts) { [app] in app.closePanel() }
                WButton("chg.all", texts, look: .main, isEnabled: changes.open.contains(where: \.canGoBack)) { [app] in
                    app.putBack(changes: app.changes.open)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .key("changes")
    }

    private func folder(_ session: String) -> String {
        guard let folder = app.changes.book.last(of: session)?.folder else { return "" }
        return folder == app.home ? "~" : folder.isSameOrInside(app.home)
            ? "~" + ItemName.visible(String(folder.absolute.dropFirst(app.home.absolute.count))) : ItemName.visible(folder.absolute)
    }

    private func list(_ rows: [ChangeRow]) -> some View {
        ScrollViewReader { reader in
            ScrollView {
                LazyVStack(spacing: 2) { ForEach(rows) { row($0) } }
            }
            .frame(minHeight: 200)
            .onChange(of: app.changes.chosen) { _, chosen in if let chosen { reader.scrollTo(chosen) } }
        }
    }

    private func kind(_ row: ChangeRow) -> String {
        let texts = app.texts
        if row.isBack { return texts["chg.kind.back"] }
        let old = row.old
        return texts[
            "chg.kind.\(row.kind.rawValue)",
            ["folder": old.map { app.name(of: $0.parent) } ?? "", "name": old.map { ItemName.visible($0.name) } ?? ""]]
    }

    private func row(_ row: ChangeRow) -> some View {
        let texts = app.texts
        let name = ItemName.visible(row.path.name)
        let id = "chg.row:\(row.path.name)"
        let isChosen = app.changes.chosen == row.id
        let isBoth = app.changes.asked.contains(row.id) && row.canGoBack
        let isProbable = row.certainty == .probably
        return HStack(spacing: Theme.Space.normal) {
            VStack(alignment: .leading, spacing: 1) {
                Line(name).lineLimit(1).truncationMode(.middle)
                HStack(spacing: 0) {
                    Line(kind(row), Theme.small, isDim: !isChosen).lineLimit(1).key("chg.kind")
                    if isProbable {
                        Line(", " + texts["chg.probably"], Theme.small, isDim: !isChosen).lineLimit(1)
                            .help(texts["chg.probably.help"]).key("chg.probably")
                    }
                }
                if !row.isBack, !row.canGoBack {
                    Line(app.reason(notBack: row), Theme.small, isDim: !isChosen).fixedSize(horizontal: false, vertical: true)
                        .key("chg.noVersion.\(row.why?.rawValue ?? "none")")
                }
                if app.changes.both.contains(row.id), row.canGoBack {
                    Line(texts["chg.both", ["name": name, "session": app.name(ofChanges: app.changes.session ?? "")]], Theme.small, isDim: !isChosen)
                        .fixedSize(horizontal: false, vertical: true).key("chg.both")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay { ClickArea { [app] in app.choose(changeOf: row.id) } }
            if isBoth {
                VStack(alignment: .trailing, spacing: 2) {
                    WButton("chg.mine", texts, id: "\(id):mine") { [app] in app.keepMine(row) }
                    WButton("chg.old", texts, id: "\(id):old") { [app] in app.putBack(changes: [row], usesOld: true) }
                }
                .fixedSize()
            } else if row.canGoBack {
                WButton("chg.putBack", texts, name: "\(texts["chg.putBack"]) \(name)", id: "\(id):putBack") { [app] in
                    app.putBack(one: row)
                }
                .fixedSize()
            }
        }
        .padding(.horizontal, Theme.Space.normal)
        .padding(.vertical, Theme.Space.small)
        .frame(minHeight: Theme.Size.changeRow)
        .background(isChosen ? Color.theme.selection : .clear, in: .rect(cornerRadius: Theme.Radius.row))
        .help(ItemName.visible(row.path.absolute))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(name)
        .accessibilityValue(kind(row) + (isProbable ? ", " + texts["chg.probably"] : ""))
        .accessibilityAddTraits(isChosen ? .isSelected : [])
        .accessibilityAction { app.choose(changeOf: row.id) }
        .key(id)
        .id(row.id)
    }
}

/// The old lines and the new ones next to each other.
private struct LinesView: View {
    let app: AppModel

    var body: some View {
        let texts = app.texts
        switch app.changes.lines {
        case .none: Color.clear
        case .noText: Line(texts["chg.noText"], isDim: true).padding(.top, Theme.Space.edge).key("chg.noText")
        case .tooLarge: Line(texts["chg.tooLarge"], isDim: true).padding(.top, Theme.Space.edge).key("chg.tooLarge")
        case .lines(let diff):
            HStack(alignment: .top, spacing: Theme.Space.normal) {
                column("chg.before", diff.lines.filter { $0.mark != .new })
                column("chg.now", diff.lines.filter { $0.mark != .old })
            }
        }
    }

    private func column(_ key: String, _ lines: [LineDiff.Line]) -> some View {
        VStack(alignment: .leading, spacing: Theme.Space.small) {
            Line(app.texts[key], isDim: true)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) { ForEach(lines) { line($0) } }
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(app.texts[key])
        .key(key)
    }

    private func text(_ line: LineDiff.Line) -> String {
        switch line.mark {
        case .old: "-" + line.text
        case .new: "+" + line.text
        case .same: " " + line.text
        case .gap: "…"
        }
    }

    private func line(_ line: LineDiff.Line) -> some View {
        let back: Color = line.mark == .old ? Color(nsColor: Theme.Lines.old) : line.mark == .new ? Color(nsColor: Theme.Lines.new) : .clear
        return Text(verbatim: text(line))
            .font(Font(Theme.code as CTFont))
            .foregroundStyle(line.mark == .same || line.mark == .gap ? Color.theme.textDim : Color.theme.text)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Theme.Space.small)
            .padding(.vertical, 1)
            .background(back)
    }
}

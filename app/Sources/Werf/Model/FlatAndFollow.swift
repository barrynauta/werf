import WerfCore
import WerfSystem

// All files in the subfolders as one list (US-63), and the other pane that shows the selected folder (US-64).

extension AppModel {
    // MARK: One list of all subfolders

    /// Nothing when the folder in view can be shown as one list.
    var flatObstacle: Message? {
        let tab = tab
        if tab.isTrash || tab.zip != nil || tab.view == .columns { return Message("flat.notHere") }
        if comparing != nil { return Message("flat.noCompare") }
        return tab.state == .ready ? nil : Message("")
    }

    /// It lasts until the user turns it off or opens another folder. The folder itself does not remember it.
    func toggleFlat() {
        // While another folder opens, the choice is for that folder.
        if tab.openings > 0 { return tab.nextFlat.toggle() }
        setFlat(!tab.isFlat, tab)
    }

    func setFlat(_ isFlat: Bool, _ tab: TabModel) {
        guard tab.isFlat != isFlat else { return }
        tab.isFlat = isFlat
        // The same file has another id in the other list, so nothing stays selected by accident.
        tab.selection = []
        tab.hand = nil
        tab.anchor = nil
        tab.renaming = nil
        reload(tab)
    }

    /// Said once, when the list comes; the line at the bottom keeps saying that it is not everything.
    func tellFlat(_ flat: FlatFacts, _ folder: ItemPath) {
        if flat.isCut {
            notice("flat.cut", ["n": texts.number(FlatList.most), "folder": name(of: folder)], about: "flat-\(folder.text)")
        } else if flat.unread > 0 {
            notice(
                texts.key("flat.unread", flat.unread), ["n": texts.number(flat.unread), "folder": name(of: folder)],
                about: "flat-\(folder.text)")
        }
    }

    /// Something changed somewhere below. Changes that come close together are one read.
    func rereadFlat(_ tab: TabModel) {
        lanes["flat \(tab.id)"].run { try? await Task.sleep(for: .seconds(1)) } then: { [weak self, weak tab] _ in
            guard let self, let tab, tab.isFlat, frontTabs.contains(where: { $0 === tab }) else { return }
            reload(tab)
        }
    }

    // MARK: The other pane follows

    /// The pane that is active now leads; a hidden second pane comes back.
    func toggleFollow() {
        if leading != nil { return leading = nil }
        if !window.showsSecondPane { toggleSecondPane() }
        toFollow = nil
        followed = nil
        leading = active
    }

    /// Looks only at the pane that leads, so the user can go elsewhere in the other one. That one comes along
    /// again when another folder is selected.
    func followSelection() {
        guard let leading, let tab = panes[leading]?.tab else { return toFollow = nil }
        let id = tab.selection.count == 1 ? tab.selection.first : nil
        let folder = id.flatMap { id in tab.entries.first { $0.id == id } }.flatMap { $0.standsAbove ? tab.path($0) : nil }
        guard toFollow != folder else { return }
        toFollow = folder
        guard folder != nil else { return }
        // Who walks through a list with the arrow keys opens only the folder where the walk ends.
        // Every step starts the wait again; a lane would open a folder halfway a longer walk.
        following?.cancel()
        following = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(150))
            if !Task.isCancelled { self?.openFollowed() }
        }
    }

    private func openFollowed() {
        guard let leading, let folder = toFollow, window.showsSecondPane, comparing == nil, ghosts == nil else { return }
        // A selection never makes macOS ask something, and never waits for a disk that is gone.
        guard asked.mayTouch(folder), !isOnMissingDisk(folder) else { return }
        let other = panes[leading.other]!.tab
        guard other.folder != folder, other.renaming == nil else { return }
        // The folder of the user stays one step Back, however many folders were followed.
        let goesOn = followed.map { $0.tab == other.id && $0.folder == other.folder } ?? false
        followed = (other.id, folder)
        go(to: folder, in: leading.other, step: goesOn ? .restore : .open)
    }
}

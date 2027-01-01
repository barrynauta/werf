# Werf: texts (step 4, build phases 1 to 4 and 6)

The same 1065 texts as [texts.json](texts.json), with the place where each one is shown. English only. The build takes them from the JSON file, so change both.

- `{...}` is filled in by Werf. `{what}` is a name in quotes for one item, else "3 items".
- A key that ends in `.one` is the form for one, in `.many` for several. A key that ends in `.aria` is read by VoiceOver and not shown.
- `{reason}` is one of the `reason.*` texts, `{action}` one of the `action.*` texts.
- `cmd.*` is one name for the menu bar, the right-click menu and the one bar. A tick in the menu shows what is on.
- Menus and buttons that macOS makes itself, such as Hide, Minimise and the share menu, are not listed.

## General

| Key | Text | Where |
|---|---|---|
| `common.ok` | OK | dialogs, panels |
| `common.cancel` | Cancel | dialogs |
| `common.close` | Close | panels, notices |
| `common.show` | Show | lists of items |
| `common.loading` | Reading the folder… | pane, only after half a second |
| `common.openPrivacy` | Open System Settings | notices about access |
| `common.items` | {n} items | every count |
| `common.items.one` | 1 item | every count |
| `common.moreItems` | and {n} more | long lists in dialogs |

## Commands: one name in the menu bar, the right-click menu and the one bar

| Key | Text | Where |
|---|---|---|
| `cmd.newTab` | New Tab | File |
| `cmd.newFolder` | New Folder | File, right-click on empty space |
| `cmd.newTextFile` | New Text File | File, right-click on empty space |
| `cmd.newMarkdownFile` | New Markdown File | File, right-click on empty space |
| `cmd.open` | Open | File, right-click on an item |
| `cmd.openWith` | Open With | File, right-click on an item |
| `cmd.openNewTab` | Open in New Tab | File, right-click on a folder |
| `cmd.openOtherPane` | Open in Other Pane | File, right-click on a folder |
| `cmd.showInFinder` | Show in Finder | File, right-click on an item |
| `cmd.openWithOther` | Other… | last line of Open With |
| `cmd.quickLook` | Quick Look | File, right-click on an item, toolbar |
| `cmd.rename` | Rename | File, right-click on an item |
| `cmd.duplicate` | Duplicate | File, right-click on an item |
| `cmd.copyAcross` | Copy to Other Pane | File, right-click on an item |
| `cmd.moveAcross` | Move to Other Pane | File, right-click on an item |
| `cmd.addPlace` | Add to Places | File, right-click on a folder |
| `cmd.addFavorite` | Add to Favorites | File, right-click on a folder |
| `cmd.share` | Share… | File, right-click on an item |
| `cmd.trash` | Move to Trash | File, right-click on an item |
| `cmd.deleteNow` | Delete Now… | File, right-click on an item |
| `cmd.emptyTrash` | Empty Trash… | File, right-click on the Trash |
| `cmd.eject` | Eject {disk} | File, right-click on a disk |
| `cmd.closeTab` | Close Tab | File, right-click on a tab |
| `cmd.closeWindow` | Close Window | File, in place of Close Tab when one tab is left |
| `cmd.undo` | Undo {action} | Edit |
| `cmd.undoNone` | Undo | Edit, grey when there is nothing to undo |
| `cmd.cut` | Cut | Edit, right-click on an item |
| `cmd.copy` | Copy | Edit, right-click on an item |
| `cmd.paste` | Paste | Edit, right-click |
| `cmd.copyPath` | Copy Path | Edit, right-click on an item |
| `cmd.selectAll` | Select All | Edit |
| `cmd.selectSame` | Select Same Kind | Edit |
| `cmd.oneBar` | Find, Go To or Run… | Edit |
| `cmd.findInFiles` | Find in Files… | Edit |
| `cmd.hiddenFiles` | Show or Hide Hidden Files | View, toolbar |
| `cmd.folderSizes` | Show or Hide Folder Sizes | View |
| `cmd.flatten` | Show All Files in Subfolders | View, right-click on empty space |
| `cmd.columns` | Columns | View, right-click on the column headers |
| `cmd.sortBy` | Sort By | View |
| `cmd.reverseSort` | Reverse Order | View |
| `cmd.sidebar` | Show or Hide Sidebar | View, toolbar |
| `cmd.sections` | Sidebar Sections | View, right-click on a section title or the empty sidebar |
| `cmd.placesRow` | Show or Hide Places | View, toolbar |
| `cmd.secondPane` | Show or Hide Second Pane | View, toolbar |
| `cmd.paneFollows` | Let the Other Pane Follow the Selection | View |
| `cmd.equalPanes` | Make Both Panes Equally Wide | View |
| `cmd.widerPane` | Make Active Pane Wider | View |
| `cmd.narrowerPane` | Make Active Pane Narrower | View |
| `cmd.queue` | Show Copies and Moves | View |
| `cmd.back` | Back | Go, toolbar |
| `cmd.forward` | Forward | Go, toolbar |
| `cmd.up` | Enclosing Folder | Go |
| `cmd.goToFolder` | Go to Folder… | Go |
| `cmd.goTrash` | Trash | Go, sidebar |
| `cmd.recentMoves` | Recent Moves | Go, status line |
| `cmd.switchPane` | Other Pane | Window |
| `cmd.nextArea` | Next Area | Window |
| `cmd.previousArea` | Previous Area | Window |
| `cmd.nextTab` | Next Tab | Window |
| `cmd.previousTab` | Previous Tab | Window |
| `cmd.settings` | Settings… | Werf |
| `cmd.guide` | Werf Guide | Help |
| `cmd.shareLog` | Share Log… | Help |
| `cmd.remove.place` | Remove from Places | right-click on a place |
| `cmd.remove.favorite` | Remove from Favorites | right-click on an own favorite |
| `cmd.earlier` | Move Earlier | right-click on a place or an own favorite |
| `cmd.later` | Move Later | right-click on a place or an own favorite |
| `cmd.fromFinder` | From Finder: change it there | right-click on a favorite of Finder, grey |
| `cmd.hideSection` | Hide {section} | right-click on a section title |
| `cmd.showSection` | Show {section} | right-click in the sidebar |

## Actions named by Undo and by the list of recent moves

| Key | Text | Where |
|---|---|---|
| `action.copy` | Copy of {what} | Undo |
| `action.move` | Move of {what} | Undo |
| `action.rename` | Rename of {what} | Undo |
| `action.trash` | Move to Trash of {what} | Undo |
| `action.new` | New Item {what} | Undo |
| `action.duplicate` | Duplicate of {what} | Undo |
| `action.putBack` | Put Back of {what} | Undo |

## Toolbar, VoiceOver names of buttons without a visible text

| Key | Text | Where |
|---|---|---|
| `bar.openField` | Find a file or go to a folder | field in the toolbar |
| `bar.openField.aria` | Find a file or go to a folder, opens the one bar | VoiceOver |
| `tool.hidden.aria` | Hidden files | VoiceOver, with the value on or off |
| `tool.sidebar.aria` | Sidebar | VoiceOver, with the value on or off |
| `tool.places.aria` | Places | VoiceOver, with the value on or off |
| `tool.secondPane.aria` | Second pane | VoiceOver, with the value on or off |
| `state.on` | on | VoiceOver value |
| `state.off` | off | VoiceOver value |

## Places row

| Key | Text | Where |
|---|---|---|
| `places.home` | Home | first place |
| `places.row.aria` | Places | VoiceOver name of the row |
| `places.missing.aria` | {name}, folder is missing | VoiceOver |
| `places.missing.help` | {name} does not exist any more. Remove it from the places, or put the folder back. | message after a click on a missing place |
| `places.added` | {name} is now in the places. | message |
| `places.removed` | {name} is gone from the places. The folder itself is still there. | message |
| `places.already` | {name} is already in the places. | message |
| `places.onlyFolders` | Only a folder can be a place. Nothing has changed. | message after a drop between two places |

## Sidebar

| Key | Text | Where |
|---|---|---|
| `side.aria` | Sidebar | VoiceOver name of the area |
| `side.favorites` | Favorites | section |
| `side.recent` | Recent | section |
| `side.devices` | Devices | section |
| `side.shared` | Shared | section |
| `side.cloud` | Cloud drives | section |
| `side.recentEmpty` | Nothing opened yet | under Recent, first start |
| `side.documentsUnreadable` | Recent documents cannot be read. Folders are shown. | under Recent |
| `side.favoritesOld` | Finder's favorites cannot be read. This is the last list from {date}. | under Favorites |
| `side.favoritesNone` | Finder's favorites cannot be read yet. Give Werf Full Disk Access, or drag a folder here. | under Favorites, never read before |
| `side.favoriteAdded` | {name} is now a favorite in Werf. Finder keeps its own list. | message |
| `side.favoriteRemoved` | {name} is gone from the favorites. The folder itself is still there. | message |
| `side.favoriteAlready` | {name} is already a favorite. | message |
| `side.favoriteOnlyFolders` | Only a folder can be a favorite. Nothing has changed. | message |
| `side.sectionHidden` | {section} is hidden. Right-click in the sidebar to bring it back. | message |
| `side.driveUnavailable` | not available | behind the name of a cloud drive |
| `side.driveUnavailable.help` | {drive} is not available. Start its app, or sign in there. | message after a click |
| `side.eject.aria` | Eject {disk} | VoiceOver, button behind a disk |
| `side.ejected` | {disk} is ejected. You can unplug it. | message |
| `side.ejectBusy` | {disk} is still connected. Werf is copying to or from it. Wait, or cancel the copy. | notice |
| `side.ejectPlan` | {disk} is still connected. Decide on the open plan first: Enter or Esc. | notice |
| `side.ejectOther` | {disk} is still connected. Another program uses it. Close that program and try again. | notice |
| `side.edge.aria` | Edge of the sidebar | VoiceOver |

## Trash in the sidebar and as a folder

| Key | Text | Where |
|---|---|---|
| `trash.name` | Trash | bottom of the sidebar, title of the pane |
| `trash.size` | {n} items, {size} | under Trash |
| `trash.size.one` | 1 item, {size} | under Trash |
| `trash.counting` | counting… | under Trash |
| `trash.empty` | empty | under Trash |
| `trash.unreadable` | Cannot read the Trash | under Trash, without Full Disk Access |
| `trash.emptyButton` | Empty | button |
| `trash.emptyButton.aria` | Empty the Trash | VoiceOver |
| `trash.noNew` | In the Trash you can only look, take items out, or delete them for good. | message |
| `trash.paneEmpty` | The Trash is empty | pane |

## Panes

| Key | Text | Where |
|---|---|---|
| `pane.left.aria` | Left pane, {folder} | VoiceOver name of the area |
| `pane.right.aria` | Right pane, {folder} | VoiceOver name of the area |
| `pane.active.aria` | active | VoiceOver value |
| `pane.path.aria` | Path | VoiceOver name of the breadcrumbs |
| `pane.pathMore.aria` | More parts of the path | VoiceOver, the button with three dots |
| `pane.divider.aria` | Divider between the panes | VoiceOver |
| `pane.newTab.aria` | New Tab | VoiceOver, plus button behind the tabs |
| `pane.closeTab.aria` | Close tab {folder} | VoiceOver |
| `pane.empty` | Nothing here yet | empty folder |
| `pane.hiddenOnly` | Nothing here but {n} hidden files | empty folder with hidden files off |
| `pane.hiddenOnly.one` | Nothing here but 1 hidden file | empty folder with hidden files off |
| `pane.noMatch` | Nothing here matches "{text}" | filter without a match |
| `pane.filter` | Filter: {text} | chip behind the path |
| `pane.clearFilter.aria` | Clear the filter | VoiceOver, button in the chip |
| `col.name` | Name | column |
| `col.size` | Size | column |
| `col.changed` | Changed | column, the date modified |
| `col.kind` | Kind | column |
| `col.added` | Added | column, the date added |
| `col.created` | Created | column, the date created |
| `col.sorted.aria` | {column}, sorted, smallest or oldest first | VoiceOver value of a header |
| `col.sortedDown.aria` | {column}, sorted, largest or newest first | VoiceOver value of a header |
| `item.counting` | counting… | size of a folder |
| `item.onlineOnly.aria` | online only | VoiceOver, cloud mark |
| `item.locked.aria` | no access | VoiceOver, lock mark |
| `item.today` | Today, {time} | date columns |
| `item.yesterday` | Yesterday, {time} | date columns |
| `rename.field.aria` | New name for {name} | VoiceOver |

## Status line

| Key | Text | Where |
|---|---|---|
| `status.items` | {n} items | left end |
| `status.items.one` | 1 item | left end |
| `status.selected` | {n} selected, {size} | left end |
| `status.sortedAdded` | {n} items, newest first by date added | left end, when the list is sorted by a hidden column |
| `status.hidden` | {n} hidden | behind the number of items |
| `status.copying` | Copying {done} of {n} | right end |
| `status.moving` | Moving {done} of {n} | right end |
| `status.emptying` | Emptying the Trash: {done} of {n} | right end |
| `status.paused` | Paused at {done} of {n} | right end |
| `status.waiting` | {n} more waiting | right end |
| `status.showQueue.aria` | Show copies and moves | VoiceOver |

## Messages in a pane

| Key | Text | Where |
|---|---|---|
| `msg.notOpened` | Werf has not opened {folder} yet. Click here to open it. macOS may ask you first. | in place of the list |
| `msg.noAccess` | Werf cannot open {folder}, because macOS protects it. Give Werf Full Disk Access, then try again. | notice, with a button |
| `msg.noRights` | You have no access to {folder}. Ask its owner, or choose another folder. | notice |
| `msg.folderGone` | {folder} is gone. This is the nearest folder that still exists. | notice in the pane |
| `msg.diskGone` | {disk} is no longer connected. This is the nearest folder that still exists. | notice in the pane |
| `msg.firstStart` | Werf needs Full Disk Access to show all your folders and Finder's favorites. You can work without it. | notice at the first start |
| `msg.alreadyHere` | {name} is already in {folder}. Nothing has changed. | message |
| `msg.alreadyHere.many` | These items are already in {folder}. Nothing has changed. | message |
| `msg.intoItself` | A folder cannot go into itself. Nothing has changed. | message |
| `msg.selectFirst` | Select something first. | message |
| `msg.copied` | {what} copied to {folder}. ⌘Z to undo | message |
| `msg.moved` | {what} moved to {folder}. ⌘Z to undo | message |
| `msg.trashed` | {what} moved to the Trash. ⌘Z to undo | message |
| `msg.renamed` | Renamed to {name}. ⌘Z to undo | message |
| `msg.undone` | Undone: {action} | message |
| `msg.undoNothing` | Nothing to undo. For older moves, open Recent Moves (⌥⌘Z). | message |
| `msg.pathCopied` | Path copied | message |
| `msg.pathCopied.many` | {n} paths copied | message |
| `msg.nothingToPaste` | There are no files to paste. | message |
| `msg.attributes` | {name} is copied, but {disk} cannot keep all its details, such as tags. | notice |
| `msg.attributes.many` | {n} items are copied, but {disk} cannot keep all their details, such as tags. | notice |
| `msg.notAFile` | That is a web address, not a file. Nothing was added. | message |
| `msg.nothingArrived` | {app} did not deliver the file. Nothing was added. Save it in {app} first, then drag it from there. | notice |
| `msg.downloading` | macOS is downloading {name}… | notice that goes by itself |
| `msg.downloadFailed` | {name} could not be downloaded. It is still online only. Check the network and try again. | notice |
| `msg.noProgram` | No app can open {name}. Choose one with Open With. | notice |
| `msg.quitting` | Werf is finishing the copies and then quits. It takes no new work. | message, notice while it runs |
| `msg.noTrash` | {disk} has no Trash. Nothing has changed. To delete for good, choose Delete Now. | message |
| `msg.itemFailed` | {name} is not done: {reason}. | notice, one failed item of a run |
| `msg.oneToRename` | Select one item to rename it. | reason for grey Rename |
| `msg.noBack` | There is no earlier folder in this tab. | reason for grey Back |
| `msg.noForward` | There is no later folder in this tab. | reason for grey Forward |
| `msg.planOpen` | Decide on the open plan first: Enter or Esc. | message |

## Names

| Key | Text | Where |
|---|---|---|
| `name.taken` | "{name}" is already taken here. Type another name. | under the name field |
| `name.slash` | A name cannot have a / in it. | under the name field |
| `name.empty` | Type a name. | under the name field |
| `name.dots` | This name is not allowed. Type another one. | under the name field |
| `name.long` | This name is too long. | under the name field |
| `name.newFolder` | New folder | name of a new item |
| `name.newText` | New file.txt | name of a new item |
| `name.newMarkdown` | New note.md | name of a new item |
| `name.copy` | {name} copy | name of a duplicate or of "keep both" |
| `name.failed` | Werf cannot make this item in {folder}: {reason}. | notice |
| `name.renameFailed` | {name} keeps its name: {reason}. | notice |

## The one bar

| Key | Text | Where |
|---|---|---|
| `one.field.aria` | Type to filter, / for a folder, > for a command | VoiceOver |
| `one.placeholder` | Type to filter,  / for a folder,  > for a command | placeholder |
| `one.start.folder` | Go to a folder | line when the bar is empty |
| `one.start.command` | Do something | line when the bar is empty |
| `one.start.find` | Find in files | line when the bar is empty, and under the matches |
| `one.findFor` | Find in files: {text} | line under the matches |
| `one.matches.one` | 1 matches in {folder}. Enter keeps the filter, Esc clears it. | under the field |
| `one.matches` | {n} match in {folder}. Enter keeps the filter, Esc clears it. | under the field |
| `one.go` | Go | right side of a folder |
| `one.noFolder` | There is no folder {path}. Check the spelling. | after Enter |
| `one.noCommand` | No command matches "{text}". | with > |
| `one.noMatch` | Nothing here matches "{text}". | above Find in files |
| `one.searching` | Searching… | results |
| `one.scope.folder` | In {folder} | switch above the results |
| `one.scope.mac` | Whole Mac | switch above the results |
| `one.kind` | Kind | menu above the results |
| `one.kind.any` | Any kind | menu |
| `one.kind.folder` | Folder | menu |
| `one.kind.pdf` | PDF | menu |
| `one.kind.image` | Image | menu |
| `one.kind.text` | Text | menu |
| `one.kind.document` | Document | menu |
| `one.kind.film` | Film or sound | menu |
| `one.date` | Changed | menu above the results |
| `one.date.any` | Any time | menu |
| `one.date.today` | Today | menu |
| `one.date.week` | Last 7 days | menu |
| `one.date.month` | Last 30 days | menu |
| `one.date.year` | Last 12 months | menu |
| `one.hitName` | Name, in {folder} | right side of a result |
| `one.hitText` | Text inside the file, in {folder} | right side of a result |
| `one.more` | {n} more. Add a word to find fewer. | under 200 results |
| `one.nothing` | Nothing found. Searched for: {words} | results |
| `one.nothingFolder` | Nothing found in {folder}. Searched for: {words} | results, with a line to search the whole Mac |
| `one.searchMac` | Search the whole Mac | line under no results |
| `one.notIndexed` | Spotlight does not index {disk}, so Werf cannot look inside its files. You can still filter by name. | results |
| `one.noAnswer` | Spotlight does not answer. Try again later. Filter, folders and commands still work. | results |
| `one.fileGone` | {name} is gone. It was moved or deleted after the search. | message |
| `one.onlineNote` | Text inside online only files may not be found. | under the results on a cloud drive |

## Ghost files

| Key | Text | Where |
|---|---|---|
| `ghost.copy` | {n} items would be copied to {folder} | ghost line |
| `ghost.copy.one` | 1 item would be copied to {folder} | ghost line |
| `ghost.move` | {n} items would move to {folder} | ghost line |
| `ghost.move.one` | 1 item would move to {folder} | ghost line |
| `ghost.putBack` | {n} items would go back to {folder} | ghost line |
| `ghost.putBack.one` | 1 item would go back to {folder} | ghost line |
| `ghost.replaces` | {n} replace an existing item | ghost line |
| `ghost.replaces.one` | 1 replaces an existing item | ghost line |
| `ghost.toTrash` | {n} old items go to the Trash | ghost line |
| `ghost.toTrash.one` | 1 old item goes to the Trash | ghost line |
| `ghost.skipped` | {n} skipped | ghost line |
| `ghost.download` | {size} is downloaded first | ghost line |
| `ghost.linkTarget` | The real folder is {path} | ghost line, when the target is a link |
| `ghost.go` | Make it real | button, Enter |
| `ghost.cancel` | Cancel | button, Esc |
| `ghost.choose` | {n} names already exist. Choose for each one. | ghost line with clashes |
| `ghost.choose.one` | 1 name already exists. Choose what to do. | ghost line with clashes |
| `ghost.current` | {name} ({i} of {n}) | second line, the clash in hand |
| `ghost.replace` | Replace | button, R |
| `ghost.skip` | Skip | button, S |
| `ghost.keepBoth` | Keep Both | button, K |
| `ghost.merge` | Merge | button, M, only for two folders |
| `ghost.compare` | Compare | button, C |
| `ghost.forAll` | For all {n} | tick box, Option-A |
| `ghost.noTrash` | {disk} has no Trash. A replaced item is gone for good. | warning in the ghost line |
| `ghost.folderNoTrash` | {disk} has no Trash, so a whole folder cannot be replaced there. | line under the choices |
| `ghost.sourceInside` | {name} holds the item you want to move or copy, so it cannot be replaced. | line under the choices |
| `ghost.row.new` | new | size column of a ghost file |
| `ghost.row.clash` | choose | size column of a ghost file |
| `ghost.row.replaces` | replaces | size column of a ghost file |
| `ghost.row.skipped` | skipped | size column of a ghost file |
| `ghost.row.keepBoth` | new name | size column of a ghost file |
| `ghost.row.merge` | merges | size column of a ghost file |
| `ghost.row.changed` | changed, will be skipped | size column of a ghost file |
| `ghost.row.leaving` | leaves | VoiceOver value of an item that would move away |
| `ghost.row.aria` | {name}, not real yet, {state} | VoiceOver |
| `ghost.outOfView` | The plan for {folder} is still open. Press Enter to see it again. | ghost line when the ghost files are out of view |
| `ghost.allChanged` | Every item has changed since. Nothing was done. | message |

## Compare at a clash

| Key | Text | Where |
|---|---|---|
| `compare.title` | Which one do you want? | D5 |
| `compare.new` | In {folder}, the one you copy | column |
| `compare.newMove` | In {folder}, the one you move | column |
| `compare.old` | In {folder}, already there | column |
| `compare.newer` | newer | mark |
| `compare.same` | same date | mark |
| `compare.larger` | larger | mark |
| `compare.size` | Size | row |
| `compare.changed` | Changed | row |
| `compare.created` | Created | row |
| `compare.folder` | Folder | row |
| `compare.noContents` | Werf compares only these facts, not what is inside. | foot |

## Copies and moves (the queue)

| Key | Text | Where |
|---|---|---|
| `queue.title` | Copies and Moves | SC6 |
| `queue.empty` | Nothing is running. | SC6 |
| `queue.copy` | Copying {what} to {folder} | row |
| `queue.move` | Moving {what} to {folder} | row |
| `queue.emptying` | Emptying the Trash | row |
| `queue.progress` | {done} of {n} items, {size} of {total} | row |
| `queue.left` | about {time} left | row |
| `queue.now` | Now: {name} | row |
| `queue.downloading` | Downloading {name} first | row |
| `queue.waiting` | Waiting | row |
| `queue.paused` | Paused | row |
| `queue.pausedFull` | Paused: {disk} is full. Make room on it, then go on. | row |
| `queue.stopping` | Stopping, finishing the current step… | row |
| `queue.pause` | Pause | button |
| `queue.goOn` | Go On | button |
| `queue.cancel` | Cancel | button |
| `queue.pause.aria` | Pause {what} | VoiceOver |
| `queue.goOn.aria` | Go On with {what} | VoiceOver |
| `queue.cancel.aria` | Cancel {what} | VoiceOver |
| `queue.cancelled` | Cancelled. {done} of {n} items are done. ⌘Z to undo those | message |

## Result of a run with problems

| Key | Text | Where |
|---|---|---|
| `result.title` | {done} of {n} items are done | D7 |
| `result.left` | These items were left alone: | D7 |
| `result.copyList` | Copy List | button |

## Reasons, used in D6, D7 and messages

| Key | Text | Where |
|---|---|---|
| `reason.noAccess` | no access to it | reason |
| `reason.noAccessTarget` | you may not write in this folder | reason |
| `reason.diskFull` | the disk is full | reason |
| `reason.diskGone` | the disk was removed | reason |
| `reason.changed` | it has changed since | reason |
| `reason.sourceChanged` | it changed while it was copied, so the original stays too | reason |
| `reason.nameTaken` | another item has this name now | reason |
| `reason.placeTaken` | its old place is taken by another item | reason |
| `reason.gone` | it is gone | reason |
| `reason.skipped` | you chose to skip it | reason |
| `reason.locked` | it is locked by another user | reason |
| `reason.blocked` | another program is using it | reason |
| `reason.notDownloaded` | it could not be downloaded | reason |
| `reason.noTrash` | {disk} has no Trash, so Werf deletes nothing there | reason |
| `reason.linkNotKept` | {disk} cannot keep links, so the link stays where it was | reason |
| `reason.trashEmptied` | the Trash was emptied | reason |
| `reason.deletedNow` | it was deleted for good | reason |
| `reason.newInside` | it was added later | reason |
| `reason.unknown` | macOS gave an error ({code}) | reason |

## Undo

| Key | Text | Where |
|---|---|---|
| `undo.failed` | Cannot undo this: {reason}. Nothing has changed. | notice |
| `undo.replacedGone` | The item that was replaced does not come back, because {disk} has no Trash. | D4, or a notice after the undo |
| `undo.part.one` | Undone, except 1 item. | D7 title |
| `undo.part` | Undone, except {n} items. | D7 title |

## Recent moves

| Key | Text | Where |
|---|---|---|
| `moves.title` | Recent Moves | SC7 |
| `moves.intro` | The last {days} days, on this Mac only. | SC7 |
| `moves.empty` | No moves yet. Copies, moves, renames and moves to the Trash show up here. | SC7 |
| `moves.filter` | Filter by name | field |
| `moves.filter.aria` | Filter by name in recent moves | VoiceOver |
| `moves.when` | When | column |
| `moves.what` | What | column |
| `moves.item` | Item | column |
| `moves.from` | From | column |
| `moves.to` | To | column |
| `moves.kind.copy` | Copied | value |
| `moves.kind.move` | Moved | value |
| `moves.kind.rename` | Renamed | value |
| `moves.kind.trash` | To the Trash | value |
| `moves.putBack` | Put Back | button |
| `moves.putBack.aria` | Put Back {name} | VoiceOver |
| `moves.show` | Show Where It Is | button |
| `moves.notNow` | {name} stays where it is: {reason}. | notice |
| `moves.cannotShow` | {name} is not there any more. It was moved or deleted later. | notice |
| `moves.emptyButton` | Empty List… | button |

## Quick Look

| Key | Text | Where |
|---|---|---|
| `look.onlineOnly` | This file is only online. Werf does not download it for a look. | SC8, with name, size and date |
| `look.none` | No preview for this kind of file. | SC8 |
| `look.asText` | Shown as text, so nothing is loaded from the internet. | SC8, web page or mail |
| `look.cut` | Only the first part is shown. | SC8, long text |

## Confirmations and questions

| Key | Text | Where |
|---|---|---|
| `delete.title` | Delete "{name}" now? | D2 |
| `delete.title.many` | Delete {n} items now? | D2 |
| `delete.body` | This cannot be undone. The item does not go to the Trash. | D2 |
| `delete.body.many` | This cannot be undone. The items do not go to the Trash. | D2 |
| `delete.bodyNoTrash` | This cannot be undone. {disk} has no Trash. | D2 |
| `delete.go` | Delete Now | D2, button |
| `empty.title` | Empty the Trash? | D3 |
| `empty.body` | {n} items ({size}) from {disks} are deleted. This cannot be undone. | D3 |
| `empty.body.one` | 1 item ({size}) from {disks} is deleted. This cannot be undone. | D3 |
| `empty.disks` | the Trash of all connected disks and of iCloud Drive | D3, always, also with one disk |
| `empty.go` | Empty Trash | D3, button |
| `empty.done` | The Trash is empty. | message |
| `empty.left.one` | 1 item is still in the Trash. | D7 title |
| `empty.left` | {n} items are still in the Trash. | D7 title |
| `undoCopy.title` | Delete the copies? | D4 |
| `undoCopy.body` | {disk} has no Trash, so undo deletes {n} copies for good. The originals stay. | D4 |
| `undoCopy.body.one` | {disk} has no Trash, so undo deletes 1 copy for good. The original stays. | D4 |
| `undoCopy.go` | Delete Copies | D4, button |
| `quit.title` | Werf is still copying | D1 |
| `quit.titleMove` | Werf is still moving files | D1 |
| `quit.titleEmptying` | Werf is still emptying the Trash | D1 |
| `quit.body` | {what} to {folder}: {done} of {n} items done. | D1, one line per run |
| `quit.bodyEmptying` | {what}: {done} of {n} items deleted. | D1, when the Trash is being emptied |
| `quit.explain` | If you quit now, finished items stay and the others are not touched. | D1 |
| `quit.explainEmptying` | If you quit now, what is not deleted yet stays in the Trash. | D1, when the Trash is being emptied |
| `quit.full` | The copy has paused, because {disk} is full. | D1, when it shows again |
| `quit.finish` | Finish, Then Quit | D1, button |
| `quit.now` | Quit Now | D1, button |
| `forget.title` | Empty the list of recent moves? | D8 |
| `forget.body` | You can then no longer put back older moves from this list. Your files are not touched. | D8 |
| `forget.go` | Empty List | D8, button |

## Recovery after a crash

| Key | Text | Where |
|---|---|---|
| `recover.title` | Werf stopped in the middle of its work | D6 |
| `recover.body` | These items were not finished: | D6 |
| `recover.state.notCopied` | not copied, the original is untouched | D6 |
| `recover.state.notMoved` | not moved, the original is untouched | D6 |
| `recover.state.finished` | finished just now | D6 |
| `recover.state.putBack` | the old one is back in its place | D6 |
| `recover.state.both` | copied, but the original is also still there | D6 |
| `recover.state.twoItems` | two items want this name. Both are kept, the old one as {name} | D6 |
| `recover.state.notArrived` | did not arrive. {app} still has it | D6 |
| `recover.state.unknown` | not certain. Look at it yourself in {folder} | D6 |
| `recover.waitDisk` | {disk} is not connected. Connect it and start Werf again, then Werf finishes this. | D6 |

## Own data

| Key | Text | Where |
|---|---|---|
| `data.broken` | Werf could not read its own list of {what}. The old file is kept as {file}. | notice at the start |
| `data.newer` | {file} is from a newer Werf. This Werf reads it, but does not change it. | notice at the start |
| `data.conflict` | {what} was changed in two places. Werf keeps its own version, and the other one as {file}. | notice |
| `data.notSaved` | Werf could not save your {what}: {reason}. It tries again at the next change. | notice |
| `data.kind.settings` | settings | value |
| `data.kind.places` | places | value |
| `data.kind.favorites` | favorites | value |
| `data.kind.window` | tabs and window | value |
| `data.kind.folders` | columns and sort orders | value |

## Settings window

| Key | Text | Where |
|---|---|---|
| `set.title` | Werf Settings | SC9 |
| `set.tab.general` | General | SC9 |
| `set.tab.sidebar` | Places and Sidebar | SC9 |
| `set.tab.lists` | Lists | SC9 |
| `set.tab.keys` | Keys | SC9 |
| `set.ghost` | Show ghost files first for more than | General, number of items |
| `set.ghostUnit` | items | General |
| `set.ghost.help` | A name that already exists always shows ghost files first. | General |
| `set.notify` | Tell me when a long copy or move ends or pauses while I use another app | SC9, General |
| `set.notify.refused` | macOS does not let Werf show notifications. Allow it in System Settings, Notifications. | SC9, General |
| `set.movesDays` | Keep recent moves for | General, number of days |
| `set.days` | days | General |
| `set.recentCount` | Recent folders and documents, each | Places and Sidebar, number |
| `set.sections` | Sections in the sidebar | Places and Sidebar |
| `set.placesList` | Places | Places and Sidebar |
| `set.placeAdd` | Add a Folder… | Places and Sidebar |
| `set.columnsStart` | Columns for folders you have not changed | Lists |
| `set.sizes` | Count the size of folders | Lists |
| `set.keys.search` | Find an action | Keys |
| `set.keys.action` | Action | Keys, column |
| `set.keys.key` | Key | Keys, column |
| `set.keys.none` | no key | Keys |
| `set.keys.type` | Press the new key… | Keys, while recording |
| `set.keys.remove.aria` | Remove the key of {action} | VoiceOver |
| `set.keys.reset` | Reset All Keys | Keys, button |
| `set.keys.taken` | {key} already belongs to {action}. Choose another key. | Keys |
| `set.keys.macos` | macOS uses {key}. Choose another key. | Keys |
| `set.keys.letter` | A letter alone opens the one bar. Add ⌘, ⌥ or ⌃. | Keys |
| `set.number` | Type a number from {min} to {max}. | refused value |
| `set.access.on` | Werf has Full Disk Access. | General |
| `set.access.off` | Werf does not have Full Disk Access. | General |
| `set.dataFolder` | Your settings are in {path}. Copy this folder to keep them safe. | General |
| `set.dataShow` | Show in Werf | General, button |

## Share log

| Key | Text | Where |
|---|---|---|
| `note.done` | Done: {n} items. | notification of macOS |
| `note.done.one` | Done: 1 item. | notification of macOS |
| `note.paused` | A copy or move is paused. Open Werf to see why. | notification of macOS |
| `log.about` | The log holds no names or contents of files. | line in the save panel of Share Log |
| `log.failed` | The log could not be saved: {reason}. | notice |

## Phase 2: commands and toolbar

| Key | Text | Where |
|---|---|---|
| `cmd.putOnBoat` | Put on the Boat | File, right-click, one bar |
| `cmd.openIn` | Open in {app} | File, right-click on a folder or on empty space |
| `cmd.lowerArea` | Show or Hide Lower Area | View |
| `cmd.newTerminal` | New Terminal Tab | Terminal |
| `cmd.newClaude` | New Claude Tab | Terminal, right-click on a folder |
| `cmd.split` | Split the Lower Area | Terminal |
| `cmd.closeHalf` | Close This Lower Pane | Terminal |
| `cmd.stayHere` | Stay in This Folder | Terminal, right-click on a tab |
| `cmd.renameTab` | Rename Tab | Terminal, right-click on a tab, one bar |
| `cmd.changes` | What Claude Changed… | Go, right-click on a session |
| `cmd.takeBackYes` | Take Back Permission | right-click on a session |
| `cmd.removeSession` | Remove from List | right-click on a finished session |
| `cmd.clearFinished` | Clear Finished | right-click on the line of the finished ones |
| `menu.terminal` | Terminal | menu bar |
| `tool.lower.aria` | Lower area | toolbar button |

## Phase 2: the boat

| Key | Text | Where |
|---|---|---|
| `boat.aria` | Boat | VoiceOver, the area |
| `boat.empty` | Drop files on the boat | under the empty boat |
| `boat.load` | {n} on board, {size} | under the boat |
| `boat.load.one` | 1 on board, {size} | under the boat |
| `boat.loadCounting` | {n} on board, counting… | under the boat, while a folder is counted |
| `boat.launch` | Launch | button |
| `boat.moveHere` | Move Here | Launch menu, with the folder name behind it |
| `boat.copyHere` | Copy Here | Launch menu, with the folder name behind it |
| `boat.toClaude` | Send to Claude | Launch menu |
| `boat.airDrop` | AirDrop… | Launch menu |
| `boat.unload` | Empty the Boat | Launch menu |
| `boat.title` | On the Boat | panel |
| `boat.intro` | The files stay in their folders until you launch. | panel |
| `boat.takeOff.aria` | Take {name} off the boat | panel, cross behind an item |
| `boat.byClaude` | Claude | panel, mark on an item |
| `boat.missing` | missing | panel, mark on an item |
| `boat.added` | {what} put on the boat. The files stay where they are. | message |
| `boat.already` | {what} is already on the boat. | message |
| `boat.already.many` | These items are already on the boat. | message |
| `boat.unloaded` | The boat is empty. The files are still in their folders. | message |
| `boat.sent` | {n} paths are ready in {session}. Press Enter there to send them. | message |
| `boat.sent.one` | 1 path is ready in {session}. Press Enter there to send it. | message |
| `boat.noClaude` | No Claude tab is open. Open one in {folder}? | notice |
| `boat.openClaude` | Open Claude Tab | notice, button |
| `boat.check.title` | Claude put {n} of these items on the boat | D10 |
| `boat.check.title.one` | Claude put 1 of these items on the boat | D10 |
| `boat.check.body` | Untick what you want to leave on the boat. | D10 |
| `boat.check.move` | Move {n} | D10, button |
| `boat.check.copy` | Copy {n} | D10, button |
| `boat.check.send` | Send {n} to Claude | D10, button |
| `boat.check.airDrop` | AirDrop {n} | D10, button |

## Phase 2: lower area, terminal and Claude tabs

| Key | Text | Where |
|---|---|---|
| `low.left.aria` | Lower area, first pane | VoiceOver |
| `low.right.aria` | Lower area, second pane | VoiceOver |
| `low.third.aria` | Lower area, third pane | VoiceOver |
| `low.thirdEdge.aria` | Edge of the third lower pane | VoiceOver |
| `low.edge.aria` | Top edge of the lower area | VoiceOver |
| `low.divider.aria` | Divider of the lower area | VoiceOver |
| `low.new.aria` | New tab | plus behind the tabs; opens a menu with the two kinds |
| `low.split.aria` | Split the lower area | button at the right end of the tabs |
| `low.pin.aria` | Stay in this folder | pin on a terminal tab |
| `low.closeTab.aria` | Close tab {name} | cross on a tab |
| `low.claudeTab` | Claude: {folder} | name of a Claude tab |
| `low.noFollow` | {shell} does not follow the folder in the pane. That works with zsh. | quiet line, once per tab |
| `low.appMissing` | {app} is not installed. | notice |
| `low.useOther` | Open in {app} | notice, button |
| `low.otherFolder` | This session works in {folder}. | quiet line |
| `low.newSession` | New Session in {folder} | quiet line, button |
| `low.stopped` | This session stopped when Werf quit. The conversation is kept. | Claude tab |
| `low.continue` | Continue | Claude tab, button |
| `low.noClaudeCode` | Claude Code is not found on this Mac. Everything else in Werf works. | notice |
| `low.asksCopied` | {session} asks you something. {n} paths are copied: answer first, then paste them. | message, also from the boat |
| `low.asksCopied.one` | {session} asks you something. The path is copied: answer first, then paste it. | message, also from the boat |
| `low.nameCopied` | {name} has a character that could act as a key press. Nothing is placed: {n} paths are copied. | message, also from the boat |
| `low.nameCopied.one` | {name} has a character that could act as a key press. Nothing is placed: the path is copied. | message, also from the boat |
| `low.unsureCopied` | Werf cannot see if {session} is ready. {n} paths are copied. | message, also from the boat |
| `low.unsureCopied.one` | Werf cannot see if {session} is ready. The path is copied. | message, also from the boat |
| `low.programCopied` | {program} runs here. {n} paths are copied. | message |
| `low.programCopied.one` | {program} runs here. The path is copied. | message |
| `low.imageOnlyClaude` | An image can be pasted only where Claude runs. | message |
| `low.ended` | This session has ended. | quiet line in a Claude tab |
| `low.newConversation` | Claude Code had no conversation for this tab, so a new one began. | quiet line in a Claude tab, US-57 |
| `low.cannotContinue` | This conversation cannot be continued: Claude Code no longer has it. | quiet line in a Claude tab |
| `low.claudeTab.asks.aria` | Claude: {folder}, asks you | VoiceOver, a tab with the yellow dot |
| `low.claudeTab.ready.aria` | Claude: {folder}, your turn | VoiceOver, tab |
| `cmd.continue` | Continue Claude | Terminal |
| `cmd.newSessionHere` | New Claude Session in This Folder | Terminal |
| `low.sees` | {session} looked at Werf at {time} | quiet line in its tab; for a session elsewhere the status line |
| `low.changes` | What Changed | Claude tab, button |
| `low.noKeep` | Files that a command deletes here cannot be brought back: {why}. | quiet line |
| `low.keepsRepository` | This folder holds more than 20,000 items. What a command deletes can be brought back only inside the Git repository that it works in. | quiet line |
| `low.why.home` | this is your home folder | {why} |
| `low.why.disk` | this is the top of a disk | {why} |
| `low.why.large` | the folder holds more than 20,000 items | {why} |
| `low.why.cloud` | the folder is in a cloud drive | {why} |
| `low.why.otherDisk` | the folder is on another disk than your home folder | {why} |
| `low.why.off` | keeping a copy is switched off in Settings | {why} |
| `low.end.title` | {program} is still running | D9 |
| `low.end.titleClaude` | {session} is still working | D9, a Claude tab |
| `low.end.titleAsks` | {session} is waiting for your answer | D9, a Claude tab |
| `low.end.body` | Closing this tab ends it. | D9 |
| `low.end.bodyClaude` | Closing this tab stops it. The conversation is kept. | D9, a Claude tab |
| `low.end.go` | End and Close | D9, button |

## Phase 2: Claude sessions in the sidebar

| Key | Text | Where |
|---|---|---|
| `side.sessions` | Claude sessions | section title |
| `sess.working` | working | state |
| `sess.turn` | your turn | state |
| `sess.asks` | asks you | state |
| `sess.finished` | finished | state |
| `sess.unknown` | unknown | state |
| `sess.row.aria` | {session}, {state}, folder {folder}, in {app} | VoiceOver |
| `sess.none` | No sessions | empty section |
| `sess.finishedCount` | Finished ({n}) | line above the finished ones |
| `sess.cleared` | {n} finished sessions removed from the list. Claude Code keeps the conversations. | message |
| `sess.cleared.one` | The session is removed from the list. Claude Code keeps the conversation. | message |
| `sess.unreadable` | Claude's sessions cannot be read. The rest of Werf works. | line in the section |
| `sess.copied` | Path copied. Paste it in {session} in {app}. | message |
| `sess.copied.many` | {n} paths copied. Paste them in {session} in {app}. | message |
| `sess.offer` | {session} cannot see Werf yet. Do you want to connect Claude? | notice, once |
| `sess.offerGo` | Connect… | notice, button |

## Phase 2: permission for a session

| Key | Text | Where |
|---|---|---|
| `allow.ask` | {session} in {app} wants to see Werf and propose changes | notice |
| `allow.askUnknown` | An unknown program, {process}, wants to see Werf and propose changes | notice |
| `allow.explain` | Folder: {folder}. It sees names and places, never contents. You decide on every change. | notice, second line |
| `allow.yes` | Allow | notice, button |
| `allow.always` | Always Allow in {folder} | notice, button |
| `allow.no` | No | notice, button |
| `allow.done` | {session} can see Werf until it ends. | message |
| `allow.refused` | {session} gets nothing. | message |
| `allow.takenBack` | {session} can no longer see Werf. | message |
| `allow.notReal` | Nothing was allowed: that click came from another program. Click it yourself at the Mac. For VoiceOver or screen sharing, see Settings, Terminal and Claude. | notice |
| `allow.fileChanged` | Another program put {folder} on the list of folders that are always allowed. May it stay there? | notice |
| `allow.remove` | Remove | notice, button |

## Phase 2: a plan from Claude

| Key | Text | Where |
|---|---|---|
| `plan.notice` | {session} proposes {n} changes: “{title}” | notice |
| `plan.notice.one` | {session} proposes 1 change: “{title}” | notice |
| `plan.look` | Look | notice, button |
| `plan.dismiss` | Dismiss | notice, button |
| `plan.ghost` | {session} proposes {n} changes | ghost line |
| `plan.ghost.one` | {session} proposes 1 change | ghost line |
| `plan.from` | From | ghost line, second row, before the folders |
| `plan.to` | To | ghost line, second row, before the folders |
| `plan.trash` | the Trash | ghost line, as a target |
| `plan.leavesMac` | leaves the Mac | mark behind a cloud folder |
| `plan.hidden` | hidden folder | mark behind a folder and on its rows |
| `plan.system` | programs start from here | mark behind a folder in the Library and on its rows |
| `plan.withdrawn` | {session} has ended, so its plan is gone. Nothing has changed. | message |
| `plan.done` | {n} changes made. ⌘Z to undo | message |
| `plan.done.one` | 1 change made. ⌘Z to undo | message |
| `plan.cancelled` | Nothing has changed. {session} knows that you said no. | message |
| `plan.notReal` | Nothing has changed: that Enter came from another program. Press it yourself at the Mac. For VoiceOver or screen sharing, see Settings, Terminal and Claude. | notice |
| `plan.tab` | Claude | mark on a tab that a session opened |
| `plan.tabHidden` | {session} opened {folder} in the second pane. | quiet notice, when that pane is hidden |

## Phase 2: answers that a session gets

| Key | Text | Where |
|---|---|---|
| `ans.notRunning` | Werf is not running. Ask the user to start it. | to the session |
| `ans.notAllowed` | The user has not allowed this session yet. Werf has asked the user. | to the session |
| `ans.refused` | The user said no for this session. | to the session |
| `ans.off` | The user has switched off the connection with Claude in Werf. | to the session |
| `ans.noTool` | Werf has seven tools: look, open_folder, select_items, set_view, add_to_stack, show_plan and plan_result. This is not one of them. | to the session |
| `ans.userTab` | That tab belongs to the user. Use open_folder for a tab of your own. | to the session |
| `ans.inUse` | The user is working in that tab now. | to the session |
| `ans.waitOwn` | 3 plans of this session wait for the user. Wait for an answer first. | to the session |
| `ans.waitAll` | 10 plans wait for the user. Try again later. | to the session |
| `ans.tooLong` | A plan can have 2,000 steps at most. | to the session |
| `ans.tooManyFolders` | A plan can name 30 folders at most. Split it. | to the session |
| `ans.badStep` | Step {n} cannot be done: {reason}. | to the session |
| `ans.ownData` | A plan cannot touch the data of Werf or of Claude Code. | to the session |
| `ans.boatFull` | The boat holds 200 items from sessions at most. | to the session |
| `ans.tabsFull` | A session can have 5 tabs at most. | to the session |
| `ans.waiting` | The user has not decided yet. | to the session |
| `ans.cancelled` | The user cancelled this plan. Nothing has changed. | to the session |
| `ans.version` | Werf has a newer version. Restart this session. | to the session |

## Phase 2: what Claude changed

| Key | Text | Where |
|---|---|---|
| `chg.title` | What {session} changed | SC13 |
| `chg.which` | Session | SC13, menu with every session that has changes |
| `chg.intro` | The last {days} days, in {folder} | SC13 |
| `chg.empty` | No changes in the last {days} days | SC13 |
| `chg.kind.changed` | Changed | SC13 |
| `chg.kind.made` | New | SC13 |
| `chg.kind.moved` | Moved from {folder} | SC13 |
| `chg.kind.renamed` | Renamed from {name} | SC13 |
| `chg.kind.trashed` | Moved to the Trash | SC13 |
| `chg.kind.deleted` | Deleted | SC13 |
| `chg.kind.back` | Put back | SC13 |
| `chg.probably` | probably this session | SC13, behind the kind |
| `chg.probably.help` | A command changed it. Another program can have done it in the same moment. | SC13, pointing at it |
| `chg.before` | Before | SC13, above the old lines |
| `chg.now` | Now | SC13, above the new lines |
| `chg.noText` | There is no text to compare. | SC13 |
| `chg.tooLarge` | Too large to show line by line. | SC13 |
| `chg.noVersion.size` | Cannot be put back: files above {size} are not kept. | SC13 |
| `chg.noVersion.space` | Cannot be put back: the earlier version was removed to stay below {size}. | SC13 |
| `chg.noVersion.none` | Cannot be put back: Werf has no earlier version. | SC13 |
| `chg.noVersion.trash` | Cannot be put back: the Trash was emptied. | SC13 |
| `chg.putBack` | Put Back | SC13, button per item |
| `chg.all` | Put Everything Back | SC13, button |
| `chg.cannot` | {n} of {m} cannot be put back | SC13 foot and ghost line, before Enter |
| `chg.both` | You changed {name} after {session} did. | SC13, above both versions |
| `chg.mine` | Keep Mine | SC13, button |
| `chg.old` | Put the Old One Back | SC13, button |

## Phase 2: connect Claude

| Key | Text | Where |
|---|---|---|
| `conn.title` | Connect Claude to Werf? | D11 |
| `conn.body` | Claude sessions in other apps can then ask to see Werf. You allow each one yourself. | D11 |
| `conn.commands` | Werf runs these commands: | D11 |
| `conn.entries` | This is added to Claude Code: | D11 |
| `conn.go` | Connect | D11, button |
| `conn.done` | Claude is connected. It works in sessions that you start from now on. | message |
| `conn.failed` | Claude is not connected: {reason}. What was added is taken out again. | notice |
| `conn.outFailed` | Claude is still connected: {reason}. Try again, or remove the plugin “werf” in Claude Code. | notice |
| `conn.why.notFound` | Claude Code is not found on this Mac | {reason} |
| `conn.why.refused` | Claude Code gave an error | {reason} |
| `conn.why.noAnswer` | Claude Code did not answer | {reason} |
| `conn.outTitle` | Disconnect Claude? | D11, taking it out |
| `conn.outBody` | Werf takes out only what it added. Your own settings of Claude Code stay. | D11, taking it out |
| `conn.outGo` | Disconnect | D11, button |
| `conn.outDone` | Claude is disconnected. | message |

## Phase 2: settings

| Key | Text | Where |
|---|---|---|
| `set.tab.claude` | Terminal and Claude | tab |
| `set.terminalApp` | Open folders in | external terminal |
| `set.lines` | Lines to keep per terminal tab | settings |
| `set.terminalAccess` | Programs in the terminal may use Werf's Full Disk Access | settings |
| `set.terminalAccess.help` | Off is safer. Counts for new terminal tabs. | settings |
| `set.claudeOn` | Claude may see Werf and propose changes | settings |
| `set.claudeOn.help` | Claude tabs in Werf can do so right away. Sessions in other apps ask first. | settings |
| `set.notConnected` | Sessions in other apps are not connected. | settings |
| `set.connected` | Sessions in other apps are connected. | settings |
| `set.connect` | Connect Claude… | button |
| `set.disconnect` | Disconnect… | button |
| `set.always` | Folders that are always allowed | settings |
| `set.now` | Sessions that are allowed now | settings |
| `set.none` | none | empty list |
| `set.remove` | Remove | button |
| `set.remove.aria` | Remove {folder} from the list | settings |
| `set.takeBack` | Take Back | button |
| `set.takeBack.aria` | Take Back the permission of {name} | settings |
| `set.keepCopy` | Keep a copy before Claude runs a command | settings |
| `set.keepCopy.help` | So you can bring back files that a command deletes. | settings |
| `set.changeDays` | Keep changes and earlier versions for | settings |
| `set.changeSpace` | Use at most, in GB | settings |
| `set.changeSize` | No earlier version of a file larger than, in MB | settings |
| `set.remote` | Accept clicks and keys from screen sharing and access tools | settings |
| `set.remote.help` | Needed when you say yes to Claude from another computer, or with VoiceOver. Off is safer. | settings |
| `set.realClick` | Nothing has changed: switch this on with your own click at the Mac. | notice |

## Phase 2: quit and own data

| Key | Text | Where |
|---|---|---|
| `quit.titleRunning` | Something is still running in Werf | D1 |
| `quit.program` | {program} in the terminal tab {tab} | D1, one line per tab |
| `quit.session` | {session} is working in {folder} | D1, one line per session |
| `quit.sessionAsks` | {session} asks you something in {folder} | D1, one line per session |
| `quit.explainPrograms` | If you quit now, these stop. You can continue a Claude conversation later. | D1 |
| `quit.explainAfter` | When the copies are done, the programs and sessions stop too. | D1, with copies and programs together |
| `data.kind.stack` | boat | {what} in the texts about own data |
| `data.kind.permissions` | permissions | {what} in the texts about own data |

## Phase 3: commands

| Key | Text | Where |
|---|---|---|
| `cmd.thirdPart` | Show or Hide Third Lower Pane | View, one bar |
| `cmd.getInfo` | Get Info | File, right-click on an item and on empty space |
| `cmd.viewIcons` | as Icons | View |
| `cmd.viewList` | as List | View |
| `cmd.viewColumns` | as Columns | View |
| `cmd.arrangeBy` | Arrange By | View |
| `cmd.keepOffline` | Keep Offline | File, right-click on a cloud file |
| `cmd.stopKeeping` | Stop Keeping Offline | the same, on a file that is kept |
| `cmd.removeDownload` | Remove Download | File, right-click on a cloud file |
| `cmd.tags` | Tags | File, right-click on an item |
| `cmd.newPreviewTab` | New Preview Tab | plus of the lower area |
| `cmd.newInfoTab` | New Info Tab | plus of the lower area |
| `cmd.workspace1` | Workspace 1 | Settings, keys; in the menu Go the name of the workspace |
| `cmd.workspace2` | Workspace 2 | Settings, keys; in the menu Go the name of the workspace |
| `cmd.workspace3` | Workspace 3 | Settings, keys; in the menu Go the name of the workspace |
| `cmd.workspace4` | Workspace 4 | Settings, keys; in the menu Go the name of the workspace |
| `cmd.workspace5` | Workspace 5 | Settings, keys; in the menu Go the name of the workspace |
| `cmd.workspace6` | Workspace 6 | Settings, keys; in the menu Go the name of the workspace |
| `cmd.workspace7` | Workspace 7 | Settings, keys; in the menu Go the name of the workspace |
| `cmd.workspace8` | Workspace 8 | Settings, keys; in the menu Go the name of the workspace |
| `cmd.workspace9` | Workspace 9 | Settings, keys; in the menu Go the name of the workspace |
| `cmd.saveWorkspace` | Save as Workspace… | File, plus on the title Workspaces |
| `cmd.openAll` | Open All | right-click on a workspace |
| `cmd.useFolders` | Use These Folders | right-click on a workspace |
| `cmd.addUrl` | Add Web Page… | right-click on a workspace |
| `cmd.pinSelected` | Pin Selected Items | right-click on a workspace |
| `cmd.renameWorkspace` | Rename… | right-click on a workspace |
| `cmd.removeWorkspace` | Remove Workspace | right-click on a workspace |
| `cmd.editNote` | Edit Note… | right-click on a pinned item |
| `cmd.unpin` | Take Off | right-click on a pinned item |

## Phase 3: toolbar

| Key | Text | Where |
|---|---|---|
| `tool.third.aria` | Third lower pane | right end of the lower area (D45) |
| `tool.view.aria` | View of the active pane | toolbar |
| `tool.arrange.aria` | Arrange | toolbar |
| `tool.iconSize.aria` | Size of the thumbnails | toolbar, with icons only |

## Phase 3: preview

| Key | Text | Where |
|---|---|---|
| `look.tab` | Preview | tab in the lower area |
| `look.film.aria` | Pictures in this folder | filmstrip |
| `look.play.aria` | Play | button on a film or sound |
| `look.pause.aria` | Pause | the same button while it plays |
| `look.nothing` | Select a file to see it here. | preview |
| `look.severalShown` | {n} selected, this is {name} | under the preview |
| `look.folder` | {n} items | folder in the preview |
| `look.folder.one` | 1 item | folder in the preview |
| `look.cannot` | This file cannot be shown. It may be damaged. | preview |
| `look.plain` | Plain text | button above a page, on or off |
| `look.tooLargeForColour` | Too large for colours, shown as plain text. | under the preview |
| `look.picture` | Picture: {text} | in place of a picture that is not loaded |
| `look.isOnline` | This file is only online. | preview |
| `look.download` | Download {size} | button in the preview |
| `look.downloading` | Downloading… | preview |
| `look.downloadFailed` | Not downloaded: {reason}. The file is still online. | preview |
| `look.noNetwork` | There is no network, so this file cannot be downloaded now. | preview |
| `look.askMore` | Werf downloaded {size} for previews in this folder. Go on? | in the preview |
| `look.askMore.yes` | Go On | in the preview |
| `look.askMore.no` | Stop Here | in the preview |
| `look.stopped` | Previews of online files are off for this folder until Werf quits. | preview, with look.download |

## Phase 3: Info

| Key | Text | Where |
|---|---|---|
| `info.tab` | Info | tab in the lower area |
| `info.size` | Size | Info |
| `info.several` | {n} items, {size} together | Info |
| `info.created` | Created | Info |
| `info.changed` | Changed | Info |
| `info.added` | Added | Info |
| `info.opened` | Last opened | Info |
| `info.kind` | Kind | Info |
| `info.path` | Path | Info |
| `info.tags` | Tags | Info |
| `info.rights` | You may | Info |
| `info.rights.write` | read and change | Info |
| `info.rights.read` | only read | Info |
| `info.rights.none` | nothing | Info |
| `info.meta` | All metadata | title that opens |
| `info.noIndex` | This disk has no Spotlight index, so there is no more to show. | Info |
| `info.noMeta` | Spotlight knows no more about this file. | Info |
| `info.copy.aria` | Copy {field} | button behind a value |
| `info.copied` | {field} is copied. | message |

## Phase 3: cloud files

| Key | Text | Where |
|---|---|---|
| `item.kept.aria` | stays on this Mac | mark on a row |
| `cloud.kept` | {what} stays on this Mac. | message |
| `cloud.removed` | {what} is only online now. | message |
| `cloud.partFailed` | {n} done, {m} not: | title of D7 |
| `cloud.why.notUploaded` | not completely in the cloud yet | reason, grey menu line |
| `cloud.why.drive` | {drive} does not offer this | reason, grey menu line |
| `cloud.why.noNetwork` | there is no network | reason |
| `cloud.why.notCloud` | not in a cloud drive | reason, grey menu line |
| `cloud.why.already` | already only online | reason, grey menu line |

## Phase 3: views and groups

| Key | Text | Where |
|---|---|---|
| `arrange.none` | None | Arrange |
| `arrange.kind` | Kind | Arrange |
| `arrange.date` | Date | Arrange |
| `arrange.size` | Size | Arrange |
| `arrange.tag` | Tag | Arrange |
| `arrange.source` | Came From | Arrange |
| `arrange.notColumns` | Columns cannot be arranged. Pick icons or list. | grey button |
| `flat.notHere` | Only a normal folder in icons or a list can show the files of its subfolders. | grey line |
| `flat.noCompare` | Two folders cannot be compared while one shows the files of its subfolders. | grey line |
| `flat.noNew` | New items need the folder itself. Turn off "Show All Files in Subfolders" first. | grey line, or said after a key |
| `flat.cut` | {folder} has more than fits in one list. Only the first {n} files are shown. | notice |
| `flat.unread` | {n} folders in {folder} are left out: Werf cannot read them, or they are only online. | notice |
| `flat.unread.one` | 1 folder in {folder} is left out: Werf cannot read it, or it is only online. | notice |
| `status.flat` | All files in subfolders | status line |
| `status.flatCut` | Only the first {n} files in subfolders | status line, in place of `status.flat` |
| `group.folders` | Folders | title of a group |
| `group.today` | Today | title of a group |
| `group.yesterday` | Yesterday | title of a group |
| `group.week` | Last 7 days | title of a group |
| `group.month` | Last 30 days | title of a group |
| `group.sizeLarge` | Above 1 GB | title of a group |
| `group.sizeMiddle` | 1 MB to 1 GB | title of a group |
| `group.sizeSmall` | Below 1 MB | title of a group |
| `group.noTag` | No tag | title of a group |
| `group.noSource` | No source noted | title of a group |
| `columns.gone` | {folder} is gone. This is the nearest folder that is still there. | message |

## Phase 3: tags

| Key | Text | Where |
|---|---|---|
| `side.tags` | Tags | sidebar |
| `col.tags` | Tags | column |
| `tags.new` | New tag | field in the menu |
| `tags.set` | {what}: tag {tag} is set. | message |
| `tags.taken` | {what}: tag {tag} is taken away. | message |
| `tags.partly.aria` | {tag}, on some of the selected items | menu |
| `tags.mark.aria` | Tags: {tags} | mark on a row |
| `action.tags` | Change of Tags | Undo {action} |

## Phase 3: sidebar and workspaces

| Key | Text | Where |
|---|---|---|
| `side.fold.aria` | {section}, folded | title of a section |
| `side.unfold.aria` | {section}, open | title of a section |
| `side.waiting` | {n} waiting | folded title of Claude sessions |
| `side.waiting.one` | 1 waiting | folded title of Claude sessions |
| `side.workspaces` | Workspaces | sidebar |
| `side.newWorkspace.aria` | Save as Workspace | plus on the title |
| `ws.name` | Name of the workspace | D12 |
| `ws.save` | Save | D12 |
| `ws.nameTaken` | There is already a workspace called {name}. | D12 |
| `ws.saved` | {name} is saved: {left} and {right}. | message |
| `ws.savedOne` | {name} is saved: {left}. | message |
| `ws.saved.tabs` | {name} is saved: {left} and {right}. Tabs kept with it: {n}. | message, with terminals or sessions |
| `ws.savedOne.tabs` | {name} is saved: {left}. Tabs kept with it: {n}. | the same with one folder |
| `low.keepIn` | Keep in {name} | right-click on a tab, one line per workspace, with a tick when it is kept |
| `ws.pinned` | {what} is pinned in {name}. The original stays where it is. | message |
| `ws.pinned.many` | {what} are pinned in {name}. The originals stay where they are. | message, more than one item |
| `ws.already` | {what} is already in {name}. | message |
| `ws.already.many` | {what} are already in {name}. | message, more than one item |
| `ws.missing` | missing | behind a pinned item |
| `ws.folderGone` | {folder} is gone. This is the nearest folder that is still there. | message |
| `ws.url` | Address | D13 |
| `ws.urlWrong` | Type an address that starts with https:// or http:// | D13 |
| `ws.add` | Add | D13 |
| `ws.note` | Note | D13 |
| `ws.openMany` | Open {n} items? | D14 |
| `ws.openMany.body` | {name} has {n} pinned items. Each opens in its own app. | D14 |
| `ws.openAll` | Open All | D14 |
| `ws.notYours` | You did not add this to {name} | D15 |
| `ws.notYours.body` | Another program did. Open it only if you know it. | D15 |
| `ws.openThese` | Open | D15 |
| `ws.updated` | {name} now opens {left} and {right}. | message |
| `ws.updatedOne` | {name} now opens {left}. | message |
| `ws.removed` | {name} is removed. Your files are where they were. | message |
| `data.kind.workspaces` | workspaces | {what} in the texts about own data |

## Phase 3: settings and themes

| Key | Text | Where |
|---|---|---|
| `set.tab.look` | Look | tab in Settings |
| `set.theme` | Theme | Look |
| `theme.harbour` | Harbour | Look |
| `theme.system` | System | Look |
| `theme.night` | Night Shift | Look |
| `theme.drydock` | Drydock | Look |
| `set.picture` | Own picture behind the sidebar | Look |
| `set.picture.choose` | Choose… | Look |
| `set.picture.remove` | Take Away | Look |
| `set.picture.wrong` | {name} is not a picture that Werf can read. Nothing has changed. | Look |
| `set.rows` | Rows | Look |
| `set.rows.compact` | Compact | Look |
| `set.rows.comfortable` | Comfortable | Look |
| `set.preview` | Preview | Lists |
| `set.previewLimit` | Download for a preview without asking, up to, in MB | Lists |
| `set.previewWait` | After staying on a file for, in seconds | Lists |
| `set.previewFolder` | Ask to go on after, in MB per folder | Lists |

## Phase 4: commands

| Key | Text | Where |
|---|---|---|
| `cmd.compare` | Compare the Two Folders | View, one bar; a tick while the marks are in view |
| `cmd.makeSame` | Make the Same… | View, below Compare, one bar |
| `cmd.zip` | Zip | File, right-click, one bar |
| `cmd.unzip` | Unzip | File, right-click on a zip, one bar |
| `cmd.lensSize` | Lens: Size | View, one bar; a tick while it is on |
| `cmd.lensAge` | Lens: Age | View, one bar |
| `cmd.lensGit` | Lens: Git | View, one bar |
| `action.sync` | Make the Same: {folder} | {action} in the undo texts |
| `action.zip` | Zip of {what} | {action} in the undo texts |
| `action.unzip` | Unzip of {what} | {action} in the undo texts |

## Phase 4: Compare and Make the Same

| Key | Text | Where |
|---|---|---|
| `cmp.button` | Compare | on the divider |
| `cmp.button.aria` | These folders look alike: {n} names are the same. Compare them | the button |
| `cmp.off.aria` | Take the marks away | the button while the marks are in view |
| `cmp.area.aria` | Differences between the two folders | the marks as an area |
| `cmp.only` | {name} is only in {folder}. Click to copy it to {other}. | at a mark |
| `cmp.differs` | {name} is different: {details}. Click to copy it from {folder} to {other}. | at a mark |
| `cmp.size` | {size} here, {otherSize} there | {details} |
| `cmp.newer` | newer in {folder} | {details} |
| `cmp.result` | {n} only on one side, {m} different | status line while the marks are in view |
| `cmp.same` | No differences. Folders with the same name are compared by name only. | status line |
| `cmp.names` | Folders with the same name are compared by name only. | status line, second part |
| `cmp.hidden` | {n} hidden items left out | status line, only when there are any |
| `cmp.hidden.one` | 1 hidden item left out | status line |
| `cmp.unread` | {name} could not be compared: {reason}. | message |
| `cmp.sameFolder` | Both panes show the same folder. | message, for both commands |
| `sync.title` | Make the same | D16 |
| `sync.body` | Which folder is right? The other one gets its files, also in subfolders. | D16 |
| `sync.toRight` | From {left} to {right} | D16, a choice |
| `sync.toLeft` | From {right} to {left} | D16, a choice |
| `sync.show` | Show What Changes | D16 |
| `sync.nothing` | {left} and {right} are the same. There is nothing to do. | message |
| `sync.inside` | {folder} lies inside the other folder, so they cannot be made the same. | message |
| `sync.line` | {folder} gets {n} new and {m} changed items | ghost line |
| `sync.extraStay` | {n} extra items stay | ghost line, with the switch off |
| `sync.extraStay.one` | 1 extra item stays | ghost line |
| `sync.extra` | Move extra items to the Trash | switch in the ghost line, off each time |
| `sync.extraGo` | {n} extra items go to the Trash | ghost line, with the switch on |
| `sync.extraGo.one` | 1 extra item goes to the Trash | ghost line |
| `sync.hidden` | {n} of these are hidden | ghost line, only when there are any |
| `sync.newer` | {n} are newer in {folder} and stay, unless you choose Replace | ghost line |
| `sync.newer.one` | 1 is newer in {folder} and stays, unless you choose Replace | ghost line |
| `sync.unread` | {name} cannot be read, so nothing in it changes on either side | ghost line |
| `sync.sourceGone` | {folder} is gone. Nothing was copied, and nothing went to the Trash. | message |
| `sync.done` | {folder} is up to date. ⌘Z to undo | message |
| `ghost.row.goes` | goes to the Trash | behind an extra item |
| `ghost.row.newer` | newer, stays | behind an item that is newer on the receiving side |
| `ghost.newer` | {name} is newer in {folder} than the one you copy. | ghost line, warning |
| `reason.back` | it is in the other folder again | list of D7 |

## Phase 4: zip files

| Key | Text | Where |
|---|---|---|
| `zip.readOnly` | A zip is read only. Copy the item out first. | message |
| `zip.damaged` | {name} is damaged and cannot be opened. | message |
| `zip.protected` | {name} is protected with a password. Werf cannot open it. Use Open With to choose another app. | message |
| `zip.gone` | {name} is gone. This is the folder it was in. | message |
| `zip.outside` | {n} items were left out, because they point outside the zip | D7 |
| `zip.outside.one` | 1 item was left out, because it points outside the zip | D7 |
| `zip.larger` | {name} is larger than the zip says, so Werf stopped. | message |
| `zip.noRoom` | {disk} has no room for this: {size} is needed. | message |
| `zip.tooLarge` | This item is too large for a preview. Copy it out to open it. | preview |
| `zip.inside.aria` | {name}, zip file, read only | the last part of the path |
| `zip.made` | {name} is made. ⌘Z to undo | message |
| `zip.unpacked` | {name} is unpacked in {folder}. ⌘Z to undo | message |
| `zip.archive` | Archive | name of a zip with several items |
| `zip.unread` | No zip is made: {name} cannot be read. | message |
| `zip.changed` | No zip is made: {name} changed meanwhile. Try again. | message |
| `zip.missing.title` | {n} items are missing | D17 |
| `zip.missing.title.one` | 1 item is missing | D17 |
| `zip.missing.go` | Zip the Others | D17 |
| `zip.download.title` | Download {size} first? | D17 |
| `zip.download.body` | {what} must be downloaded for this. | D17 |
| `zip.download.go` | Download | D17 |
| `queue.zip` | Zipping {what} | SC6 |
| `queue.unzip` | Unpacking {what} | SC6 |
| `boat.zip` | Zip Here | menu of Launch, after Copy Here |
| `boat.check.zip` | Zip {n} | D10 |

## Phase 4: git, lenses and marks

| Key | Text | Where |
|---|---|---|
| `col.git` | Git | column, off at the start |
| `col.source` | Came From | column, off at the start |
| `git.conflict` | Conflict | column, lens |
| `git.changed` | Changed | column, lens |
| `git.renamed` | Renamed | column, lens |
| `git.added` | Added | column, lens |
| `git.new` | New | column, lens |
| `git.branch` | Branch {name} | status line |
| `git.noBranch` | No branch | status line |
| `git.deleted` | {n} deleted | status line, only when there are any |
| `git.none` | No repository here | status line |
| `git.missing` | Git is not installed. Everything else works. | message, once |
| `git.slow` | Git gave no answer in 10 seconds. | status line |
| `git.failed` | Git could not read this repository. | status line |
| `git.cloud` | Werf does not ask git in a cloud drive. | status line |
| `lens.size` | Size | button in the status line |
| `lens.age` | Age | button in the status line |
| `lens.git` | Git | button in the status line |
| `lens.size.aria` | Size lens: hold to see sizes as bars | button |
| `lens.age.aria` | Age lens: hold to see what is old | button |
| `lens.git.aria` | Git lens: hold to see what git says | button |
| `lens.size.help` | Longer bar, larger item | status line, while the lens is on |
| `lens.age.help` | More faded, longer ago | status line |
| `lens.git.help` | What git says about each item | status line |
| `lens.listOnly` | Lenses work in the list. | status line |
| `age.today` | today | behind the name, lens Age |
| `age.days` | {n} days | lens Age |
| `age.days.one` | 1 day | lens Age |
| `age.months` | {n} months | lens Age, from 60 days |
| `age.years` | {n} years | lens Age, from 24 months |
| `age.future` | in the future | lens Age |
| `mark.changed.aria` | changed since your last visit | mark at a row |
| `mark.count` | {n} items changed since your last visit | line above the list, 10 seconds |
| `mark.now.aria` | is changing now | moving mark |
| `mark.claude` | Claude is writing | behind the moving mark |
| `mark.changed.help` | Changed since your last visit | tooltip of a row with the dot |
| `mark.now.help` | Changing now | tooltip of a row with the moving mark |

## Phase 4: settings

| Key | Text | Where |
|---|---|---|
| `set.compareButton` | Offer Compare when two folders look alike | Lists |
| `set.changeMarks` | Mark what changed since my last visit | Lists |
| `set.zipInWerf` | Open a zip in Werf | Lists |

## Phase 6: about these texts

Approved by Barry (designer), 29 Dec 2026, with D33, for US-46 to US-53. The approval texts of the two levels are word for word those of docs/proposal-plugins.md, section 5. A plugin's own words (its name, its `about`, a `text` answer and a `cannot` reason) are data: they stand in quotes, with control and direction characters shown visibly. The texts of the plugins of the repository, `own.*` and `qmd.*`, are copied by each plugin's own build into its manifest in `plugins/<id>/`; the build of Werf does not hold them (D33).

## Phase 6: settings, tab Plugins

| Key | Text | Where |
|---|---|---|
| `set.tab.plugins` | Plugins | SC9, tab |
| `set.pluginsOn` | Use plugins | Plugins; switching it on needs a real click |
| `set.pluginsOn.help` | When this is off, no plugin starts and nothing of them is shown. | Plugins |
| `set.pluginMemory` | End a plugin that uses more memory than, in MB | Plugins |
| `set.pluginData` | End a plugin whose own folder holds more than, in MB | Plugins |
| `set.pluginsFolder` | Your plugins are in {folder}. Put a plugin's folder there, then open this tab again. | Plugins |
| `set.pluginsShow` | Show in Finder | Plugins, after `set.pluginsFolder` |
| `set.pluginsNone` | No plugins yet. | Plugins, in place of the list |
| `plug.version` | Version {version} | Plugins, a row |
| `plug.adds` | Adds {kinds} | Plugins, a row; D18 |
| `plug.kind.action` | an action | {kinds} |
| `plug.kind.column` | a column | {kinds} |
| `plug.kind.preview` | a preview | {kinds} |
| `plug.kind.source` | a sidebar section | {kinds} |
| `plug.level.contained` | Contained | Plugins, a row |
| `plug.level.open` | Open: can read all your files | Plugins, a row |
| `plug.state.waiting` | Waiting for your yes | Plugins, a row |
| `plug.state.on` | On | Plugins, a row |
| `plug.state.off` | Off | Plugins, a row |
| `plug.state.suspended` | Switched off after 3 faults: {fault} | Plugins, a row |
| `plug.state.changed` | Changed since your yes. Approve it again to use it. | Plugins, a row |
| `plug.state.broken` | Cannot be used: {reason} | Plugins, a row |
| `plug.state.noSandbox` | Cannot start: this Mac offers no sandbox for plugins. | Plugins, a row |
| `plug.approve` | Approve… | Plugins, a row that waits or changed; opens D18 |
| `plug.takeBack` | Take Back Yes | Plugins, a row with a yes |
| `plug.show` | Show in Finder | Plugins, a row |
| `plug.switch.aria` | {name}: on or off | the switch of a row |
| `plug.why.noManifest` | plugin.json is missing | {reason} of `plug.state.broken` |
| `plug.why.badManifest` | plugin.json cannot be read | {reason} |
| `plug.why.noProgram` | the program it names is not there | {reason} |
| `plug.why.badKind` | it names a kind that Werf does not know | {reason} |
| `plug.why.sameId` | another plugin has the same id | {reason} |
| `plug.why.newer` | it needs a newer version of Werf | {reason} |
| `plug.why.badWrites` | it asks to write in a folder that plugins may not write in | {reason} |

## Phase 6: approving a plugin (D18)

| Key | Text | Where |
|---|---|---|
| `plug.ok.title` | Approve {name}? | D18 |
| `plug.ok.adds` | It adds {kinds}. | D18 |
| `plug.ok.contained` | Sees names and places. Changes nothing itself. You decide on every change. | D18, contained level (proposal, section 5) |
| `plug.ok.contents` | It also reads the contents of the items you give it, and nothing else. | D18, contained level with contents |
| `plug.ok.contentsToo` | It also reads the contents of the items you give it. | D18, contained level with contents and a runtime (D43) |
| `plug.ok.runtime` | It can also read everything in {folder} | D18, contained level with a runtime (D43) |
| `plug.ok.open` | Can read all your files and could send them away. It writes only in its own folder and in the folders listed here; every other change you decide on. | D18, open level (V8, S33) |
| `plug.ok.writes` | Folders it may write in: {folders} | D18, open level, under `plug.ok.open` |
| `plug.ok.writesNone` | Folders it may write in: only its own. | D18, open level, when its manifest names none |
| `plug.ok.protected` | It cannot read folders that macOS protects, such as those of Mail, Messages and Safari, unless you give it access in System Settings. Werf does not pass its own access on. | D18, open level and contained level with contents (S34) |
| `plug.ok.its` | In its own words: “{about}” | D18 |
| `plug.ok.from` | Version {version}, from {folder} | D18 |
| `plug.ok.once` | This yes is for this version only. When the plugin changes, Werf asks again. | D18 |
| `plug.ok.go` | Approve | D18 |
| `plug.ok.notReal` | Nothing was approved: that click came from another program. Click it yourself at the Mac. | D18, notice |

## Phase 6: notices and messages

| Key | Text | Where |
|---|---|---|
| `plug.unread` | Werf cannot read its list of plugins: {reason}. No approval and no data of a plugin is removed. | notice, the plugins folder or `plugins.json` cannot be read (D41) |
| `plug.changed` | {name} has changed since your yes, so it does not run. | notice |
| `plug.changed.go` | Open Settings | notice, opens the tab Plugins |
| `plug.suspended` | {name} is switched off after 3 faults in 10 minutes. The last one: {fault}. | notice |
| `plug.suspended.on` | Switch On Again | notice; needs a real click |
| `plug.noSandbox` | Plugins cannot start: this Mac offers no sandbox for them. | notice, once per start, only when a plugin is on |
| `plug.access` | {name} cannot read a folder that macOS protects. To allow it, switch on {program} in System Settings, under {place}. Werf does not do this for you. | notice, a `cannot` answer with `access` (WRF-R117) |
| `plug.access.fullDisk` | Privacy and Security, Full Disk Access | {place} |
| `plug.access.files` | Privacy and Security, Files and Folders | {place} |
| `plug.access.open` | Open System Settings | notice `plug.access`, opens System Settings at {place} |
| `plug.working` | {name} is working… | notice while an action runs, after half a second |
| `plug.fault.msg` | {name} could not do this: {fault}. Nothing has changed. | message |
| `plug.fault.crash` | it stopped | {fault} |
| `plug.fault.time` | it gave no answer in {n} seconds | {fault} |
| `plug.fault.large` | its answer was larger than 4 MB | {fault} |
| `plug.fault.form` | its answer did not fit | {fault} |
| `plug.fault.rule` | it proposed something that plugins may not do | {fault} |
| `plug.fault.memory` | it used more than {n} MB of memory | {fault} |
| `plug.fault.disk` | it wrote more than {n} MB | {fault} |
| `plug.tooMany` | {name} takes at most 5,000 items at a time. Select fewer. | message |
| `plug.says` | {name}: “{text}” | notice, a `text` answer |
| `plug.cannot` | {name} cannot do this: “{reason}” | notice, a `cannot` answer |

## Phase 6: actions, plans and new files

| Key | Text | Where |
|---|---|---|
| `plug.input.aria` | Text for {name} | the line of text in the one bar |
| `plug.input.hint` | {label}, then Enter. Esc sends nothing. | the line of text in the one bar |
| `plug.ghost` | {name} proposes {n} changes | ghost line, in place of `plan.ghost` |
| `plug.ghost.one` | {name} proposes 1 change | ghost line |
| `plug.files` | {name} made {n} new items for {folder} | ghost line of a `files` answer |
| `plug.files.one` | {name} made 1 new item for {folder} | ghost line |
| `plug.done` | {n} changes made by {name}. ⌘Z to undo | message |
| `plug.notReal` | Nothing has changed: that Enter came from another program. Press it yourself at the Mac. | notice |
| `action.plugin` | {name}: {title} | {action} in the undo texts and in SC7 |

## Phase 6: columns, previews and sidebar sections

| Key | Text | Where |
|---|---|---|
| `plug.cell.waiting` | … | a cell until its answer comes |
| `plug.cell.waiting.aria` | waiting for {name} | the same cell |
| `plug.cell.yes` | Yes | a cell of a yes or no column |
| `plug.cell.no` | No | the same |
| `plug.column.slow` | {name} was too slow here. Open the folder again to try again. | status line, once per folder |
| `plug.preview.by` | Preview by {name} | under a preview of a plugin |
| `plug.source.asking` | Asking {name}… | a source section, after half a second |
| `plug.source.empty` | Nothing here. | a source section |
| `plug.source.again` | Ask Again | a source section, a button at its title |
| `plug.source.field.aria` | {label} for {name} | the field of a source that asks for text |

## Phase 6: the plugins of Werf's repository

| Key | Text | Where |
|---|---|---|
| `own.rename.name` | Rename by Pattern | its manifest, `name` |
| `own.rename.about` | Gives the selected items new names from a pattern that you type. | its manifest, `about` |
| `own.rename.title` | Rename by Pattern… | right-click menu, one bar |
| `own.rename.label` | New name: {name} is the old name, {n} a number, {date} the date | line of text; the braces are shown as they are, they are the signs of the pattern |
| `own.rename.slash` | a name cannot hold / or : | its `cannot` reason |
| `own.pdf.name` | PDF Merge and Split | its manifest, `name` |
| `own.pdf.about` | Merges the selected PDFs into one, or splits a PDF into one file per page. | its manifest, `about` |
| `own.pdf.merge` | Merge PDFs | right-click menu, one bar |
| `own.pdf.split` | Split PDF into Pages | right-click menu, one bar |
| `own.pdf.merged` | Merged | the name of a merged PDF, as Archive for a zip |
| `own.pdf.locked` | {name} is protected or damaged | its `cannot` reason |
| `own.notes.name` | Note Facts | its manifest, `name` |
| `own.notes.about` | Shows the type and the date from the front matter of Markdown notes. | its manifest, `about` |
| `own.notes.type` | Type | column header |
| `own.notes.date` | Date | column header |
| `qmd.name` | qmd Search | manifest of the plugin in plugins/qmd-search, `name` |
| `qmd.about` | Searches your qmd index and lists the notes it finds. | its manifest, `about` |
| `qmd.title` | qmd | its sidebar section |
| `qmd.label` | Search | the field of its section |
| `qmd.missing` | qmd is not installed | its `cannot` reason |

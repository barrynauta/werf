# Werf: theme (step 4, build phase 1)

One table of design tokens (NAT-19). The build uses the names and no literal values. Taken from the mock-up; a value that differs says so.

**Harbour is always dark** (WRF-R79), so there is one set, for light and dark mode of the Mac alike. The alerts of macOS are shown dark too. Phase 3 adds System, Night shift, Drydock and an own picture: names only here. A theme changes colours and the picture behind the sidebar, never the layout.

## Colours

| Token | Harbour | Used for |
|---|---|---|
| `color.window` | #17222F | panes, bars, panels |
| `color.text` | #EEF4FA | names, active title |
| `color.textDim` | #A9BACB | sizes, dates, path, status line |
| `color.line` | #2B3A4B | thin lines between areas |
| `color.accent` | #FFCC33 | active line, buttons that are on, outlines |
| `color.onAccent` | #2A1D00 | text and icons on the accent |
| `color.selection` | #2B4A69 | selected rows; all text on it is `color.text` |
| `color.control` | #253446 | pills, places, ghost line |
| `color.hover` | white at 7% | row or button under the pointer |
| `color.sidebar.text` | #FFFFFF | names in the sidebar |
| `color.sidebar.textDim` | #D3E4F3 | section titles, sizes; on the chosen row and on the line under the pointer use white |
| `color.sidebar.top`, `.middle`, `.bottom` | #0C2F55, #1F6EA8 (at 60%), #58B0DC | the water, top to bottom |
| `color.sidebar.wave` | #BFE6FF at 35% | wave lines |
| `color.sidebar.veil` | #0B2B4A at **70%** | layer over the water. The mock-up has 55% |
| `color.sidebar.chosen` | white at 20% | folder that is open |
| `color.sidebar.hover` | white at 12% | line under the pointer |
| `color.message.back`, `.text` | #EEF4FA, #17222F | messages |

A warning has no colour of its own: a warning mark in `color.accent` and a text.

## Strength

| Token | Value | Used for |
|---|---|---|
| `strength.inactive` | 70% | list of the inactive pane (WRF-R04; the mock-up has 80%). Never on top of another strength: ghost files and items that would move away keep only their own |
| `strength.leaving` | 70% | items that would move away, also struck through (the mock-up has 60%) |
| `strength.ghost` | 75% to 100%, slowly | ghost files; still at 100% with "Reduce motion" |
| `strength.disabled` | 45% | grey buttons |

## Type, sizes, shapes

| Token | Value |
|---|---|
| `type.body` | system font 13, macOS style Body |
| `type.small` | 11, semibold for section titles; macOS style Subheadline |
| `type.header` | 11.5, column headers |
| `type.title` | 13; bold in the active pane, medium in the other |
| `type.oneBar` | 17 |
| `row.height` | 26 (comfortable, 34, is phase 3) |
| `row.sidebar` | 27 |
| `width.sidebar` | 212 at the start, 160 to 360 |
| `width.pane.min` | 280 |
| `width.divider` | 52 |
| `width.size`, `width.date`, `width.kind` | 74, 132, 110. The mock-up has 104 for a date without a time |
| `height.toolbar.button`, `height.place`, `height.status` | 28, 26, 34 |
| `space.small`, `space.normal`, `space.edge` | 4, 8, 12 |
| `radius.row`, `radius.panel`, `radius.oneBar`, `radius.window` | 6, 16, 18, 12. Pills are half their height |
| `outline.focus`, `outline.current`, `outline.ghost` | 2, 1, 1.5 dashed |

## Icons (SF Symbols)

| Token | Symbol |
|---|---|
| `icon.back`, `icon.forward` | chevron.left, chevron.right |
| `icon.quickLook`, `icon.hidden` | eye, square.dashed |
| `icon.sidebar`, `icon.places`, `icon.secondPane` | sidebar.left, rectangle.topthird.inset.filled, rectangle.split.2x1 |
| `icon.onlineOnly`, `icon.noAccess`, `icon.warning` | icloud.and.arrow.down, lock.fill, exclamationmark.triangle.fill |
| `icon.eject`, `icon.trash`, `icon.recentMoves` | eject.fill, trash, clock.arrow.circlepath |
| `icon.pause`, `icon.goOn`, `icon.close`, `icon.add` | pause.fill, play.fill, xmark, plus |

Files and folders show the icons that macOS gives them; folders in the sidebar are light blue as in the mock-up.

## Contrast, calculated

WCAG 2.1 formula, see-through colours mixed first. The minimum for text is 4.5 to 1 (WRF-R79). In the sidebar the value is the worst of six spots: top, middle and bottom, on and off a wave.

| Text | On | Contrast |
|---|---|---|
| text | window; hover; selection; control | 14.5; 11.8; 8.3; 11.4 |
| textDim | window; hover; control | 8.1; 6.6; 6.4 |
| onAccent | accent | 10.9 |
| accent | window; control | 10.7; 8.4 |
| message | its back | 14.5 |
| inactive pane, 70%: text | window; hover; selection | 7.8; 6.8; 5.3 |
| inactive pane, 70%: textDim | window | 4.7 |
| inactive pane, 70%: textDim | hover | **4.1**, so details under the pointer use `color.text` (6.8) |
| leaving, 70%: text; textDim | window | 7.8; 4.7 (at the 60% of the mock-up: 3.8) |
| ghost at its weakest, 75%: textDim | window | 5.2 |
| ghost 75%, leaving 70%: textDim | hover | **4.4**, **4.1**, so details under the pointer use `color.text` (7.4, 6.7) |
| ghost at 75% and dimmed again to 70%: textDim | window | **3.3**, so the two are never combined |
| sidebar textDim | hover, veil 70% | **4.3**, so it is white there (5.5) |
| sidebar text; textDim | veil 70% | 7.4; 5.7 |
| sidebar text | chosen row, veil 70% | 4.5 |
| sidebar text; textDim; text on the chosen row | veil 55%, the mock-up | 5.3; **4.1**; **3.6** |

Grey buttons have 2.5 to 1. The rule does not count for controls that cannot be used, and pointing at one says why (P2).

## Pictures

| Picture | Where | File |
|---|---|---|
| Duck with the barrel | D3, left of the text, 96 high; VoiceOver skips it, because it only decorates | [art/trash-duck.png](art/trash-duck.png), transparent |
| Barrel closed, barrel open | SC3, the Trash, 40 high; VoiceOver reads the name and size of the Trash, not the picture | [art/trash-barrel-closed.png](art/trash-barrel-closed.png), [art/trash-barrel-open.png](art/trash-barrel-open.png), transparent; both have the same size and the barrel at the same spot, so one replaces the other |
| Boat, six pictures (phase 2) | SC10, 180 points wide, by the total size. VoiceOver reads the load, not the picture | [art/boat-empty.png](art/boat-empty.png), [art/boat-10mb.png](art/boat-10mb.png), [art/boat-100mb.png](art/boat-100mb.png), [art/boat-1gb.png](art/boat-1gb.png), [art/boat-10gb.png](art/boat-10gb.png), [art/boat-more.png](art/boat-more.png), transparent, from Barry, 25 Dec 2026, made with Gemini |

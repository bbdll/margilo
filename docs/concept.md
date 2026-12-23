## 1. Project

Each project keeps a sequence of review rounds, one per version of the work. A note records something to check on that version, such as “The fold cuts through the street name.” When the next version arrives, only unresolved notes follow it. Open any earlier round to see exactly what the reviewer knew then.

## 2. Who it is for

A freelance print designer alternates between a festival map, a menu and a catalogue. When the printer sends a new map proof after a week away, she needs the three outstanding corrections and the reasons behind them. She keeps the PDF open beside the organizer.

## 3. Core interaction

1. Choose **New project**. Enter “Festival map” and name the first round “Proof 1”.
2. Press **Command-N** to add a note. Enter a location such as “Panel C” and the correction. **Command-Return** saves it to the current round.
3. When the revised PDF arrives, choose **Start next round**. Review the count in “Carry 3 open notes into Proof 2” and confirm. Proof 1 becomes read-only.
4. Select a carried note. Choose **Fixed** and record what changed, or **Still open** and update the correction. Either action selects the next unchecked note.
5. Add any new issues. Close the project at any time. Reopening selects the first unchecked note, then the first open note if all have been checked.

### Five key features

- **Project switcher** shows each current proof and its open count.
- **Quick capture** inherits the active project and round. The location is optional.
- **Carry forward** brings every unresolved issue across once, including unchecked ones.
- **Review queue** separates inherited notes awaiting inspection from issues already checked and still open.
- **Note history** follows one correction across proofs, including wording changes and the final fix.

## 4. Data and storage

Store one UTF-8 JSON file per project in the app’s Application Support folder. Use a project UUID as the filename so renaming a project leaves its history intact. Each ordered round holds a label, creation date and note snapshots. Each snapshot stores a stable note UUID, location, text, state and optional fix description. New notes start open. Carried copies start unchecked and retain their UUID.

Write the entire project atomically after each change. If saving fails, keep the draft visible and offer **Retry**. **Export project** saves a complete JSON copy. **Import project** validates the file and restores it under a fresh project UUID.

## 5. Screens and layout

- **Projects** fills the window with aligned rows. Project names sit left, round labels in the middle and open counts at right. **New project** sits above the rows.
- **Review** puts the project switcher at left and the round selector across the top. The center lists **Unchecked**, **Open** and **Fixed** groups. The right pane shows the selected correction, its history and review buttons. **Add note** opens a form in that pane.
- **Earlier round** keeps the same layout. A dated **Read only** heading and **Return to current round** replace editing controls. History stops at the displayed round.

## 6. Visual direction

Use matte OLED black `#000000` for the canvas, `#0C0C0C` for panes and `#191919` for selection. Draw 1px hairlines in `#323232`. Primary text, focus rings and active marks use pure white `#FFFFFF`. Secondary labels use `#A4A4A4`.

Set project names in 22 pt semibold SF Pro, corrections in 15 pt regular and proof numbers in 12 pt SF Mono. Give the round selector a faint stippled paper texture and four short crop marks. A thin rule connects square proof markers. Fill the current square white and outline earlier ones. On review, the note folds into its destination group over 140 ms. Respect Reduce Motion with instant updates.

## 7. Tech

Build a native macOS window with Swift 6.4, AppKit and Foundation. Use Codable for JSON and native file panels for backups. Compile with the Swift command line tools. Bundle all resources locally. No accounts, network calls, paid services or external packages.

## 8. Candidate names

- **Folyra** evokes a folio with a layer for each proof.
- **Recenda** suggests returning to the latest round.
- **Margilo** recalls a correction pencilled in the margin.
- **Iterune** pairs iteration with the small marks along the proof selector.
- **Vestiva** hints at the traces a resolved issue leaves behind.

## 9. Done criteria

- [ ] Launch offline and create two projects with identical round labels.
- [ ] Save a note by keyboard and verify it appears only in its project.
- [ ] Advance a round with two open notes and one fixed note. Exactly two arrive unchecked.
- [ ] Leave one note unchecked. Reopen the project and verify that note is selected.
- [ ] Revise a carried correction and verify the earlier round retains its original text.
- [ ] Mark a note fixed and verify its history includes the fix description.
- [ ] Relaunch offline and verify all rounds and states persist.
- [ ] Export and reimport a project. Verify both copies retain the full history and can change independently.

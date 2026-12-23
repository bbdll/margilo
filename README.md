# Margilo

Margilo is a local macOS app for reviewing versions of a piece of work. Each project keeps a sequence of rounds, one per version. A note records something to check on that version, with an optional location such as Panel C. When the next version arrives, you start the next round. Unresolved notes carry forward as Unchecked. Earlier rounds stay read-only, so a past round shows what was known then.

## Build and run

Full Xcode is not required. Use the Swift command line tools.

```sh
./build.sh
open Margilo.app
```

`build.sh` compiles the Swift sources with `swiftc`, writes `Margilo.app`, draws the app icon, and ad-hoc signs the bundle.

Launch flags:

- `--demo review` opens the Festival map sample in the review view, with the Fixed group expanded.
- `--demo projects` opens the projects list.
- `--data-dir <path>` stores project files in that folder instead of Application Support.
- `--selftest --data-dir <path>` runs the done-criterion checks without UI automation and prints PASS or FAIL for each one.

## Features

- Projects list with name, current round, open count, state marks, last updated date, and the first open note.
- Review view with a project switcher, round selector, grouped notes, and a note pane.
- Square state marks: outlined for Unchecked, filled for Open, checked for Fixed.
- Carried notes show `from Proof N` in the list and the detail pane.
- New notes start Open. Carried notes start Unchecked. Open counts include Unchecked plus Open.
- Start next round lists the notes that will carry. Unchecked notes count as unresolved. Fixed notes stay behind.
- Fixed asks what changed, with Save and Skip. Skip still marks the note fixed.
- Still open can revise the correction. Either action selects the next unchecked note.
- Reopening a project selects the first unchecked note, or the first open note if every note has been checked.
- Earlier rounds are read-only, including Command-N and the review shortcuts. History stops at the round on screen.
- History entries read `Proof N · state · text`. Changed wording shows a `revised` tag on the first line. A fix sits under the round where the note was fixed.
- The Fixed group starts collapsed. Click the group heading to show or hide it. `--demo review` expands it so the preview shows every state.
- Rename or delete a project. Rename a round label.
- Export a project as JSON. Import validates the file and restores it under a new project UUID.
- Export open notes writes a plain-text list of the current round's unresolved notes.
- Three sample projects load on first launch. File > Reset Samples restores them.
- If a save fails, the draft stays on screen and Retry is offered.

## Shortcuts

| Shortcut | Action |
| --- | --- |
| Command-N | Add note |
| Command-Return | Save note |
| Command-Shift-N | New project |
| Command-E | Export project |
| Command-Shift-E | Export open notes |
| Command-I | Import project |
| Command-[ | Earlier round |
| Command-] | Later round |
| Command-1 | Projects |
| Command-2 | Review |
| Up / Down | Move through notes |
| Option-Up / Option-Down | First or last note |
| F | Mark fixed, when not typing |
| O | Still open, when not typing |
| Command-Z | Undo the last review action |
| Escape | Close the add note form, or leave a past round |
| Command-/ | Shortcuts sheet |

## Storage

Each project is one UTF-8 JSON file in `~/Library/Application Support/Margilo/`, named by project UUID. Renaming a project does not rename the file. Writes are atomic.

Use `--data-dir` when you want a scratch folder instead of that location.

## License

MIT. See [LICENSE](LICENSE).

Part of my [portfolio](https://github.com/bbdll/portfolio).

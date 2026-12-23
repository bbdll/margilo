# Margilo research: comparable organizers, proofing tools and local-first notes

Prepared 2026-12-23 for the Margilo build. Sources are the concept (`codex-concept.md`) and the coding brief (`GROK-BUILD-BRIEF.md`). Every product page below was opened with a web fetch on 2026-12-23 unless marked otherwise. Nothing here copies code or assets from another product.

## Summary

The proofing tools all solve the same problem Margilo targets: checking that a new version actually fixed the feedback on the last one. Filestage, Ziflow, Frame.io and ReviewStudio answer it by putting two versions side by side. Margilo answers it differently, by carrying only the unresolved notes into the new round and marking them Unchecked until someone inspects them. That is a real gap in the tools I looked at. Ziflow can copy comments into a new version, but it copies all of them, and only when you duplicate a proof. None of the pages I read described a state that means "carried over, not yet checked on this version".

What the comparables do better than the current concept:

- They keep resolved items visible but out of the way (Figma hides resolved comments behind a toggle, GitHub collapses resolved conversations).
- They let the reviewer move through a queue with single keys and jump straight to the next item (Linear Triage, and Things for list navigation).
- They make past versions easy to reach and clearly locked (Ziflow locks the previous version when a new one arrives).

## Comparable products

### Proofing and review tools

**Filestage** ([compare versions](https://help.filestage.io/en/articles/5560093-compare-versions-of-a-file-directly-in-the-viewer), [verify feedback](https://help.filestage.io/en/articles/9113215-how-to-verify-that-everyone-s-feedback-has-been-met))
- Does well: opens the two latest versions side by side, with each version's comments next to it, and syncs zoom and scroll between them. Overlay mode fades between versions, and a "Flickering" mode alternates them quickly to expose small changes. Text Compare highlights added text in green and removed text in red. Its help page says the comments sidebar "doubles as a to-do list" for checking that feedback was met. Pressing C starts compare. The project dashboard expands a version number such as "v2" to list every version with its review status.
- Weak: the check is visual and manual. The reviewer compares the old comments with the new file by eye, and nothing tracks which old comments were verified on the new version. Overlay and text compare need Business or Enterprise plans. It is a hosted team product with accounts and sharing, which is far more than one designer needs.

**Ziflow** ([compare proof versions](https://help.ziflow.com/hc/en-us/articles/30725270836372-Compare-proof-versions), [create a new version](https://help.ziflow.com/hc/en-us/articles/30721904383252-Create-a-new-proof-version), [duplicate proofs](https://help.ziflow.com/hc/en-us/articles/30721885025812-Duplicate-proofs))
- Does well: each version shows the markup and comments linked to it. A locked version accepts no further comments. When a new version is created while someone is viewing the proof, a pop-up tells them the current version "is now locked and a new version is available". Auto Compare highlights pixel differences, with a blink option and a sensitivity setting. Compare mode has a Decision button so a reviewer can decide without leaving it. Duplicating a proof as a new version offers "Duplicate comments", which "includes all comments from the original proof in the new version".
- Weak: comments stay attached to the version they were written on, so checking whether they were fixed means opening Compare. Duplicating comments copies everything, resolved or not, so the new version starts with old noise.

**PageProof** ([version control of proofs](https://pageproof.com/learn/version-control-of-proofs), [October 2024 features](https://blog.pageproof.com/pageproof-fresh-new-features-october-2024/))
- Does well: a new version is uploaded to the same proof and keeps its history and review context. The proof name, tags, settings and workflow carry forward to the next version, which saves setup. Owners and editors can mark actioned comments as done, "making it easier for reviewers to see what has been addressed". There is a full audit trail across versions. For multi-page proofs, comment ordering per page can be changed so the comment pane scrolls without splitting comments by page.
- Weak: team workflow with gatekeepers, approvers and editor assignment. The page does not say what happens to open comments when a new version arrives.

**Frame.io** ([versioning](https://help.frame.io/en/articles/9101068-versioning-in-frame-io), [comparison viewer](https://help.frame.io/en/articles/9952618-comparison-viewer))
- Does well: versions are stacked under one thumbnail, and the version number at the top of the player opens any earlier version. The newest version opens by default. The stack can be reordered, and a version can be removed from it. The help page describes a separate "version history" in Frame.io Drive that exists to "avoid comments and metadata from being buried on old versions". The comparison viewer links zoom between two assets and allows comments on either side.
- Weak: comments live on the version where they were made. The "buried on old versions" wording shows the carry-over problem directly.

**ReviewStudio** ([features](https://reviewstudio.com/online-proofing-features/))
- Does well: any comment can be turned into a task ("Set Task") and assigned. Users can filter a review's comments to show open tasks, and can find open tasks assigned to them across projects. Compare mode has a difference highlighter and a slider. Reviews can carry checklists.
- Weak: marketing page with little interaction detail. Built around teams and assignment.

**GoProof** ([blog post](https://www.goproof.net/blog/reduce-rework-and-errors-with-goproof-for-adobe-design-apps))
- Does well: works inside InDesign, Photoshop and Illustrator, so comments appear next to the artwork. The post says designers "can easily see previous comments and compare versions".
- Weak: the page is marketing copy and gives no detail on how comments move between versions. I did not find a GoProof help page on carrying comments forward.

**Adobe Acrobat comments** ([mark comments unread or resolved](https://helpx.adobe.com/acrobat/desktop/share-and-review-documents/manage-reviews/unread-resolve-comments.html))
- Does well: a comment can be resolved with a tick, marked unread again, or flagged with a check mark. The help page frames these as ways to track "what you've read, resolved, or that requires further action", which is close to Margilo's three states. A search excerpt from the [Acrobat comments help](https://helpx.adobe.com/acrobat/current/comments.html) mentions right-clicking a comment in the Comments list to resolve it. A search excerpt from an [Acrobat Users forum answer](https://answers.acrobatusers.com/Checked-Status-Comments-list-Acrobat-X-q9126.aspx) lists review statuses None, Accepted, Cancelled, Completed and Rejected; I did not open that forum page.
- Weak: the tracking-reviews help page I tried first returned only site navigation, so I could not read it. Comments sit inside one PDF, and nothing in the pages I read ties a comment to a later proof.

### Issue trackers and code review

**Linear Triage** ([Triage docs](https://linear.app/docs/triage))
- Does well: a queue of items that need a decision, each handled with one key: accept with 1, decline with 2, mark duplicate with 3, snooze with H. Declining offers a comment for the explanation. The team can require a priority before an item leaves Triage.
- Weak: built for team intake. Snooze, assignment rotation and automations do not apply to one designer reviewing proofs.

**Linear UI redesign** ([Karri Saarinen, March 2024](https://karrisaarinen.com/posts/how-we-redesigned-the-linear-ui/))
- Does well: the stated goals were to "reduce visual noise, maintain visual alignment, and increase the hierarchy and density of navigation elements". The team spent time "aligning labels, icons, and buttons, both vertically and horizontally", a change you feel after a few minutes rather than see at once. Early explorations used "opacities of black and white" to work out elevation and hierarchy.
- Weak: describes Linear's web app. Not a source for macOS conventions.

**GitHub pull request review** ([commenting on a pull request](https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/reviewing-changes-in-pull-requests/commenting-on-a-pull-request))
- Does well: resolving a conversation collapses it and marks it resolved, "which makes it easier to find conversations that still need to be addressed". A Conversations menu lists which conversations are unresolved, resolved and outdated. Reviewers can batch comments into one review before submitting.
- Weak: a [Stack Overflow question from 2017](https://stackoverflow.com/questions/43986563/how-to-show-the-outdated-comments-without-having-to-click-each-outdated-comment) reports that comments on older commits are hidden and each must be opened with "Show Outdated". That is old, and I could not confirm current behaviour, but it shows the risk of hiding earlier feedback behind extra clicks.

**Figma comments** ([view and manage comments](https://help.figma.com/hc/en-us/articles/360041547593-View-and-manage-comments))
- Does well: pressing C enters comment mode. The right sidebar lists, searches, sorts and filters comments. Comments can be sorted by date or by unread first. Resolved comments are hidden unless "Show resolved comments" is on. A comment resolved by mistake can be unresolved. Clicking a comment in the sidebar jumps to its page and location.
- Weak: comments belong to the file as it is now. Nothing records what a comment said at an earlier version.

### Notes organizers and local-first apps on macOS

**Things 3** ([keyboard shortcuts](https://culturedcode.com/things/help/keyboard-shortcuts-mac/), [features](https://culturedcode.com/things/features/))
- Does well: Cmd-N creates a new to-do, Return opens the selected item, and Cmd-Return saves and closes it, which matches Margilo's planned Cmd-N and Cmd-Return. Cmd-Left goes back, and Cmd-Right or Return enters the selected project. Cmd-1 to Cmd-6 jump to the main lists. Option-Up and Option-Down select the first and last item. Typing a list name jumps to it ("Type Travel"). The features page says extra fields are "neatly tucked away in the corner until you need them", and headings group long lists.
- Weak: a task manager with no version or review-round idea.

**Bear** ([bear.app](https://bear.app/))
- Does well: native Mac app, works online and offline, organizes with tags, and can turn a tag into a workspace. Exports to many formats. Markets a "polished, minimal interface".
- Weak: free-form notes with no state, history or rounds.

**Obsidian** ([obsidian.md](https://obsidian.md/))
- Does well: stores notes "privately on your device", works offline, and uses open file formats "so you're never locked in".
- Weak: general knowledge base. The user would have to invent a round and carry-forward system by hand.

**NotePlan** ([noteplan.co](https://noteplan.co/))
- Does well: each project gets a note that holds "the brief, meeting decisions and next steps", so "the task and the reason behind it stay connected". Links project notes to daily notes.
- Weak: daily planning focus, no review states.

**OmniFocus** ([omnigroup.com/omnifocus](https://www.omnigroup.com/omnifocus))
- Does well: quick capture into an Inbox by keyboard shortcut, projects and tags.
- Weak: marketing page only; no review-round concept.

**Standard Notes** ([standardnotes.com](https://standardnotes.com/))
- Does well: keeps an offline copy of data on the device and publishes open, audited code.
- Weak: privacy focus, plain note model.

**Apple Mail column layout** ([support page](https://support.apple.com/guide/mail/use-column-layout-mlhlc18e666f/mac))
- The fetch returned only the guide's introduction, so I could not read the layout details.

### Apple platform guidance

- **Sidebars** ([HIG](https://developer.apple.com/design/human-interface-guidelines/sidebars)): show no more than two levels of hierarchy in a sidebar. Let people hide the sidebar with a show/hide button or View menu commands, but don't hide it by default. Use short group labels.
- **Lists and tables** ([HIG](https://developer.apple.com/design/human-interface-guidelines/lists-and-tables)): lists suit text that people scan. A list used for navigation "persistently highlights the selected row". Keep row text short, and show long content in a detail view. Use descriptive column headings.
- **Dark Mode** ([HIG](https://developer.apple.com/design/human-interface-guidelines/dark-mode)): a permanently dark interface is acceptable in rare cases, such as immersive media apps. Keep contrast at least 4.5:1, and aim for 7:1 for custom colours, especially small text. Test with Increase Contrast on.
- **Keyboards** ([HIG](https://developer.apple.com/design/human-interface-guidelines/keyboards)): respect standard shortcuts and don't repurpose them. Define custom shortcuts only for frequent app-specific commands. List modifiers in the order Control, Option, Shift, Command. Support Full Keyboard Access.
- **Undo and redo** ([HIG](https://developer.apple.com/design/human-interface-guidelines/undo-and-redo)): label undo with its result, show the result of an undo, and let people undo many times.

## What this means for Margilo

Margilo keeps the PDF beside the app, so it does not need a built-in viewer or visual compare. Its advantage over the proofing tools is the carry-forward rule: only unresolved notes move to the next round, and each arrives Unchecked. The recommendations below protect that rule and borrow the queue, locking and history patterns that the comparables handle well.

## Must-use recommendations

1. **Keep the three groups distinct without colour.** Unchecked, Open and Fixed must be told apart on a black-and-white screen. Give each group a small square state mark drawn in code: an outlined square for Unchecked, a filled white square for Open, and a square with a check for Fixed. Put the group count in SF Mono next to each small-caps group label. Acrobat separates read, resolved and flagged states, and Figma separates unread, so the state has to be readable at a glance in the list, not only in the detail pane.
2. **Show where a carried note came from.** In the list and the detail pane, show "from Proof 1" in 12 pt SF Mono on every carried note. Frame.io's help text about comments "buried on old versions" describes the failure Margilo avoids only if the link back is visible.
3. **Make the carry confirmation list what will carry.** Under "Carry 3 open notes into Proof 2", list the notes by location and first line, and say that unchecked notes count as unresolved. The concept already asks for a count; the list lets the designer catch a note that was fixed but never marked.
4. **Never carry fixed notes, and never duplicate a carried note.** Ziflow's "Duplicate comments" copies all comments, which is the behaviour Margilo should not copy. Keep the done-criteria test: two open and one fixed gives exactly two unchecked.
5. **Advance through the queue by keyboard.** After Fixed or Still open, select the next unchecked note, as the concept says. Add Up and Down arrows to move between notes, and Option-Up and Option-Down to jump to the first and last note, as Things does for lists. When no unchecked notes remain, select the first open note.
6. **Give the two review actions shortcuts and show them on the buttons.** For example Cmd-Return is already taken by saving a note, so use single keys that only work when the note list has focus, or Command-Shift combinations. Show the shortcut in the button label or tooltip, and list every shortcut in the Cmd-/ sheet. Linear shows that single-key decisions make a queue fast. Do not repurpose standard macOS shortcuts (Apple HIG, Keyboards).
7. **Ask for the fix description without blocking.** When Fixed is chosen, focus a "What changed" field with Save and Skip. The done criterion requires the history to include the fix description, so the field must be easy to fill, but a skipped description should still mark the note fixed.
8. **Make earlier rounds obviously locked.** Show the dated "Read only" heading, hide every editing control, and also disable their shortcuts, including Cmd-N. Ziflow locks a version when a newer one exists; Margilo should do the same and show it.
9. **Keep the round selector usable with many rounds.** Show square markers on a thin rule, current filled white and earlier outlined. If the rounds overflow, scroll horizontally and keep the current round visible. Label each marker with its round label in SF Mono. Clicking a marker opens that round; add Cmd-[ and Cmd-] or similar to step between rounds, and keep Escape or the "Return to current round" button for leaving a past round.
10. **Stop history at the displayed round.** When viewing Proof 1, the history of a note must not show Proof 2 wording or its fix. Show each history entry as "Proof N · state · text", with the fix description under the round where the note was fixed, and mark changed wording as revised.
11. **Keep selection visible and persistent.** Highlight the selected note row with #191919 and a white focus ring when the list has keyboard focus. Apple HIG says navigation lists persistently highlight the selected row.
12. **Check contrast of #A4A4A4 and the hairlines.** #A4A4A4 on #000000 is about 8.4:1 by my calculation, which passes Apple's 7:1 target. #A4A4A4 on #191919 selection is lower, about 7.1:1, still above 4.5:1. Hairlines at #323232 are decorative and fine, but state must never depend on a hairline alone. Check the UI with Increase Contrast turned on.
13. **Keep the save-failure path visible.** If an atomic write fails, keep the draft on screen, show a plain message naming the project file, and offer Retry. Do not clear the form.
14. **Show the open count everywhere consistently.** The project switcher, the Projects rows and the round selector should count Unchecked plus Open as open. Use SF Mono and right-align the counts so columns line up.
15. **Make the sample projects show every state.** The festival map at Proof 3 should include a carried note still unchecked, an open note, and a fixed note with a fix description and at least one wording change in its history, so the first launch shows note history and the read-only earlier rounds.

## Nice-to-have recommendations

1. **Collapse the Fixed group by default**, with its count visible, and remember the choice. Figma hides resolved comments behind a toggle and GitHub collapses resolved conversations.
2. **Undo review actions** with Cmd-Z, labelled "Undo Mark Fixed" and so on, and scroll to the note that changed. Apple HIG asks for undo labels that name the result.
3. **Reopen a fixed note** in the current round if it was marked fixed by mistake, as Figma allows unresolving. Keep the earlier fixed entry in history.
4. **Sort or group notes by location** ("Panel A", "Panel B", "Cover") inside each state group, since the designer works through the PDF by area. PageProof lets users change comment order per page.
5. **Search within a project** across rounds, showing which round each hit belongs to.
6. **Filter the list to carried notes only**, so the designer can check last round's corrections first.
7. **Suggest the next round label** ("Proof 2" after "Proof 1") in the Start next round dialog, editable.
8. **Show round dates** in the round selector tooltip or under the label, and on the read-only heading.
9. **Type-to-jump in the project switcher**, like Things' Type Travel, once there are many projects.
10. **Hide the project switcher** with a View menu command, following Apple's sidebar guidance, but show it by default.
11. **Export a plain-text or Markdown summary** of the current round's open notes, so the designer can paste corrections into an email to the printer. Keep JSON export and import as specified.
12. **Link a project to its PDF** by storing a file bookmark, and add "Show PDF in Finder". This keeps the PDF beside the app without building a viewer. Only if it fits the schedule.

## Pages that could not be read

- Apple HIG pages render with JavaScript. The normal fetch returned an almost empty page, so I read the HIG content from Apple's JSON data for each page (`developer.apple.com/tutorials/data/design/human-interface-guidelines/<page>.json`).
- [Acrobat tracking PDF reviews](https://helpx.adobe.com/acrobat/current/tracking-pdf-reviews.html) returned only site navigation.
- [Apple Mail column layout](https://support.apple.com/guide/mail/use-column-layout-mlhlc18e666f/mac) returned only the guide introduction.
- [Linear keyboard shortcuts](https://linear.app/docs/keyboard-shortcuts) returned 404.
- GoProof: only a marketing blog post was read; no help page on comment carry-over was found.
- Ziflow copying a missed comment forward: mentioned only in a YouTube video description in search results, which I did not open. The Ziflow help page on duplicating proofs confirms the "Duplicate comments" option.

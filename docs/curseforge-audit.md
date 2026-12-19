# CurseForge audit

Every change made to this project's CurseForge pages through the browser: the plan, the backup, the approvals, what was done and the review. Append only; entries are kept at least 2 weeks (wow-mod-seo `references/curseforge-ui.md` §5).

## 2026-12-19: description replaced

- **Plan:** CurseForge update plan page, row 1.1.1: replace the description with `docs/curseforge-description.md` at 976b62e (27,781 characters, the gallery's 8 images). The plan showed it as a diff against the live text.
- **Approved:** row 1.1.1 ticked; "Proceed with UI driven update" clicked 2026-12-19 18:49 UTC. The ticked content matched the plan's row hash.
- **Backup:** `docs/curseforge-backup/2026-12-19/` (the live description as read from the editor at 18:50 UTC, and `state.json`).
- **Done (18:52 UTC):** checked the sign-in and project id 1799428; put the approved text in the description editor (byte-identical to the file at 976b62e) and saved ("Changes saved successfully").
- **Checked after:** reloaded the editor. The saved text matches word for word with the same 9 image links (8 unique) and no GitHub links. CurseForge reformats Markdown on save (joins wrapped lines, pads tables, drops HTML comments such as the feature-status markers); the rendered page is unaffected.
- **Not done:** nothing skipped.
- **Validation:** pending: the review page, checked in incognito.

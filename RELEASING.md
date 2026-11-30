# Releasing

How a version of Waterboy Reimagined goes from "ready" to CurseForge. Claude runs this with you; the steps are
written so either of you can follow them.

1. **You say you're ready to release** (and which version, if you have one in mind).
2. **Claude applies the lessons** below, plus anything new from your other addons' releases.
3. **Claude gives you a task list**: this file's checklist with the version, the changes and anything new filled in.
4. **Claude reads the game's output** (`node tools/release-check.js`: Mechanic's self-tests, the test journal,
   BugGrabber), run by `wow-env watch` when you exit the game, and explains
   anything that isn't green.
5. **Green run**: repeat until every check below passes on the same build.
6. **Claude gives you the deploy steps** for CurseForge (and any other site you pick).

## The green run

A build is green when all three pass, with no code change in between:

| Check | How | Green means |
|---|---|---|
| Offline | `node tools/verify.js --release` | Every line `ok` (the .toc's files, brackets, the smoke, migration and Mechanic tests in a Lua VM, the changelog entry, a clean `main`, a free tag) |
| In game, the checklist | [TESTING.md](TESTING.md) on the Waterboy Release Checklist page | Every row ticked (auto validated rows by Claude once their proof passes) or overridden by you with a note, and no open problems |
| In game, the gate | Exit the game after the checklist; Claude has `wow-env.js watch -- node tools/release-check.js` running | `GREEN`: results newer than the code, installed copy matches, all 9 self-tests pass, no failed test-journal entry for this build, no Waterboy Reimagined Lua errors in BugGrabber |

**Mechanic is a dev tool, never a dependency.** Players don't have it: `Mechanic.lua` returns at once without it,
the `.toc` only lists it under `## OptionalDeps`, and CurseForge must not list it as a related project. Your own
game needs `!Mechanic`, `Mechanic` and `!BugGrabber` (with BugSack) enabled for the report. Mechanic's desktop
CLI (`mech`, Python 3.10+) isn't needed: the report reads the saved files directly. If you install the CLI later,
`mech call addon.output` shows the same data. Don't use `mech release`: its tag is annotated (real time).

## Lessons from earlier releases

From Waterboy Reimagined 1.0.0, SellAll, Faves and Azeroth Idle Cup:

- **Test a clean install, not just an upgrade.** Delete `WTF\Account\<ACCOUNT>\SavedVariables\WaterboyReimagined.lua`
  and log in. A brand-new addon folder needs a full game restart, not `/reload`.
- **Test the zip you upload.** Install from the built zip (one `WaterboyReimagined\` folder, LICENSE inside, no
  `tools\`, docs or dev files) and log in once.
- **One version, from the tag:** the .toc says `## Version: @project-version@`, filled in from the `vx.y.z` tag by
  `release.ps1` (and by `install.ps1` from `git describe`). Versions follow the dev-routine skill: every merged
  change is its own candidate (`candidate/vx.y.z`, kept local) with its own `## [x.y.z]` CHANGELOG entry, and a release
  promotes one candidate by pushing its `vx.y.z` tag. Tag after merging. Never move a published tag: README-only changes after a release
  don't need a new tag, because the README isn't in the zip.
- **Neutral timestamps:** merge by fast-forward only (never GitHub's merge button); tag with a lightweight tag
  (annotated tags record the real time); `release.ps1` dates zip entries 00:00 UTC.
- **No character or player names in anything public:** screenshots get names pixelated, and examples use
  made-up names.
- **Taint:** after conjuring and trading, open the bank, the auction house and talents. There must be no "AddOn
  has been blocked" messages.
- **CurseForge:**
  - Moderators review new projects in 1–3 days, and files stay "Under Review" until then.
  - The description is pasted separately: keep it in step with the README, including the thanks to Gello.
  - Upload as **Release** (Beta and Alpha don't reach players unless they opt in), for the **WoW Forever** game
    version.
  - Mechanic isn't a related project.
- **Listing (wow-mod-seo):** the name every search reads carries the keywords ("Mage Water & Food"), the
  summary starts with a verb, and `docs/listing.md` is the one draft for every site. Every release tunes it
  (task list step 3: new features bring new search words) and lints it; a changed feature, screenshot or command
  updates the draft, the README and the TOC together.
- **Checklist gaps you've found before:** a step missing from TESTING.md (as the clean install once was) gets added
  there, so the next release has it.

## Checklist rows and problems

TESTING.md tags each row: **auto executed · trigger** (Claude runs it unasked when the trigger is met),
**auto validated · proof** (a check proves it; Claude ticks it, and you can only Override it with a note), both,
or none (yours). A problem you note on a row is a failed test: it blocks the release until it's fixed and
re-tested, unless you defer it or the row itself was wrong. **Known issues:** the note of every overridden row
and every deferred problem. Claude adds them under `### Known issues` in the changelog file `release.ps1`
writes, before you upload.

**The checklist is standing.** TESTING.md and the page keep one list for the next release: when a unit of work
starts, Claude adds its group under 2.2 (`2.2.n <title> (#PR or issue)`) with the rows that test it, keeps it
current as the PRs change, and puts the candidate version in its header once it merges. The header counts
what's waiting ("3 changes, 5 rows"), so you can cut a release when it gets long. After a release ships, Claude
removes the released groups and unticks the standing rows.

## Task list template

Claude fills this in for each release:

- [ ] 1 Candidate picked: `x.y.z` (dev-routine `pipeline.js candidates`; default the newest). Everything for it is merged,
      so its `## [x.y.z]` CHANGELOG entry already exists
- [ ] 2 Release prep passed (`pipeline.js prep x.y.z`: in a clean checkout, `tools/verify.js`, a test build with
      `release.ps1 -Version x.y.z`, and `tools/check-zip.js` on that zip)
- [ ] 3 SEO tuned (wow-mod-seo): keywords re-checked against the release's changes and current CurseForge
      searches; `docs/listing.md`, the README and the TOC updated together and linted; screenshots and the GIF
      that no longer match listed for retaking. You OK the changes before they're committed
- [ ] 4 On `main` at the candidate's commit, pulled; `install.ps1`
- [ ] 5 TESTING.md run in game (stages 1–3, with `wow-env` test profiles) on the checklist page: every row ticked or
      overridden, every problem fixed and re-tested, deferred by you, or the row corrected (TESTING.md, Problems)
- [ ] 6 The gate (`node tools/release-check.js`, run when the game exits) is GREEN
- [ ] 7 `node tools/verify.js --release` is GREEN
- [ ] 8 Deploy (below)

## Deploy

### CurseForge (project 1799428)

**Pushing the tag publishes.** `.github/workflows/release.yml` runs on a pushed `vX.Y.Z` tag on main: the tests,
`release.ps1`, `tools/check-zip.js`, then `tools/cf-upload.js` uploads the zip as a Release with the changelog.
(`.github/workflows/checks.yml` runs the tests on every push, and fails when `docs/curseforge-description.md` is
out of date with the README: regenerate it with `node tools/cf-description.js`.)

**Description and images stay manual:** CurseForge's API only uploads files; it can't edit a project's description
or its Images tab. The Release run's summary page says what's left: paste the description when it changed since
the last tag, and upload new screenshots to the Images tab for the gallery. The description's own pictures link to
`docs/screenshots/` on GitHub's main branch, so retaking a screenshot under the same file name updates the
description by itself.

One-time setup, done by you (Claude never handles the token):
- CurseForge, account, **API tokens**: make one, then `gh secret set CF_API_KEY` and paste it at the prompt.
- `gh workflow run release.yml` (once the workflow is on main; before that, `gh run rerun` the branch's last Release
  run): a dry run that builds and checks the zip and checks the token, uploading nothing.
  Its log lists CurseForge's game versions; set the WoW Forever one with `gh variable set CF_GAME_VERSION --body
  "<name>"`, then run the dry run again until it says "token and game version OK".

**Beta, then promote:** every candidate ships as a **Beta** (`CF_RELEASE_TYPE` stays `beta`), pushed by Claude once
its beta rows pass (your standing OK, unless the check shows a blocking bug). A Beta reaches only players who opt
in (CurseForge app or WowUp: the addon's release type or channel set to Beta). After each upload the workflow makes
a GitHub prerelease for the tag with the zip and a `CurseForge file: <id>` line, since CurseForge's API can't list
a project's files. **Promoting** that Beta to Release needs your go-ahead, and keeps the same file and version:
`gh workflow run promote.yml -f version=x.y.z -f dry_run=false` (`.github/workflows/promote.yml`) finds the id in
the GitHub release, switches the CurseForge file to Release (`tools/cf-promote.js`, the upload API's
`update-file`) and marks the GitHub release as a full release. Its default dry run only finds the id and checks the
token.

1. Tag, after your go-ahead: `pipeline.js released x.y.z` (or `git tag vx.y.z`). Use a lightweight tag: an
   annotated one (`git tag -a`, or `mech release`) records the real time. Don't push it yet.
2. Build: `powershell -ExecutionPolicy Bypass -File ./release.ps1`. It writes `dist\WaterboyReimagined-x.y.z.zip`
   and `dist\WaterboyReimagined-x.y.z-changelog.md`, which holds every candidate's entry since the last release.
3. Install from the zip once (see Lessons) and log in.
4. Push the tag: `git push origin vx.y.z`, then `gh run watch` until the Release workflow is done. It builds the
   same zip from the tag (the file dates are the day it runs). If it fails, upload by hand: CurseForge, project,
   **Files**, **Upload file**:
   - File: the zip.
   - Display name: `Waterboy Reimagined x.y.z`.
   - Release type: **Release**.
   - Game version: **WoW Forever**.
   - Changelog: the changelog `.md` file's text, known issues included. If the box doesn't take Markdown, drop the `**` marks.
   - Related projects: none.
5. Update the listing from `docs/listing.md` (CurseForge, project, **Edit**):
   - Name and summary: exactly as in `docs/listing.md` (the TOC's `## Title` and `## Notes` say the same).
   - Description: paste the README (Markdown).
   - Categories: main and additional as listed.
   - Images: the listed screenshots with their captions as titles, plus the GIF (every name hidden).
   The first release with these changes renames the project to "Waterboy Reimagined (Mage Water & Food)".
6. Check the file goes from "Under Review" to approved, then install it with the CurseForge app on a clean
   profile.

### GitHub (optional)

Make a release from the tag (`gh release create vx.y.z dist/WaterboyReimagined-x.y.z.zip --notes-file dist/WaterboyReimagined-x.y.z-changelog.md`).
GitHub stamps releases with the real time, so skip it if that matters.

### Other sites

Not set up yet. When you pick one (Wago, WoWInterface), Claude adds its steps here: account, project page, the same
zip and changelog.

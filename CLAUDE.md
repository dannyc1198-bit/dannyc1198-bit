# CLAUDE.md

Guidance for Claude Code (and other AI assistants) working in this repository.

## What this repo is

This is a **GitHub special profile repository**. The repo name (`dannyc1198-bit`) matches the
account name, which means GitHub renders `README.md` as the profile landing page at
<https://github.com/dannyc1198-bit>.

It is **not a codebase**. There is no application, no build step, no dependencies, and no tests.
The entire repository is one Markdown file that is public-facing personal branding.

Expect this document to be short. A CLAUDE.md describing architecture, module boundaries, or
test invocations would be describing something that does not exist here.

## Repository structure

```
.
├── CLAUDE.md   # this file
└── README.md   # the profile page — the only content file
```

That is the complete file list. There is no `src/`, no `.github/`, no package manifest, and no
hidden config. Don't spend turns searching for them.

## Working in this repo

- **No install, build, lint, or test commands exist.** Do not report running them.
- **Verification is reading.** Confirm a change by reading the Markdown back and checking that
  links, table syntax, and badge URLs are well-formed. GitHub-flavored Markdown is the target
  renderer.
- **Do not add tooling unprompted.** No `package.json`, CI workflows, linters, or pre-commit
  hooks unless the user explicitly asks. This repo is intentionally dependency-free, and a
  profile README does not need a toolchain.

## README conventions

These are derived from the current `README.md`. Match them when editing so the page stays
visually consistent.

**Section order:** `# Danny Ciampelletti` → bold one-line tagline → `---` → `## What I Build` →
`## Featured Projects` → `## Stack` → `## Currently Building` → `## Contact`.

**Bullets** pair a bolded term with a description, separated by an em dash:

```markdown
- **Voice AI** — conversational receptionist and intake systems using VAPI
```

**Featured Projects** is a two-column table (`Project | Description`). The project cell is a
bolded link to the repo; a live deployment is appended to the description cell:

```markdown
| [**fraser-valley-trades**](https://github.com/dannyc1198-bit/fraser-valley-trades) | Contractor directory for Fraser Valley BC — [live site](https://bespoke-taffy-d129cb.netlify.app) |
```

**Stack** is a single row of shields.io badges, one per line in the source. The pattern is the
brand hex as background with white logos:

```markdown
![TypeScript](https://img.shields.io/badge/TypeScript-3178C6?logo=typescript&logoColor=fff)
```

Technologies without a shields.io logo slug carry the hex only (e.g. VAPI is
`![VAPI](https://img.shields.io/badge/VAPI-5046E5)`). Append new badges to the end of the
existing row rather than reordering it.

**Voice:** first person, terse, declarative. No emoji, no GitHub stats/streak widgets, no
"visitor count" images.

## Editing cautions

This file is published to a public profile, so the bar for accuracy is higher than for internal
code:

- **Don't invent biographical claims.** Projects, employers, credentials, and capabilities are
  facts the user supplies. Never generate them to fill out a section.
- **Verify links before adding them.** Broken or wrong links on a profile page are visible to
  everyone who visits.
- **The README contains a real email address** (`dannyc1198@gmail.com`) and live deployment
  URLs. Don't add further personal contact details — phone numbers, addresses, handles — unless
  explicitly asked.

## Git workflow

- **The default branch is `master`, not `main`.** `origin/HEAD` is not set on the remote, so
  don't let a script or command assume `main`.
- Do feature work on a branch (`claude/<topic>`), and push with
  `git push -u origin <branch-name>`.
- Open a pull request only when the user explicitly asks for one.

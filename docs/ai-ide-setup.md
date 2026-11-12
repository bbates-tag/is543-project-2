# AI IDE Setup

| Item | What I used |
|---|---|
| AI coding tool | Claude Code (desktop app, Code tab), working directly in the Xcode project folder |
| Model | Claude Fable 5.2 |
| IDE / build | Xcode 26.6, iOS 26 SDK, iPhone 17 Pro simulator |
| Skills | `grill-with-docs` (which runs `grilling` and `domain-modeling`) and `to-spec`, from [github.com/mattpocock/skills](https://github.com/mattpocock/skills), installed in the project at `.claude/skills/` |
| Version control | Git, on a separate branch/worktree created by Claude Code for this milestone |

## How the tool was used for this milestone

1. Claude Code drafted a v0 spec from my app concept.
2. The grilling skill interviewed me: 11 questions over 6 rounds, which I answered myself.
3. The `to-spec` skill turned the conversation into the final spec.
4. Claude Code wrote the ERD, the Supabase schema (and tested its rules against a local Postgres), the storyboard, and a SwiftUI navigation shell that builds with no errors or warnings.

<div style="break-before: page"></div>

## Screenshots

<div class="shot" data-n="1">SCREENSHOT 1 — Claude Code open on this project (the app window showing the project folder and this session)</div>

<div class="shot" data-n="2">SCREENSHOT 2 — The installed skills (the .claude/skills/ folder showing grill-with-docs, grilling, domain-modeling, to-spec)</div>

<div class="shot" data-n="3">SCREENSHOT 3 — The grilling session (one of the questions with my answer)</div>

<div class="shot" data-n="4">SCREENSHOT 4 — Xcode with the project open and the app running in the simulator</div>

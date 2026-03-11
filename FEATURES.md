# Murloc Dash — Feature Request Backlog

Add requests below. I will not act on any item here until explicitly told to.
Format: add a row to the relevant section. Status column is optional.

---

## How to Use This File
- Add a row to the table in the right section
- Optionally set a priority: `High` / `Medium` / `Low`
- Tell me "work on FEATURES.md item: [title]" when you're ready for me to implement it

---

## Implemented (shipped)

Features that are fully in the codebase and running in-game.

| Feature | Notes |
|---|---|
| Main menu | Play, Select Character, Leaderboard, Close buttons |
| Character select | Murloc available; framework supports additional characters via `C.CHARACTERS` |
| Physics — single jump | Gravity, jump velocity, terminal velocity; all tunable in `constants.lua` |
| Scrolling ground | Three themed levels (Azeroth Plains, Outland Wastes, The Maw) with colour transitions |
| Ground obstacles | 3 types: tall rock, wide barrel, very tall spike — pooled, randomised, scroll left |
| Airborne obstacles | 2 types: low-flying bird (70 px, blue), high-flying bat (96 px, purple) — must stay grounded to survive |
| Collision detection | AABB with configurable forgiveness inset (`C.HITBOX_INSET`) |
| Score system | 1 pt/sec survived; displayed in HUD |
| Level progression | Auto level-up at 30 s and 90 s; speed jumps and spawn interval tightens |
| Speed creep | Continuous gentle ramp within each level (`C.SPEED_CREEP_PER_POINT`) |
| Local leaderboard | Top 10 scores saved to `SavedVariables`; viewable from main menu |
| Game Over screen | Shows final score and level; returns to menu |
| HUD | Score (top-left), level name (top-right), character indicator (top-centre) |
| Pause / resume | ESC key toggles pause overlay |
| Double-jump powerup | Gold box collectible; spawns every 15–30 s; grants 10 s double-jump buff |
| Buff HUD countdown | Gold "2x JUMP Xs" label counts down while buff is active |
| Sound effects | Jump (random pick), death, game start, powerup collect — all WoW built-in IDs |

---

## Gameplay

| # | Feature | Notes | Priority | Status |
|---|---|---|---|---|
| 1 | Read character's transmog for murloc onesie | If wearing a Murloc onesie, sprite updates to purple or green variant | Low | Not started |

---

## Visuals / Art

| # | Feature | Notes | Priority | Status |
|---|---|---|---|---|
| — | *(empty — add requests here)* | | | |

---

## Audio

| # | Feature | Notes | Priority | Status |
|---|---|---|---|---|
| — | *(empty — add requests here)* | | | |

---

## UI / Menus

| # | Feature | Notes | Priority | Status |
|---|---|---|---|---|
| — | *(empty — add requests here)* | | | |

---

## Quality of Life / Settings

| # | Feature | Notes | Priority | Status |
|---|---|---|---|---|
| — | *(empty — add requests here)* | | | |

---

## Publishing / Distribution

| # | Feature | Notes | Priority | Status |
|---|---|---|---|---|
| — | *(empty — add requests here)* | | | |

---

*Last updated: 2026-02-20*

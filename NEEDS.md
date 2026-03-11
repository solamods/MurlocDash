# Murloc Dash — What I Need From You

This document lists every open dependency between the code and you as PM.
Nothing below is blocking the game from running — all placeholders are functional —
but each item is required to ship a polished product.

---

## Feature Roadmap

| Phase | Description | Status |
|---|---|---|
| **Phase 1** | Main menu (Play, Select Character, Leaderboard, Close) | ✅ Done |
| **Phase 2** | Physics, scrolling ground, 3 level themes, obstacle pool, score, leaderboard, game over | ✅ Done |
| **Phase 3a** | Double-jump powerup collectible (gold box, 10 s buff, HUD countdown) | ✅ Done |
| **Phase 3b** | Airborne obstacles (low-flying bird + high-flying bat, correct collision) | ✅ Done |
| **Phase 3c** | Difficulty polish (tuning pass after playtesting) | 🔜 Next |
| **Phase 4** | Sprite integration (replace all coloured boxes with real art) | ⏳ Pending art assets |

---

## 1. Art Assets

### 1a. Murloc Character Spritesheet  ← highest priority
The code has a fully-wired sprite integration point (`core/animation.lua:116`).
Everything is ready to go the moment the file lands.

| Requirement | Detail |
|---|---|
| **File path** | `MurlocDash/textures/murloc.tga` |
| **Format** | TGA (WoW standard) or BLP |
| **Layout** | Horizontal spritesheet, left-to-right, power-of-2 dimensions |
| **Columns** | Currently coded for **4 columns** — change this if the sheet is different |
| **States needed** | `idle` (1 frame), `run` (2 frames), `jump` (1 frame), `death` (1 frame) |
| **Suggested size** | 256×64 px (4 frames of 64×64 each) |
| **Current placeholder** | Teal colored box that tints yellow on jump, red on death |

---

### 1b. Obstacle Art  ← optional (colored boxes work fine for now)
Five obstacle types exist across two categories:

**Ground obstacles** (player must jump over):

| Type | Size | Current color |
|---|---|---|
| Tall rock | 32×48 | Dark red |
| Wide barrel | 48×32 | Orange |
| Very tall spike | 28×56 | Deep red |

**Airborne obstacles** (player must stay on the ground — these float above the character's head):

| Type | Size | Current color | Float height |
|---|---|---|---|
| Low-flying bird | 52×26 | Blue | 70 px above ground |
| High-flying bat | 38×24 | Purple | 96 px above ground |

If you want real art here, separate TGAs per type work best (the ground and airborne obstacles have very different silhouettes).
No code changes needed if you supply files — just flag it and I'll wire them in.

---

### 1c. Powerup Icon  ← optional (gold box works fine for now)
The double-jump powerup renders as a **24×24 gold square** floating 90 px above
the ground. A small glowing icon (a boot, wings, or double-arrow) would read better.

| Requirement | Detail |
|---|---|
| **File path** | `MurlocDash/textures/powerup_doublejump.tga` |
| **Format** | TGA or BLP, with alpha channel |
| **Size** | 32×32 or 64×64 (downscaled to 24×24 in-game) |
| **Current placeholder** | Solid gold (#FFD200) square |

---

### 1d. Zone Background / Ground Textures  ← optional
All three levels currently use solid colors. If you want textured backgrounds
or tiled ground, supply TGA files and I'll plumb them in.

| Level | Zone name | Sky color now | Ground color now |
|---|---|---|---|
| 1 | Azeroth Plains | Soft blue | Green |
| 2 | Outland Wastes | Dark purple | Brown |
| 3 | The Maw | Near-black | Dark grey |

---

### 1e. Main Menu Logo / Banner  ← optional
The title currently reads `-- Murloc Dash --` as plain gold text.
If you want a logo image, supply a TGA and I'll add it as a texture above the buttons.

---

## 2. Design Decisions Needed

### 2a. Leaderboard — Hero column
Every leaderboard entry now records the character as `"murloc"` (the only option).
The "Hero" column will just say "Murloc" for every row.

**Decision needed:** Keep the Hero column, or drop it and reclaim the space for something else (e.g. wider score column, a run-time column)?

---

### 2b. Game Over — Copy
The death screen currently says **"You Died!"**
Given this is a Murloc, something like **"Mrglglgl!"** might land better.

**Decision needed:** Confirm the death screen headline text.

---

### 2c. Sound Effects
Sound effects are **implemented** using built-in WoW sound IDs:

| Event | Sound ID(s) |
|---|---|
| Jump | 556003, 556004, 556005, 555998 (random pick) |
| Death | 555995 |
| Game start | 556000 |
| Powerup collect | 5259954 |

**Decision needed:** Are these WoW sounds acceptable, or do you want custom audio files?
If custom: provide SFX files for jump, death, level-up (level-up has no sound yet).

---

### 2d. Game Window Size
The canvas is **800×300 pixels**, centered on screen with a 50px upward offset.
This is a fixed value in constants.lua.

**Decision needed:** Is this the right size and position after seeing it in-game?

---

### 2e. Difficulty Curve
Current thresholds:
- Level 1 → 2 at **30 seconds** survived
- Level 2 → 3 at **90 seconds** survived
- Obstacle spawn starts at **2.2s intervals**, tightens to **1.2s min** by level 3
- Double-jump powerup spawns every **15–30 seconds** (random interval)

**Decision needed:** After playtesting, confirm these feel right or give me target numbers.

---

### 2f. Powerup Balance
The double-jump powerup is the first power-up in the game:

| Tuning value | Current setting |
|---|---|
| Spawn interval | 15–30 s (random) |
| Buff duration | 10 s |
| Float height | 90 px above ground |
| Visual size | 24×24 px gold box |

**Decision needed:** After playtesting, confirm these values feel balanced.

---

## 3. Technical / Publishing

### 3a. Addon Folder Location
To test in-game the `MurlocDash/` folder needs to live at:
```
World of Warcraft/_retail_/Interface/AddOns/MurlocDash/
```
Confirm you've placed it there if you're seeing issues loading the addon.

### 3b. CurseForge / WoW Interface Publishing
If you plan to publish, you'll need:
- A CurseForge project ID (goes in the .toc file)
- A changelog
- A project icon (512×512 PNG for the listing page)

Let me know when you're ready for that step and I'll prep the .toc metadata.

---

*Last updated: 2026-02-20*

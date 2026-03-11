cd ~/Desktop
mkdir InfiniteRunner
# move your downloaded files into the folder structure above
cd InfiniteRunner
claude
```

Claude Code opens an interactive session in your terminal rooted at that directory. It can see and edit all the files in the folder.

---

## Step 4 — Give Claude Code the Context It Needs

When Claude Code starts, paste this as your first message so it understands what the project is and where things stand:
```
This is a World of Warcraft addon called InfiniteRunner — a Dino Game-style 
infinite runner minigame built in Lua using WoW's native UI framework.

Current state: Phase 1 and 2 are complete and working in-game.
- Main menu with Play, Select Character, Leaderboard, Close
- Khadgar (blue box) and Thrall (green box) placeholder sprites
- Physics: gravity, jump, double-jump
- Scrolling ground with 3 level themes (Azeroth, Outland, The Maw)
- Obstacle pool with collision detection
- Score system (1 pt/sec), level-up at 30s and 90s
- Local leaderboard in SavedVariables
- Game Over screen

Next up is Phase 3: obstacle variety, difficulty polish, then Phase 4 sprite 
integration. The sprite integration point is marked in core/animation.lua.

Key conventions:
- All modules attach to the global IR table (IR.Game, IR.Utils, etc.)
- Local aliases like `local C = IR.Const` are declared at the top of each file
- Never use bare aliases (like U.) in a file that doesn't declare them — 
  this was a hard-learned bug
- BackdropTemplate was removed from the canvas — use CreateTexture children instead
- WoW interface version: 110207, 120000
```

---

## Step 5 — Workflow in Claude Code

Claude Code can read, write, and run terminal commands directly against your files. Useful things to ask it:
```
Read all the lua files in this project and give me a summary of the current state
```
```
Add a countdown timer before obstacles start spawning
```
```
The hitbox feels too punishing, adjust the forgiveness margin and test the math

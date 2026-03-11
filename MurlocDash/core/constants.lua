-------------------------------------------------------------------------------
-- MurlocDash: constants.lua
-- All tunable game values in one place. Edit here to change game feel.
-------------------------------------------------------------------------------

MD = MD or {}
MD.Const = {}

local C = MD.Const

-- Canvas
C.CANVAS_WIDTH      = 800
C.CANVAS_HEIGHT     = 300

-- Ground
C.GROUND_HEIGHT     = 40
C.GROUND_Y          = 0
C.GROUND_SURFACE_Y  = C.CANVAS_HEIGHT - C.GROUND_HEIGHT

-- Physics
C.GRAVITY           = 1800    -- px/sec^2 downward acceleration
C.JUMP_VELOCITY     = -620    -- px/sec upward (negative = up in our coord system)
C.DOUBLE_JUMP_VEL   = -500    -- slightly weaker second jump
C.MAX_FALL_SPEED    = 1200    -- terminal velocity (px/sec downward)

-- Character
C.CHAR_WIDTH        = 48
C.CHAR_HEIGHT       = 64
C.CHAR_START_X      = 120
C.HITBOX_INSET      = 8

-- Animation (placeholder colour-flicker intervals; replace with SetTexCoord for sprites)
C.ANIM_RUN_INTERVAL  = 0.12
C.ANIM_JUMP_INTERVAL = 0.10
C.ANIM_FRAMES = {
    idle  = 1,
    run   = 2,
    jump  = 1,
    death = 1,
}

-- Scroll speed
-- Base speed at game start, then two escalation mechanisms:
--   1. SPEED_SCALE_PER_LEVEL : instant jump on level-up
--   2. SPEED_CREEP_PER_POINT : gentle ramp within each level (per point scored)
C.INITIAL_SCROLL_SPEED  = 260   -- px/sec at score 0
C.SPEED_SCALE_PER_LEVEL = 120   -- px/sec bonus applied instantly on level-up
C.SPEED_CREEP_PER_POINT = 1.5   -- px/sec added per point scored
C.MAX_SCROLL_SPEED      = 780   -- hard ceiling (~3x start speed)

-- Characters
C.CHARACTERS = {
    murloc = {
        name         = "Murloc",
        color        = { r=0.2, g=0.8, b=0.7 },
        jumpVelocity = C.JUMP_VELOCITY,
        gravity      = C.GRAVITY,
    },
}

-- Levels
-- scoreNeeded   = seconds of survival before this level activates
-- spawnInterval = seconds between obstacle spawns at level entry
-- spawnMin      = fastest the spawner gets before the next level (or forever)
--
-- Level 1->2 at 30 s  (half a minute, player is ready for more)
-- Level 2->3 at 90 s  (a genuinely good run)
-- Past 90 s: only speed creep continues, no further level gates
C.LEVELS = {
    [1] = {
        name          = "Azeroth Plains",
        scoreNeeded   = 0,
        spawnInterval = 2.2,
        spawnMin      = 1.2,
        bgColor       = { r=0.4,  g=0.6,  b=0.9  },
        groundColor   = { r=0.3,  g=0.5,  b=0.2  },
    },
    [2] = {
        name          = "Outland Wastes",
        scoreNeeded   = 30,
        spawnInterval = 1.6,
        spawnMin      = 0.85,
        bgColor       = { r=0.3,  g=0.1,  b=0.4  },
        groundColor   = { r=0.5,  g=0.3,  b=0.1  },
    },
    [3] = {
        name          = "The Maw",
        scoreNeeded   = 90,
        spawnInterval = 1.2,
        spawnMin      = 0.55,
        bgColor       = { r=0.05, g=0.05, b=0.08 },
        groundColor   = { r=0.2,  g=0.2,  b=0.25 },
    },
}

-- Powerup
C.POWERUP_SPAWN_MIN    = 15   -- min seconds between powerup spawns
C.POWERUP_SPAWN_MAX    = 30   -- max seconds between powerup spawns
C.POWERUP_SIZE         = 24   -- powerup sprite square size (px)
C.POWERUP_FLOAT_Y      = 90   -- px above ground the powerup hovers
C.DOUBLE_JUMP_DURATION = 10   -- seconds the double-jump buff lasts

-- SavedVariables defaults
C.DB_DEFAULTS = {
    leaderboard   = {},
    schemaVersion = 1,
}

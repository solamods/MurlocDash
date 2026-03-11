-------------------------------------------------------------------------------
-- MurlocDash: game.lua
--
-- The central game state machine and OnUpdate loop.
-- States: MENU → PLAYING → DEAD → MENU
--
-- Manages:
--   • Game state machine
--   • Obstacle pool + spawning
--   • Scoring + level progression
--   • Keyboard input routing
--   • Canvas frame creation
-------------------------------------------------------------------------------

MD = MD or {}
MD.Game = {}

local Game   = MD.Game
local C      = MD.Const
local U      = MD.Utils
local Char   = MD.Character
local Ground = MD.Ground

-------------------------------------------------------------------------------
-- Game states
-------------------------------------------------------------------------------
Game.STATE = {
    MENU    = "MENU",
    PLAYING = "PLAYING",
    PAUSED  = "PAUSED",
    DEAD    = "DEAD",
}

-------------------------------------------------------------------------------
-- Internal state
-------------------------------------------------------------------------------
local _state = {
    current      = Game.STATE.MENU,
    canvas       = nil,
    score        = 0,
    scoreTimer   = 0,
    levelIndex   = 1,
    selectedChar = "murloc",
    obstacles         = {},
    spawnTimer        = 0,
    spawnInterval     = 2.2,   -- overwritten by C.LEVELS[1].spawnInterval on StartGame
    powerups          = {},
    powerupSpawnTimer = 0,
    powerupSpawnNext  = 0,     -- randomised interval, set in StartGame
    doubleJumpActive  = false,
    doubleJumpTimer   = 0,
}

-------------------------------------------------------------------------------
-- Obstacle configuration
-- Three visual variants as coloured boxes (red, orange, dark red).
-------------------------------------------------------------------------------
local OBSTACLE_TYPES = {
    -- Ground obstacles (floorY=0): player must jump over
    { w=32, h=48, r=0.8, g=0.1, b=0.1, floorY=0  },   -- tall rock
    { w=48, h=32, r=0.9, g=0.4, b=0.1, floorY=0  },   -- wide barrel
    { w=28, h=56, r=0.5, g=0.0, b=0.0, floorY=0  },   -- very tall spike
    -- Airborne obstacles: player must stay on the ground (or clear before jumping)
    -- floorY=70: bottom is 70 px above ground — standing char (effective top=56) passes safely
    --            under; a jumping char enters the hit zone when posY is ~22-84 px
    { w=52, h=26, r=0.3, g=0.65, b=1.0, floorY=70 },  -- low-flying bird (blue)
    -- floorY=96: higher — only clips the upper arc of a single jump (~peak 107 px)
    { w=38, h=24, r=0.7, g=0.2,  b=0.9, floorY=96 },  -- high-flying bat (purple)
}
local POOL_SIZE         = 8  -- max simultaneous obstacles on screen
local POWERUP_POOL_SIZE = 2  -- max simultaneous powerups on screen

-------------------------------------------------------------------------------
-- Canvas creation
-- Called once during addon load.
-------------------------------------------------------------------------------
function Game.CreateCanvas()
    MD.Log("CreateCanvas: starting...")

    local canvas = CreateFrame("Frame", "MDCanvas", UIParent)
    canvas:SetSize(C.CANVAS_WIDTH, C.CANVAS_HEIGHT)
    canvas:SetPoint("CENTER", UIParent, "CENTER", 0, 50)
    canvas:SetFrameStrata("HIGH")
    canvas:SetFrameLevel(100)
    canvas:SetMovable(true)
    canvas:RegisterForDrag("LeftButton")
    canvas:SetScript("OnDragStart", canvas.StartMoving)
    canvas:SetScript("OnDragStop",  canvas.StopMovingOrSizing)
    MD.Log("CreateCanvas: base frame created.")

    -- Solid black background using a plain texture child.
    -- We avoid BackdropTemplate here because SetBackdropColor can error
    -- silently in some WoW build configurations.
    local bg = canvas:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(canvas)
    bg:SetColorTexture(0, 0, 0, 1)   -- opaque black; ground.lua will paint over this
    MD.Log("CreateCanvas: background texture created.")

    -- Visible border using a separate texture on the BORDER layer
    local borderTex = canvas:CreateTexture(nil, "BORDER")
    borderTex:SetAllPoints(canvas)
    borderTex:SetColorTexture(0.25, 0.25, 0.25, 1)
    -- Shrink the bg so the border shows around the edges
    bg:SetPoint("TOPLEFT",     canvas, "TOPLEFT",      2,  -2)
    bg:SetPoint("BOTTOMRIGHT", canvas, "BOTTOMRIGHT", -2,   2)
    MD.Log("CreateCanvas: border texture created.")

    -- Keyboard input
    canvas:EnableKeyboard(true)
    canvas:SetPropagateKeyboardInput(false)
    canvas:SetScript("OnKeyDown", function(_, key)
        Game._OnKeyDown(key)
    end)
    MD.Log("CreateCanvas: keyboard input registered.")

    -- Mouse click triggers jump
    canvas:EnableMouse(true)
    canvas:SetScript("OnMouseDown", function(_, btn)
        if btn == "LeftButton" then
            Game._OnJumpInput()
        end
    end)

    canvas:Hide()
    _state.canvas = canvas
    MD.Log("CreateCanvas: canvas stored, now hidden.")

    -- Initialise scrolling ground + background inside canvas
    Ground.Init(canvas)

    -- Pre-create obstacle pool
    Game._BuildObstaclePool()

    -- Wire up the main game loop
    canvas:SetScript("OnUpdate", function(_, elapsed)
        Game._OnUpdate(elapsed)
    end)

    MD.Log("Canvas created successfully.")
    return canvas
end

-------------------------------------------------------------------------------
-- Obstacle pool
-- We pre-create POOL_SIZE obstacle frames and recycle them.
-- Active obstacles have .active = true and scroll leftward each frame.
-------------------------------------------------------------------------------
function Game._BuildObstaclePool()
    local canvas = _state.canvas
    for i = 1, POOL_SIZE do
        local f = CreateFrame("Frame", nil, canvas)
        f:SetSize(32, 48)
        f:SetPoint("BOTTOMLEFT", canvas, "BOTTOMLEFT", C.CANVAS_WIDTH + 100, C.GROUND_HEIGHT)

        local tex = f:CreateTexture(nil, "ARTWORK")
        tex:SetAllPoints(f)
        tex:SetColorTexture(0.8, 0.1, 0.1, 1.0)

        -- Debug label
        local lbl = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        lbl:SetPoint("TOP", f, "BOTTOM", 0, -2)
        lbl:SetFont("Fonts\\FRIZQT__.TTF", 9, "OUTLINE")
        lbl:SetText("OBS")
        if not MD.DEBUG then lbl:Hide() end

        f:Hide()

        _state.obstacles[i] = {
            frame   = f,
            texture = tex,
            active  = false,
            worldX  = 0,
            w       = 32,
            h       = 48,
            floorY  = 0,
        }
    end
    MD.Log("Obstacle pool built, size:", POOL_SIZE)
end

-------------------------------------------------------------------------------
-- Powerup pool
-- Gold collectible squares that grant 10 s of double-jump when touched.
-------------------------------------------------------------------------------
function Game._BuildPowerupPool()
    local canvas = _state.canvas
    for i = 1, POWERUP_POOL_SIZE do
        local f = CreateFrame("Frame", nil, canvas)
        f:SetSize(C.POWERUP_SIZE, C.POWERUP_SIZE)
        f:SetPoint("BOTTOMLEFT", canvas, "BOTTOMLEFT",
                   C.CANVAS_WIDTH + 100,
                   C.GROUND_HEIGHT + C.POWERUP_FLOAT_Y)

        local tex = f:CreateTexture(nil, "ARTWORK")
        tex:SetAllPoints(f)
        tex:SetColorTexture(1.0, 0.82, 0.0, 1.0)   -- gold

        f:Hide()

        _state.powerups[i] = {
            frame   = f,
            texture = tex,
            active  = false,
            worldX  = 0,
            w       = C.POWERUP_SIZE,
            h       = C.POWERUP_SIZE,
        }
    end
    MD.Log("Powerup pool built, size:", POWERUP_POOL_SIZE)
end

--- Find an inactive powerup from the pool.
---@return table|nil
function Game._GetFreePowerup()
    for _, pu in ipairs(_state.powerups) do
        if not pu.active then return pu end
    end
    return nil
end

--- Spawn one powerup off the right edge.
function Game._SpawnPowerup()
    local pu = Game._GetFreePowerup()
    if not pu then return end

    pu.worldX  = C.CANVAS_WIDTH + 20
    pu.active  = true

    pu.frame:SetSize(C.POWERUP_SIZE, C.POWERUP_SIZE)
    pu.frame:SetPoint("BOTTOMLEFT", _state.canvas, "BOTTOMLEFT",
                      pu.worldX,
                      C.GROUND_HEIGHT + C.POWERUP_FLOAT_Y)
    pu.frame:Show()
    MD.Log("Powerup spawned at worldX:", pu.worldX)
end

--- Update all active powerups: scroll, collect, recycle.
---@param dt number
function Game._UpdatePowerups(dt)
    local speed    = Ground.GetScrollSpeed()
    local charRect = Char.GetRect()

    for _, pu in ipairs(_state.powerups) do
        if pu.active then
            pu.worldX = pu.worldX - speed * dt

            if charRect then
                local puRect = {
                    x = pu.worldX,
                    y = C.POWERUP_FLOAT_Y,
                    w = pu.w,
                    h = pu.h,
                }
                if U.RectsOverlap(charRect, puRect, C.HITBOX_INSET) then
                    -- Collected!
                    pu.active = false
                    pu.frame:Hide()
                    Char.GrantDoubleJump()
                    _state.doubleJumpActive = true
                    _state.doubleJumpTimer  = C.DOUBLE_JUMP_DURATION
                    MD.HUD.ShowDoubleJump(C.DOUBLE_JUMP_DURATION)
                    PlaySoundFile(5259954, "SFX")
                    MD.Log("Powerup collected! Double jump active for", C.DOUBLE_JUMP_DURATION, "s")
                end
            end

            if pu.active then
                if pu.worldX + pu.w < 0 then
                    -- Scrolled off left edge → recycle
                    pu.active = false
                    pu.frame:Hide()
                else
                    pu.frame:SetPoint("BOTTOMLEFT", _state.canvas, "BOTTOMLEFT",
                                      pu.worldX,
                                      C.GROUND_HEIGHT + C.POWERUP_FLOAT_Y)
                end
            end
        end
    end
end

--- Tick the double-jump buff timer; revoke when it expires.
---@param dt number
function Game._UpdateDoubleJumpBuff(dt)
    if not _state.doubleJumpActive then return end

    _state.doubleJumpTimer = _state.doubleJumpTimer - dt
    if _state.doubleJumpTimer <= 0 then
        _state.doubleJumpActive = false
        Char.RevokeDoubleJump()
        MD.HUD.HideDoubleJump()
        MD.Log("Double jump buff expired.")
    else
        MD.HUD.ShowDoubleJump(_state.doubleJumpTimer)
    end
end

--- Accumulate time and spawn a powerup at randomised intervals.
---@param dt number
function Game._UpdatePowerupSpawner(dt)
    _state.powerupSpawnTimer = _state.powerupSpawnTimer + dt
    if _state.powerupSpawnTimer >= _state.powerupSpawnNext then
        _state.powerupSpawnTimer = 0
        _state.powerupSpawnNext  = math.random(C.POWERUP_SPAWN_MIN, C.POWERUP_SPAWN_MAX)
        Game._SpawnPowerup()
    end
end

--- Hide and deactivate all powerups (called on reset).
function Game._ClearPowerups()
    for _, pu in ipairs(_state.powerups) do
        pu.active = false
        pu.frame:Hide()
        pu.worldX = C.CANVAS_WIDTH + 100
    end
end

--- Find an inactive obstacle from the pool.
---@return table|nil
function Game._GetFreeObstacle()
    for _, obs in ipairs(_state.obstacles) do
        if not obs.active then return obs end
    end
    return nil  -- pool exhausted (shouldn't happen with POOL_SIZE = 8)
end

--- Spawn one obstacle off the right edge.
function Game._SpawnObstacle()
    local obs = Game._GetFreeObstacle()
    if not obs then return end

    local t = OBSTACLE_TYPES[math.random(#OBSTACLE_TYPES)]

    obs.w       = t.w
    obs.h       = t.h
    obs.floorY  = t.floorY
    obs.worldX  = C.CANVAS_WIDTH + 20   -- start just off the right edge
    obs.active  = true

    obs.frame:SetSize(t.w, t.h)
    obs.texture:SetColorTexture(t.r, t.g, t.b, 1.0)
    obs.frame:SetPoint("BOTTOMLEFT", _state.canvas, "BOTTOMLEFT",
                       obs.worldX, C.GROUND_HEIGHT + obs.floorY)
    obs.frame:Show()
end

--- Update all active obstacles: scroll left, recycle when off screen.
---@param dt number
function Game._UpdateObstacles(dt)
    local speed = Ground.GetScrollSpeed()
    for _, obs in ipairs(_state.obstacles) do
        if obs.active then
            obs.worldX = obs.worldX - speed * dt
            if obs.worldX + obs.w < 0 then
                -- Scrolled off left edge → recycle
                obs.active = false
                obs.frame:Hide()
            else
                obs.frame:SetPoint("BOTTOMLEFT", _state.canvas, "BOTTOMLEFT",
                                   obs.worldX, C.GROUND_HEIGHT + obs.floorY)
            end
        end
    end
end

--- Hide and deactivate all obstacles (called on reset).
function Game._ClearObstacles()
    for _, obs in ipairs(_state.obstacles) do
        obs.active = false
        obs.frame:Hide()
        obs.worldX = C.CANVAS_WIDTH + 100
    end
end

-------------------------------------------------------------------------------
-- Collision detection
-------------------------------------------------------------------------------
function Game._CheckCollisions()
    local charRect = Char.GetRect()
    if not charRect then return end

    for _, obs in ipairs(_state.obstacles) do
        if obs.active then
            local obsRect = {
                x = obs.worldX,
                y = obs.floorY,  -- 0 = ground; >0 = airborne obstacle
                w = obs.w,
                h = obs.h,
            }
            if U.RectsOverlap(charRect, obsRect, C.HITBOX_INSET) then
                Game._TriggerDeath()
                return
            end
        end
    end
end

-------------------------------------------------------------------------------
-- Scoring + level progression
-------------------------------------------------------------------------------
function Game._UpdateScore(elapsed)
    _state.scoreTimer = _state.scoreTimer + elapsed
    if _state.scoreTimer >= 1.0 then
        _state.scoreTimer = _state.scoreTimer - 1.0
        _state.score      = _state.score + 1
        MD.HUD.SetScore(_state.score)

        -- Continuous speed creep: every point adds a small speed bonus.
        -- Ground.SetSpeed applies the cap so we never exceed MAX_SCROLL_SPEED.
        Ground.AddSpeedCreep(C.SPEED_CREEP_PER_POINT)

        -- Tighten the spawn interval slightly every point (within level min).
        local lvl = C.LEVELS[_state.levelIndex]
        if lvl then
            _state.spawnInterval = math.max(
                lvl.spawnMin,
                _state.spawnInterval - 0.015  -- shave 15ms per point
            )
        end

        Game._CheckLevelUp()
    end
end

function Game._CheckLevelUp()
    local nextLevel = _state.levelIndex + 1
    local nextDef   = C.LEVELS[nextLevel]
    if nextDef and _state.score >= nextDef.scoreNeeded then
        _state.levelIndex    = nextLevel
        _state.spawnInterval = nextDef.spawnInterval  -- reset to level's start interval
        Ground.SetLevel(nextLevel)
        MD.HUD.SetLevel(nextLevel, nextDef.name)
        MD.Log("Level up! ->", nextLevel, nextDef.name,
               "| spawn:", nextDef.spawnInterval,
               "| speed:", Ground.GetScrollSpeed())
    end
end

function Game._UpdateSpawner(elapsed)
    _state.spawnTimer = _state.spawnTimer + elapsed
    if _state.spawnTimer >= _state.spawnInterval then
        _state.spawnTimer = _state.spawnTimer - _state.spawnInterval
        -- Add slight randomness to spawn timing
        _state.spawnTimer = _state.spawnTimer - math.random() * 0.3
        Game._SpawnObstacle()
    end
end

-------------------------------------------------------------------------------
-- State transitions
-------------------------------------------------------------------------------

function Game.StartGame(charKey)
    charKey = charKey or "murloc"

    MD.Log("StartGame called. charKey:", charKey)

    -- Wrap in pcall so any error is printed rather than silently swallowed
    local ok, err = pcall(function()

        _state.selectedChar  = charKey
        _state.score         = 0
        _state.scoreTimer    = 0
        _state.levelIndex    = 1
        _state.spawnTimer    = 0
        _state.spawnInterval = C.LEVELS[1].spawnInterval  -- from level definition

        MD.Log("StartGame: resetting world...")
        Ground.Reset()
        MD.Log("StartGame: clearing obstacles...")
        Game._ClearObstacles()

        -- Powerup pool (built once; cleared on every start)
        if #_state.powerups == 0 then
            Game._BuildPowerupPool()
        end
        Game._ClearPowerups()
        _state.powerupSpawnTimer = 0
        _state.powerupSpawnNext  = math.random(C.POWERUP_SPAWN_MIN, C.POWERUP_SPAWN_MAX)
        _state.doubleJumpActive  = false
        _state.doubleJumpTimer   = 0

        -- Hide ALL menu panels (main, char select, game over, leaderboard)
        -- before touching the canvas. MD.Menu.Hide() only hides the main panel.
        MD.Log("StartGame: hiding all menus...")
        MD.Menu.HideAll()

        -- Show canvas. Do NOT ClearAllPoints here — it is already anchored
        -- correctly from CreateCanvas and re-anchoring during an active
        -- OnUpdate cycle causes silent C-stack errors in WoW's frame system.
        MD.Log("StartGame: showing canvas...")
        _state.canvas:Show()
        MD.Log("Canvas shown. Visible:", tostring(_state.canvas:IsVisible()))

        -- Destroy any leftover character from a previous run
        Char.Destroy()

        -- Create new character as child of the now-visible canvas
        MD.Log("StartGame: creating character:", charKey)
        Char.Create(_state.canvas, charKey)

        -- Show HUD
        MD.Log("StartGame: showing HUD...")
        MD.HUD.Show(_state.score, 1, charKey)

        _state.current = Game.STATE.PLAYING
        PlaySoundFile(556000, "SFX")
        MD.Log("StartGame: complete. State = PLAYING, Character =", charKey)
    end)

    if not ok then
        MD.Log("!!! StartGame ERROR:", tostring(err))
        print("|cffff4444[MD] StartGame crashed:|r", tostring(err))
    end
end

function Game._TriggerDeath()
    if _state.current ~= Game.STATE.PLAYING then
        MD.Log("TriggerDeath called but state is:", _state.current, "- ignoring.")
        return
    end
    MD.Log("Player died. Score:", _state.score, "| Level:", _state.levelIndex)
    _state.current = Game.STATE.DEAD
    Char.Kill()

    -- Save score to leaderboard
    U.SubmitScore(MurlocDashDB, {
        score     = _state.score,
        character = _state.selectedChar,
        level     = _state.levelIndex,
        date      = U.TodayString(),
    })
    MD.Log("Score submitted to leaderboard.")

    -- Show game over screen after brief delay (lets death animation play)
    C_Timer.After(1.0, function()
        MD.Log("Showing Game Over screen.")
        MD.Menu.ShowGameOver(_state.score, _state.levelIndex)
    end)
end

function Game.ReturnToMenu()
    MD.Log("ReturnToMenu called. Previous state:", _state.current)
    local ok, err = pcall(function()
        _state.current = Game.STATE.MENU
        Char.Destroy()
        Game._ClearObstacles()
        Ground.Reset()
        MD.HUD.Hide()
        _state.canvas:Hide()
    end)
    if not ok then
        MD.Log("!!! ReturnToMenu ERROR:", tostring(err))
        print("|cffff4444[MD] ReturnToMenu crashed:|r", tostring(err))
    else
        MD.Log("Returned to MENU state. Canvas hidden.")
    end
end

function Game.TogglePause()
    if _state.current == Game.STATE.PLAYING then
        _state.current = Game.STATE.PAUSED
        MD.HUD.ShowPause()
        MD.Log("Game PAUSED.")
    elseif _state.current == Game.STATE.PAUSED then
        _state.current = Game.STATE.PLAYING
        MD.HUD.HidePause()
        MD.Log("Game RESUMED.")
    else
        MD.Log("TogglePause called but state is:", _state.current, "- ignoring.")
    end
end

-------------------------------------------------------------------------------
-- Input handlers
-------------------------------------------------------------------------------
function Game._OnJumpInput()
    if _state.current == Game.STATE.PLAYING then
        MD.Log("Jump input received.")
        Char.Jump()
    end
end

function Game._OnKeyDown(key)
    MD.Log("Key down:", key, "| State:", _state.current)
    if key == "SPACE" then
        Game._OnJumpInput()
    elseif key == "ESCAPE" then
        if _state.current == Game.STATE.PLAYING or _state.current == Game.STATE.PAUSED then
            Game.TogglePause()
        end
    end
end

-------------------------------------------------------------------------------
-- OnUpdate — main game tick
-------------------------------------------------------------------------------
function Game._OnUpdate(elapsed)
    if _state.current ~= Game.STATE.PLAYING then return end

    local dt = math.min(elapsed, 0.1)   -- safety cap on dt

    local ok, err = pcall(function()
        Ground.Update(dt)
        Char.Update(dt)
        Game._UpdateObstacles(dt)
        Game._UpdatePowerups(dt)
        Game._UpdateDoubleJumpBuff(dt)
        Game._CheckCollisions()
        Game._UpdateScore(dt)
        Game._UpdateSpawner(dt)
        Game._UpdatePowerupSpawner(dt)
    end)

    if not ok then
        -- Pause the game so the error doesn't spam every frame
        _state.current = Game.STATE.PAUSED
        MD.Log("!!! OnUpdate ERROR (game paused):", tostring(err))
        print("|cffff4444[MD] Game loop error (game paused):|r", tostring(err))
    end
end

-------------------------------------------------------------------------------
-- Getters (used by HUD / menu)
-------------------------------------------------------------------------------
function Game.GetScore()    return _state.score      end
function Game.GetLevel()    return _state.levelIndex  end
function Game.GetState()    return _state.current     end
function Game.GetCanvas()   return _state.canvas      end
function Game.GetSelectedChar() return _state.selectedChar end

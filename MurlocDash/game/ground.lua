-------------------------------------------------------------------------------
-- MurlocDash: ground.lua
--
-- Manages:
--   • The background panel (sky / level colour)
--   • Two tiling ground strips that leapfrog to simulate infinite scroll
--   • Level colour transitions
-------------------------------------------------------------------------------

MD = MD or {}
MD.Ground = {}

local Ground = MD.Ground
local C      = MD.Const

-------------------------------------------------------------------------------
-- Internal state
-------------------------------------------------------------------------------
local _state = nil
-- {
--   canvas      = parent frame
--   bg          = background texture
--   strips      = { strip1, strip2 }  (two ground textures for leapfrog)
--   scrollX     = current scroll offset (0..CANVAS_WIDTH)
--   scrollSpeed = current world scroll speed (pixels/sec)
--   levelIndex  = current level
-- }

-- Width of each ground strip. Two strips side-by-side cover the canvas
-- with enough overlap that no seam ever shows.
local STRIP_W = C.CANVAS_WIDTH + 2

-------------------------------------------------------------------------------
-- Init
-- Creates background and ground frame children inside canvas.
---@param canvas table  WoW Frame
-------------------------------------------------------------------------------
function Ground.Init(canvas)
    -- ── Background ────────────────────────────────────────────────────────
    local bg = canvas:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(canvas)
    bg:SetColorTexture(0.4, 0.6, 0.9, 1.0)   -- default Level 1 sky

    -- ── Ground strips (leapfrog pair) ─────────────────────────────────────
    local function makeStrip(offsetX)
        local s = canvas:CreateTexture(nil, "BORDER")
        s:SetSize(STRIP_W, C.GROUND_HEIGHT)
        s:SetPoint("BOTTOMLEFT", canvas, "BOTTOMLEFT", offsetX, 0)
        s:SetColorTexture(0.3, 0.5, 0.2, 1.0)  -- default Level 1 ground
        return s
    end

    local strip1 = makeStrip(0)
    local strip2 = makeStrip(STRIP_W)   -- starts off-screen to the right

    _state = {
        canvas      = canvas,
        bg          = bg,
        strips      = { strip1, strip2 },
        scrollX     = 0,
        scrollSpeed = C.INITIAL_SCROLL_SPEED,
        levelIndex  = 1,
    }

    Ground.SetLevel(1)
    MD.Log("Ground initialised.")
end

-------------------------------------------------------------------------------
-- SetLevel
-- Updates background and ground colours to match a level definition.
---@param levelIndex number  1, 2, or 3
-------------------------------------------------------------------------------
function Ground.SetLevel(levelIndex)
    if not _state then return end
    local lvl = C.LEVELS[levelIndex]
    if not lvl then return end

    _state.levelIndex = levelIndex

    -- Apply the per-level speed bonus (instant jump on level-up)
    -- Base speed = initial + (level-1) * scale, then clamp to max.
    local baseSpeed = C.INITIAL_SCROLL_SPEED
                    + (levelIndex - 1) * C.SPEED_SCALE_PER_LEVEL
    _state.scrollSpeed = math.min(baseSpeed, C.MAX_SCROLL_SPEED)

    -- Background colour
    local bg = lvl.bgColor
    _state.bg:SetColorTexture(bg.r, bg.g, bg.b, 1.0)

    -- Ground strip colour
    local gc = lvl.groundColor
    for _, s in ipairs(_state.strips) do
        s:SetColorTexture(gc.r, gc.g, gc.b, 1.0)
    end

    MD.Log("Ground level set:", levelIndex, lvl.name, "| speed:", _state.scrollSpeed)
end

--- AddSpeedCreep: called once per point scored to gradually accelerate.
---@param amount number  px/sec to add (capped at MAX_SCROLL_SPEED)
function Ground.AddSpeedCreep(amount)
    if not _state then return end
    _state.scrollSpeed = math.min(
        _state.scrollSpeed + amount,
        C.MAX_SCROLL_SPEED
    )
end

-------------------------------------------------------------------------------
-- Update
-- Scrolls the two ground strips each frame using a leapfrog technique:
-- When strip1 scrolls fully off the left edge, it's repositioned to the right
-- of strip2.  This avoids ever creating/destroying textures mid-game.
---@param elapsed number  seconds since last frame
-------------------------------------------------------------------------------
function Ground.Update(elapsed)
    if not _state then return end
    local dt = math.min(elapsed, 0.1)

    _state.scrollX = _state.scrollX + _state.scrollSpeed * dt

    -- Apply position to both strips
    for i, strip in ipairs(_state.strips) do
        -- Each strip starts at an offset based on its index
        local baseX = (i - 1) * STRIP_W
        -- Subtract scrollX, then wrap using modulo across total width (2 strips)
        local xPos = baseX - (_state.scrollX % (STRIP_W * 2))
        -- If the strip has scrolled fully off the left, wrap it to the right
        if xPos < -STRIP_W then
            xPos = xPos + STRIP_W * 2
        end
        strip:SetPoint("BOTTOMLEFT", _state.canvas, "BOTTOMLEFT", xPos, 0)
    end
end

-------------------------------------------------------------------------------
-- GetScrollSpeed
---@return number
-------------------------------------------------------------------------------
function Ground.GetScrollSpeed()
    return _state and _state.scrollSpeed or C.INITIAL_SCROLL_SPEED
end

-------------------------------------------------------------------------------
-- Reset
-- Returns ground to initial state without destroying frames.
-------------------------------------------------------------------------------
function Ground.Reset()
    if not _state then return end
    _state.scrollX = 0
    Ground.SetLevel(1)
end

-------------------------------------------------------------------------------
-- Teardown
-- Hides ground (for menu / game-over state).
-------------------------------------------------------------------------------
function Ground.Hide()
    if not _state then return end
    _state.bg:Hide()
    for _, s in ipairs(_state.strips) do s:Hide() end
end

function Ground.Show()
    if not _state then return end
    _state.bg:Show()
    for _, s in ipairs(_state.strips) do s:Show() end
end

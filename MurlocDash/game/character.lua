-------------------------------------------------------------------------------
-- MurlocDash: character.lua
--
-- Creates and manages the player character frame, animation, and physics.
-- The character sits at a fixed X; the world scrolls around them.
-------------------------------------------------------------------------------

MD = MD or {}
MD.Character = {}

local Char  = MD.Character
local C     = MD.Const
local U     = MD.Utils
local Anim  = MD.Animation
local Phys  = MD.Physics

-------------------------------------------------------------------------------
-- Internal state
-------------------------------------------------------------------------------
local _char = nil   -- singleton character instance (one player at a time)

-------------------------------------------------------------------------------
-- Character instance structure
-------------------------------------------------------------------------------
-- {
--   def      = charDef (from C.CHARACTERS)
--   frame    = WoW Frame (visual container, child of canvas)
--   texture  = WoW Texture (the coloured box placeholder)
--   animator = Animator object
--   phys     = Physics state
--   alive    = bool
--   canvas   = reference to parent canvas frame
-- }

-------------------------------------------------------------------------------
-- Create
-- Spawns the character frame inside canvas.
---@param canvas    table  WoW Frame (the game canvas)
---@param charKey   string  "murloc"
---@return table  character instance
-------------------------------------------------------------------------------
function Char.Create(canvas, charKey)
    local def = C.CHARACTERS[charKey]
    assert(def, "Unknown character key: " .. tostring(charKey))

    MD.Log("Char.Create called. charKey:", charKey,
           "| canvas visible:", tostring(canvas:IsVisible()),
           "| canvas parent:", tostring(canvas:GetParent() and canvas:GetParent():GetName() or "nil"))

    -- Destroy any existing character first
    Char.Destroy()

    -- ── Frame ─────────────────────────────────────────────────────────────
    -- Parent to canvas so it hides/shows with it and anchors correctly.
    local f = CreateFrame("Frame", nil, canvas)
    f:SetSize(C.CHAR_WIDTH, C.CHAR_HEIGHT)
    f:SetPoint("BOTTOMLEFT", canvas, "BOTTOMLEFT",
               C.CHAR_START_X,
               C.GROUND_HEIGHT)  -- sit on top of the ground strip

    MD.Log("Char frame created. Size:", C.CHAR_WIDTH, "x", C.CHAR_HEIGHT,
           "| Anchor X:", C.CHAR_START_X, "Y:", C.GROUND_HEIGHT)

    -- ── Texture ──────────────────────────────────────────────────────────
    local tex = f:CreateTexture(nil, "ARTWORK")
    tex:SetAllPoints(f)
    -- Animator.New will set the real texture if sprites exist for this char;
    -- otherwise fall back to a coloured box.
    tex:SetColorTexture(def.color.r, def.color.g, def.color.b, 1.0)

    -- ── Label (debug: shows character name) ──────────────────────────────
    local label = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetPoint("TOP", f, "BOTTOM", 0, -2)
    label:SetText(def.name)
    label:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
    if MD.DEBUG then label:Show() else label:Hide() end

    -- ── Assemble instance ─────────────────────────────────────────────────
    local instance = {
        def      = def,
        frame    = f,
        texture  = tex,
        animator = Anim.New(tex, def.color, charKey),
        phys     = Phys.NewState(def),
        alive    = true,
        canvas   = canvas,
        _label   = label,
    }

    _char = instance
    MD.Log("Character created:", def.name)
    return instance
end

-------------------------------------------------------------------------------
-- Destroy
-- Removes the character frame if it exists.
-------------------------------------------------------------------------------
function Char.Destroy()
    if _char and _char.frame then
        MD.Log("Char.Destroy: removing existing character frame.")
        _char.frame:Hide()
        _char.frame:SetParent(nil)
        _char.frame = nil
    else
        MD.Log("Char.Destroy: no existing character to remove.")
    end
    _char = nil
end

-------------------------------------------------------------------------------
-- Jump
-- Called from the input handler.  Passes through to physics.
-------------------------------------------------------------------------------
function Char.Jump()
    if not _char or not _char.alive then return end
    local consumed = Phys.Jump(_char.phys)
    if consumed then
        Anim.SetState(_char.animator, "jump")
        local jumpSounds = { 556003, 556004, 556005, 555998 }
        PlaySoundFile(jumpSounds[math.random(#jumpSounds)], "SFX")
        MD.Log("Jump! count:", _char.phys.jumpCount)
    end
end

-------------------------------------------------------------------------------
-- Kill
-- Puts character into death state.
-------------------------------------------------------------------------------
function Char.Kill()
    if not _char or not _char.alive then return end
    _char.alive = false
    Anim.SetState(_char.animator, "death")
    PlaySoundFile(555995, "SFX")
    MD.Log("Character killed.")
end

-------------------------------------------------------------------------------
-- GrantDoubleJump / RevokeDoubleJump
-- Called by the powerup system to enable or disable the double-jump buff.
-------------------------------------------------------------------------------
function Char.GrantDoubleJump()
    if _char and _char.phys then _char.phys.maxJumps = 2 end
end

function Char.RevokeDoubleJump()
    if _char and _char.phys then _char.phys.maxJumps = 1 end
end

-------------------------------------------------------------------------------
-- Update
-- Called every game tick from game.lua.
---@param elapsed number  seconds since last tick
-------------------------------------------------------------------------------
function Char.Update(elapsed)
    if not _char then return end

    local phys = _char.phys
    local anim = _char.animator

    if _char.alive then
        -- Integrate physics
        Phys.Update(phys, elapsed)

        -- Choose animation state
        if phys.onGround then
            Anim.SetState(anim, "run")
        else
            Anim.SetState(anim, "jump")
        end
    end

    -- Always update animator (handles death colour too)
    Anim.Update(anim, elapsed)

    -- Reposition frame based on physics posY
    -- posY = 0 means feet on ground surface. We offset from canvas BOTTOMLEFT.
    -- Ground strip is GROUND_HEIGHT tall; add posY above that.
    local yOffset = C.GROUND_HEIGHT + phys.posY
    _char.frame:SetPoint("BOTTOMLEFT", _char.canvas, "BOTTOMLEFT",
                         C.CHAR_START_X, yOffset)
end

-------------------------------------------------------------------------------
-- GetRect
-- Returns the character's bounding rect for collision checks.
---@return table { x, y, w, h }
-------------------------------------------------------------------------------
function Char.GetRect()
    if not _char then return nil end
    return Phys.GetRect(_char.phys, C.CHAR_START_X)
end

-------------------------------------------------------------------------------
-- IsAlive
-------------------------------------------------------------------------------
function Char.IsAlive()
    return _char ~= nil and _char.alive
end

-------------------------------------------------------------------------------
-- Get
-- Returns the raw character instance (for external inspection).
-------------------------------------------------------------------------------
function Char.Get()
    return _char
end

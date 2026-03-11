-------------------------------------------------------------------------------
-- MurlocDash: physics.lua
--
-- Stateless physics helpers.  The character table owns its own state;
-- this module just provides the update math.
-------------------------------------------------------------------------------

MD = MD or {}
MD.Physics = {}

local Phys = MD.Physics
local C    = MD.Const
local U    = MD.Utils

-------------------------------------------------------------------------------
-- Physics state initialiser
-- Returns a fresh physics component to attach to a character.
-------------------------------------------------------------------------------
function Phys.NewState(charDef)
    return {
        -- position (Y = pixels from bottom of canvas, 0 = ground surface)
        posY         = 0,
        -- vertical velocity in pixels/sec. Negative = upward (screen coords).
        velY         = 0,
        -- jump bookkeeping
        onGround     = true,
        jumpCount    = 0,       -- 0=no jumps used, 1=single, 2=double
        maxJumps     = 1,       -- single jump by default; powerup grants double jump
        -- character-specific overrides pulled from charDef
        jumpVelocity = charDef.jumpVelocity or C.JUMP_VELOCITY,
        gravity      = charDef.gravity      or C.GRAVITY,
    }
end

-------------------------------------------------------------------------------
-- Jump
-- Call when the player presses jump input.
-- Returns true if a jump was consumed, false if not allowed.
-------------------------------------------------------------------------------
function Phys.Jump(phys)
    if phys.jumpCount >= phys.maxJumps then
        return false   -- out of jumps
    end

    -- First jump uses full velocity; second jump uses reduced velocity
    local vel = (phys.jumpCount == 0) and phys.jumpVelocity
                                       or C.DOUBLE_JUMP_VEL

    phys.velY      = vel
    phys.onGround  = false
    phys.jumpCount = phys.jumpCount + 1
    return true
end

-------------------------------------------------------------------------------
-- Update
-- Integrate velocity -> position each frame.
-- posY is measured upward from the ground surface (0 = feet on ground).
-- WoW screen coords increase downward, so we handle that in character.lua
-- when we call SetPoint().
-------------------------------------------------------------------------------
---@param phys    table  physics state
---@param elapsed number seconds since last frame
function Phys.Update(phys, elapsed)
    -- Clamp elapsed to avoid huge jumps on lag spikes (cap at 100ms)
    local dt = math.min(elapsed, 0.1)

    if not phys.onGround then
        -- Apply gravity (adds to velY each frame; velY negative = moving up)
        phys.velY = phys.velY + phys.gravity * dt

        -- Clamp to terminal velocity downward (positive = falling)
        phys.velY = math.min(phys.velY, C.MAX_FALL_SPEED)

        -- Integrate position (posY = 0 is ground; positive = airborne)
        -- velY is in screen space (positive=down), so we subtract from posY
        phys.posY = phys.posY - phys.velY * dt

        -- Ground collision
        if phys.posY <= 0 then
            phys.posY      = 0
            phys.velY      = 0
            phys.onGround  = true
            phys.jumpCount = 0
        end
    end
end

-------------------------------------------------------------------------------
-- GetRect
-- Returns the character's world bounding rect for collision.
-- x = fixed horizontal position, y = posY above ground surface.
-------------------------------------------------------------------------------
---@param phys table  physics state
---@param charX number  fixed horizontal world-x of character
---@return table { x, y, w, h }
function Phys.GetRect(phys, charX)
    return {
        x = charX,
        y = phys.posY,                -- 0 = on ground
        w = C.CHAR_WIDTH,
        h = C.CHAR_HEIGHT,
    }
end

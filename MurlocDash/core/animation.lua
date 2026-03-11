-------------------------------------------------------------------------------
-- MurlocDash: animation.lua
--
-- Manages sprite animation state machines.
-- Phase 1/2: uses colored-box placeholders instead of real textures.
-- When real sprites arrive, swap in SetTexCoord() logic per state.
-------------------------------------------------------------------------------

MD = MD or {}
MD.Animation = {}

local Anim = MD.Animation
local C    = MD.Const

-------------------------------------------------------------------------------
-- Placeholder color tables per state (replaces real sprite frames for now)
-- Format: { r, g, b }
-------------------------------------------------------------------------------
local STATE_COLORS = {
    idle  = { r=1.0, g=1.0, b=1.0 },
    run   = { r=0.9, g=0.9, b=0.9 },   -- slight flicker on run frames
    run2  = { r=0.7, g=0.7, b=0.7 },   -- second run frame (darker)
    jump  = { r=1.0, g=1.0, b=0.4 },   -- yellow tint = airborne
    death = { r=1.0, g=0.2, b=0.2 },   -- red tint = dead
}

-------------------------------------------------------------------------------
-- Animator object
-- One per character instance.
-------------------------------------------------------------------------------

---@class Animator
---@field texture      table   WoW Texture region to tint/update
---@field charColor    table   { r, g, b } base tint of this character
---@field state        string  current animation state
---@field frame        number  current frame index within state
---@field timer        number  seconds since last frame advance
---@field interval     number  seconds per frame

--- Create a new Animator bound to a texture region.
---@param texture   table   WoW Texture object
---@param charColor table   { r, g, b } base character colour
---@return Animator
function Anim.New(texture, charColor)
    local self = {
        texture   = texture,
        charColor = charColor,
        state     = "idle",
        frame     = 1,
        timer     = 0,
        interval  = C.ANIM_RUN_INTERVAL,
    }
    return self
end

--- Change animation state. Resets frame counter if state changes.
---@param animator Animator
---@param state    string   "idle" | "run" | "jump" | "death"
function Anim.SetState(animator, state)
    if animator.state == state then return end
    animator.state  = state
    animator.frame  = 1
    animator.timer  = 0
    animator.interval = (state == "jump") and C.ANIM_JUMP_INTERVAL
                                           or C.ANIM_RUN_INTERVAL
    Anim._ApplyFrame(animator)
end

--- Called every OnUpdate. Advances frame timer and applies visual.
---@param animator Animator
---@param elapsed  number   seconds since last frame
function Anim.Update(animator, elapsed)
    if animator.state == "idle" or animator.state == "death" then
        -- Static states: no cycling needed
        Anim._ApplyFrame(animator)
        return
    end

    animator.timer = animator.timer + elapsed
    if animator.timer >= animator.interval then
        animator.timer = animator.timer - animator.interval
        local maxFrames = C.ANIM_FRAMES[animator.state] or 1
        animator.frame  = (animator.frame % maxFrames) + 1
        Anim._ApplyFrame(animator)
    end
end

--- Internal: apply the visual for the current state + frame.
--- PLACEHOLDER: tints the box. Replace with SetTexCoord() for real sprites.
---@param animator Animator
function Anim._ApplyFrame(animator)
    local tex = animator.texture
    local cc  = animator.charColor   -- base character colour
    local sc                          -- state colour modifier

    local state = animator.state
    local frame = animator.frame

    -- Pick state colour
    if state == "run" then
        sc = (frame == 1) and STATE_COLORS.run or STATE_COLORS.run2
    elseif state == "jump" then
        sc = STATE_COLORS.jump
    elseif state == "death" then
        sc = STATE_COLORS.death
    else
        sc = STATE_COLORS.idle
    end

    -- Blend character base colour with state modifier
    local r = cc.r * sc.r
    local g = cc.g * sc.g
    local b = cc.b * sc.b
    tex:SetVertexColor(r, g, b, 1.0)

    -- ── SPRITE INTEGRATION POINT ──────────────────────────────────────────
    -- When real textures are ready, replace the SetVertexColor call above
    -- with something like:
    --
    --   local cols   = 4          -- total columns in the spritesheet
    --   local col    = frameIndex -- 0-based column for this anim frame
    --   local left   = col / cols
    --   local right  = (col + 1) / cols
    --   tex:SetTexCoord(left, right, 0, 1)
    --
    -- And set the texture once at character creation:
    --   tex:SetTexture("Interface\\AddOns\\MurlocDash\\textures\\murloc.tga")
    -- ──────────────────────────────────────────────────────────────────────
end

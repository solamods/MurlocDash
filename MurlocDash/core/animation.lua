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
-- Texture path prefix for character sprites
-------------------------------------------------------------------------------
local TEX_PATH = "Interface\\AddOns\\MurlocDash\\textures\\"

-------------------------------------------------------------------------------
-- Per-state texture lists (frame 1, frame 2, etc.)
-- Characters without real sprites fall back to colour tinting.
-------------------------------------------------------------------------------
local STATE_TEXTURES = {
    murloc = {
        run  = { TEX_PATH .. "murlocrun01", TEX_PATH .. "murlocrun02" },
        idle = { TEX_PATH .. "murlocrun01" },
        jump = { TEX_PATH .. "murlocrun01" },
    },
}

-------------------------------------------------------------------------------
-- Fallback color tables for characters without real sprites
-- Format: { r, g, b }
-------------------------------------------------------------------------------
local STATE_COLORS = {
    idle  = { r=1.0, g=1.0, b=1.0 },
    run   = { r=0.9, g=0.9, b=0.9 },
    run2  = { r=0.7, g=0.7, b=0.7 },
    jump  = { r=1.0, g=1.0, b=0.4 },
    death = { r=1.0, g=0.2, b=0.2 },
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
---@param charKey   string  character key (e.g. "murloc") for sprite lookup
---@return Animator
function Anim.New(texture, charColor, charKey)
    local self = {
        texture   = texture,
        charColor = charColor,
        charKey   = charKey,
        useSprite = STATE_TEXTURES[charKey] ~= nil,
        state     = "idle",
        frame     = 1,
        timer     = 0,
        interval  = C.ANIM_RUN_INTERVAL,
    }
    -- Apply the initial sprite texture if available
    if self.useSprite then
        texture:SetTexture(STATE_TEXTURES[charKey].idle[1])
        texture:SetVertexColor(1, 1, 1, 1)
    end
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
---@param animator Animator
function Anim._ApplyFrame(animator)
    local tex   = animator.texture
    local state = animator.state
    local frame = animator.frame

    -- ── Real sprite path ────────────────────────────────────────────────
    if animator.useSprite then
        local charFrames = STATE_TEXTURES[animator.charKey]
        local stateFrames = charFrames[state] or charFrames.idle
        local idx = ((frame - 1) % #stateFrames) + 1
        tex:SetTexture(stateFrames[idx])

        -- Tint red on death, otherwise neutral
        if state == "death" then
            tex:SetVertexColor(1.0, 0.2, 0.2, 1.0)
        else
            tex:SetVertexColor(1, 1, 1, 1)
        end
        return
    end

    -- ── Fallback: colour-tinted placeholder box ─────────────────────────
    local cc = animator.charColor
    local sc

    if state == "run" then
        sc = (frame == 1) and STATE_COLORS.run or STATE_COLORS.run2
    elseif state == "jump" then
        sc = STATE_COLORS.jump
    elseif state == "death" then
        sc = STATE_COLORS.death
    else
        sc = STATE_COLORS.idle
    end

    tex:SetVertexColor(cc.r * sc.r, cc.g * sc.g, cc.b * sc.b, 1.0)
end

-------------------------------------------------------------------------------
-- MurlocDash: hud.lua
--
-- In-game heads-up display:
--   • Score (top-left)
--   • Level name (top-right)
--   • Character indicator (top-centre, small coloured box)
--   • PAUSED overlay
-------------------------------------------------------------------------------

MD = MD or {}
MD.HUD = {}

local HUD = MD.HUD
local C   = MD.Const

-------------------------------------------------------------------------------
-- Internal widgets
-------------------------------------------------------------------------------
local _w = {}
-- {
--   frame        = container frame (child of canvas)
--   scoreLabel   = FontString
--   levelLabel   = FontString
--   charBox      = Texture (coloured square = character indicator)
--   pauseOverlay = Frame
-- }

-------------------------------------------------------------------------------
-- Init
-- Called once after canvas is created.
---@param canvas table WoW Frame
-------------------------------------------------------------------------------
function HUD.Init(canvas)
    -- Container (same size as canvas, sits above gameplay layers)
    local f = CreateFrame("Frame", nil, canvas)
    f:SetAllPoints(canvas)
    f:SetFrameLevel(canvas:GetFrameLevel() + 10)

    -- Score label (top-left)
    local scoreLbl = f:CreateFontString(nil, "OVERLAY")
    scoreLbl:SetFont("Fonts\\FRIZQT__.TTF", 18, "OUTLINE")
    scoreLbl:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -10)
    scoreLbl:SetText("Score: 0")
    scoreLbl:SetTextColor(1, 1, 1, 1)

    -- Level label (top-right)
    local levelLbl = f:CreateFontString(nil, "OVERLAY")
    levelLbl:SetFont("Fonts\\FRIZQT__.TTF", 14, "OUTLINE")
    levelLbl:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -12)
    levelLbl:SetText("Level 1")
    levelLbl:SetTextColor(1, 1, 0.6, 1)

    -- Character indicator box (top-centre)
    local charBox = f:CreateTexture(nil, "OVERLAY")
    charBox:SetSize(28, 28)
    charBox:SetPoint("TOP", f, "TOP", 0, -8)
    charBox:SetColorTexture(0.4, 0.6, 1.0, 1.0)   -- default Khadgar blue

    -- Character name under box
    local charName = f:CreateFontString(nil, "OVERLAY")
    charName:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
    charName:SetPoint("TOP", charBox, "BOTTOM", 0, -2)
    charName:SetText("Khadgar")
    charName:SetTextColor(1, 1, 1, 0.8)

    -- Double-jump buff countdown (top-centre, below char box)
    local doubleJumpLbl = f:CreateFontString(nil, "OVERLAY")
    doubleJumpLbl:SetFont("Fonts\\FRIZQT__.TTF", 12, "THICKOUTLINE")
    doubleJumpLbl:SetPoint("TOP", charBox, "BOTTOM", 0, -16)
    doubleJumpLbl:SetTextColor(1, 0.85, 0.2, 1)   -- gold
    doubleJumpLbl:Hide()

    -- ── Pause overlay ─────────────────────────────────────────────────────
    local pauseOvr = CreateFrame("Frame", nil, f)
    pauseOvr:SetAllPoints(f)

    local pauseBg = pauseOvr:CreateTexture(nil, "BACKGROUND")
    pauseBg:SetAllPoints(pauseOvr)
    pauseBg:SetColorTexture(0, 0, 0, 0.55)

    local pauseLbl = pauseOvr:CreateFontString(nil, "OVERLAY")
    pauseLbl:SetFont("Fonts\\FRIZQT__.TTF", 36, "OUTLINE")
    pauseLbl:SetPoint("CENTER", pauseOvr, "CENTER", 0, 20)
    pauseLbl:SetText("PAUSED")
    pauseLbl:SetTextColor(1, 1, 0.3, 1)

    local pauseHint = pauseOvr:CreateFontString(nil, "OVERLAY")
    pauseHint:SetFont("Fonts\\FRIZQT__.TTF", 14, "OUTLINE")
    pauseHint:SetPoint("TOP", pauseLbl, "BOTTOM", 0, -8)
    pauseHint:SetText("Press ESC to resume")
    pauseHint:SetTextColor(0.8, 0.8, 0.8, 1)

    pauseOvr:Hide()

    -- Store refs
    _w.frame         = f
    _w.scoreLbl      = scoreLbl
    _w.levelLbl      = levelLbl
    _w.charBox       = charBox
    _w.charName      = charName
    _w.pauseOvr      = pauseOvr
    _w.doubleJumpLbl = doubleJumpLbl

    f:Hide()
    MD.Log("HUD initialised.")
end

-------------------------------------------------------------------------------
-- Show / Hide
-------------------------------------------------------------------------------
function HUD.Show(score, levelIndex, charKey)
    if not _w.frame then return end
    HUD.SetScore(score or 0)
    HUD.SetLevel(levelIndex or 1, C.LEVELS[levelIndex or 1].name)

    if charKey then
        local def = C.CHARACTERS[charKey]
        if def then
            _w.charBox:SetColorTexture(def.color.r, def.color.g, def.color.b, 1)
            _w.charName:SetText(def.name)
        end
    end

    _w.pauseOvr:Hide()
    HUD.HideDoubleJump()
    _w.frame:Show()
end

function HUD.Hide()
    if _w.frame then _w.frame:Hide() end
end

-------------------------------------------------------------------------------
-- Setters
-------------------------------------------------------------------------------
function HUD.SetScore(score)
    if _w.scoreLbl then
        _w.scoreLbl:SetText(string.format("Score: %d", score))
    end
end

function HUD.SetLevel(index, name)
    if _w.levelLbl then
        _w.levelLbl:SetText(string.format("Lv.%d  %s", index, name or ""))
    end
end

function HUD.ShowDoubleJump(timeLeft)
    if _w.doubleJumpLbl then
        _w.doubleJumpLbl:SetText(string.format("2x JUMP  %ds", math.ceil(timeLeft)))
        _w.doubleJumpLbl:Show()
    end
end

function HUD.HideDoubleJump()
    if _w.doubleJumpLbl then _w.doubleJumpLbl:Hide() end
end

function HUD.ShowPause()
    if _w.pauseOvr then _w.pauseOvr:Show() end
end

function HUD.HidePause()
    if _w.pauseOvr then _w.pauseOvr:Hide() end
end

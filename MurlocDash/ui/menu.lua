-------------------------------------------------------------------------------
-- MurlocDash: menu.lua
--
-- All non-gameplay UI panels:
--   • Main Menu (Play, Leaderboard, Close)
--   • Game Over (score, level, personal best, Play Again / Menu)
--   • Leaderboard (top 10 scores from SavedVariables)
--
-- Menus live in their own separate top-level frame (not inside the canvas)
-- so they work even when canvas is hidden.
-------------------------------------------------------------------------------

MD = MD or {}
MD.Menu = {}

local Menu = MD.Menu
local C    = MD.Const
local U    = MD.Utils

-------------------------------------------------------------------------------
-- Shared helpers
-------------------------------------------------------------------------------

local MENU_W = 420
local MENU_H = 340

--- Create a styled menu backdrop frame.
---@param name string  optional global name
---@return table  WoW Frame
local function MakePanel(name)
    local f = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
    f:SetSize(MENU_W, MENU_H)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
    f:SetFrameStrata("DIALOG")
    f:SetBackdrop({
        bgFile   = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile     = true,
        tileSize = 32,
        edgeSize = 32,
        insets   = { left=11, right=12, top=12, bottom=11 },
    })
    f:SetBackdropColor(0.05, 0.05, 0.08, 0.96)
    f:Hide()
    return f
end

--- Create a gold-coloured menu title.
local function MakeTitle(parent, text)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont("Fonts\\FRIZQT__.TTF", 22, "OUTLINE")
    fs:SetPoint("TOP", parent, "TOP", 0, -24)
    fs:SetText(text)
    fs:SetTextColor(1, 0.85, 0.2, 1)
    return fs
end

--- Create a simple styled button.
---@param parent table
---@param label  string
---@param yOff   number  Y offset from centre
---@param onClick function
---@return table  WoW Button
local function MakeButton(parent, label, yOff, onClick)
    local btn = CreateFrame("Button", nil, parent, "GameMenuButtonTemplate")
    btn:SetSize(200, 34)
    btn:SetPoint("CENTER", parent, "CENTER", 0, yOff)
    btn:SetText(label)
    btn:SetScript("OnClick", onClick)
    return btn
end

-------------------------------------------------------------------------------
-- ── MAIN MENU ──────────────────────────────────────────────────────────────
-------------------------------------------------------------------------------
local _main = nil

function Menu._BuildMain()
    local f = MakePanel("MDMainMenu")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop",  f.StopMovingOrSizing)

    MakeTitle(f, "-- Murloc Dash --")

    -- Sub-title / flavour
    local sub = f:CreateFontString(nil, "OVERLAY")
    sub:SetFont("Fonts\\FRIZQT__.TTF", 11, "OUTLINE")
    sub:SetPoint("TOP", f, "TOP", 0, -52)
    sub:SetText("Jump. Survive. Repeat.")
    sub:SetTextColor(0.7, 0.7, 0.7, 1)

    _main = { frame = f }

    MakeButton(f, "> Play", 40, function()
        MD.Log("BUTTON: Play clicked.")
        MD.Game.StartGame("murloc")
    end)
    MakeButton(f, "Leaderboard", -5, function()
        MD.Log("BUTTON: Leaderboard clicked.")
        Menu.ShowLeaderboard()
    end)
    MakeButton(f, "Close", -50, function()
        MD.Log("BUTTON: Close clicked.")
        f:Hide()
    end)

    MD.Log("Main menu built.")
end

function Menu.ShowMain()
    if not _main then Menu._BuildMain() end
    Menu._HideAll()
    _main.frame:Show()
end

function Menu.Hide()
    if _main and _main.frame then _main.frame:Hide() end
end

-- HideAll closes every panel — call this before starting/restarting a game
function Menu.HideAll()
    Menu._HideAll()
end

-------------------------------------------------------------------------------
-- ── GAME OVER ──────────────────────────────────────────────────────────────
-------------------------------------------------------------------------------
local _gameOver = nil

function Menu._BuildGameOver()
    local f = MakePanel("MDGameOver")
    f:SetSize(MENU_W, 300)

    MakeTitle(f, "Mrglglgl!")

    local scoreLbl = f:CreateFontString(nil, "OVERLAY")
    scoreLbl:SetFont("Fonts\\FRIZQT__.TTF", 28, "THICKOUTLINE")
    scoreLbl:SetPoint("CENTER", f, "CENTER", 0, 50)
    scoreLbl:SetText("Score: 0")
    scoreLbl:SetTextColor(1, 0.85, 0.2, 1)

    local levelLbl = f:CreateFontString(nil, "OVERLAY")
    levelLbl:SetFont("Fonts\\FRIZQT__.TTF", 14, "OUTLINE")
    levelLbl:SetPoint("TOP", scoreLbl, "BOTTOM", 0, -6)
    levelLbl:SetText("Reached: Level 1")
    levelLbl:SetTextColor(0.8, 0.8, 0.8, 1)

    local pbLbl = f:CreateFontString(nil, "OVERLAY")
    pbLbl:SetFont("Fonts\\FRIZQT__.TTF", 12, "OUTLINE")
    pbLbl:SetPoint("TOP", levelLbl, "BOTTOM", 0, -4)
    pbLbl:SetText("")
    pbLbl:SetTextColor(0.4, 1.0, 0.4, 1)

    MakeButton(f, "Play Again", 10, function()
        MD.Log("BUTTON: Play Again clicked.")
        MD.Game.StartGame("murloc")
    end)
    MakeButton(f, "Main Menu", -30, function()
        MD.Log("BUTTON: Game Over - Main Menu clicked.")
        MD.Game.ReturnToMenu()
        MD.Menu.ShowMain()
    end)

    _gameOver = {
        frame    = f,
        scoreLbl = scoreLbl,
        levelLbl = levelLbl,
        pbLbl    = pbLbl,
    }
    MD.Log("Game over screen built.")
end

function Menu.ShowGameOver(score, levelIndex)
    if not _gameOver then Menu._BuildGameOver() end
    Menu._HideAll()

    _gameOver.scoreLbl:SetText(string.format("Score: %d", score or 0))
    _gameOver.levelLbl:SetText(string.format("Reached: Level %d — %s",
        levelIndex or 1,
        (C.LEVELS[levelIndex or 1] or {}).name or ""))

    -- Check personal best
    local lb = MurlocDashDB and MurlocDashDB.leaderboard
    local pb = 0
    if lb and lb[1] then pb = lb[1].score end

    if score and score >= pb and score > 0 then
        _gameOver.pbLbl:SetText("★  New Personal Best!  ★")
    else
        _gameOver.pbLbl:SetText(string.format("Personal Best: %d", pb))
    end

    -- Show the canvas too (so they can see the death state)
    -- Game canvas is still visible at this point (character is dead/frozen)
    _gameOver.frame:Show()
end

-------------------------------------------------------------------------------
-- ── LEADERBOARD ────────────────────────────────────────────────────────────
-------------------------------------------------------------------------------
local _lb = nil

function Menu._BuildLeaderboard()
    local f = MakePanel("MDLeaderboard")
    f:SetSize(MENU_W, 380)

    MakeTitle(f, "Top Scores")

    -- Column headers
    local headerY = -54
    local function MakeHeader(text, xOff)
        local fs = f:CreateFontString(nil, "OVERLAY")
        fs:SetFont("Fonts\\FRIZQT__.TTF", 11, "OUTLINE")
        fs:SetPoint("TOPLEFT", f, "TOPLEFT", xOff, headerY)
        fs:SetText(text)
        fs:SetTextColor(1, 0.85, 0.2, 1)
        return fs
    end
    MakeHeader("#",     20)
    MakeHeader("Score", 55)
    MakeHeader("Level", 180)
    MakeHeader("Date",  270)

    -- Separator
    local sep = f:CreateTexture(nil, "ARTWORK")
    sep:SetSize(MENU_W - 40, 1)
    sep:SetPoint("TOPLEFT", f, "TOPLEFT", 20, headerY - 16)
    sep:SetColorTexture(0.5, 0.4, 0.1, 1)

    -- Row labels (pre-created, updated when shown)
    local rows = {}
    for i = 1, 10 do
        local yOff = headerY - 20 - (i - 1) * 22
        local function MakeCell(xOff, width)
            local fs = f:CreateFontString(nil, "OVERLAY")
            fs:SetFont("Fonts\\FRIZQT__.TTF", 11, "OUTLINE")
            fs:SetPoint("TOPLEFT", f, "TOPLEFT", xOff, yOff)
            fs:SetWidth(width)
            fs:SetJustifyH("LEFT")
            fs:SetText("")
            return fs
        end
        rows[i] = {
            rank  = MakeCell(20,  28),
            score = MakeCell(55,  100),
            level = MakeCell(180, 70),
            date  = MakeCell(270, 120),
        }
    end

    MakeButton(f, "< Back", -148, function()
        MD.Log("BUTTON: Leaderboard Back clicked.")
        Menu.ShowMain()
    end)

    _lb = { frame = f, rows = rows }
    MD.Log("Leaderboard built.")
end

function Menu.ShowLeaderboard()
    if not _lb then Menu._BuildLeaderboard() end
    Menu._HideAll()

    -- Populate rows
    local entries = (MurlocDashDB and MurlocDashDB.leaderboard) or {}
    for i = 1, 10 do
        local row = _lb.rows[i]
        local e   = entries[i]
        if e then
            local rankColor = (i == 1) and "|cFFFFD700" or (i == 2) and "|cFFC0C0C0"
                              or (i == 3) and "|cFFCD7F32" or "|cFFFFFFFF"
            row.rank :SetText(rankColor .. i .. "|r")
            row.score:SetText(tostring(e.score))
            row.level:SetText(tostring(e.level or "?"))
            row.date :SetText(e.date or "—")
            for _, cell in pairs(row) do cell:Show() end
        else
            for _, cell in pairs(row) do cell:SetText("") end
        end
    end

    _lb.frame:Show()
end

-------------------------------------------------------------------------------
-- Utility: hide all panels
-------------------------------------------------------------------------------
function Menu._HideAll()
    if _main     and _main.frame     then _main.frame:Hide()     end
    if _gameOver and _gameOver.frame then _gameOver.frame:Hide() end
    if _lb       and _lb.frame       then _lb.frame:Hide()       end
end

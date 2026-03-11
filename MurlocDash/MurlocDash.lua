-------------------------------------------------------------------------------
-- MurlocDash.lua  —  Addon entry point
--
-- Load order (TOC): constants → utils → animation → physics →
--   character → ground → hud → menu → game → (this file)
--
-- Responsibilities:
--   1. ADDON_LOADED  → init SavedVariables, create canvas, init HUD
--   2. Slash commands (/md to open)
-------------------------------------------------------------------------------

local ADDON_NAME = "MurlocDash"
local _initialized = false   -- true only when canvas was created successfully

-------------------------------------------------------------------------------
-- Addon loaded handler
-------------------------------------------------------------------------------
local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("ADDON_LOADED")

initFrame:SetScript("OnEvent", function(_, event, arg1)

    -- ── Step 1: initialise when our addon's files have all been loaded ─────
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then

        local ok, err = pcall(function()

            -- Init SavedVariables
            if type(MurlocDashDB) ~= "table" then
                MurlocDashDB = {}
            end
            -- Use full path MD.Utils — bare 'U' is only a local inside utils.lua
            MD.Utils.ApplyDefaults(MurlocDashDB, MD.Const.DB_DEFAULTS)
            MD.Log("DB initialised.")

            -- Create the game canvas (hidden by default)
            MD.Log("Calling CreateCanvas...")
            local canvas = MD.Game.CreateCanvas()
            MD.Log("CreateCanvas returned:", tostring(canvas))

            if not canvas then
                error("CreateCanvas returned nil - canvas creation failed")
            end

            -- Init HUD inside the canvas (must happen after CreateCanvas)
            MD.Log("Calling HUD.Init...")
            MD.HUD.Init(canvas)
            MD.Log("HUD.Init complete.")
        end)

        if not ok then
            print("|cffff4444[MD] Init FAILED - game will not work:|r", tostring(err))
            MD.Log("!!! ADDON_LOADED ERROR:", tostring(err))
            -- Do NOT return here — the player can still invoke /md manually.
        else
            _initialized = true
            MD.Log(ADDON_NAME .. " initialised successfully. Type /md to open.")
        end
    end

end)

-------------------------------------------------------------------------------
-- Slash commands
-------------------------------------------------------------------------------
SLASH_MURLOCDASH1 = "/md"
SLASH_MURLOCDASH2 = "/murlocdash"

SlashCmdList["MURLOCDASH"] = function(msg)
    msg = strtrim(msg or ""):lower()

    if msg == "" then
        local gameState = MD.Game.GetState()
        if gameState == MD.Game.STATE.PLAYING or gameState == MD.Game.STATE.PAUSED then
            print("|cff88aaff[MD]|r Game in progress. Use ESC to pause.")
            return
        end
        local mainFrame = _G["MDMainMenu"]
        if mainFrame and mainFrame:IsShown() then
            mainFrame:Hide()
        else
            MD.Menu.ShowMain()
        end

    elseif msg == "play" then
        if not _initialized then
            print("|cffff4444[MD]|r Canvas failed to initialise - check errors above.")
            return
        end
        MD.Game.StartGame("murloc")

    elseif msg == "reset" then
        if MurlocDashDB then
            MurlocDashDB.leaderboard = {}
        end
        print("|cff88aaff[MD]|r Leaderboard wiped.")

    elseif msg == "debug" then
        MD.DEBUG = not MD.DEBUG
        print("|cff88aaff[MD]|r Debug logging:", MD.DEBUG and "|cff00ff00ON|r" or "|cffff4444OFF|r")

    else
        print("|cff88aaff[Murloc Dash]|r  Commands:")
        print("  /md           open / close main menu")
        print("  /md play      start game immediately")
        print("  /md reset     wipe leaderboard")
        print("  /md debug     toggle debug output")
    end
end

MD.Log("Entry point loaded.")

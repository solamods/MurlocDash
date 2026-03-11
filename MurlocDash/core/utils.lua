-------------------------------------------------------------------------------
-- MurlocDash: utils.lua
-- Shared utility functions.
-------------------------------------------------------------------------------

MD = MD or {}
MD.Utils = {}

local U = MD.Utils
local C = MD.Const

-------------------------------------------------------------------------------
-- Colour helpers
-------------------------------------------------------------------------------

--- Apply an RGB color table to a texture or frame backdrop.
---@param region table  any WoW region that supports SetVertexColor
---@param col    table  { r, g, b, a? }
function U.SetColor(region, col)
    region:SetVertexColor(col.r, col.g, col.b, col.a or 1.0)
end

--- Lerp between two numbers.
function U.Lerp(a, b, t)
    return a + (b - a) * t
end

--- Clamp a value between lo and hi.
function U.Clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

-------------------------------------------------------------------------------
-- AABB collision
-------------------------------------------------------------------------------

--- Returns true if two axis-aligned rectangles overlap.
--- Each rect: { x, y, w, h } where x,y is the bottom-left corner.
---@param a table
---@param b table
---@param inset number  optional pixel inset on each side (forgiveness margin)
function U.RectsOverlap(a, b, inset)
    inset = inset or 0
    local ax1 = a.x + inset
    local ay1 = a.y + inset
    local ax2 = a.x + a.w - inset
    local ay2 = a.y + a.h - inset

    local bx1 = b.x + inset
    local by1 = b.y + inset
    local bx2 = b.x + b.w - inset
    local by2 = b.y + b.h - inset

    return ax1 < bx2 and ax2 > bx1 and ay1 < by2 and ay2 > by1
end

-------------------------------------------------------------------------------
-- SavedVariables / DB helpers
-------------------------------------------------------------------------------

--- Merge default values into a table (shallow, non-destructive).
function U.ApplyDefaults(target, defaults)
    for k, v in pairs(defaults) do
        if target[k] == nil then
            if type(v) == "table" then
                target[k] = {}
                U.ApplyDefaults(target[k], v)
            else
                target[k] = v
            end
        end
    end
end

--- Insert a score entry into the leaderboard and keep only top 10.
---@param db    table  the SavedVariables DB
---@param entry table  { score, character, level, date }
function U.SubmitScore(db, entry)
    table.insert(db.leaderboard, entry)
    table.sort(db.leaderboard, function(a, b) return a.score > b.score end)
    -- Trim to top 10
    while #db.leaderboard > 10 do
        table.remove(db.leaderboard)
    end
end

--- Return today's date as a simple string "YYYY-MM-DD".
function U.TodayString()
    return date("%Y-%m-%d")
end

-------------------------------------------------------------------------------
-- Frame factory helpers
-------------------------------------------------------------------------------

--- Create a plain coloured box frame as a child of parent.
---@param parent  table  parent WoW frame
---@param w       number width
---@param h       number height
---@param r,g,b   number colour components 0-1
---@param a       number alpha (default 1)
---@return table  texture region
function U.MakeColorBox(parent, w, h, r, g, b, a)
    local tex = parent:CreateTexture(nil, "ARTWORK")
    tex:SetSize(w, h)
    tex:SetColorTexture(r, g, b, a or 1.0)
    return tex
end

--- Create a FontString label centred in parent.
function U.MakeLabel(parent, text, size, layer)
    local fs = parent:CreateFontString(nil, layer or "OVERLAY", "GameFontNormal")
    fs:SetText(text or "")
    fs:SetFont("Fonts\\FRIZQT__.TTF", size or 14, "OUTLINE")
    return fs
end

-------------------------------------------------------------------------------
-- Debug logging (disabled in release)
-------------------------------------------------------------------------------
MD.DEBUG = true   -- set false before shipping

function MD.Log(...)
    if MD.DEBUG then
        print("|cff88aaff[MD]|r", ...)
    end
end

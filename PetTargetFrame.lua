local ADDON = ...

local UNIT = "pettarget"
local UPDATE_INTERVAL = 0.2 -- the game sends no health events for a pet's target
local FLAT = "Interface\\Buttons\\WHITE8X8"
local DEFAULT_GAP = 28 -- leaves room for a row of debuffs above the pet frame

local issecretvalue = issecretvalue or function() return false end

-- Restricted content can hand back "secret" values that addon code may pass to
-- widgets but not inspect. Swap those for a fallback before any comparison.
local function Plain(value, fallback)
    if issecretvalue(value) then return fallback end
    return value
end

---------------------------------------------------------------------------
-- Frame
---------------------------------------------------------------------------
local f = CreateFrame("Button", "PetTargetFrameButton", UIParent, "SecureUnitButtonTemplate")
f:Hide()
f:SetSize(101, 25)
f:SetPoint("CENTER", UIParent, "CENTER", -290, -20)
f:SetFrameStrata("LOW")
f:SetClampedToScreen(true)
f:RegisterForClicks("AnyUp")
f:SetAttribute("unit", UNIT)

local health = CreateFrame("StatusBar", nil, f)
health:SetAllPoints()
health:SetStatusBarTexture(FLAT)

local bg = health:CreateTexture(nil, "BACKGROUND")
bg:SetColorTexture(0.067, 0.067, 0.067, 1)

-- Own layer, so the border and text always sit above the bar
local overlay = CreateFrame("Frame", nil, health)
overlay:SetAllPoints()

local function Edge(p1, p2, horizontal)
    local t = overlay:CreateTexture(nil, "BORDER")
    t:SetColorTexture(0, 0, 0, 1)
    t:SetPoint(p1)
    t:SetPoint(p2)
    if horizontal then PixelUtil.SetHeight(t, 1, 1) else PixelUtil.SetWidth(t, 1, 1) end
end
Edge("TOPLEFT", "TOPRIGHT", true)
Edge("BOTTOMLEFT", "BOTTOMRIGHT", true)
Edge("TOPLEFT", "BOTTOMLEFT", false)
Edge("TOPRIGHT", "BOTTOMRIGHT", false)

local hpText = overlay:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
hpText:SetPoint("RIGHT", -5, 0)
hpText:SetJustifyH("RIGHT")

local nameText = overlay:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
nameText:SetPoint("LEFT", 5, 0)
nameText:SetPoint("RIGHT", hpText, "LEFT", -4, 0)
nameText:SetJustifyH("LEFT")
nameText:SetWordWrap(false)

---------------------------------------------------------------------------
-- Painting
---------------------------------------------------------------------------
local function BarColor()
    local ufColors = EllesmereUI and EllesmereUI._UFColors
    if not Plain(UnitPlayerControlled(UNIT), true) and Plain(UnitIsTapDenied(UNIT), false) then
        return 0.6, 0.6, 0.6
    end
    if Plain(UnitIsPlayer(UNIT), false) then
        local _, class = UnitClass(UNIT)
        class = Plain(class, nil)
        local c = class and (ufColors and ufColors.class[class] or RAID_CLASS_COLORS[class])
        if c then return c.r, c.g, c.b end
    end
    local reaction = Plain(UnitReaction(UNIT, "player"), nil)
    local c = reaction and (ufColors and ufColors.reaction[reaction] or FACTION_BAR_COLORS[reaction])
    if c then return c.r, c.g, c.b end
    return 0.19, 0.81, 0.15
end

local function PaintHealthText()
    if Plain(UnitIsDeadOrGhost(UNIT), false) then
        hpText:SetText(DEAD)
    elseif UnitHealthPercent and CurveConstants then
        hpText:SetFormattedText("%.0f%%", UnitHealthPercent(UNIT, true, CurveConstants.ScaleTo100))
    else
        local cur, max = Plain(UnitHealth(UNIT), nil), Plain(UnitHealthMax(UNIT), nil)
        if cur and max and max > 0 then
            hpText:SetFormattedText("%.0f%%", cur / max * 100)
        else
            hpText:SetText("")
        end
    end
end

local function Paint()
    if not UnitExists(UNIT) then return end
    health:SetMinMaxValues(0, UnitHealthMax(UNIT))
    health:SetValue(UnitHealth(UNIT))
    health:SetStatusBarColor(BarColor())
    nameText:SetText((UnitName(UNIT)))
    PaintHealthText()
end

-- OnUpdate only runs while the frame is shown, so this costs nothing without a target
local elapsed = 0
f:SetScript("OnUpdate", function(_, dt)
    elapsed = elapsed + dt
    if elapsed < UPDATE_INTERVAL then return end
    elapsed = 0
    Paint()
end)
f:SetScript("OnShow", Paint)

f:SetScript("OnEnter", function(self)
    GameTooltip_SetDefaultAnchor(GameTooltip, self)
    GameTooltip:SetUnit(UNIT)
    GameTooltip:Show()
end)
f:SetScript("OnLeave", function() GameTooltip:Hide() end)

---------------------------------------------------------------------------
-- Look and position: copied from EllesmereUI's pet frame when there is one
---------------------------------------------------------------------------
local function Layout()
    if InCombatLockdown() then return end -- redone on PLAYER_REGEN_ENABLED
    local pet = EllesmereUIUnitFrames_Pet
    local width, height, texture = 101, 25, nil
    if pet and pet.Health then
        width, height = pet:GetWidth(), pet.Health:GetHeight()
        local fill = pet.Health:GetStatusBarTexture()
        texture = fill and fill:GetTexture()
    end
    f:SetSize(PetTargetFrameDB.width or width, PetTargetFrameDB.height or height)

    health:SetStatusBarTexture(texture or FLAT)
    local fill = health:GetStatusBarTexture()
    fill:SetAlpha(0.9)
    bg:ClearAllPoints()
    bg:SetPoint("TOPLEFT", fill, "TOPRIGHT")
    bg:SetPoint("BOTTOMRIGHT", health, "BOTTOMRIGHT")

    if EllesmereUI and EllesmereUI.ApplyModuleFontFamily and EllesmereUI.GetFontPath then
        local size = 12
        if pet and pet.NameText then
            local _, petSize = pet.NameText:GetFont()
            if petSize and petSize > 0 then size = petSize end
        end
        local path = EllesmereUI.GetFontPath("unitFrames")
        EllesmereUI.ApplyModuleFontFamily(nameText, path, size, "unitFrames")
        EllesmereUI.ApplyModuleFontFamily(hpText, path, size, "unitFrames")
    end

    f:ClearAllPoints()
    if PetTargetFrameDB.x then
        f:SetPoint("CENTER", UIParent, "CENTER", PetTargetFrameDB.x, PetTargetFrameDB.y)
    elseif pet then
        f:SetPoint("BOTTOM", pet, "TOP", 0, DEFAULT_GAP)
    else
        f:SetPoint("CENTER", UIParent, "CENTER", -290, -20)
    end
end

---------------------------------------------------------------------------
-- Mover: a plain frame, because the real one is protected and is hidden
-- whenever the pet has no target
---------------------------------------------------------------------------
local mover = CreateFrame("Frame", nil, UIParent)
mover:Hide()
mover:SetFrameStrata("HIGH")
mover:SetClampedToScreen(true)
mover:SetMovable(true)
mover:EnableMouse(true)
mover:RegisterForDrag("LeftButton")

local moverBg = mover:CreateTexture(nil, "BACKGROUND")
moverBg:SetAllPoints()
moverBg:SetColorTexture(0.05, 0.82, 0.62, 0.6)

local moverText = mover:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
moverText:SetPoint("CENTER")
moverText:SetText("Pet Target")

local function ShowMover()
    local x, y = f:GetCenter()
    local ux, uy = UIParent:GetCenter()
    if not x then return end
    mover:SetSize(f:GetSize())
    mover:ClearAllPoints()
    mover:SetPoint("CENTER", UIParent, "CENTER", x - ux, y - uy)
    mover:Show()
end

local dragging
local function StopDrag()
    if not dragging then return end
    dragging = false
    mover:StopMovingOrSizing()
    local x, y = mover:GetCenter()
    local ux, uy = UIParent:GetCenter()
    PetTargetFrameDB.x, PetTargetFrameDB.y = x - ux, y - uy
    Layout()
end

mover:SetScript("OnDragStart", function(self)
    dragging = true
    self:StartMoving()
end)
mover:SetScript("OnDragStop", StopDrag)

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterUnitEvent("UNIT_TARGET", "pet")
events:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" then
        if name ~= ADDON then return end
        self:UnregisterEvent("ADDON_LOADED")
        PetTargetFrameDB = PetTargetFrameDB or {}
        if EllesmereUI and EllesmereUI.SetLeftClickTarget and EllesmereUI.AttachSecureUnitMenu then
            EllesmereUI.SetLeftClickTarget(f)
            EllesmereUI.AttachSecureUnitMenu(f)
        else
            f:SetAttribute("*type1", "target")
            f:SetAttribute("*type2", "togglemenu")
        end
        if not PetTargetFrameDB.disabled then RegisterUnitWatch(f) end
    elseif event == "PLAYER_ENTERING_WORLD" then
        Layout()
        C_Timer.After(1, Layout) -- once EllesmereUI has finished placing its frames
    elseif event == "PLAYER_REGEN_ENABLED" then
        Layout()
    elseif event == "PLAYER_REGEN_DISABLED" then
        StopDrag() -- this event fires just before frames become locked
        mover:Hide()
    elseif event == "UNIT_TARGET" then
        if f:IsShown() then Paint() end
    end
end)

---------------------------------------------------------------------------
-- Commands
---------------------------------------------------------------------------
local function Say(text) print("|cff0cd29fPetTargetFrame:|r " .. text) end

SLASH_PETTARGETFRAME1 = "/ptf"
SLASH_PETTARGETFRAME2 = "/pettargetframe"
SlashCmdList.PETTARGETFRAME = function(msg)
    msg = strlower(strtrim(msg or ""))
    if InCombatLockdown() then
        Say("can't be changed in combat")
        return
    end
    local w, h = msg:match("^size%s+(%d+)%s+(%d+)$")
    if msg == "unlock" then
        ShowMover()
        Say("drag the green box, then type /ptf lock")
    elseif msg == "lock" then
        mover:Hide()
        Say("locked")
    elseif w then
        PetTargetFrameDB.width = Clamp(tonumber(w), 40, 500)
        PetTargetFrameDB.height = Clamp(tonumber(h), 8, 100)
        Layout()
        if mover:IsShown() then ShowMover() end
        Say("size set to " .. PetTargetFrameDB.width .. " x " .. PetTargetFrameDB.height)
    elseif msg == "reset" then
        PetTargetFrameDB.x, PetTargetFrameDB.y = nil, nil
        PetTargetFrameDB.width, PetTargetFrameDB.height = nil, nil
        Layout()
        if mover:IsShown() then ShowMover() end
        Say("position and size reset")
    elseif msg == "off" then
        PetTargetFrameDB.disabled = true
        UnregisterUnitWatch(f)
        f:Hide()
        mover:Hide()
        Say("off")
    elseif msg == "on" then
        PetTargetFrameDB.disabled = nil
        RegisterUnitWatch(f)
        Say("on")
    else
        Say("/ptf unlock | lock | size <width> <height> | reset | on | off")
    end
end

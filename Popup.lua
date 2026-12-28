-- The list of players who reached level 60: one row each, the oldest on top
local _, ns = ...
local L = ns.L

local MAX_ROWS = 5
local ROW_HEIGHT = 27
local HEADER_HEIGHT = 27
local FRAME_HEIGHT = 60
local NAME_WIDTH = 136

-- Holds the place on screen. Its height never changes, or an anchor at its
-- center would shift the rows each time a player comes or goes.
local dragFrame = CreateFrame("Frame", "HardcoreCongratsDragFrame", UIParent)
dragFrame:SetMovable(true)
dragFrame:SetClampedToScreen(true)
dragFrame:SetFrameStrata("HIGH")
dragFrame:Hide()

local box = CreateFrame("Frame", nil, dragFrame, "BackdropTemplate")
box:SetPoint("TOPLEFT")
box:SetPoint("TOPRIGHT")
box:EnableMouse(true)
box:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 16,
    insets = {left = 4, right = 4, top = 4, bottom = 4}
})
box:SetBackdropColor(0.06, 0.055, 0.055, 0.92)
box:SetBackdropBorderColor(0.75, 0.63, 0.35)

local shield = box:CreateTexture(nil, "ARTWORK")
shield:SetTexture("Interface\\AchievementFrame\\UI-Achievement-Shields")
shield:SetTexCoord(0, 0.5, 0.5, 1)
shield:SetSize(43.5, 43.5)
shield:SetPoint("CENTER", box, "TOPLEFT", 11, -10)
local level = box:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
level:SetPoint("CENTER", shield, 0, 1)
level:SetText("60")

local title = box:CreateFontString(nil, "ARTWORK", "GameFontNormal")
title:SetPoint("TOPLEFT", 34, -9)
title:SetText(L["Level 60"])

local playerCount = box:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
playerCount:SetPoint("TOPRIGHT", -11, -10)

-- Shown until the first click
local hint = box:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
hint:SetPoint("BOTTOM", 0, 8)
hint:SetText(L["Shift + drag instruction"])

local isMoving = false
local movedBy -- the part of the list that Shift + press caught, until its click

local function stopMoving()
    if not isMoving then return end
    isMoving = false
    dragFrame:StopMovingOrSizing()
    local point, _, relativePoint, xOfs, yOfs = dragFrame:GetPoint()
    HardcoreCongratsDB.dragFramePosition = {point, relativePoint, xOfs, yOfs}
end

-- Shift + press on any part moves the list. Noted at the press, because Shift
-- is often released before the mouse.
local function makeMovable(part)
    part:HookScript("OnMouseDown", function(self, mouseButton)
        if isMoving then return end -- the other mouse button, during a move
        movedBy = mouseButton == "LeftButton" and IsShiftKeyDown() and self or nil
        if movedBy then
            isMoving = true
            dragFrame:StartMoving()
        end
    end)
    part:HookScript("OnMouseUp", stopMoving)
    part:HookScript("OnHide", function(self) -- the wait can end during a move
        if self == movedBy then stopMoving() end
    end)
end
makeMovable(box)

local function onClick(part, mouseButton)
    if part == movedBy then -- this click only ends a move
        stopMoving()
        if mouseButton == "LeftButton" then movedBy = nil end
        return
    end

    local row = part:GetParent()
    if not row.player then return end -- a /click macro while nobody waits
    if part == row.cross or mouseButton == "RightButton" or
        IsControlKeyDown() or IsAltKeyDown() then
        ns.skip(row.player)
    else
        ns.congratulate(row.player)
    end
end

local function showTooltip(part)
    local row = part:GetParent()
    GameTooltip:SetOwner(part, "ANCHOR_NONE")
    -- Beside the list, where it hides no row, on the side with the most room
    if box:GetCenter() > UIParent:GetCenter() then
        GameTooltip:SetPoint("TOPRIGHT", box, "TOPLEFT", -14, 0)
    else
        GameTooltip:SetPoint("TOPLEFT", box, "TOPRIGHT", 4, 0)
    end

    if part == row.cross then
        GameTooltip:SetText(L["Skip"], 1, 1, 1)
    else
        GameTooltip:SetText(L["Congratulate player"]:format(row.player.name), 1, 1, 1)
        local message, isRandom = ns.getCongratsMessage(row.player.name)
        local toGuild = ns.goesToGuild(row.player)
        local action
        if HardcoreCongratsDB.messageType == ns.messageTypeEnum.WHISPER then
            action = L[toGuild and "Opens the guild chat" or "Opens the whisper"]
        elseif isRandom then
            action = L[toGuild and "Writes to the guild at random" or "Whispers at random"]
        else
            action = L[toGuild and "Writes to the guild" or "Whispers"]:format(message or "")
        end
        GameTooltip:AddLine(action, nil, nil, nil, true)
        GameTooltip:AddLine(L["Right-click instruction"], 0.6, 0.6, 0.6)
        GameTooltip:AddLine(L["Shift + drag instruction"], 0.6, 0.6, 0.6)
    end
    GameTooltip:Show()
end

local function hideTooltip(part)
    if GameTooltip:IsOwned(part) then GameTooltip:Hide() end
end

local rows = {}
for i = 1, MAX_ROWS do
    local row = CreateFrame("Frame", nil, box)
    rows[i] = row
    local y = -HEADER_HEIGHT - ROW_HEIGHT * (i - 1)
    row:SetPoint("TOPLEFT", 6, y)
    row:SetPoint("TOPRIGHT", -6, y)
    row:SetHeight(ROW_HEIGHT - 2)

    local strip = row:CreateTexture(nil, "BACKGROUND")
    strip:SetAllPoints()
    strip:SetColorTexture(1, 1, 1, 0.05)

    row.name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    row.name:SetPoint("LEFT", 6, 0)
    row.name:SetWidth(NAME_WIDTH)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)

    -- The time left before the player goes
    row.time = CreateFrame("StatusBar", nil, row)
    row.time:SetPoint("BOTTOMLEFT")
    row.time:SetPoint("BOTTOMRIGHT")
    row.time:SetHeight(2)
    row.time:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    row.time:SetStatusBarColor(1, 0.77, 0.16)

    row.button = CreateFrame("Button", i == 1 and "HardcoreCongratsButton" or nil,
                             row, "UIPanelButtonTemplate")
    row.button:SetPoint("TOPRIGHT", -26, -1)
    row.button:SetHeight(21)
    row.button:SetText(L["Congratulate"])

    -- The drawing only fills the middle of its file
    row.cross = CreateFrame("Button", nil, row)
    row.cross:SetPoint("CENTER", row, "TOPRIGHT", -13.5, -11.5)
    row.cross:SetSize(27, 27)
    row.cross:SetHitRectInsets(4, 4, 4, 4)
    row.cross:SetNormalTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
    row.cross:SetPushedTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
    row.cross:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight", "ADD")

    for _, part in ipairs({row.button, row.cross}) do
        part:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        part:SetScript("OnClick", onClick)
        part:SetScript("OnEnter", showTooltip)
        part:SetScript("OnLeave", hideTooltip)
        part:HookScript("OnHide", hideTooltip)
        makeMovable(part)
    end
end

box:SetScript("OnUpdate", function()
    for _, row in ipairs(rows) do
        if row.player then row.time:SetValue(row.player.expires - GetTime()) end
    end
end)

-- Also at each opening: the game itself saves the place and the size of a
-- frame moved by hand, and gives them back at login (150 wide up to 2.3)
function ns.restorePosition()
    local point, relativePoint, xOfs, yOfs = unpack(HardcoreCongratsDB.dragFramePosition)
    dragFrame:ClearAllPoints()
    dragFrame:SetPoint(point, UIParent, relativePoint, xOfs, yOfs)

    local buttonWidth = math.max(84, rows[1].button:GetTextWidth() + 26)
    for _, row in ipairs(rows) do row.button:SetWidth(buttonWidth) end
    dragFrame:SetSize(NAME_WIDTH + 48 + buttonWidth, FRAME_HEIGHT)
end

-- Runs each time a player comes or goes
function ns.updatePopup()
    local players = ns.pendingPlayers
    for i, row in ipairs(rows) do
        local player = players[i]
        row.player = player
        row:SetShown(player ~= nil)
        if player then
            row.name:SetFontObject("GameFontHighlight")
            row.name:SetText(player.name)
            if row.name:GetUnboundedStringWidth() > NAME_WIDTH then
                row.name:SetFontObject("GameFontHighlightSmall")
            end
            row.time:SetMinMaxValues(0, HardcoreCongratsDB.memoryDuration)
            -- The player under the mouse may have changed
            if GameTooltip:IsOwned(row.button) then showTooltip(row.button) end
        end
    end
    playerCount:SetText(#players > 1 and L["Player count"]:format(#players) or "")
    hint:SetShown(HardcoreCongratsDB.instructionShown)

    local height = HEADER_HEIGHT + ROW_HEIGHT * math.min(#players, MAX_ROWS) + 6
    if HardcoreCongratsDB.instructionShown then height = height + 16 end
    box:SetHeight(height)
    -- What sticks out of dragFrame, the shield and the rows, stays on screen too
    dragFrame:SetClampRectInsets(-11, 0, 13, FRAME_HEIGHT - height)

    if #players > 0 and not dragFrame:IsShown() then ns.restorePosition() end
    dragFrame:SetShown(#players > 0)
end

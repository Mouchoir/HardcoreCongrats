-- The page of the addon in the options of the game
local _, ns = ...
local L = ns.L

local WIDTH = 597 -- of the rows, whose left edge is that of the labels
local CONTROLS = 231 -- where the controls start in a row

local page = CreateFrame("Frame", "HardcoreCongratsConfigPanel")
page:Hide() -- or the first opening would not fire OnShow
local category = Settings.RegisterCanvasLayoutCategory(page, "Hardcore Congrats")
Settings.RegisterAddOnCategory(category)

local title = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightHuge")
title:SetPoint("TOPLEFT", 7, -20)
title:SetText("Hardcore Congrats")

local defaultsButton = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
defaultsButton:SetPoint("TOPRIGHT", -36, -16)
defaultsButton:SetSize(96, 22)
defaultsButton:SetText(SETTINGS_DEFAULTS)
defaultsButton:SetScript("OnClick", function()
    StaticPopup_ShowGenericConfirmation(L["Reset confirmation"], ns.resetSettingsToDefault)
end)

local divider = page:CreateTexture(nil, "ARTWORK")
divider:SetAtlas("Options_HorizontalDivider", true)
divider:SetPoint("TOP", 0, -50)

local scroll = CreateFrame("ScrollFrame", nil, page)
scroll:SetPoint("TOPLEFT", 0, -51)
scroll:SetPoint("BOTTOMRIGHT", -26, 4)
local scrollBar = CreateFrame("EventFrame", nil, page, "MinimalScrollBar")
scrollBar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 6, -8)
scrollBar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 6, 8)
scrollBar:SetHideIfUnscrollable(true)
ScrollUtil.InitScrollFrameWithScrollBar(scroll, scrollBar)
local content = CreateFrame("Frame", nil, scroll)
content:SetSize(WIDTH + 37, 1) -- the scroll range follows what is inside
scroll:SetScrollChild(content)

-- Each row hangs under the one before, so a row that grows pushes the others
local lastRow
local function addRow(height)
    local row = CreateFrame("Frame", nil, content)
    row:SetSize(WIDTH, height)
    if lastRow then
        row:SetPoint("TOPLEFT", lastRow, "BOTTOMLEFT")
    else
        row:SetPoint("TOPLEFT", 37, 0)
    end
    lastRow = row
    return row
end

local function addSection(text)
    local label = addRow(46):CreateFontString(nil, "ARTWORK", "GameFontHighlightLarge")
    label:SetPoint("TOPLEFT", -30, -16)
    label:SetText(text)
end

local function addOption(text, height)
    local row = addRow(height)
    local label = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    label:SetPoint("LEFT")
    label:SetText(text)
    return row
end

local function addHelp(text, left, height)
    local label = addRow(height):CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    label:SetPoint("TOPLEFT", left, -2)
    label:SetWidth(WIDTH - left)
    label:SetJustifyH("LEFT")
    label:SetTextColor(0.67, 0.67, 0.67)
    label:SetText(text)
end

-- A text set while its box is hidden stays invisible, even once set again: fill
-- it when it shows, then move the cursor, or a long text would show its end.
local function fill(editBox, text)
    editBox:SetText(text)
    editBox:SetCursorPosition(0)
end

-- What the congratulate button sends
addSection(L["Messages"])
addHelp(L["Messages help"], 0, 20)
ns.fillMessageList(addRow(1)) -- sets the height of this row

addSection(L["On screen"])

-- From 1 to 120 seconds. Up to 2.3 it could be 300: that still shows beside the
-- slider, and stays until the slider moves.
local slider = MinimalSliderWithSteppersMixin
local duration = CreateFrame("Frame", nil, addOption(L["Remember"], 38),
                             "MinimalSliderWithSteppersTemplate")
duration:SetPoint("LEFT", CONTROLS - 4, 0)
duration:SetScript("OnShow", function(self)
    self:Init(HardcoreCongratsDB.memoryDuration, 1, 120, 119, {
        [slider.Label.Right] = function(seconds) return D_SECONDS:format(seconds) end
    })
end)
duration:RegisterCallback(slider.Event.OnValueChanged, function(_, seconds)
    HardcoreCongratsDB.memoryDuration = seconds
end, duration)

local combat = CreateFrame("CheckButton", nil, addOption(L["Wait for the end of combat"], 30),
                           "SettingsCheckboxTemplate")
combat:SetPoint("LEFT", CONTROLS, 0)
combat:SetScript("OnShow", function(self)
    self:SetChecked(HardcoreCongratsDB.waitForCombatEnd)
end)
combat:SetScript("OnClick", function(self)
    HardcoreCongratsDB.waitForCombatEnd = self:GetChecked()
end)

local example = CreateFrame("Button", nil, addOption(L["Preview"], 28), "UIPanelButtonTemplate")
example:SetPoint("LEFT", CONTROLS, 0)
example:SetSize(240, 24) -- as wide as the slider
example:SetText(L["Show an example"])
example:SetScript("OnClick", ns.addTestPlayer)
addHelp(L["Preview help"], CONTROLS, 24)

-- To copy, for those who translate the addon
local serverMessage = CreateFrame("EditBox", "HardcoreCongratsLocaleOutput",
                                  addOption(L["Event server message"], 26), "InputBoxTemplate")
serverMessage:SetPoint("LEFT", CONTROLS + 6, 0)
serverMessage:SetSize(WIDTH - CONTROLS - 6, 20)
serverMessage:SetFontObject("GameFontHighlight") -- not the font of the chat
serverMessage:SetAutoFocus(false)
local function fillServerMessage() fill(serverMessage, HardcoreCongratsDB.serverMessage) end
serverMessage:SetScript("OnShow", fillServerMessage)
serverMessage:SetScript("OnTextChanged", function(_, userInput)
    if userInput then fillServerMessage() end -- read only
end)
addHelp(L["Localization Note"]:format(GetLocale()), CONTROLS, 24)

function ns.showServerMessage()
    if page:IsVisible() then fillServerMessage() end
end

-- The list, and so the example, shows above this window while it is open
page:SetScript("OnShow", function() HardcoreCongratsDragFrame:SetFrameStrata("DIALOG") end)
page:SetScript("OnHide", function() HardcoreCongratsDragFrame:SetFrameStrata("HIGH") end)

-- Each row fills itself when it shows
function ns.refreshOptions()
    if page:IsVisible() then
        page:Hide()
        page:Show()
    end
end

function ns.openOptions()
    if InCombatLockdown() then -- the game would raise an error
        DEFAULT_CHAT_FRAME:AddMessage(ERR_NOT_IN_COMBAT)
        return
    end
    Settings.OpenToCategory(category:GetID())
end

local _, ns = ...
local L = ns.L

-- The messages to choose from: HardcoreCongratsDB.messages, a list of
-- {text = "GG!", on = true}. One of the ticked ones is drawn for each player.
-- With none ticked, the button opens a whisper instead: messageType is WHISPER.

-- Up to 2.3 the settings held a single choice: one preset, any preset, one
-- custom message, or an open whisper. What was sent stays ticked.
local function importMessages()
    local db, types = HardcoreCongratsDB, ns.messageTypeEnum
    local hasCustom = db.customMessage:find("%S") and
                          db.customMessage ~= L["Custom message"]
    local isRandom = db.messageType == types.RANDOM
    local isCustom = db.messageType == types.CUSTOM and hasCustom
    local isSelected = not isRandom and not isCustom

    local messages = {}
    local function add(text, on)
        table.insert(messages, {text = text, on = on})
    end
    for _, text in ipairs(ns.congratsMessages) do
        add(text, isRandom or isSelected and text == db.selectedMessage)
    end
    -- The presets could be changed in the code, the README said how
    if not tContains(ns.congratsMessages, db.selectedMessage) then
        add(db.selectedMessage, isSelected)
    end
    if hasCustom then add(db.customMessage, isCustom) end
    return messages
end

-- Made on first use, after an update or a reset
local function allMessages()
    local db = HardcoreCongratsDB
    db.messages = db.messages or importMessages()
    return db.messages
end

local function isBlank(text) return not text:find("%S") end

local function anyTicked()
    for _, message in ipairs(allMessages()) do
        if message.on then return true end
    end
    return false
end

local function isWhisper()
    return HardcoreCongratsDB.messageType == ns.messageTypeEnum.WHISPER
end

local function setWhisper(on)
    local types = ns.messageTypeEnum
    HardcoreCongratsDB.messageType = on and types.WHISPER or types.RANDOM
end

-- Blank messages go
local function tidy()
    local messages = allMessages()
    for i = #messages, 1, -1 do
        if isBlank(messages[i].text) then table.remove(messages, i) end
    end
    if not anyTicked() then setWhisper(true) end
end

-- <name> is the player to congratulate, <me> the character who writes. Braces
-- work too, but the font of the game makes them look like brackets.
local function fillNames(text, name)
    local names = {name = name, me = GetUnitName("player", true)}
    return (text:gsub("[<{](%a+)[>}]",
                      function(word) return names[word:lower()] end))
end

-- The message for this player, then true when it was drawn among several.
-- nil when none is ticked, or while the only ticked one is being rewritten.
function ns.getCongratsMessage(name)
    local texts = {}
    for _, message in ipairs(allMessages()) do
        if message.on and not isBlank(message.text) then
            table.insert(texts, message.text)
        end
    end
    if #texts > 0 then
        return fillNames(texts[math.random(#texts)], name), #texts > 1
    end
end

-- The list on the options page: a row for each message, then the footer with the
-- field for a new one and the options on how it is sent
local ROW_HEIGHT = 26
local FOOTER_HEIGHT = 106
local TEXT_LEFT = 38 -- where the texts start, after the checkboxes
local list, footer, whisperCheck, guildCheck
local rows = {}
local fill

local function tick(message, on)
    if isWhisper() then -- shown unticked: only the message just clicked counts
        for _, other in ipairs(allMessages()) do other.on = false end
    end
    message.on = on
    setWhisper(not anyTicked())
    fill()
end

local function createBox(parent, width)
    local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    box:SetSize(width, 20)
    box:SetFontObject("GameFontHighlight")
    box:SetAutoFocus(false)
    box:SetMaxBytes(255) -- the limit of a whisper
    return box
end

-- In game, a row made during a click showed its checkbox, but nothing of what
-- hung on its right side. So all is placed from the left, and fill() makes each
-- row before it is needed.
local function createRow(i)
    local width = list:GetWidth()
    local row = CreateFrame("Frame", nil, list)
    row:SetSize(width, ROW_HEIGHT)
    row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_HEIGHT)

    local check = CreateFrame("CheckButton", nil, row,
                              "SettingsCheckboxTemplate")
    check:SetPoint("LEFT")
    check:SetScript("OnClick", function(self)
        tick(row.message, self:GetChecked())
    end)

    local cross = CreateFrame("Button", nil, row)
    cross:SetSize(20, 20)
    cross:SetPoint("LEFT", width - 20, 0)
    cross:SetAlpha(0.45)
    cross:SetNormalTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
    cross:SetPushedTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
    for _, texture in ipairs({
        cross:GetNormalTexture(), cross:GetPushedTexture()
    }) do
        texture:ClearAllPoints()
        texture:SetPoint("CENTER")
        texture:SetSize(27, 27) -- the cross only fills the middle of the file
    end
    cross:SetScript("OnClick", function()
        tDeleteItem(allMessages(), row.message)
        tidy()
        fill()
    end)

    local box = createBox(row, width - TEXT_LEFT - 25)
    box:SetPoint("LEFT", TEXT_LEFT, 0)

    -- The borders only show while typing, and around a text left empty
    local function showBorders(isShown)
        for _, border in ipairs({box.Left, box.Middle, box.Right}) do
            border:SetShown(isShown)
        end
    end
    box:HookScript("OnEditFocusGained", function() showBorders(true) end)
    box:HookScript("OnEditFocusLost", function(self)
        showBorders(isBlank(self:GetText()))
        self:SetCursorPosition(0)
    end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

    -- Anywhere on the row: it lights up, with a preview of the message
    local function onEnter()
        cross:SetAlpha(0.95)
        check.tooltipText = L["Message preview"]:format(
                                fillNames(row.message.text, "Thrall"))
        check:OnEnter()
    end
    local function onLeave()
        cross:SetAlpha(0.45)
        check:OnLeave()
    end
    for _, part in ipairs({check, box, cross}) do
        part:SetScript("OnEnter", onEnter)
        part:SetScript("OnLeave", onLeave)
    end

    box:SetScript("OnTextChanged", function(self, userInput)
        if not userInput then return end
        row.message.text = self:GetText()
        if self:IsMouseOver() then onEnter() end
    end)

    row.check, row.box, row.showBorders = check, box, showBorders
    return row
end

local function createOption(text, bottom)
    local width = list:GetWidth()
    local row = CreateFrame("Frame", nil, footer)
    row:SetSize(width, ROW_HEIGHT)
    row:SetPoint("BOTTOMLEFT", 0, bottom)
    local label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    label:SetPoint("LEFT", TEXT_LEFT, 0)
    label:SetText(text)
    local check = CreateFrame("CheckButton", nil, row,
                              "SettingsCheckboxTemplate")
    check:SetPoint("LEFT")
    check:SetHitRectInsets(0, 30 - width, 0, 0) -- the whole row
    return check
end

local function createFooter()
    local width = list:GetWidth()
    footer = CreateFrame("Frame", nil, list)
    footer:SetSize(width, FOOTER_HEIGHT)

    local addButton = CreateFrame("Button", nil, footer,
                                  "UIPanelButtonTemplate")
    addButton:SetTextToFit(L["Add a message"])
    local newBox = createBox(footer,
                             width - TEXT_LEFT - 8 - addButton:GetWidth())
    newBox:SetPoint("TOPLEFT", TEXT_LEFT, -9)
    addButton:SetPoint("LEFT", newBox, "RIGHT", 8, 0)

    local function addMessage()
        local message = {text = newBox:GetText()}
        if isBlank(message.text) then
            newBox:SetFocus() -- this is where to type
            return
        end
        newBox:SetText("")
        newBox:ClearFocus()
        table.insert(allMessages(), message)
        tick(message, true)
    end
    addButton:SetScript("OnClick", addMessage)
    newBox:SetScript("OnEnterPressed", addMessage)

    local help = footer:CreateFontString(nil, "ARTWORK",
                                         "GameFontHighlightSmall")
    help:SetPoint("TOPLEFT", newBox, "BOTTOMLEFT", 0, -6)
    help:SetTextColor(0.67, 0.67, 0.67)
    help:SetText((L["Message names"]:gsub("<%a+>", "|cff78c8ff%0|r")))

    whisperCheck = createOption(L["Open whisper"], ROW_HEIGHT)
    whisperCheck:SetScript("OnClick", function(self)
        local first = allMessages()[1]
        if self:GetChecked() or not first then
            setWhisper(true)
        else -- the ticks come back as they were
            if not anyTicked() then first.on = true end
            setWhisper(false)
        end
        fill()
    end)

    guildCheck = createOption(L["Guild chat"], 0) -- see Guild.lua
    guildCheck:SetScript("OnClick", function(self)
        HardcoreCongratsDB.guildChat = self:GetChecked()
    end)
end

function fill()
    local messages = allMessages()
    for i = 1, #messages + 1 do rows[i] = rows[i] or createRow(i) end
    for i, row in ipairs(rows) do
        local message = messages[i]
        row.message = message
        row:SetShown(message ~= nil)
        if message then
            row.check:SetChecked(message.on and not isWhisper())
            row.box:ClearFocus() -- the row may have changed message
            row.box:SetText(message.text)
            row.box:SetCursorPosition(0)
            row.showBorders(isBlank(message.text))
        end
    end
    whisperCheck:SetChecked(isWhisper())
    guildCheck:SetChecked(HardcoreCongratsDB.guildChat)

    local height = #messages * ROW_HEIGHT
    footer:SetPoint("TOPLEFT", 0, -height)
    list:SetHeight(height + FOOTER_HEIGHT)
end

-- The options page calls it once, with a frame of its own whose height the list
-- sets. Filled each time it shows: a box filled before that stays blank.
function ns.fillMessageList(frame)
    frame:HookScript("OnShow", function()
        if not list then
            list = frame
            createFooter()
        end
        tidy() -- a reload with the page open leaves its blank message
        fill()
    end)
    frame:HookScript("OnHide", tidy)
end

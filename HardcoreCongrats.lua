local addonName = ...

-- List of congratulatory messages
local congratsMessages = {
    "GG!", "Well done!", "Yeah you're 60! o7", "w00t <3",
    "Another hero survived ;-)"
}

-- Localization accessor: returns the table for the active locale, falling back
-- to enUS so an unsupported client language never crashes the addon.
local function L()
    HardcoreCongratsLocalization = HardcoreCongratsLocalization or {}
    return HardcoreCongratsLocalization[GetLocale()] or
               HardcoreCongratsLocalization["enUS"] or {}
end

-- The level 60 announcement in the game's own words, whatever its language.
-- alert stands in on a client without it (Forever up to 1.60.1)
local announcement = BROADCAST_LEVELUP or L().alert
-- Korean puts two particles after the name, |1A;B;, and shows only one of them
local namePatterns = {}
for i, particle in ipairs({"%0", "%1", "%2"}) do
    local text = announcement:gsub("|1(.-);(.-);", particle):format("\1", 60)
    namePatterns[i] = text:gsub("%p", "%%%0"):gsub("\1", "(.-)")
end

-- The player named in a level 60 announcement, nil for any other message
local function findPlayer(msg)
    for _, pattern in ipairs(namePatterns) do
        local name = msg:match(pattern)
        if name and name ~= "" then return name end
    end
end

local messageTypeEnum = {}
messageTypeEnum.SELECTED = 1
messageTypeEnum.RANDOM = 2
messageTypeEnum.CUSTOM = 3
messageTypeEnum.WHISPER = 4

local function resetDB()
    HardcoreCongratsDB = {
        selectedMessage = congratsMessages[1],
        customMessage = L()["Custom message"] or
            "Type your custom message here",
        messageType = messageTypeEnum.SELECTED,
        serverMessage = L()["Awaiting for someone to reach level 60..."] or
            "Awaiting for someone to reach level 60...",
        memoryDuration = 10, -- Default to 10 seconds
        dragFramePosition = {"CENTER", "CENTER", 0, 0},
        instructionShown = true
    }
end

-- Database: defaults for now, the client loads the saved one after this file
-- (see loadSavedSettings)
resetDB()

local button
local pendingPlayers = {} -- Store players that will be congratulated
local playerNameLabel

local function registerOptionsPanel(panel)
    if Settings and Settings.RegisterCanvasLayoutCategory and
        Settings.RegisterAddOnCategory then
        local category = Settings.RegisterCanvasLayoutCategory(panel,
                                                               "HardcoreCongrats")
        Settings.RegisterAddOnCategory(category)
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end
end

-- Option tab
local optionTab = CreateFrame("Frame", "HardcoreCongratsOptionTab")
optionTab.name = "HardcoreCongrats"
optionTab:SetSize(600, 700);
registerOptionsPanel(optionTab)

-- ScrollFrame
optionTab.scrollframe = CreateFrame("ScrollFrame",
                                    "HardcoreCongratsScrollframe", optionTab,
                                    "UIPanelScrollFrameTemplate");
-- optionTab.scrollchild = CreateFrame("Frame");

local scrollbarName = optionTab.scrollframe:GetName()
optionTab.scrollbar = _G[scrollbarName .. "ScrollBar"];
optionTab.scrollupbutton = _G[scrollbarName .. "ScrollBarScrollUpButton"];
optionTab.scrolldownbutton = _G[scrollbarName .. "ScrollBarScrollDownButton"];

optionTab.scrollupbutton:ClearAllPoints();
optionTab.scrollupbutton:SetPoint("TOPRIGHT", optionTab.scrollframe, "TOPRIGHT",
                                  -2, -2);

optionTab.scrolldownbutton:ClearAllPoints();
optionTab.scrolldownbutton:SetPoint("BOTTOMRIGHT", optionTab.scrollframe,
                                    "BOTTOMRIGHT", -2, 2);

optionTab.scrollbar:ClearAllPoints();
optionTab.scrollbar:SetPoint("TOP", optionTab.scrollupbutton, "BOTTOM", 0, -2);
optionTab.scrollbar:SetPoint("BOTTOM", optionTab.scrolldownbutton, "TOP", 0, 2);

optionTab.scrollframe:SetAllPoints(optionTab);

-- Configuration panel					  
local panel = CreateFrame("Frame", "HardcoreCongratsConfigPanel", optionTab)
optionTab.scrollframe:SetScrollChild(panel);
panel:SetAllPoints(optionTab.scrollframe);

-- Create FontString for Detected Locale										
local detectedLocaleLabel = panel:CreateFontString(nil, "ARTWORK",
                                                   "GameFontNormal")
detectedLocaleLabel:SetPoint("TOPLEFT", 16, -16)
detectedLocaleLabel:SetText(
    L()["Detected Locale"] or
        "Detected Locale:")

local detectedLocaleValue = panel:CreateFontString(
                                "HardcoreCongratsConfigPanelDetectedLocale",
                                "ARTWORK", "GameFontWhite")
detectedLocaleValue:SetPoint("TOPLEFT", detectedLocaleLabel, "BOTTOMLEFT", 0,
                             -10)

-- Create FontString for Last Player									
local lastPlayerLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
lastPlayerLabel:SetPoint("TOPLEFT", detectedLocaleValue, "BOTTOMLEFT", 0, -20)
lastPlayerLabel:SetText(
    L()["Last player to reach 60"] or
        "Last player to reach 60:")

local lastPlayerValue = panel:CreateFontString(
                            "HardcoreCongratsConfigPanelLastPlayer", "ARTWORK",
                            "GameFontWhite")
lastPlayerValue:SetPoint("TOPLEFT", lastPlayerLabel, "BOTTOMLEFT", 0, -10)

-- Add titles			 
local messageTitle = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
messageTitle:SetPoint("TOPLEFT", lastPlayerValue, "BOTTOMLEFT", 0, -20)
messageTitle:SetText(
    L()["Choose a congratulation message"] or
        "Choose a congratulation message:")

local randomTitle = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
randomTitle:SetPoint("TOPLEFT", messageTitle, "BOTTOMLEFT", 0,
                     -22 * (#congratsMessages + 1) + 9)
randomTitle:SetText(
    L()["Pick one at random"] or
        "Pick one at random:")

local randomCheckbox = CreateFrame("CheckButton",
                                   "HardcoreCongratsCheckboxRandom", panel,
                                   "ChatConfigCheckButtonTemplate")
randomCheckbox:SetPoint("TOPLEFT", randomTitle, "BOTTOMLEFT", 0, -10)
randomCheckbox.tooltip =
    L()["Randomly pick a message"] or
        "Randomly pick a message"
_G[randomCheckbox:GetName() .. 'Text']:SetText(
    L()["Random"] or "Random")
_G[randomCheckbox:GetName() .. 'Text']:SetPoint("LEFT", randomCheckbox,
                                                "RIGHT", 5, 0)

local customizeTitle = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
customizeTitle:SetPoint("TOPLEFT", randomCheckbox, "BOTTOMLEFT", 0, -20)
customizeTitle:SetText(
    L()["Customize text"] or
        "Define a customized text to be sent")

-- Checkbox for Custom Message
local customMessageCheckbox = CreateFrame("CheckButton",
                                          "HardcoreCongratsCustomMessageCheckbox",
                                          panel, "ChatConfigCheckButtonTemplate")
customMessageCheckbox:SetHitRectInsets(0, 0, 0, 0)
customMessageCheckbox:SetPoint("TOPLEFT", customizeTitle, "BOTTOMLEFT", 0, -10)

-- Textbox (EditBox) for Custom Message
local customMessageEditBox = CreateFrame("EditBox",
                                         "HardcoreCongratsCustomMessageEditBox",
                                         panel, "InputBoxTemplate")
customMessageEditBox:SetPoint("LEFT", customMessageCheckbox, "RIGHT", 10, 0) -- This positions it to the right of the checkbox
customMessageEditBox:SetSize(400, 30) -- Adjust dimensions as necessary
customMessageEditBox:SetAutoFocus(false)
customMessageEditBox:SetFrameStrata("HIGH")
customMessageEditBox:SetScript("OnEscapePressed",
                               function(self) self:ClearFocus() end)

customMessageEditBox:SetScript("OnTextChanged", function(self, userInput)
    if userInput then HardcoreCongratsDB.customMessage = self:GetText() end
end)

customMessageEditBox:SetScript("OnEditFocusLost", function(self)
    HardcoreCongratsDB.customMessage = self:GetText()
end)

-- Checkbox for Only Open Whisper
local openWhisperCheckbox = CreateFrame("CheckButton",
                                        "HardcoreCongratsOpenWhisperCheckbox",
                                        panel, "ChatConfigCheckButtonTemplate")
openWhisperCheckbox:SetPoint("TOPLEFT", customMessageCheckbox, "BOTTOMLEFT", 0,
                             0)
_G[openWhisperCheckbox:GetName() .. 'Text']:SetText(
    L()["Open whisper"] or
        "Whisper to player (nothing is sent)")
_G[openWhisperCheckbox:GetName() .. 'Text']:SetPoint("LEFT",
                                                     openWhisperCheckbox,
                                                     "RIGHT", 5, 0)

local rememberTimeTitle = panel:CreateFontString(nil, "ARTWORK",
                                                 "GameFontNormal")
rememberTimeTitle:SetPoint("TOPLEFT", openWhisperCheckbox, "BOTTOMLEFT", 0, -20)
rememberTimeTitle:SetText(
    L()["Remember"] or
        "Remember a player for:")

-- Dropdown for memory duration
local memoryDurations = {5, 10, 30, 60, 120, 300} -- Durations in seconds
local memoryDurationDropdown = CreateFrame("Frame",
                                           "HardcoreCongratsMemoryDurationDropdown",
                                           panel, "UIDropDownMenuTemplate")
memoryDurationDropdown:SetPoint("TOPLEFT", rememberTimeTitle, "BOTTOMLEFT", -16,
                                -10)
UIDropDownMenu_SetWidth(memoryDurationDropdown, 150)
UIDropDownMenu_SetText(memoryDurationDropdown,
                       (HardcoreCongratsDB.memoryDuration) .. " " ..
                           (L()["Seconds"] or
                               "sec."))

UIDropDownMenu_Initialize(memoryDurationDropdown, function(self, level)
    for _, duration in ipairs(memoryDurations) do
        local info = UIDropDownMenu_CreateInfo()
        info.text = (duration) .. " " ..
                        (L()["Seconds"] or
                            "sec.")
        info.value = duration
        info.func = function()
            HardcoreCongratsDB.memoryDuration = duration
            UIDropDownMenu_SetText(memoryDurationDropdown, info.text)
        end
        UIDropDownMenu_AddButton(info)
    end
end)

local serverMessageTitle = panel:CreateFontString(nil, "ARTWORK",
                                                  "GameFontNormal")
serverMessageTitle:SetPoint("TOPLEFT", memoryDurationDropdown, "BOTTOMLEFT", 16,
                            -20)
serverMessageTitle:SetText(
    L()["Event server message"] or
        "Event server message")

-- Create an InputBox
local localeOutput = CreateFrame("EditBox", "HardcoreCongratsLocaleOutput",
                                 panel, "InputBoxTemplate")
localeOutput:SetPoint("TOPLEFT", serverMessageTitle, "BOTTOMLEFT", 0, -10)
localeOutput:SetSize(400, 100)
localeOutput:SetMultiLine(true)
localeOutput:SetAutoFocus(false)
localeOutput:SetText(
    L()["Awaiting for someone to reach level 60..."] or
        "Awaiting for someone to reach level 60...")
localeOutput:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

-- Create FontString for Localization Note
local localizationNoteLabel = panel:CreateFontString(nil, "ARTWORK",
                                                     "GameFontNormalSmall")
localizationNoteLabel:SetWidth(localeOutput:GetWidth()) -- Set width to match the width of the localeOutput textbox
localizationNoteLabel:SetWordWrap(true) -- Enable word wrapping
localizationNoteLabel:SetJustifyH("LEFT") -- Align text to the left
localizationNoteLabel:SetPoint("TOPLEFT", localeOutput, "BOTTOMLEFT", 0, -20)
localizationNoteLabel:SetText(
    L()["Localization Note"] or
        "Copy/paste this to create the localization file in your own language since Blizzard sometimes uses special characters such as non-breakable spaces. Then replace the character's name with %s and 60 with %d.")

-- Create a frame to group the button and the player name label
local dragFrame = CreateFrame("Frame", "HardcoreCongratsDragFrame", UIParent)
dragFrame:SetSize(150, 60) -- The combined size of the button and the name label
dragFrame:SetPoint("CENTER", UIParent, "CENTER") -- Initial position
dragFrame:Hide()

-- Make the frame movable
dragFrame:SetMovable(true)
-- Make the dragFrame receive mouse events
dragFrame:EnableMouse(true)

dragFrame:SetFrameStrata("HIGH") -- This ensures the dragFrame is above the button
dragFrame:RegisterForDrag("LeftButton")
dragFrame:SetScript("OnMouseDown", function(self, button)
    if button == "LeftButton" and IsShiftKeyDown() then self:StartMoving() end
end)

dragFrame:SetScript("OnMouseUp", function(self)
    self:StopMovingOrSizing()
    -- Save the position for future sessions
    local point, _, relativePoint, xOfs, yOfs = self:GetPoint()
    HardcoreCongratsDB.dragFramePosition = {point, relativePoint, xOfs, yOfs}
end)

-- The wait can end while the button is being moved
dragFrame:SetScript("OnHide", dragFrame:GetScript("OnMouseUp"))

dragFrame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    -- Save the position for future sessions
    local point, _, relativePoint, xOfs, yOfs = self:GetPoint()
    HardcoreCongratsDB.dragFramePosition = {point, relativePoint, xOfs, yOfs}
end)

-- Create playerNameLabel
playerNameLabel = dragFrame:CreateFontString(nil, "OVERLAY",
                                             "GameFontNormalLarge")
playerNameLabel:SetPoint("CENTER", dragFrame, "TOP", 0, 5)
playerNameLabel:EnableMouse(true)
playerNameLabel:SetScript("OnMouseDown", function(self, button)
    if button == "LeftButton" and IsShiftKeyDown() then
        self:GetParent():StartMoving()
    end
end)
playerNameLabel:SetScript("OnMouseUp", function(self)
    self:GetParent():StopMovingOrSizing()
    -- Save the position for future sessions
    local point, _, relativePoint, xOfs, yOfs = self:GetParent():GetPoint()
    HardcoreCongratsDB.dragFramePosition = {point, relativePoint, xOfs, yOfs}
end)

-- Show the settings that the options panel does not refresh when it opens
local function applySettings()
    local point, relativePoint, xOfs, yOfs = unpack(
                                                 HardcoreCongratsDB.dragFramePosition)
    dragFrame:ClearAllPoints()
    dragFrame:SetPoint(point, UIParent, relativePoint, xOfs, yOfs)
    customMessageEditBox:SetText(HardcoreCongratsDB.customMessage)
end

-- Runs on ADDON_LOADED, the first moment the saved variables are there
local function loadSavedSettings()
    local saved = HardcoreCongratsDB
    -- Up to 2.3 the default position held UIParent itself, not plain data
    local position = saved.dragFramePosition
    if position and type(position[2]) ~= "string" then
        saved.dragFramePosition = nil
    end
    resetDB() -- defaults for the settings an older version did not save
    for key, value in pairs(saved) do HardcoreCongratsDB[key] = value end
    applySettings()
end

-- Reset all options to default
local function resetSettingsToDefault()
    resetDB()
    applySettings()

    DEFAULT_CHAT_FRAME:AddMessage(
        L()["Reset information"] or
            "HardcoreCongrats settings have been reset to default.")
end

-- Instructions under the first congratulate button
local instructionLabel = dragFrame:CreateFontString(nil, "OVERLAY",
                                                    "GameFontNormalSmall")
instructionLabel:SetPoint("CENTER", dragFrame, "CENTER", 0, -35)
instructionLabel:SetText(
    L()["Shift+click instruction"] or
        "Shift+click to move\nAlt or Ctrl+click to remove player")
instructionLabel:Hide()

local function getCongratsMessage()
    if HardcoreCongratsDB.messageType == messageTypeEnum.RANDOM then
        return congratsMessages[math.random(#congratsMessages)]
    elseif HardcoreCongratsDB.messageType == messageTypeEnum.SELECTED then
        return HardcoreCongratsDB.selectedMessage
    elseif HardcoreCongratsDB.messageType == messageTypeEnum.CUSTOM then
        return HardcoreCongratsDB.customMessage
    end
end

local function updateButtonAndNameLabelVisibility()
    if #pendingPlayers > 0 then
        playerNameLabel:SetText(pendingPlayers[#pendingPlayers].name)
        dragFrame:Show()

        -- Check if we've shown the instruction before
        if HardcoreCongratsDB.instructionShown then
            instructionLabel:Show()
        else
            instructionLabel:Hide()
        end
    else
        playerNameLabel:SetText("")
        dragFrame:Hide()
    end
end

-- False when nothing could go out; the chat then says why
local function sendCongratulation(player)
    if C_ChatInfo.InChatMessagingLockdown() then
        DEFAULT_CHAT_FRAME:AddMessage(
            L()["Chat locked"] or
                "Nothing sent: the game blocks the messages of addons here.")
        return false
    end

    if HardcoreCongratsDB.messageType == messageTypeEnum.WHISPER then
        ChatFrameUtil.SendTell(player.name)
        return true
    end

    local message = getCongratsMessage()
    -- 255 bytes is also the limit of the game's own chat box
    if not message:find("%S") or message == L()["Custom message"] or
        #message > 255 then
        DEFAULT_CHAT_FRAME:AddMessage(
            L()["Message refused"] or
                "Nothing sent: write your custom message in the options, 255 characters at most (an accented letter counts as two).")
        return false
    end

    if player.isTest then
        DEFAULT_CHAT_FRAME:AddMessage(string.format(
                                          L()["Debug message"] or
                                              "Debug, nothing sent. %s would have received: %s",
                                          player.name, message))
    else
        C_ChatInfo.SendChatMessage(message, "WHISPER", nil, player.name)
    end
    return true
end

-- isTest: a made-up player of the debug button, never whispered nor saved
-- expires: the end of the wait, in GetTime() seconds, for a countdown
local function onSystemMessage(msg, isTest)
    local name = findPlayer(msg)
    if not name or name == GetUnitName("player", true) then return end

    local duration = HardcoreCongratsDB.memoryDuration
    local player = {
        name = name,
        isTest = isTest,
        expires = GetTime() + duration
    }
    table.insert(pendingPlayers, player)
    updateButtonAndNameLabelVisibility()
    C_Timer.After(duration, function()
        tDeleteItem(pendingPlayers, player)
        updateButtonAndNameLabelVisibility()
    end)

    if not isTest then
        localeOutput:SetText(msg) -- Update the EditBox with the extracted server message
        HardcoreCongratsDB.serverMessage = msg
    end
end

-- Without this option of the game, a Hardcore realm announces nobody
local function warnIfAnnouncementsOff()
    if C_GameRules.IsHardcoreActive() and
        not C_CVar.GetCVarBool("showMaxLevelAnnouncements") then
        DEFAULT_CHAT_FRAME:AddMessage(string.format(
                                          L()["Announcements off"] or
                                              "HardcoreCongrats: the game announces nobody while its option \"%s\" is off. Turn it on in Options, Interface.",
                                          SHOW_MAX_LEVEL_ANNOUNCEMENT))
    end
end

local function onEvent(_, event, msg)
    if event == "ADDON_LOADED" then
        if msg == addonName then loadSavedSettings() end
    elseif event == "VARIABLES_LOADED" then -- the game's options are readable from here on
        warnIfAnnouncementsOff()
    elseif not issecretvalue(msg) then -- Forever hides the chat text in instances
        onSystemMessage(msg)
    end
end

-- Button to send the congratulation									
button = CreateFrame("Button", "HardcoreCongratsButton", dragFrame,
                     "UIPanelButtonTemplate")
button:SetPoint("CENTER", dragFrame, "CENTER")
button:SetSize(150, 30)
button:SetText(L()["Congratulate"] or
                   "Congratulate!")
button:Show()
-- Register both buttons so right-click also fires OnClick. The default only
-- registers left-clicks, which is why right-click on the button did nothing.
button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
button:SetScript("OnClick", function(self, buttonName)
    if buttonName ~= "LeftButton" and buttonName ~= "RightButton" then return end
    if #pendingPlayers == 0 then return end
    if self.isMoving then -- this click only ends a move, see OnMouseDown
        self.isMoving = false
        return
    end

    local player = pendingPlayers[#pendingPlayers]

    if buttonName == "RightButton" or IsControlKeyDown() or IsAltKeyDown() then
        -- Right-click / Alt+Click / Ctrl+Click skips the player without congratulating.
        local template = L()["Player skipped"] or "%s has been skipped."
        DEFAULT_CHAT_FRAME:AddMessage(string.format(template, player.name))
    elseif not sendCongratulation(player) then
        return -- Nothing went out: the player keeps waiting.
    end

    table.remove(pendingPlayers)
    updateButtonAndNameLabelVisibility()
    HardcoreCongratsDB.instructionShown = false
end)
-- Shift+click moves the button, like the name above it. Noted at the press,
-- because Shift is often released before the mouse.
button:HookScript("OnMouseDown", function(self, buttonName)
    self.isMoving = buttonName == "LeftButton" and IsShiftKeyDown()
    if self.isMoving then dragFrame:StartMoving() end
end)
button:HookScript("OnMouseUp", playerNameLabel:GetScript("OnMouseUp"))

-- Register for the chat message event									  
local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("VARIABLES_LOADED")
f:RegisterEvent("CHAT_MSG_SYSTEM")
f:SetScript("OnEvent", onEvent)

local function uncheckAllExcept(exceptIndex, unsetRandomCheckbox,
                                unsetCustomCheckbox, unsetWhisperCheckbox)
    for i = 1, #congratsMessages + 1 do
        if i ~= exceptIndex then
            local checkbox = _G["HardcoreCongratsCheckbox" .. i]
            if checkbox then checkbox:SetChecked(false) end
        end
    end
    if unsetRandomCheckbox then randomCheckbox:SetChecked(false) end
    if unsetCustomCheckbox then
        HardcoreCongratsCustomMessageCheckbox:SetChecked(false)
    end
    if unsetWhisperCheckbox then
        HardcoreCongratsOpenWhisperCheckbox:SetChecked(false)
    end
end

-- Creating Checkboxes
for i, message in ipairs(congratsMessages) do
    local checkbox = CreateFrame("CheckButton", "HardcoreCongratsCheckbox" .. i,
                                 panel, "ChatConfigCheckButtonTemplate")
    checkbox:SetPoint("TOPLEFT", messageTitle, "BOTTOMLEFT", 0, (-19 * i) + 9)
    checkbox.tooltip = message
    _G[checkbox:GetName() .. 'Text']:SetText(message)
    _G[checkbox:GetName() .. 'Text']:SetPoint("LEFT", checkbox, "RIGHT",
                                              5, 0)

    checkbox.wasChecked = false
    checkbox:SetScript("OnMouseDown",
                       function(self) self.wasChecked = self:GetChecked() end)

    checkbox:SetScript("OnClick", function(self)
        if self.wasChecked then
            self:SetChecked(false)
            _G["HardcoreCongratsCheckbox1"]:SetChecked(true)
            HardcoreCongratsDB.selectedMessage = congratsMessages[1]
        else
            uncheckAllExcept(i, true, true, true) -- Also uncheck the other checkboxes
            HardcoreCongratsDB.selectedMessage = self.tooltip
        end
        HardcoreCongratsDB.messageType = messageTypeEnum.SELECTED
    end)

    -- Check the checkbox for "GG!" by default
    if i == 1 then checkbox:SetChecked(true) end
end

-- Adapting the position of the next UI element after the checkboxes
randomTitle:SetPoint("TOPLEFT",
                     _G["HardcoreCongratsCheckbox" .. (#congratsMessages)],
                     "BOTTOMLEFT", 0, -10)

-- Random checkbox unchecking
randomCheckbox:SetScript("OnClick", function(self)
    if self:GetChecked() then
        uncheckAllExcept(#congratsMessages + 1, false, true, true) -- Uncheck all the message checkboxes
        HardcoreCongratsDB.messageType = messageTypeEnum.RANDOM
    else
        -- If user tries to uncheck the "Random" checkbox, recheck the "GG!" checkbox
        HardcoreCongratsDB.selectedMessage = congratsMessages[1]
        _G["HardcoreCongratsCheckbox1"]:SetChecked(true)
        HardcoreCongratsDB.messageType = messageTypeEnum.SELECTED
    end
end)

-- Custom checkbox unchecking
customMessageCheckbox:SetScript("OnClick", function(self)
    if self:GetChecked() then
        uncheckAllExcept(#congratsMessages + 1, true, false, true) -- Uncheck all the message checkboxes
        HardcoreCongratsDB.messageType = messageTypeEnum.CUSTOM
    else
        -- If user tries to uncheck the "Random" checkbox, recheck the "GG!" checkbox
        HardcoreCongratsDB.selectedMessage = congratsMessages[1]
        _G["HardcoreCongratsCheckbox1"]:SetChecked(true)
        HardcoreCongratsDB.messageType = messageTypeEnum.SELECTED
    end
end)

-- Whisper checkbox unchecking
openWhisperCheckbox:SetScript("OnClick", function(self)
    if self:GetChecked() then
        uncheckAllExcept(#congratsMessages + 1, true, true, false) -- Uncheck all the message checkboxes
        HardcoreCongratsDB.messageType = messageTypeEnum.WHISPER
    else
        -- If user tries to uncheck the "Random" checkbox, recheck the "GG!" checkbox
        HardcoreCongratsDB.selectedMessage = congratsMessages[1]
        _G["HardcoreCongratsCheckbox1"]:SetChecked(true)
        HardcoreCongratsDB.messageType = messageTypeEnum.SELECTED
    end
end)

-- Set the checkbox state based on the saved setting
for i = 1, #congratsMessages do
    local checkbox = _G["HardcoreCongratsCheckbox" .. i]
    if checkbox then
        checkbox:SetChecked(checkbox.tooltip ==
                                HardcoreCongratsDB.selectedMessage)
    end
end

-- Set the random check based on the saved settings
randomCheckbox:SetChecked(HardcoreCongratsDB.messageType ==
                              messageTypeEnum.RANDOM)

-- Calculating panel height.
-- GetTop()/GetBottom() only return valid coordinates once the frame has been
-- laid out on screen. With the modern Settings API the options panel is hidden
-- at load, so we set a safe fallback size now and recompute the real height the
-- first time the panel is shown (see OnShow below).
panel:SetSize(optionTab.scrollframe:GetWidth() or 600, 700)

local function updatePanelHeight()
    local top = detectedLocaleLabel:GetTop()
    local bottom = localizationNoteLabel:GetBottom()
    if not (top and bottom) then return end -- Not laid out yet, try again later

    local panelHeight = top - bottom + 30 -- Added a margin of 30 for safety
    panel:SetSize(optionTab.scrollframe:GetWidth(), panelHeight)
    if panel:GetHeight() <= optionTab:GetHeight() then
        optionTab.scrollbar:Hide()
    else
        optionTab.scrollbar:Show()
    end
end

-- Set the EditBox text based on the saved server message
localeOutput:SetText(HardcoreCongratsDB.serverMessage)

panel:SetScript("OnShow", function()
    -- Now that the panel is visible its frame rects are valid, so we can
    -- compute the real scroll height.
    updatePanelHeight()

    -- Update locale values
    detectedLocaleValue:SetText(GetLocale())
    lastPlayerValue:SetText(findPlayer(HardcoreCongratsDB.serverMessage) or
                                L()["None"] or "None")

    -- Update the checkboxes based on the saved state
    if HardcoreCongratsDB.messageType == messageTypeEnum.RANDOM then
        randomCheckbox:SetChecked(true)
        for i = 1, #congratsMessages do
            local checkbox = _G["HardcoreCongratsCheckbox" .. i]
            if checkbox then
                checkbox:SetChecked(false) -- Uncheck all message checkboxes if random is selected
            end
        end
        openWhisperCheckbox:SetChecked(false)
        customMessageCheckbox:SetChecked(false)
    elseif HardcoreCongratsDB.messageType == messageTypeEnum.WHISPER then
        openWhisperCheckbox:SetChecked(true)
        for i = 1, #congratsMessages do
            local checkbox = _G["HardcoreCongratsCheckbox" .. i]
            if checkbox then
                checkbox:SetChecked(false) -- Uncheck all message checkboxes if random is selected
            end
        end
        randomCheckbox:SetChecked(false)
        customMessageCheckbox:SetChecked(false)

    elseif HardcoreCongratsDB.messageType == messageTypeEnum.CUSTOM then
        customMessageCheckbox:SetChecked(true)
        customMessageEditBox:SetText(HardcoreCongratsDB.customMessage)
        for i = 1, #congratsMessages do
            local checkbox = _G["HardcoreCongratsCheckbox" .. i]
            if checkbox then
                checkbox:SetChecked(false) -- Uncheck all message checkboxes if random is selected
            end
        end
        randomCheckbox:SetChecked(false)
        openWhisperCheckbox:SetChecked(false)
    elseif HardcoreCongratsDB.messageType == messageTypeEnum.SELECTED then
        randomCheckbox:SetChecked(false)
        openWhisperCheckbox:SetChecked(false)
        customMessageCheckbox:SetChecked(false)
        for i = 1, #congratsMessages do
            local checkbox = _G["HardcoreCongratsCheckbox" .. i]
            if checkbox then
                checkbox:SetChecked(checkbox.tooltip ==
                                        HardcoreCongratsDB.selectedMessage)
            end
        end
    end

    -- Update dropdown list
    UIDropDownMenu_SetText(memoryDurationDropdown,
                           (HardcoreCongratsDB.memoryDuration) .. " " ..
                               (L()["Seconds"] or
                                   "sec."))

    -- Update the EditBox text based on the saved server message
    localeOutput:SetText(HardcoreCongratsDB.serverMessage)
end)

-- START OF DEBUG BUTTON LOGIC: This section is meant for debugging
local function getRandomPlayer()
    -- Returns a random player name								  
    local names = {
        "Aelzaeoria", "Bromazeali", "Thandazeazearel", "Elowazeazynn",
        "Kazeazordric", "Maeazeazlis", "Taazelindra", "Gaazeromlor",
        "Laelazeith", "Nordazeran", "Vaelazeora", "Thoazerdric", "Elaazendra",
        "Rhalgazear", "Loriazenell"
    }
    return names[math.random(#names)]
end

-- DEBUG Button Creation
local debugButton = CreateFrame("Button", "HardcoreCongratsDebugButton",
                                UIParent, "UIPanelButtonTemplate")
debugButton:SetSize(100, 30)
debugButton:SetPoint("CENTER", 0, 350)
debugButton:SetText("DEBUG")
debugButton:Hide()
debugButton:SetScript("OnClick", function()
    onSystemMessage(announcement:format(getRandomPlayer(), 60), true)
end)
-- END OF DEBUG BUTTON LOGIC

-- START OF THE SLASH COMMAND
-- Register a slash command
SLASH_HARDWARECONGRATS1 = "/hcc"
SLASH_HARDWARECONGRATS2 = "/hccongrats" -- the only name up to 2.3
SlashCmdList["HARDWARECONGRATS"] = function(msg)
    if msg == "list" then
        warnIfAnnouncementsOff()
        -- Check if there are any players in the list
        if #pendingPlayers == 0 then
            DEFAULT_CHAT_FRAME:AddMessage(
                L()["No players awaiting"] or
                    "No players are awaiting congratulations.")
            return
        end
        -- Display each player that is awaiting congratulations
        DEFAULT_CHAT_FRAME:AddMessage(
            L()["Players awaiting"] or
                "Players awaiting congratulations:")
        for _, playerInfo in ipairs(pendingPlayers) do
            DEFAULT_CHAT_FRAME:AddMessage(playerInfo.name)
        end
    elseif msg == "reset" then
        resetSettingsToDefault()
        if InterfaceOptionsFrame then
            InterfaceOptionsFrame:Hide() -- This line ensures the options panel doesn't open
        end
    elseif msg == "debug" then
        if debugButton:IsShown() then
            debugButton:Hide()
        else
            debugButton:Show()
        end
    else
        warnIfAnnouncementsOff()
        DEFAULT_CHAT_FRAME:AddMessage(
            L()["hccongrats debug button"] or
                "/hcc debug - Displays the debug button.")
        DEFAULT_CHAT_FRAME:AddMessage(
            L()["hccongrats list instruction"] or
                "/hcc list - Displays list of players awaiting congratulations.")
        DEFAULT_CHAT_FRAME:AddMessage(
            L()["hccongrats reset instruction"] or
                "/hcc reset - Resets the addon to default options.")
        DEFAULT_CHAT_FRAME:AddMessage(
            L()["Hold shift instruction"] or
                "Hold shift to move the button.")
        DEFAULT_CHAT_FRAME:AddMessage(
            L()["Alt or Ctrl + click instruction"] or
                "Alt or Ctrl + click on the button to remove the player without congratulating.")

    end
end

-- END OF THE SLASH COMMAND


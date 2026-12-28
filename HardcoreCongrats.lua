local addonName, ns = ...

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
        waitForCombatEnd = false, -- see Combat.lua
        guildChat = false, -- see Guild.lua
        missed = {}, -- see Missed.lua
        -- Messages.lua makes the list of messages from the next three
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

local pendingPlayers = {} -- Store players that will be congratulated, the oldest first

-- What the other files share with this one
ns.congratsMessages = congratsMessages
ns.messageTypeEnum = messageTypeEnum
ns.pendingPlayers = pendingPlayers
-- Their texts: a language that lacks one shows it in English
ns.L = setmetatable({}, {
    __index = function(_, key)
        return L()[key] or HardcoreCongratsLocalization["enUS"][key]
    end
})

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

-- The list of messages, see Messages.lua
local messageList = CreateFrame("Frame", nil, panel)
messageList:SetPoint("TOPLEFT", messageTitle, "BOTTOMLEFT", 0, -10)
messageList:SetSize(560, 1) -- the list sets its height

-- Checkbox to wait for the end of combat, see Combat.lua. In a row like those of
-- the list, because the template lights up its whole parent.
local combatRow = CreateFrame("Frame", nil, panel)
combatRow:SetPoint("TOPLEFT", messageList, "BOTTOMLEFT")
combatRow:SetSize(560, 26)
local combatCheckbox = CreateFrame("CheckButton",
                                   "HardcoreCongratsCombatCheckbox", combatRow,
                                   "SettingsCheckboxTemplate")
combatCheckbox:SetPoint("LEFT")
combatCheckbox:SetHitRectInsets(0, 30 - 560, 0, 0) -- the whole row
combatCheckbox:SetScript("OnClick", function(self)
    HardcoreCongratsDB.waitForCombatEnd = self:GetChecked()
end)
local combatLabel = combatRow:CreateFontString(nil, "ARTWORK",
                                               "GameFontHighlight")
combatLabel:SetPoint("LEFT", 38, 0)
combatLabel:SetText(
    L()["Wait for the end of combat"] or
        "In combat, wait for its end to show the button")

local rememberTimeTitle = panel:CreateFontString(nil, "ARTWORK",
                                                 "GameFontNormal")
rememberTimeTitle:SetPoint("TOPLEFT", combatRow, "BOTTOMLEFT", 0, -20)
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

UIDropDownMenu_Initialize(memoryDurationDropdown, function()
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

-- Put the button back where the player left it
local function restorePosition()
    local point, relativePoint, xOfs, yOfs = unpack(
                                                 HardcoreCongratsDB.dragFramePosition)
    dragFrame:ClearAllPoints()
    dragFrame:SetPoint(point, UIParent, relativePoint, xOfs, yOfs)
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
    restorePosition()
    ns.fillMessageList(messageList)
end

-- Reset all options to default
local function resetSettingsToDefault()
    resetDB()
    restorePosition()
    if panel:IsVisible() then -- it fills itself when it shows
        panel:Hide()
        panel:Show()
    end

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

local function updateButtonAndNameLabelVisibility()
    if #pendingPlayers > 0 then
        playerNameLabel:SetText(pendingPlayers[1].name)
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
ns.updatePopup = updateButtonAndNameLabelVisibility

local function removePlayer(player)
    tDeleteItem(pendingPlayers, player)
    updateButtonAndNameLabelVisibility()
end

-- False when nothing could go out; the chat then says why
local function sendCongratulation(player)
    if C_ChatInfo.InChatMessagingLockdown() then
        DEFAULT_CHAT_FRAME:AddMessage(
            L()["Chat locked"] or
                "Nothing sent: the game blocks the messages of addons here.")
        return false
    end

    local toGuild = ns.goesToGuild(player.name)
    if HardcoreCongratsDB.messageType == messageTypeEnum.WHISPER then
        if toGuild then
            ChatFrameUtil.OpenChat(SLASH_GUILD1 .. " ")
        else
            ChatFrameUtil.SendTell(player.name)
            ns.watchWhisper(player)
        end
        return true
    end

    local message = ns.getCongratsMessage(player.name)
    -- 255 bytes is also the limit of the game's own chat box
    if not message or #message > 255 then
        DEFAULT_CHAT_FRAME:AddMessage(
            L()["Message refused"] or
                "Nothing sent: check your messages in the options, 255 characters at most with the names in them (an accented letter counts as two).")
        return false
    end

    if player.isTest then
        DEFAULT_CHAT_FRAME:AddMessage(string.format(
                                          L()["Debug message"] or
                                              "Debug, nothing sent. %s would have received: %s",
                                          toGuild and ns.L["The guild"] or
                                              player.name, message))
    elseif toGuild then
        C_ChatInfo.SendChatMessage(message, "GUILD")
    else
        C_ChatInfo.SendChatMessage(message, "WHISPER", nil, player.name)
        ns.watchWhisper(player)
    end
    return true
end
ns.sendCongratulation = sendCongratulation

function ns.congratulate(player)
    -- When nothing went out, the player keeps waiting
    if not sendCongratulation(player) then return end
    HardcoreCongratsDB.instructionShown = false
    removePlayer(player)
end

function ns.skip(player)
    local template = L()["Player skipped"] or "%s has been skipped."
    DEFAULT_CHAT_FRAME:AddMessage(string.format(template, player.name))
    HardcoreCongratsDB.instructionShown = false
    removePlayer(player)
end

-- isTest: a made-up player of the debug button, never whispered nor saved
-- expires: the end of the wait, in GetTime() seconds, for a countdown
function ns.addPlayer(name, isTest)
    if ns.holdPlayer(name, isTest) then return end
    ns.refreshGuild()

    local duration = HardcoreCongratsDB.memoryDuration
    local player = {
        name = name,
        isTest = isTest,
        expires = GetTime() + duration
    }
    table.insert(pendingPlayers, player)
    updateButtonAndNameLabelVisibility()
    C_Timer.After(duration, function()
        if not tContains(pendingPlayers, player) then return end
        removePlayer(player)
        ns.addMissed(player)
    end)
end

local function onSystemMessage(msg, isTest)
    local name = findPlayer(msg)
    if not name or name == GetUnitName("player", true) then return end

    ns.addPlayer(name, isTest)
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
local button = CreateFrame("Button", "HardcoreCongratsButton", dragFrame,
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

    if buttonName == "RightButton" or IsControlKeyDown() or IsAltKeyDown() then
        -- Right-click / Alt+Click / Ctrl+Click skips the player without congratulating.
        ns.skip(pendingPlayers[1])
    else
        ns.congratulate(pendingPlayers[1])
    end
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
messageList:SetScript("OnSizeChanged", updatePanelHeight)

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

    combatCheckbox:SetChecked(HardcoreCongratsDB.waitForCombatEnd)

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
        ns.listMissed()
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
    elseif msg:find("^debug .") then -- with a name, that of a guild member for example
        onSystemMessage(announcement:format(msg:sub(7), 60), true)
    else
        warnIfAnnouncementsOff()
        DEFAULT_CHAT_FRAME:AddMessage(
            L()["hccongrats debug button"] or
                "/hcc debug - Displays the debug button.")
        DEFAULT_CHAT_FRAME:AddMessage(
            L()["hccongrats list instruction"] or
                "/hcc list - Displays the players awaiting congratulations, and those you missed.")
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


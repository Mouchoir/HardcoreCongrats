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
        dragFramePosition = {"TOP", "TOP", 0, -20},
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
    ns.restorePosition()
end

-- Reset all options to default
function ns.resetSettingsToDefault()
    resetDB()
    ns.restorePosition()
    ns.refreshOptions()

    DEFAULT_CHAT_FRAME:AddMessage(
        L()["Reset information"] or
            "HardcoreCongrats settings have been reset to default.")
end

local function removePlayer(player)
    tDeleteItem(pendingPlayers, player)
    ns.updatePopup()
end

-- False when nothing could go out; the chat then says why
local function sendCongratulation(player)
    if C_ChatInfo.InChatMessagingLockdown() then
        DEFAULT_CHAT_FRAME:AddMessage(
            L()["Chat locked"] or
                "Nothing sent: the game blocks the messages of addons here.")
        return false
    end

    local toGuild = ns.goesToGuild(player)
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
        local text = ns.L[toGuild and "Debug message guild" or "Debug message"]
        DEFAULT_CHAT_FRAME:AddMessage(text:format(player.name, message))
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

-- isTest: a made-up player, never whispered nor saved; "guild" makes it a member
-- of my guild
-- expires: the end of the wait, in GetTime() seconds, for the time bar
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
    ns.updatePopup()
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
        HardcoreCongratsDB.serverMessage = msg
        ns.showServerMessage()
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

-- Register for the chat message event
local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("VARIABLES_LOADED")
f:RegisterEvent("CHAT_MSG_SYSTEM")
f:SetScript("OnEvent", onEvent)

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

-- A made-up player, to see the list without waiting for a level 60
local function addTestPlayer(isTest)
    onSystemMessage(announcement:format(getRandomPlayer(), 60), isTest)
end
function ns.addTestPlayer() addTestPlayer(true) end

-- DEBUG Button Creation
local debugButton = CreateFrame("Button", "HardcoreCongratsDebugButton",
                                UIParent, "UIPanelButtonTemplate")
debugButton:SetSize(100, 30)
debugButton:SetPoint("CENTER", 0, 350)
debugButton:SetText("DEBUG")
debugButton:Hide()
debugButton:SetScript("OnClick", ns.addTestPlayer)

-- Beside it, and shown with it: a made-up member of my guild
local guildDebugButton = CreateFrame("Button",
                                     "HardcoreCongratsGuildDebugButton",
                                     debugButton, "UIPanelButtonTemplate")
guildDebugButton:SetSize(150, 30)
guildDebugButton:SetPoint("LEFT", debugButton, "RIGHT", 5, 0)
guildDebugButton:SetText("DEBUG (" .. GUILD .. ")")
guildDebugButton:SetScript("OnClick", function() addTestPlayer("guild") end)
-- END OF DEBUG BUTTON LOGIC

-- START OF THE SLASH COMMAND
-- Register a slash command
SLASH_HARDWARECONGRATS1 = "/hcc"
SLASH_HARDWARECONGRATS2 = "/hccongrats" -- the only name up to 2.3
SlashCmdList["HARDWARECONGRATS"] = function(msg)
    if msg == "" then
        warnIfAnnouncementsOff()
        ns.openOptions()
    elseif msg == "list" then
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
        ns.resetSettingsToDefault()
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
            L()["hccongrats options instruction"] or
                "/hcc - Opens the options.")
        DEFAULT_CHAT_FRAME:AddMessage(
            L()["hccongrats debug button"] or
                "/hcc debug - Displays the debug buttons.")
        DEFAULT_CHAT_FRAME:AddMessage(
            L()["hccongrats list instruction"] or
                "/hcc list - Displays the players awaiting congratulations, and those you missed.")
        DEFAULT_CHAT_FRAME:AddMessage(
            L()["hccongrats reset instruction"] or
                "/hcc reset - Resets the addon to default options.")
        DEFAULT_CHAT_FRAME:AddMessage(
            L()["Hold shift instruction"] or
                "Shift + drag to move the list of players.")
        DEFAULT_CHAT_FRAME:AddMessage(
            L()["Alt or Ctrl + click instruction"] or
                "Right-click, Alt or Ctrl + click, or the cross: skips a player without congratulating.")
    end
end

-- END OF THE SLASH COMMAND


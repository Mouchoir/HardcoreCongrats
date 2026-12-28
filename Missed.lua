local addonName, ns = ...
local L = ns.L

-- The level 60 players nobody congratulated in time, and those who were
-- offline. /hcc list shows them, each with a link to congratulate them.
-- By realm, because a name belongs to someone else on another one:
-- HardcoreCongratsDB.missed["Realm"] = {{name = "Bob", time = 1767225600}, ...}

local MAX_PLAYERS = 20

local function missedPlayers()
    local realm, missed = GetRealmName(), HardcoreCongratsDB.missed
    missed[realm] = missed[realm] or {}
    return missed[realm]
end

local function findMissed(name)
    for _, player in ipairs(missedPlayers()) do
        if player.name == name then return player end
    end
end

function ns.addMissed(player)
    local missed, known = missedPlayers(), findMissed(player.name)
    if known then tDeleteItem(missed, known) end
    table.insert(missed, {
        name = player.name,
        time = player.time or time(),
        isTest = player.isTest
    })
    if #missed > MAX_PLAYERS then table.remove(missed, 1) end
end

function ns.listMissed()
    local missed = missedPlayers()
    if #missed == 0 then return end
    ns.refreshGuild()

    DEFAULT_CHAT_FRAME:AddMessage(L["Missed players"])
    for _, player in ipairs(missed) do
        -- In minutes: under one, the game's text would be empty
        local age = SecondsToTime(math.max(time() - player.time, 60), true)
        DEFAULT_CHAT_FRAME:AddMessage(
            ("%s |cff78c8ff|Haddon:%s:%s|h[%s]|h|r"):format(
                L["Missed player"]:format(player.name, age), addonName,
                player.name, L["Congratulate"]))
    end
end

-- A click on the link. It stays in the chat, but only works once.
EventRegistry:RegisterCallback("SetItemRef", function(_, link)
    local name = link:match("^addon:" .. addonName .. ":(.+)$")
    if not name then return end

    local player = findMissed(name)
    if not player then
        DEFAULT_CHAT_FRAME:AddMessage(L["No longer missed"]:format(name))
    elseif ns.sendCongratulation(player) then
        tDeleteItem(missedPlayers(), player)
    end
end, addonName)

-- The game answers a whisper to an offline player with an error. A minute leaves
-- the time to write it, for those who only have the whisper opened.
local whispered = {}

function ns.watchWhisper(player)
    whispered[player.name] = player
    C_Timer.After(60, function() whispered[player.name] = nil end)
end

local function onSystemMessage(msg)
    for name, player in pairs(whispered) do
        if msg == ERR_CHAT_PLAYER_NOT_FOUND_S:format(name) then
            whispered[name] = nil
            ns.addMissed(player)
            DEFAULT_CHAT_FRAME:AddMessage(L["Player offline"]:format(name))
        end
    end
end

-- Before the settings are saved: the players still waiting would be lost, and
-- those of the debug button do not exist
local function onLogout()
    for _, players in ipairs({ns.pendingPlayers, ns.heldPlayers}) do
        for _, player in ipairs(players) do ns.addMissed(player) end
    end
    local missed = missedPlayers()
    for i = #missed, 1, -1 do
        if missed[i].isTest then table.remove(missed, i) end
    end
end

local f = CreateFrame("Frame")
f:RegisterEvent("CHAT_MSG_SYSTEM")
f:RegisterEvent("PLAYER_LOGOUT")
f:SetScript("OnEvent", function(_, event, msg)
    if event == "PLAYER_LOGOUT" then
        onLogout()
    elseif not issecretvalue(msg) then -- Forever hides the chat text in instances
        onSystemMessage(msg)
    end
end)

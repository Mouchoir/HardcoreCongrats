-- From the level 60 announcement to the whisper, on Era and on Forever.
-- Run from the repo root: luajit tests/level_60.lua

-- BROADCAST_LEVELUP in the game files of Era 1.15.9
local ANNOUNCEMENTS = {
    enUS = "%s has reached level %d!",
    deDE = "%s hat Stufe %d erreicht!",
    esES = "¡%s ha alcanzado el nivel %d!",
    esMX = "¡%s ha alcanzado el nivel %d!",
    frFR = "%s a atteint le niveau\194\160%d\194\160!",
    itIT = "%s has reached level %d!",
    koKR = "%s|1이;가; %d 레벨이 되었습니다!",
    ptBR = "%s chegou ao nível %d!",
    ruRU = "Гильдия \"%s\" достигает %d-го уровня!",
    zhCN = "%s达到了%d级！",
    zhTW = "%s已升到等級%d！",
}
-- Forever 1.60.2 has the same ones, but for Russian
local FOREVER_RUSSIAN = "%s достигает %d-го уровня!"

local OPTION_NAME = "Show Max Level Announcements"
local SECRET = {} -- like a Forever secret value: any use as text raises an error

local now, timers, frames, chat, whispers, openedWhisper, openedChat, heldKey, category
local callbacks, realm
local guild -- its members, unknown to the game until it asks for the list
local lockdown -- Forever forbids addon chat in instances

local function newFrame(name, parent)
    local frame = {scripts = {}, events = {}, shown = true, children = {}}
    if parent then table.insert(parent.children, frame) end
    setmetatable(frame, {__index = function(_, key)
        -- Any other widget method does nothing; other fields are nil
        if key:match("^[A-Z]") then return function() end end
    end})
    function frame:GetName() return name end
    function frame:GetParent() return parent end
    function frame:SetScript(script, handler) self.scripts[script] = handler end
    function frame:GetScript(script) return self.scripts[script] end
    function frame:HookScript(script, handler)
        local original = self.scripts[script]
        self.scripts[script] = function(...)
            if original then original(...) end
            handler(...)
        end
    end
    function frame:RegisterEvent(event) self.events[event] = true end
    function frame:Show() self.shown = true end
    function frame:Hide()
        if not self.shown then return end
        self.shown = false
        self:OnHide()
    end
    function frame:OnHide() -- what is inside goes with it
        if self.scripts.OnHide then self.scripts.OnHide(self) end
        for _, child in ipairs(self.children) do
            if child.shown then child:OnHide() end
        end
    end
    function frame:SetShown(shown)
        if shown then self:Show() else self:Hide() end
    end
    function frame:IsShown() return self.shown end
    function frame:IsVisible() return self.shown end
    function frame:SetText(text)
        assert(type(text) == "string", "SetText needs a string")
        self.text = text
    end
    function frame:GetText() return self.text end
    function frame:StartMoving() self.moving = true end
    function frame:StopMovingOrSizing() self.moving = false end
    function frame:GetPoint() return "CENTER", nil, "CENTER", 10, 20 end
    function frame:GetWidth() return 600 end
    function frame:GetTextWidth() return 80 end
    function frame:GetStringWidth() return 80 end
    function frame:GetUnboundedStringWidth() return 80 end
    function frame:CreateFontString(fontName) return newFrame(fontName, self) end
    function frame:CreateTexture() return newFrame(nil, self) end
    if name then _G[name] = frame end
    return frame
end

function CreateFrame(kind, name, parent)
    local frame = newFrame(name, parent)
    if kind == "EditBox" then
        frame.Left, frame.Middle, frame.Right = newFrame(), newFrame(), newFrame()
    end
    table.insert(frames, frame)
    return frame
end

UIParent = newFrame("UIParent")
DEFAULT_CHAT_FRAME = {AddMessage = function(_, text) table.insert(chat, text) end}
SlashCmdList = {}
unpack = unpack or table.unpack
GameTooltip = {IsOwned = function() return false end}
ScrollUtil = {InitScrollFrameWithScrollBar = function() end}
MinimalSliderWithSteppersMixin = {Event = {}, Label = {Right = 2}}
SETTINGS_DEFAULTS = "Defaults"
function InCombatLockdown() return false end
function IsShiftKeyDown() return heldKey == "SHIFT" end
function IsControlKeyDown() return heldKey == "CTRL" end
function IsAltKeyDown() return heldKey == "ALT" end
function issecretvalue(value) return value == SECRET end
function tDeleteItem(list, item)
    for i = #list, 1, -1 do
        if list[i] == item then table.remove(list, i) end
    end
end
function tContains(list, item)
    for _, value in ipairs(list) do
        if value == item then return true end
    end
    return false
end
EventRegistry = {
    RegisterCallback = function(_, event, run, owner)
        callbacks[event] = function(...) run(owner, ...) end
    end,
}
ERR_CHAT_PLAYER_NOT_FOUND_S = "No player named '%s' is currently playing."
function GetRealmName() return realm end
Settings = {
    RegisterCanvasLayoutCategory = function()
        category = {ID = 7, GetID = function(self) return self.ID end}
        return category
    end,
    RegisterAddOnCategory = function() end,
    OpenToCategory = function() end,
}

function GetTime() return now end
function time() return 1767225600 + math.floor(now) end
function SecondsToTime(seconds) return math.floor(seconds / 60) .. " min" end
C_Timer = {
    After = function(delay, run)
        table.insert(timers, {at = now + delay, run = run})
    end,
}
local function wait(seconds)
    local finish = now + seconds
    while true do
        local due
        for i, timer in ipairs(timers) do
            if timer.at <= finish and (not due or timer.at < timers[due].at) then due = i end
        end
        if not due then break end
        now = timers[due].at
        table.remove(timers, due).run()
    end
    now = finish
end

C_ChatInfo = {
    SendChatMessage = function(message, chatType, _, target)
        if chatType == "WHISPER" then chatType = chatType .. " " .. target end
        table.insert(whispers, chatType .. ": " .. message)
    end,
    InChatMessagingLockdown = function() return lockdown end,
}
ChatFrameUtil = {
    SendTell = function(name) openedWhisper = name end,
    OpenChat = function(text) openedChat = text end,
}
SLASH_GUILD1, GUILD = "/g", "Guild"
C_GuildInfo = {
    GuildRoster = function()
        guild.asked = guild.asked + 1
        C_Timer.After(1, function() guild.known = guild.members end)
    end,
    MemberExistsByName = function(name) return tContains(guild.known, name) end,
    CanSpeakInGuildChat = function() return guild.canSpeak end,
}

local function fire(event, ...)
    for _, frame in ipairs(frames) do
        if frame.events[event] then frame.scripts.OnEvent(frame, event, ...) end
    end
end

-- client: locale, forever, me (first name, surname), hardcore, optionOff, saved, realm,
-- guild (names of its members)
local function login(client)
    now, timers, frames, callbacks = 1000.7, {}, {}, {}
    realm = client.realm or "Stitches"
    chat, whispers, openedWhisper, openedChat, lockdown = {}, {}, nil, nil, false
    guild = {members = client.guild or {}, known = {}, canSpeak = true, asked = 0}

    local locale = client.locale or "enUS"
    function GetLocale() return locale end
    BROADCAST_LEVELUP = ANNOUNCEMENTS[locale]
    if client.forever and locale == "ruRU" then BROADCAST_LEVELUP = FOREVER_RUSSIAN end
    SHOW_MAX_LEVEL_ANNOUNCEMENT = OPTION_NAME

    local first, last = unpack(client.me or {"Myself"})
    function UnitName() return first, last end
    function GetUnitName() return last and first .. " " .. last or first end
    C_GameRules = {IsHardcoreActive = function() return client.hardcore ~= false end}
    C_CVar = {GetCVarBool = function(name)
        assert(name == "showMaxLevelAnnouncements")
        return not client.optionOff
    end}

    HardcoreCongratsDB, HardcoreCongratsLocalization = nil, nil
    local ns = {} -- shared by the files of the addon
    for line in io.lines(client.forever and "HardcoreCongrats_Camelot.toc" or "HardcoreCongrats.toc") do
        local file = line:match("^([^#].-%.lua)%s*$")
        if file then assert(loadfile((file:gsub("\\", "/"))))("HardcoreCongrats", ns) end
    end
    if client.saved then HardcoreCongratsDB = client.saved end
    fire("ADDON_LOADED", "HardcoreCongrats")
    fire("VARIABLES_LOADED")
end

local function announce(name)
    fire("CHAT_MSG_SYSTEM", BROADCAST_LEVELUP:format(name, 60))
end

local function press(script, button)
    local run = HardcoreCongratsButton.scripts[script]
    if run then run(HardcoreCongratsButton, button or "LeftButton") end
end
local function click(button, key)
    heldKey = key
    press("OnMouseDown", button)
    press("OnMouseUp", button)
    press("OnClick", button)
    heldKey = nil
end

local function command(text) SlashCmdList["HARDWARECONGRATS"](text) end
local function waiting() return HardcoreCongratsDragFrame:IsShown() end

local failed = 0
local function check(label, got, expected)
    local ok = got == expected
    if not ok then failed = failed + 1 end
    print((ok and "ok    " or "FAIL  ") .. label ..
              (ok and "" or (": got " .. tostring(got) .. ", expected " .. tostring(expected))))
end
local function scenario(label, run)
    local ok, message = pcall(run)
    if not ok then check(label .. " runs without error", message, nil) end
end

-- Every language
local locales = {}
for locale in pairs(ANNOUNCEMENTS) do table.insert(locales, locale) end
table.sort(locales)
for _, forever in ipairs({false, true}) do
    local name = forever and "Bob Smith" or "Bob"
    for _, locale in ipairs(locales) do
        local label = (forever and "Forever " or "Era ") .. locale
        scenario(label, function()
            login({locale = locale, forever = forever})
            announce(name)
            click()
            check(label .. ": whisper", whispers[1], "WHISPER " .. name .. ": GG!")
            check(label .. ": button gone", waiting(), false)
            command("debug")
            HardcoreCongratsDebugButton.scripts.OnClick(HardcoreCongratsDebugButton)
            check(label .. ": debug player", waiting(), true)
        end)
    end
end

-- Korean: the client may have picked one of the two particles already
for _, particle in ipairs({"%1", "%2"}) do
    scenario("Korean particle", function()
        login({locale = "koKR"})
        BROADCAST_LEVELUP = BROADCAST_LEVELUP:gsub("|1(.-);(.-);", particle)
        announce("Bob")
        click()
        check("Korean particle " .. particle, whispers[1], "WHISPER Bob: GG!")
    end)
end

scenario("other messages", function()
    login({forever = true})
    fire("CHAT_MSG_SYSTEM", "Bob has reached level 59!")
    fire("CHAT_MSG_SYSTEM", "Bob has gone offline.")
    check("other system messages ignored", waiting(), false)
    fire("CHAT_MSG_SYSTEM", SECRET)
    check("secret text ignored", waiting(), false)
end)

scenario("my own level 60", function()
    login({me = {"Bob"}})
    announce("Bob")
    check("my own level 60 on Era", waiting(), false)
    login({me = {"Bob", "Smith"}, forever = true})
    announce("Bob Smith")
    check("my own level 60 on Forever", waiting(), false)
    announce("Bob Jones")
    check("same first name, someone else", waiting(), true)
end)

for _, forever in ipairs({false, true}) do
    scenario("open whisper", function()
        login({forever = forever, saved = {messageType = 4}})
        announce("Bob Smith")
        click()
        check("whisper opened to the full name", openedWhisper, "Bob Smith")
        check("nothing sent", #whispers, 0)
    end)
end

scenario("debug", function()
    login({saved = {serverMessage = "Ann has reached level 60!"}})
    command("debug")
    HardcoreCongratsDebugButton.scripts.OnClick(HardcoreCongratsDebugButton)
    click()
    check("debug: nothing sent", #whispers, 0)
    check("debug: message shown", (chat[#chat] or ""):match("GG!"), "GG!")
    check("debug: made-up player gone", waiting(), false)
    check("debug: saved message untouched", HardcoreCongratsDB.serverMessage,
          "Ann has reached level 60!")
    HardcoreCongratsDebugButton.scripts.OnClick(HardcoreCongratsDebugButton)
    command("debug")
    click()
    check("debug switched off: still nothing sent", #whispers, 0)
    command("debug")
    announce("Bob")
    click()
    check("debug: a real player gets the whisper", whispers[1], "WHISPER Bob: GG!")
end)

scenario("many debug players", function()
    login({saved = {memoryDuration = 300}})
    local random, draws = math.random, 0
    math.random = function(...)
        draws = draws + 1
        assert(draws < 1000, "endless search for a new name")
        return random(...)
    end
    local ok, message = pcall(function()
        for _ = 1, 40 do
            HardcoreCongratsDebugButton.scripts.OnClick(HardcoreCongratsDebugButton)
        end
    end)
    math.random = random
    check("40 debug players", ok or message, true)
    for _ = 1, 39 do click() end
    check("39 of them clicked", waiting(), true)
    click()
    check("all of them clicked", waiting(), false)
end)

scenario("memory duration", function()
    login({saved = {memoryDuration = 5}})
    check("no timer without a player", #timers, 0)
    announce("Bob")
    wait(4.9)
    check("5 s: there after 4.9 s", waiting(), true)
    wait(0.2)
    check("5 s: gone after 5.1 s", waiting(), false)
    announce("Bob")
    wait(3)
    announce("Ann")
    wait(2.1)
    command("list")
    check("each player has their own time", chat[#chat - 1] .. "|" .. chat[#chat],
          "Players awaiting congratulations:|Ann")
    wait(3)
    check("all gone", waiting(), false)
    check("no timer left", #timers, 0)
end)

scenario("message too long or blank", function()
    login({saved = {messages = {{text = ("a"):rep(250) .. "<name>", on = true}}}})
    announce("Roberta")
    click()
    check("too long with the name: nothing sent", #whispers, 0)
    check("too long with the name: player kept", waiting(), true)
    check("too long with the name: reason given", #chat, 1)
    HardcoreCongratsDB.messages[1].text = "" -- while it is written in the options
    click()
    check("still blank: nothing sent", #whispers, 0)
    check("still blank: reason given", #chat, 2)
    HardcoreCongratsDB.messages[1].text = ("a"):rep(255)
    click()
    check("sent once corrected", #whispers, 1)
    check("player gone", waiting(), false)
end)

for _, messageType in ipairs({1, 4}) do
    scenario("chat lockdown", function()
        login({forever = true, saved = {messageType = messageType}})
        announce("Bob Smith")
        lockdown = true
        click()
        check("lockdown: nothing sent", #whispers, 0)
        check("lockdown: chat left alone", openedWhisper, nil)
        check("lockdown: player kept", waiting(), true)
        check("lockdown: reason given", #chat, 1)
    end)
end

scenario("game option", function()
    login({optionOff = true})
    check("option off: said at login", (chat[1] or ""):match(OPTION_NAME), OPTION_NAME)
    chat = {}
    command("")
    check("option off: said with /hcc", table.concat(chat):match(OPTION_NAME), OPTION_NAME)
    login({})
    check("option on: silent", #chat, 0)
    login({optionOff = true, hardcore = false})
    check("not a Hardcore realm: silent", #chat, 0)
end)

scenario("moving and skipping", function()
    login({})
    announce("Bob")
    click("LeftButton", "SHIFT")
    check("Shift+click: nothing sent", #whispers, 0)
    check("Shift+click: player kept", waiting(), true)

    heldKey = "SHIFT"
    press("OnMouseDown")
    check("Shift+click: moves the button", HardcoreCongratsDragFrame.moving, true)
    heldKey = nil
    press("OnMouseUp")
    press("OnClick")
    check("Shift released first: nothing sent", #whispers, 0)
    check("Shift released first: button dropped", HardcoreCongratsDragFrame.moving, false)
    check("Shift released first: position saved", HardcoreCongratsDB.dragFramePosition[4], 20)
    press("OnClick") -- as a key binding does, without the mouse
    check("next click sends", #whispers, 1)

    announce("Bob")
    heldKey = "SHIFT"
    press("OnMouseDown")
    heldKey = nil
    wait(11)
    check("time up during a move: button dropped", HardcoreCongratsDragFrame.moving, false)

    for _, skip in ipairs({{"RightButton"}, {"LeftButton", "ALT"}, {"LeftButton", "CTRL"}}) do
        announce("Ann")
        click(skip[1], skip[2])
        check(table.concat(skip, "+") .. ": player removed", waiting(), false)
        check(table.concat(skip, "+") .. ": nothing sent", #whispers, 1)
    end
end)

scenario("options category", function()
    login({})
    check("category keeps its number", type(category.ID), "number")
end)

scenario("message chosen in an older version", function()
    login({saved = {messageType = 3, customMessage = "Bravo!"}})
    announce("Bob")
    click()
    check("older version: still the message sent", whispers[1], "WHISPER Bob: Bravo!")
    command("reset")
    announce("Ann")
    click()
    check("reset: back to the first message", whispers[2], "WHISPER Ann: GG!")
end)

scenario("options page", function()
    login({})
    for i = 1, #frames do
        local onShow = frames[i].scripts.OnShow
        if onShow then onShow(frames[i]) end
    end
    check("options page: the list of messages is there", #(HardcoreCongratsDB.messages or {}), 5)
end)

scenario("names in a message", function()
    local saved = {messages = {{text = "GG <name>, from {Me}! <you>", on = true}}}
    login({saved = saved})
    announce("Bob")
    click()
    check("names on Era", whispers[1], "WHISPER Bob: GG Bob, from Myself! <you>")
    login({saved = saved, forever = true, me = {"Ann", "Lee"}})
    announce("Bob Smith")
    click()
    check("names on Forever", whispers[1],
          "WHISPER Bob Smith: GG Bob Smith, from Ann Lee! <you>")
end)

scenario("random message", function()
    login({saved = {messages = {{text = "A", on = true}, {text = "B", on = false},
                                {text = "C", on = true}}}})
    local random, draw = math.random, 0
    math.random = function(count)
        draw = draw % count + 1
        return draw
    end
    for _, name in ipairs({"Ann", "Bob", "Carl"}) do
        announce(name)
        click()
    end
    math.random = random
    check("every ticked message, and only those", table.concat(whispers, "|"),
          "WHISPER Ann: A|WHISPER Bob: C|WHISPER Carl: A")
end)

-- The lines of /hcc list about missed players; the last line is about the others
local function missed()
    chat = {}
    command("list")
    table.remove(chat)
    return chat
end
local function clickLink(line)
    callbacks.SetItemRef(line:match("|H(.-)|h"), line, "LeftButton")
end
local function pressDebug()
    HardcoreCongratsDebugButton.scripts.OnClick(HardcoreCongratsDebugButton)
end
local function playerNotFound(name)
    fire("CHAT_MSG_SYSTEM", ERR_CHAT_PLAYER_NOT_FOUND_S:format(name))
end

scenario("missed player", function()
    login({})
    check("nobody missed: no line", #missed(), 0)
    announce("Bob")
    wait(7200)
    local line = missed()[2]
    check("missed: listed with a link", line,
          "Bob, 119 min ago |cff78c8ff|Haddon:HardcoreCongrats:Bob|h[Congratulate!]|h|r")
    callbacks.SetItemRef("addon:SomeOtherAddon:Bob")
    check("another addon's link ignored", #whispers, 0)
    lockdown = true
    clickLink(line)
    lockdown = false
    check("chat locked: nothing sent", #whispers, 0)
    check("chat locked: still listed", #missed(), 2)
    clickLink(line)
    check("link: whisper", whispers[1], "WHISPER Bob: GG!")
    check("link: no longer listed", #missed(), 0)
    clickLink(line)
    check("link clicked again: nothing sent", #whispers, 1)
    check("link clicked again: said", chat[#chat], "Bob is no longer in the list.")

    announce("Ann")
    click("RightButton")
    wait(11)
    check("skipped, not missed", #missed(), 0)
    announce("Carl")
    announce("Carl")
    wait(11)
    check("announced twice, missed once", #missed(), 2)
    clickLink(missed()[2])
    announce("Bob Smith")
    wait(11)
    clickLink(missed()[2])
    check("link with a full name", whispers[#whispers], "WHISPER Bob Smith: GG!")
end)

scenario("missed players, saved", function()
    login({})
    for i = 1, 25 do announce("Bob" .. string.char(96 + i)) end
    wait(11)
    check("20 at most", #missed(), 21)
    check("the most recent ones", missed()[2]:match("^%a+"), "Bobf")
    local saved = HardcoreCongratsDB
    login({saved = saved, realm = "Nek'Rosh"})
    check("not on another realm", #missed(), 0)
    login({saved = saved})
    check("still there after a login", #missed(), 21)
end)

scenario("offline player", function()
    login({})
    announce("Bob")
    click()
    playerNotFound("Ann")
    fire("CHAT_MSG_SYSTEM", SECRET)
    check("the error names someone else", #missed(), 0)
    playerNotFound("Bob")
    check("offline: said", chat[#chat], "Bob is offline and stays in /hcc list.")
    wait(3600)
    clickLink(missed()[2])
    check("offline: whispered again", #whispers, 2)
    playerNotFound("Bob")
    check("offline again: still there, with its age", (missed()[2] or ""):match("60 min ago"),
          "60 min ago")
    clickLink(missed()[2])
    wait(61)
    playerNotFound("Bob") -- a whisper of the player's own, later
    check("online at last: not listed", #missed(), 0)

    HardcoreCongratsDB.messageType = 4
    announce("Ann")
    click()
    wait(45) -- the player writes the message
    playerNotFound("Ann")
    check("open whisper, offline: listed", #missed(), 2)
end)

for _, forever in ipairs({false, true}) do
    local name = forever and "Bob Smith" or "Bob"
    local function loginInGuild(saved)
        login({forever = forever, guild = {name}, saved = saved})
    end

    scenario("guild chat", function()
        loginInGuild()
        guild.known = guild.members -- the guild window was opened
        announce(name)
        wait(2)
        click()
        check("guild chat off: whisper", whispers[1], "WHISPER " .. name .. ": GG!")
        check("guild chat off: the list of members is not asked for", guild.asked, 0)

        loginInGuild({guildChat = true})
        announce(name)
        announce("Ann")
        wait(2)
        click()
        click()
        check("a guild member, then someone else", table.concat(whispers, "|"),
              "GUILD: GG!|WHISPER Ann: GG!")
        check("guild member: button gone", waiting(), false)
        playerNotFound(name)
        check("guild member: not taken for a failed whisper", #missed(), 0)

        announce(name)
        lockdown = true
        click()
        check("guild chat locked: nothing sent", #whispers, 2)
        check("guild chat locked: player kept", waiting(), true)
        lockdown, guild.canSpeak = false, false
        click()
        check("my rank cannot write there: whisper", whispers[3], "WHISPER " .. name .. ": GG!")
    end)

    scenario("missed guild member", function()
        loginInGuild({guildChat = true})
        announce(name)
        wait(11)
        loginInGuild(HardcoreCongratsDB)
        local line = missed()[2]
        wait(2)
        clickLink(line)
        check("missed guild member, after another login", whispers[1], "GUILD: GG!")
        check("missed guild member: no longer listed", #missed(), 0)
    end)

    scenario("guild chat, no message ticked", function()
        loginInGuild({guildChat = true, messageType = 4})
        announce(name)
        announce("Ann")
        wait(2)
        click()
        check("guild member: the guild chat opens", openedChat, "/g ")
        check("guild member: not the whisper", openedWhisper, nil)
        click()
        check("someone else: the whisper opens", openedWhisper, "Ann")
        SLASH_GUILD1 = "/h" -- in Spanish, where /g is not the first one
        announce(name)
        click()
        SLASH_GUILD1 = "/g"
        check("guild member: the command of the game's language", openedChat, "/h ")
        check("nothing sent", #whispers, 0)
    end)

    scenario("debug with a name", function()
        loginInGuild({guildChat = true})
        command("debug " .. name)
        wait(2)
        click()
        check("debug with a name: nothing sent", #whispers, 0)
        check("debug with a name: a guild member", chat[#chat]:match("nothing sent%. (.+)"),
              name .. " would have received in the guild chat: GG!")
        command("debug Ann")
        click()
        check("debug with a name: someone else", chat[#chat]:match("nothing sent%. (.+)"),
              "Ann would have received by whisper: GG!")
    end)
end

scenario("logout", function()
    login({saved = {memoryDuration = 300}})
    announce("Bob")
    pressDebug()
    fire("PLAYER_LOGOUT")
    local saved = HardcoreCongratsDB.missed["Stitches"]
    check("logout: the player on the button is saved", saved[1].name, "Bob")
    check("logout: the debug player is not", #saved, 1)

    login({saved = {waitForCombatEnd = true}})
    fire("PLAYER_REGEN_DISABLED")
    announce("Ann")
    fire("PLAYER_LOGOUT")
    check("reload during a fight: the player is saved",
          #HardcoreCongratsDB.missed["Stitches"], 1)
end)

scenario("missed debug player", function()
    login({})
    pressDebug()
    wait(11)
    clickLink(missed()[2])
    check("debug: missed, nothing sent", #whispers, 0)
    check("debug: missed, message shown", (chat[#chat] or ""):match("GG!"), "GG!")
end)

scenario("debug guild member", function()
    local function pressGuildDebug()
        HardcoreCongratsGuildDebugButton.scripts.OnClick(HardcoreCongratsGuildDebugButton)
    end
    local function received() return (chat[#chat] or ""):match("would have received (.+)") end

    login({saved = {guildChat = true, waitForCombatEnd = true}})
    guild.canSpeak = false -- a character without a guild can try too
    pressGuildDebug()
    click()
    check("debug guild member: message", received(), "in the guild chat: GG!")
    pressDebug()
    click()
    check("debug player, guild option on: message", received(), "by whisper: GG!")
    fire("PLAYER_REGEN_DISABLED")
    pressGuildDebug()
    fire("PLAYER_REGEN_ENABLED")
    wait(11)
    clickLink(missed()[2])
    check("debug guild member: after a fight, then missed", received(), "in the guild chat: GG!")

    HardcoreCongratsDB.messageType = 4
    pressGuildDebug()
    click()
    check("debug guild member, no message ticked: guild chat", openedChat, "/g ")
    check("debug guild member, no message ticked: no whisper", openedWhisper, nil)
    openedChat = nil
    pressDebug()
    click()
    check("debug player, no message ticked: whisper", openedWhisper ~= nil, true)
    check("debug player, no message ticked: no guild chat", openedChat, nil)

    HardcoreCongratsDB.messageType, HardcoreCongratsDB.guildChat = 2, false
    pressGuildDebug()
    click()
    check("debug guild member, guild option off: message", received(), "by whisper: GG!")
    check("debug guild member: nothing sent", #whispers, 0)
end)

scenario("end of combat", function()
    login({})
    fire("PLAYER_REGEN_DISABLED")
    announce("Bob")
    check("option off: shown during the fight", waiting(), true)

    login({saved = {waitForCombatEnd = true}})
    announce("Ann")
    announce("Zoe")
    check("option on, no fight: shown", waiting(), true)
    wait(5)
    fire("PLAYER_REGEN_DISABLED")
    check("fight: button gone", waiting(), false)
    announce("Bob")
    wait(60)
    check("fight: still no button", waiting(), false)
    check("fight: nobody missed", #missed(), 0)
    fire("PLAYER_REGEN_ENABLED")
    chat = {}
    command("list")
    check("end of the fight: all there, in order", table.concat(chat, "|"),
          "Players awaiting congratulations:|Ann|Zoe|Bob")
    wait(9.9)
    check("end of the fight: the whole time again", waiting(), true)
    wait(0.2)
    check("then missed as usual", #missed(), 4)
    fire("PLAYER_REGEN_DISABLED")
    fire("PLAYER_REGEN_ENABLED")
    check("next fight: nobody comes back", waiting(), false)
end)

scenario("key bindings", function()
    login({locale = "frFR"})
    local press, names = {}, {}
    local xml = assert(io.open("Bindings.xml")):read("*a")
    for name, body in xml:gmatch('<Binding name="(.-)".->(.-)</Binding>') do
        press[name] = assert(loadstring(body))
        table.insert(names, _G["BINDING_NAME_" .. name])
    end
    check("keys: names", table.concat(names, "|"),
          "Féliciter le premier joueur en attente|Passer le premier joueur en attente")
    press.HARDCORECONGRATS_CONGRATULATE()
    press.HARDCORECONGRATS_SKIP()
    check("keys: nobody waits, nothing happens", #whispers + #chat, 0)
    announce("Bob")
    heldKey = "CTRL"
    press.HARDCORECONGRATS_CONGRATULATE()
    heldKey = nil
    check("keys: congratulate, even with Ctrl", whispers[1], "WHISPER Bob: GG!")
    check("keys: player gone", waiting(), false)
    announce("Ann")
    press.HARDCORECONGRATS_SKIP()
    check("keys: skip", waiting(), false)
    check("keys: skip sends nothing", #whispers, 1)

    announce("Ann")
    announce("Carl")
    announce("Dave")
    click()
    press.HARDCORECONGRATS_CONGRATULATE()
    check("the oldest first, on the button and with the key",
          whispers[2] .. "|" .. whispers[3], "WHISPER Ann: GG!|WHISPER Carl: GG!")
end)

-- Forever reads its own TOC: same files, same version
scenario("TOC files", function()
    local texts = {}
    for i, toc in ipairs({"HardcoreCongrats.toc", "HardcoreCongrats_Camelot.toc"}) do
        local lines = {}
        for line in io.lines(toc) do
            if not line:match("^## Interface:") then table.insert(lines, line) end
        end
        texts[i] = table.concat(lines, "\n")
    end
    check("both TOC files agree", texts[2], texts[1])
end)

print(failed == 0 and "all passed" or failed .. " failed")
os.exit(failed == 0 and 0 or 1)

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

local now, timers, frames, chat, whispers, openedWhisper, heldKey, category
local lockdown -- Forever forbids addon chat in instances

local function newFrame(name, parent)
    local frame = {scripts = {}, events = {}, shown = true}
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
        local wasShown = self.shown
        self.shown = false
        if wasShown and self.scripts.OnHide then self.scripts.OnHide(self) end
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
    function frame:GetHeight() return 700 end
    function frame:CreateFontString(fontName) return newFrame(fontName, self) end
    if name then _G[name] = frame end
    return frame
end

function CreateFrame(_, name, parent)
    local frame = newFrame(name, parent)
    if name then
        for _, child in ipairs({"Text", "ScrollBar", "ScrollBarScrollUpButton",
                                "ScrollBarScrollDownButton"}) do
            newFrame(name .. child, frame)
        end
    end
    table.insert(frames, frame)
    return frame
end

UIParent = newFrame("UIParent")
DEFAULT_CHAT_FRAME = {AddMessage = function(_, text) table.insert(chat, text) end}
SlashCmdList = {}
unpack = unpack or table.unpack
for _, name in ipairs({"SetWidth", "SetText", "Initialize", "AddButton"}) do
    _G["UIDropDownMenu_" .. name] = function() end
end
function IsShiftKeyDown() return heldKey == "SHIFT" end
function IsControlKeyDown() return heldKey == "CTRL" end
function IsAltKeyDown() return heldKey == "ALT" end
function issecretvalue(value) return value == SECRET end
function tDeleteItem(list, item)
    for i = #list, 1, -1 do
        if list[i] == item then table.remove(list, i) end
    end
end
Settings = {
    RegisterCanvasLayoutCategory = function()
        category = {ID = 7}
        return category
    end,
    RegisterAddOnCategory = function() end,
}

function GetTime() return now end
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
        table.insert(whispers, chatType .. " " .. target .. ": " .. message)
    end,
    InChatMessagingLockdown = function() return lockdown end,
}
ChatFrameUtil = {SendTell = function(name) openedWhisper = name end}

local function fire(event, ...)
    for _, frame in ipairs(frames) do
        if frame.events[event] then frame.scripts.OnEvent(frame, event, ...) end
    end
end

-- client: locale, forever, me (first name, surname), hardcore, optionOff, saved
local function login(client)
    now, timers, frames = 1000.7, {}, {}
    chat, whispers, openedWhisper, lockdown = {}, {}, nil, false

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
    for line in io.lines(client.forever and "HardcoreCongrats_Camelot.toc" or "HardcoreCongrats.toc") do
        local file = line:match("^([^#].-%.lua)%s*$")
        if file then assert(loadfile((file:gsub("\\", "/"))))("HardcoreCongrats", {}) end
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
local function lastPlayer()
    HardcoreCongratsConfigPanel.scripts.OnShow(HardcoreCongratsConfigPanel)
    return HardcoreCongratsConfigPanelLastPlayer.text
end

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
    chat = {}
    command("list")
    check("each player has their own time", table.concat(chat, "|"),
          "Players awaiting congratulations:|Ann")
    wait(3)
    check("all gone", waiting(), false)
    check("no timer left", #timers, 0)
end)

local placeholder = "Type your custom message here"
for label, message in pairs({["empty"] = "", ["spaces"] = "   ", ["example text"] = placeholder,
                             ["256 bytes"] = ("a"):rep(256)}) do
    scenario("custom message", function()
        login({saved = {messageType = 3, customMessage = message}})
        announce("Bob")
        click()
        check(label .. ": nothing sent", #whispers, 0)
        check(label .. ": player kept", waiting(), true)
        check(label .. ": reason given", #chat, 1)
        HardcoreCongratsDB.customMessage = ("a"):rep(255)
        click()
        check(label .. ": sent once corrected", #whispers, 1)
        check(label .. ": player gone", waiting(), false)
    end)
end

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

scenario("last player", function()
    login({saved = {serverMessage = "Ann has reached level 60!"}})
    check("last player after a login", lastPlayer(), "Ann")
    announce("Bob")
    announce("Carl")
    click()
    check("last player is the newest, congratulated or not", lastPlayer(), "Carl")
    login({})
    check("no player yet", lastPlayer(), "None")
end)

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

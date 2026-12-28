-- A stand-in for what the addon uses of the game, shared by the tests.
-- It copies the habits of the real one that have already broken the addon:
-- - the files run first, then come the saved settings, then ADDON_LOADED
-- - OnTextChanged fires after SetText, not during it
-- - a box filled while it is hidden stays blank, even once the same text is set
--   again (seen in game)
local wow = {}

local timers, heldKey, page, canvas

local Frame = {}
local metatable = {__index = function(_, key)
    -- Any other widget method does nothing; other fields are nil
    return Frame[key] or (key:match("^[A-Z]") and function() end or nil)
end}

local function newRegion(kind, parent)
    return setmetatable({kind = kind, parent = parent, scripts = {}, events = {},
                         points = {}, shown = true}, metatable)
end

function Frame:GetParent() return self.parent end
function Frame:SetScript(script, handler) self.scripts[script] = handler end
function Frame:HookScript(script, handler)
    local original = self.scripts[script]
    self.scripts[script] = function(...)
        if original then original(...) end
        handler(...)
    end
end
function Frame:Run(script, ...)
    if self.scripts[script] then self.scripts[script](self, ...) end
end
function Frame:RegisterEvent(event) self.events[event] = true end
function Frame:IsShown() return self.shown end
function Frame:IsVisible()
    return self.shown and (not self.parent or self.parent:IsVisible())
end
function Frame:SetShown(shown)
    local before = {}
    for _, frame in ipairs(wow.frames) do before[frame] = frame:IsVisible() end
    self.shown = shown
    for _, frame in ipairs(wow.frames) do
        if frame:IsVisible() ~= before[frame] then
            frame:Run(before[frame] and "OnHide" or "OnShow")
        end
    end
end
function Frame:Show() self:SetShown(true) end
function Frame:Hide() self:SetShown(false) end
function Frame:SetText(text)
    assert(type(text) == "string", "SetText needs a string")
    if text ~= self.text then self.blank = not self:IsVisible() end
    self.text, self.dirty = text, true
end
function Frame:GetText() return self.text end
function Frame:SetCursorPosition(position) self.cursor = position end
function Frame:SetChecked(checked) self.checked = checked end
function Frame:GetChecked() return self.checked end
function Frame:ClearAllPoints() self.points = {} end
function Frame:SetPoint(...) table.insert(self.points, {...}) end
function Frame:GetPoint() return "TOPLEFT", nil, "TOPLEFT", 10, -20 end -- where a move ends
function Frame:StartMoving() self.moving = true end
function Frame:StopMovingOrSizing() self.moving = false end
function Frame:SetSize(width, height) self.width, self.height = width, height end
function Frame:SetHeight(height) self.height = height end
function Frame:GetWidth() return self.width or 0 end
function Frame:SetFrameStrata(strata) self.strata = strata end
function Frame:GetCenter() return 0, 0 end
function Frame:GetTextWidth() return 80 end
function Frame:GetStringWidth() return 80 end
function Frame:GetUnboundedStringWidth() return 80 end
function Frame:CreateFontString()
    local text = newRegion("FontString", self)
    table.insert(wow.frames, text)
    return text
end
function Frame:CreateTexture() return newRegion("Texture", self) end
function Frame:GetNormalTexture() return newRegion("Texture", self) end
function Frame:GetPushedTexture() return newRegion("Texture", self) end

-- The game's slider stays between its ends, and tells each change of value,
-- even one made by Init, except in the first Init
local Slider = {}
function Slider:Init(value, low, high, _, formatters)
    self.low, self.high = low, high
    self:SetValue(value)
    self.format = formatters[MinimalSliderWithSteppersMixin.Label.Right]
    self.label = self.format(value)
end
function Slider:RegisterCallback(_, run, owner) self.run, self.owner = run, owner end
function Slider:SetValue(value)
    value = math.max(self.low, math.min(self.high, value))
    if value == self.value then return end
    self.value = value
    if self.format then
        self.label = self.format(value)
        self.run(self.owner, value)
    end
end
MinimalSliderWithSteppersMixin = {Event = {OnValueChanged = "OnValueChanged"}, Label = {Right = 2}}
D_SECONDS = "%d seconds"

function CreateFrame(kind, name, parent, template)
    local frame = newRegion(kind, parent)
    if kind == "EditBox" then
        for _, border in ipairs({"Left", "Middle", "Right"}) do frame[border] = frame:CreateTexture() end
    end
    if template == "MinimalSliderWithSteppersTemplate" then
        for key, method in pairs(Slider) do frame[key] = method end
    end
    if name then _G[name] = frame end
    table.insert(wow.frames, frame)
    return frame
end

unpack = unpack or table.unpack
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
function issecretvalue() return false end
function GetLocale() return "enUS" end
function GetUnitName() return "Myself" end
function GetRealmName() return "Stitches" end
function time() return 1767225600 + wow.now end
function GetTime() return wow.now end
function IsShiftKeyDown() return heldKey == "SHIFT" end
function IsControlKeyDown() return heldKey == "CTRL" end
function IsAltKeyDown() return heldKey == "ALT" end
function InCombatLockdown() return wow.inCombat end
C_ChatInfo = {
    SendChatMessage = function(message, _, _, target) table.insert(wow.whispers, (target or "guild") .. ": " .. message) end,
    InChatMessagingLockdown = function() return false end,
}
ChatFrameUtil = {SendTell = function(name) wow.openedChat = name end}
C_GuildInfo = { -- Ann is a member of my guild
    GuildRoster = function() end,
    CanSpeakInGuildChat = function() return true end,
    MemberExistsByName = function(name) return name == "Ann" end,
}
C_GameRules = {IsHardcoreActive = function() return true end}
C_CVar = {GetCVarBool = function() return true end}
EventRegistry = {RegisterCallback = function() end}
BROADCAST_LEVELUP = "%s has reached level %d!"
ERR_CHAT_PLAYER_NOT_FOUND_S = "No player named '%s' is currently playing."
function StaticPopup_ShowGenericConfirmation(_, accept) wow.accept = accept end
C_Timer = {After = function(delay, run) table.insert(timers, {at = wow.now + delay, run = run}) end}
DEFAULT_CHAT_FRAME = {AddMessage = function(_, text) table.insert(wow.chat, text) end}
ScrollUtil = {InitScrollFrameWithScrollBar = function() end}
SETTINGS_DEFAULTS, ERR_NOT_IN_COMBAT, GUILD = "Defaults", "Not in combat", "Guild"
Settings = {
    RegisterCanvasLayoutCategory = function(frame)
        page = frame
        return {GetID = function() return 7 end}
    end,
    RegisterAddOnCategory = function() end,
    OpenToCategory = function(id)
        assert(id == 7, "the game wants the number of the category")
        page.parent = canvas
        page:Show()
    end,
}
GameTooltip = {
    SetOwner = function(self, owner) self.owner, self.lines = owner, {} end,
    IsOwned = function(self, frame) return self.owner == frame end,
    SetPoint = function() end,
    SetText = function(self, text) self.lines = {text} end,
    AddLine = function(self, text) table.insert(self.lines, text) end,
    Show = function() end,
    Hide = function(self) self.owner = nil end,
}

function wow.fire(event, ...)
    for _, frame in ipairs(wow.frames) do
        if frame.events[event] then frame:Run("OnEvent", event, ...) end
    end
end

-- What the game does between two images: late events, then the timers
function wow.wait(seconds)
    wow.now = wow.now + (seconds or 0)
    for _, frame in ipairs(wow.frames) do
        if frame.kind == "EditBox" and frame.dirty then
            frame.dirty = false
            frame:Run("OnTextChanged", false)
        end
    end
    local due, later = {}, {}
    for _, timer in ipairs(timers) do
        table.insert(timer.at <= wow.now and due or later, timer)
    end
    timers = later
    for _, timer in ipairs(due) do timer.run() end
end

function wow.login(saved)
    wow.frames, wow.whispers, wow.chat, timers = {}, {}, {}, {}
    wow.now, wow.inCombat, wow.openedChat, wow.accept, GameTooltip.owner = 1000, false, nil, nil, nil
    SlashCmdList = {}
    UIParent, canvas = newRegion("Frame"), newRegion("Frame")
    HardcoreCongratsDB = nil

    local shared = {}
    for line in io.lines("HardcoreCongrats.toc") do
        local file = line:match("^([^#].-%.lua)%s*$")
        if file then assert(loadfile((file:gsub("\\", "/"))))("HardcoreCongrats", shared) end
    end
    if saved then HardcoreCongratsDB = saved end
    wow.fire("ADDON_LOADED", "HardcoreCongrats")
    wow.fire("ADDON_LOADED", "SomeOtherAddon")
    wow.wait()
end

function wow.command(text)
    SlashCmdList["HARDWARECONGRATS"](text)
    wow.wait()
end

function wow.type(box, text)
    box.text = text
    box:Run("OnTextChanged", true)
    wow.wait()
end

-- key: held at the press; it is released before the mouse with releaseFirst
function wow.click(frame, mouseButton, key, releaseFirst)
    mouseButton, heldKey = mouseButton or "LeftButton", key
    frame:Run("OnMouseDown", mouseButton)
    if releaseFirst then heldKey = nil end
    frame:Run("OnMouseUp", mouseButton)
    if frame.kind == "CheckButton" then frame.checked = not frame.checked end
    frame:Run("OnClick", mouseButton)
    heldKey = nil
    wow.wait()
end

function wow.press(frame, key)
    heldKey = key
    frame:Run("OnMouseDown", "LeftButton")
    heldKey = nil
end

-- What a text names: the button that says it, or else the control beside it
function wow.control(text)
    local label
    for _, frame in ipairs(wow.frames) do
        if frame.text == text then label = frame end
    end
    assert(label, "nothing says " .. text)
    if label.kind ~= "FontString" then return label end
    for _, frame in ipairs(wow.frames) do
        if frame.parent == label.parent and frame.kind ~= "FontString" then return frame end
    end
    return label.parent
end

local failed = 0
function wow.check(label, got, expected)
    local ok = got == expected
    if not ok then failed = failed + 1 end
    print((ok and "ok    " or "FAIL  ") .. label ..
              (ok and "" or (": got " .. tostring(got) .. ", expected " .. tostring(expected))))
end
function wow.finish()
    print(failed == 0 and "all passed" or failed .. " failed")
    os.exit(failed == 0 and 0 or 1)
end

return wow

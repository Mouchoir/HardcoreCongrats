-- Settings must survive a login. Run from the repo root: luajit tests/saved_settings.lua
-- Follows the client's order: addon files, then saved variables, then
-- ADDON_LOADED; an edit box fires OnTextChanged after the SetText, not during it.
-- Seen in game: a box filled while the options are closed opens blank, and the
-- same text set again does not bring it back.

local editBoxes, eventFrames, optionsOpen

local function newFrame(kind, name)
    local frame = {kind = kind, name = name, scripts = {}, events = {}}
    setmetatable(frame, {__index = function(_, key)
        -- Any other widget method does nothing; other fields are nil
        if key:match("^[A-Z]") then return function() end end
    end})
    function frame:GetName() return name end
    function frame:SetScript(script, handler) self.scripts[script] = handler end
    function frame:RegisterEvent(event) self.events[event] = true end
    function frame:SetText(text)
        assert(type(text) == "string", "SetText needs a string")
        if text ~= self.text then self.blank = not optionsOpen end
        self.text, self.dirty = text, true
    end
    function frame:GetText() return self.text end
    function frame:SetCursorPosition(position) self.cursor = position end
    function frame:SetChecked(checked) self.checked = checked end
    function frame:GetChecked() return self.checked end
    function frame:ClearAllPoints() self.points = {} end
    function frame:SetPoint(...)
        self.points = self.points or {}
        table.insert(self.points, {...})
    end
    function frame:IsVisible() return optionsOpen end
    function frame:GetWidth() return 600 end
    function frame:GetHeight() return 700 end
    function frame:CreateFontString(fontName) return newFrame("FontString", fontName) end
    return frame
end

function CreateFrame(kind, name)
    local frame = newFrame(kind, name)
    if name then
        _G[name] = frame
        for _, child in ipairs({"Text", "ScrollBar", "ScrollBarScrollUpButton",
                                "ScrollBarScrollDownButton"}) do
            _G[name .. child] = newFrame("Region", name .. child)
        end
    end
    if kind == "EditBox" then table.insert(editBoxes, frame) end
    table.insert(eventFrames, frame)
    return frame
end

UIParent = newFrame("Frame", "UIParent")
function GetLocale() return "enUS" end
function getglobal(name) return _G[name] end
DEFAULT_CHAT_FRAME = {AddMessage = function() end}
SlashCmdList = {}
C_Timer = {NewTicker = function() end}
time = os.time
unpack = unpack or table.unpack
for _, name in ipairs({"SetWidth", "SetText", "Initialize", "AddButton"}) do
    _G["UIDropDownMenu_" .. name] = function() end
end

local function textChangedEvents()
    for _, box in ipairs(editBoxes) do
        if box.dirty and box.scripts.OnTextChanged then
            box.scripts.OnTextChanged(box, false)
        end
        box.dirty = false
    end
end

local function openOptions()
    optionsOpen = true
    HardcoreCongratsConfigPanel.scripts.OnShow(HardcoreCongratsConfigPanel)
    textChangedEvents()
end

local function login(saved)
    editBoxes, eventFrames, optionsOpen = {}, {}, false
    HardcoreCongratsDB = nil
    for _, file in ipairs({"Localization/enUS.lua", "HardcoreCongrats.lua"}) do
        assert(loadfile(file))("HardcoreCongrats", {})
    end
    if saved then HardcoreCongratsDB = saved end
    for _, addon in ipairs({"HardcoreCongrats", "SomeOtherAddon"}) do
        for _, frame in ipairs(eventFrames) do
            if frame.events.ADDON_LOADED then
                frame.scripts.OnEvent(frame, "ADDON_LOADED", addon)
            end
        end
    end
    textChangedEvents()
end

local failed = 0
local function check(label, got, expected)
    local ok = got == expected
    if not ok then failed = failed + 1 end
    print((ok and "ok    " or "FAIL  ") .. label ..
              (ok and "" or (": got " .. tostring(got) .. ", expected " .. tostring(expected))))
end

local function position()
    local points = HardcoreCongratsDragFrame.points
    local p = points[#points]
    return #points .. " " .. tostring(p[1]) .. " " .. tostring(p[3]) .. " " ..
               tostring(p[4]) .. " " .. tostring(p[5])
end

-- Saved settings come back, on screen too
login({selectedMessage = "w00t <3", customMessage = "Bravo!", messageType = 3,
       serverMessage = "Bob has reached level 60!", memoryDuration = 60,
       dragFramePosition = {"TOPLEFT", "TOPLEFT", 40, -50}, instructionShown = false})
check("custom message kept", HardcoreCongratsDB.customMessage, "Bravo!")
openOptions()
check("custom message still kept", HardcoreCongratsDB.customMessage, "Bravo!")
check("custom message in its box", HardcoreCongratsCustomMessageEditBox.text, "Bravo!")
check("custom message visible", HardcoreCongratsCustomMessageEditBox.blank, false)
check("custom message from its start", HardcoreCongratsCustomMessageEditBox.cursor, 0)
check("message type kept", HardcoreCongratsDB.messageType, 3)
check("memory duration kept", HardcoreCongratsDB.memoryDuration, 60)
check("hint not shown again", HardcoreCongratsDB.instructionShown, false)
check("button position restored", position(), "1 TOPLEFT TOPLEFT 40 -50")

-- What the player types is saved
HardcoreCongratsCustomMessageEditBox.text = "Typed"
HardcoreCongratsCustomMessageEditBox.scripts.OnTextChanged(HardcoreCongratsCustomMessageEditBox, true)
check("typed message saved", HardcoreCongratsDB.customMessage, "Typed")

-- First login: defaults, with nothing in them the client cannot write to disk
login(nil)
check("default position", position(), "1 CENTER CENTER 0 0")
for _, value in ipairs(HardcoreCongratsDB.dragFramePosition) do
    check("position is plain data", type(value) ~= "table", true)
end

-- 2.3 saved UIParent inside the default position; 1.0 had fewer settings
login({selectedMessage = "GG!", memoryDuration = 30,
       dragFramePosition = {"CENTER", {}, "CENTER", 0, 0}})
check("2.3 position repaired", position(), "1 CENTER CENTER 0 0")
check("old setting kept", HardcoreCongratsDB.memoryDuration, 30)
check("missing setting filled", HardcoreCongratsDB.messageType, 1)

-- Reset, with the options closed then open
for _, open in ipairs({false, true}) do
    local when = open and " (options open)" or " (options closed)"
    login({customMessage = "Bravo!", dragFramePosition = {"TOPLEFT", "TOPLEFT", 40, -50}})
    if open then openOptions() end
    SlashCmdList["HARDWARECONGRATS"]("reset")
    if not open then openOptions() end
    check("reset message" .. when, HardcoreCongratsCustomMessageEditBox.text, "Type your custom message here")
    check("reset message visible" .. when, HardcoreCongratsCustomMessageEditBox.blank, false)
    check("reset position" .. when, position(), "1 CENTER CENTER 0 0")
end

print(failed == 0 and "all passed" or failed .. " failed")
os.exit(failed == 0 and 0 or 1)

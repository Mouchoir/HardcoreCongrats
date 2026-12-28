-- The list of messages: what an older version leaves, what is sent, the rows on
-- the options page. Run from the repo root: luajit tests/messages.lua
-- Seen in game: a box filled while its page is closed opens blank, and the same
-- text set again does not bring it back; a row made during a click only shows its
-- checkbox.

local ns, page, frames, pageOpen, focused

local function run(frame, script, ...)
    if frame.scripts[script] then frame.scripts[script](frame, ...) end
end

local function newFrame(kind, parent, template)
    local frame = {kind = kind, parent = parent, template = template, scripts = {}, shown = true}
    setmetatable(frame, {__index = function(_, key)
        -- Any other widget method does nothing; other fields are nil
        if key:match("^[A-Z]") then return function() end end
    end})
    function frame:SetScript(script, handler) self.scripts[script] = handler end
    function frame:HookScript(script, handler)
        local original = self.scripts[script]
        self.scripts[script] = function(...)
            if original then original(...) end
            handler(...)
        end
    end
    function frame:Show() self.shown = true end
    function frame:Hide() self.shown = false end
    function frame:SetShown(shown)
        assert(type(shown) == "boolean", "SetShown needs a boolean")
        self.shown = shown
    end
    function frame:SetHeight(height) self.height = height end
    function frame:SetSize(width, height) self.width, self.height = width, height end
    function frame:SetTextToFit(text) self.text, self.width = text, 150 end
    function frame:GetWidth() return self.width end
    function frame:SetText(text)
        assert(type(text) == "string", "SetText needs a string")
        if text ~= self.text then self.blank = not pageOpen end
        self.text = text
    end
    function frame:GetText() return self.text or "" end
    function frame:SetCursorPosition(position) self.cursor = position end
    function frame:SetFocus()
        if focused then focused:ClearFocus() end
        focused = self
        run(self, "OnEditFocusGained")
    end
    function frame:ClearFocus()
        if focused ~= self then return end
        focused = nil
        run(self, "OnEditFocusLost")
    end
    function frame:SetChecked(checked) self.checked = checked end
    function frame:GetChecked() return self.checked end
    -- Region methods that hand back a region
    function frame:GetNormalTexture() return newFrame("Texture", self) end
    function frame:GetPushedTexture() return newFrame("Texture", self) end
    function frame:CreateFontString()
        self.label = newFrame("FontString", self)
        return self.label
    end
    return frame
end

function CreateFrame(kind, _, parent, template)
    local frame = newFrame(kind, parent, template)
    if kind == "EditBox" then
        frame.Left, frame.Middle, frame.Right = newFrame(), newFrame(), newFrame()
    end
    table.insert(frames, frame)
    return frame
end

function GetUnitName() return "Myself" end
function tContains(list, item)
    for _, value in ipairs(list) do
        if value == item then return true end
    end
    return false
end
function tDeleteItem(list, item)
    for i = #list, 1, -1 do
        if list[i] == item then table.remove(list, i) end
    end
end

assert(loadfile("Localization/enUS.lua"))()
local TEXTS = HardcoreCongratsLocalization["enUS"]
local PRESETS = {"GG!", "Well done!", "Yeah you're 60! o7", "w00t <3", "Another hero survived ;-)"}

local newBox, addButton, whisper, guildChat -- under the rows
local function openPage()
    pageOpen = true
    run(page, "OnShow")
    for _, frame in ipairs(frames) do
        if frame.parent and not frame.parent.box then
            if frame.kind == "EditBox" then newBox = frame end
            if frame.kind == "CheckButton" then
                local text = frame.parent.label.text
                if text == TEXTS["Open whisper"] then whisper = frame end
                if text == TEXTS["Guild chat"] then guildChat = frame end
            end
            if frame.template == "UIPanelButtonTemplate" then addButton = frame end
        end
    end
end
local function closePage()
    pageOpen = false
    run(page, "OnHide")
end

-- The settings an older version lacks are filled by HardcoreCongrats.lua
local function login(settings)
    settings.selectedMessage = settings.selectedMessage or "GG!"
    settings.customMessage = settings.customMessage or TEXTS["Custom message"]
    settings.messageType = settings.messageType or 1
    settings.guildChat = settings.guildChat or false
    HardcoreCongratsDB = settings

    frames, focused, pageOpen = {}, nil, false
    ns = {L = TEXTS, congratsMessages = PRESETS,
          messageTypeEnum = {SELECTED = 1, RANDOM = 2, CUSTOM = 3, WHISPER = 4}}
    assert(loadfile("Messages.lua"))("HardcoreCongrats", ns)
    page = CreateFrame("Frame")
    page:SetSize(560, 1)
    ns.fillMessageList(page)
end

local failed = 0
local function check(label, got, expected)
    local ok = got == expected
    if not ok then failed = failed + 1 end
    print((ok and "ok    " or "FAIL  ") .. label ..
              (ok and "" or (": got " .. tostring(got) .. ", expected " .. tostring(expected))))
end

-- The rows on the page, from top to bottom
local function rows()
    local list = {}
    for _, frame in ipairs(frames) do
        if frame.box and frame.shown then table.insert(list, frame) end
    end
    return list
end
local function delete(row)
    for _, frame in ipairs(frames) do
        if frame.kind == "Button" and frame.parent == row then return run(frame, "OnClick") end
    end
end
local function tick(checkbox) -- as the client: the box changes, then OnClick runs
    checkbox.checked = not checkbox.checked
    run(checkbox, "OnClick")
end
local function write(box, text)
    box.text = text
    run(box, "OnTextChanged", true)
end

-- "x" for a ticked message, "-" for the others, then the whisper when it is ticked
local function shown()
    local list = {}
    for _, row in ipairs(rows()) do
        table.insert(list, (row.check.checked and "x " or "- ") ..
                         (row.box.blank and "(invisible)" or row.box.text))
    end
    if whisper.checked then table.insert(list, "whisper") end
    return table.concat(list, ", ")
end
local function saved()
    local list = {}
    for _, message in ipairs(HardcoreCongratsDB.messages) do
        table.insert(list, (message.on and "x " or "- ") .. message.text)
    end
    if HardcoreCongratsDB.messageType == 4 then table.insert(list, "whisper") end
    return table.concat(list, ", ")
end
local function checkPage(label, expected)
    check(label .. ": page", shown(), expected)
    check(label .. ": saved", saved(), expected)
end
local function presets(ticked)
    local list = {}
    for _, text in ipairs(PRESETS) do
        local on = ticked == "all" or ticked == text
        table.insert(list, (on and "x " or "- ") .. text)
    end
    return table.concat(list, ", ")
end

-- The choice of an older version becomes the ticks of the list
local placeholder = TEXTS["Custom message"]
for _, case in ipairs({
    {"one preset", {messageType = 1, selectedMessage = "w00t <3", customMessage = "Bravo!"},
     presets("w00t <3") .. ", - Bravo!", "w00t <3"},
    {"any preset", {messageType = 2, customMessage = placeholder}, presets("all")},
    {"custom message", {messageType = 3, customMessage = "azea/"},
     presets() .. ", x azea/", "azea/"},
    {"custom message never written", {messageType = 3, customMessage = placeholder},
     presets("GG!"), "GG!"},
    {"blank custom message", {messageType = 3, customMessage = "  "}, presets("GG!"), "GG!"},
    {"preset changed in the code", {messageType = 1, selectedMessage = "Grats!"},
     presets() .. ", x Grats!", "Grats!"},
    {"that preset, then random", {messageType = 2, selectedMessage = "Grats!"},
     presets("all") .. ", - Grats!"},
    {"version 1.0, or a first login", {}, presets("GG!"), "GG!"},
}) do
    local label, settings, expected, sent = unpack(case)
    login(settings)
    if sent then -- before the page has ever been opened
        local message, isRandom = ns.getCongratsMessage("Bob")
        check(label .. ": message sent", message, sent)
        check(label .. ": not at random", isRandom, false)
    else
        check(label .. ": at random", select(2, ns.getCongratsMessage("Bob")), true)
    end
    openPage()
    check(label .. ": page", shown(), expected)
    login(HardcoreCongratsDB)
    openPage()
    check(label .. ": same after another login", shown(), expected)
end

-- An older version that opened the whisper
login({messageType = 4, selectedMessage = "Well done!"})
openPage()
check("open whisper: page", shown(), presets() .. ", whisper")
tick(whisper)
check("open whisper, then unticked", shown(), presets("Well done!"))

-- The ticks: messages, or the whisper
login({messages = {{text = "A", on = true}, {text = "B", on = false}, {text = "C", on = false}}})
openPage()
checkPage("as saved", "x A, - B, - C")
check("text from its start", rows()[2].box.cursor, 0)
check("no border around it", rows()[2].box.Middle.shown, false)
check("room for three rows and the footer", page.height, 3 * 26 + 106)
tick(rows()[3].check)
tick(rows()[1].check)
checkPage("another one ticked", "- A, - B, x C")
tick(rows()[3].check)
checkPage("the last one unticked", "- A, - B, - C, whisper")
tick(rows()[2].check)
checkPage("a message ticked, no more whisper", "- A, x B, - C")
tick(rows()[3].check)
tick(whisper)
check("whisper ticked: no message is", shown(), "- A, - B, - C, whisper")
check("whisper ticked: saved", HardcoreCongratsDB.messageType, 4)
closePage()
openPage()
check("whisper ticked: page opened again", shown(), "- A, - B, - C, whisper")
tick(whisper)
checkPage("whisper unticked, the ticks are back", "- A, x B, x C")
tick(whisper)
tick(rows()[1].check)
checkPage("from the whisper to one message", "x A, - B, - C")

-- The guild chat has nothing to do with the ticks
check("guild chat: off", guildChat.checked, false)
tick(guildChat)
checkPage("guild chat ticked: same messages", "x A, - B, - C")
check("guild chat ticked: saved", HardcoreCongratsDB.guildChat, true)
login(HardcoreCongratsDB)
openPage()
check("guild chat: still ticked after another login", guildChat.checked, true)
tick(guildChat)
check("guild chat unticked: saved", HardcoreCongratsDB.guildChat, false)

-- Change and delete
rows()[2].box:SetFocus()
write(rows()[2].box, "GG <name>!")
check("text saved while typing", saved(), "x A, - GG <name>!, - C")
check("a border while typing", rows()[2].box.Middle.shown, true)
run(rows()[2].box, "OnEnter")
check("preview", rows()[2].check.tooltipText, "The player will read: GG Thrall!")
tick(rows()[3].check)
rows()[2].box:SetFocus()
delete(rows()[1])
checkPage("the right message is deleted", "- GG <name>!, x C")
check("no typing in another message", focused, nil)
check("no border left there", rows()[2].box.Middle.shown, false)
check("room for two rows and the footer", page.height, 2 * 26 + 106)

-- Add
run(addButton, "OnClick")
check("nothing typed: no blank row", #rows(), 2)
check("nothing typed: ready to type", focused, newBox)
write(newBox, "  ")
run(newBox, "OnEnterPressed")
check("only spaces: no blank row", #rows(), 2)
write(newBox, "D")
run(addButton, "OnClick")
checkPage("new message, ticked", "- GG <name>!, x C, x D")
check("new message: its field is empty again", newBox.text, "")
check("new message: typing is over", focused, nil)
write(newBox, "E")
local made = #frames
run(newBox, "OnEnterPressed")
checkPage("Enter adds too", "- GG <name>!, x C, x D, x E")
for i, frame in ipairs(frames) do -- the first time the list has four rows
    if frame == rows()[4] then check("its row was made before the click", i <= made, true) end
end
tick(whisper)
write(newBox, "F")
run(addButton, "OnClick")
checkPage("from the whisper to a new message", "- GG <name>!, - C, - D, - E, x F")

-- A message whose text is erased
rows()[1].box:SetFocus()
write(rows()[1].box, " ")
rows()[1].box:ClearFocus()
check("text erased: still seen as a field", rows()[1].box.Middle.shown, true)
tick(rows()[2].check)
tick(rows()[2].check)
check("text erased, something else clicked: still seen", rows()[1].box.Middle.shown, true)
delete(rows()[5])
check("text erased, another one deleted: it goes too", shown(), "- C, - D, - E, whisper")
check("no border around the next one", rows()[1].box.Middle.shown, false)
write(newBox, "F")
run(addButton, "OnClick")
write(rows()[1].box, " ")
closePage()
check("blank message gone with the page", saved(), "- D, - E, x F")
openPage()
checkPage("page opened again", "- D, - E, x F")
local buttons = 0
for _, frame in ipairs(frames) do
    if frame.template == "UIPanelButtonTemplate" then buttons = buttons + 1 end
end
check("page opened again: still one button to add", buttons, 1)
write(rows()[3].box, " ") -- then a reload with the page open
login(HardcoreCongratsDB)
check("only a blank message: nothing to send", ns.getCongratsMessage("Bob"), nil)
openPage()
checkPage("the page tidies it", "- D, - E, whisper")

-- No ticked message left, then none at all
tick(rows()[2].check)
delete(rows()[2])
checkPage("the ticked one deleted", "- D, whisper")
tick(whisper)
checkPage("whisper unticked, nothing was ticked", "x D")
delete(rows()[1])
checkPage("all deleted", "whisper")
tick(whisper)
checkPage("nothing else to tick", "whisper")
login(HardcoreCongratsDB)
openPage()
checkPage("all deleted, after another login", "whisper")
write(newBox, "G")
run(addButton, "OnClick")
checkPage("a first message again", "x G")

-- A reset while the page is open: the settings change, the page hides and shows
write(rows()[1].box, "Bravo!")
HardcoreCongratsDB = {selectedMessage = "GG!", customMessage = placeholder, messageType = 1}
closePage()
openPage()
check("reset: the presets are back", shown(), presets("GG!"))

print(failed == 0 and "all passed" or failed .. " failed")
os.exit(failed == 0 and 0 or 1)

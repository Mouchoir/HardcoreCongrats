-- The list of players and the options. Run from the repo root: luajit tests/interface.lua
local wow = dofile("tests/wow.lua")
local check = wow.check

local function announce(...)
    for _, name in ipairs({...}) do
        wow.fire("CHAT_MSG_SYSTEM", name .. " has reached level 60!")
    end
end
local function rows()
    local found = {}
    for _, frame in ipairs(wow.frames) do
        if frame.cross and frame:IsVisible() then table.insert(found, frame) end
    end
    return found
end
local function names()
    local found = {}
    for i, row in ipairs(rows()) do found[i] = row.name.text end
    return table.concat(found, " ")
end
local function sent() return table.concat(wow.whispers, "|") end
local function hintShown()
    for _, frame in ipairs(wow.frames) do
        if frame.text == "Shift + drag: move the list" then return frame:IsVisible() end
    end
end

-- Order and clicks
wow.login()
check("nobody: no list", HardcoreCongratsDragFrame:IsVisible(), false)
announce("Bob", "Ann", "Carl")
check("the oldest on top", names(), "Bob Ann Carl")
check("the hint shows at first", hintShown(), true)
wow.click(rows()[2].button)
check("only the clicked player gets the whisper", sent(), "Ann: GG!")
check("the others stay in place", names(), "Bob Carl")
check("the hint goes with the first answer", hintShown(), false)
HardcoreCongratsDB.instructionShown = true
wow.click(rows()[1].cross)
check("the cross sends nothing", sent(), "Ann: GG!")
check("a skip hides the hint as well", HardcoreCongratsDB.instructionShown, false)
check("the cross removes its player", names(), "Carl")
wow.click(rows()[1].button, "RightButton")
check("right-click removes the last one", HardcoreCongratsDragFrame:IsVisible(), false)
for _, key in ipairs({"ALT", "CTRL"}) do
    announce("Bob")
    wow.click(HardcoreCongratsButton, "LeftButton", key)
    check(key .. " + click removes", names(), "")
end
check("skipping never sends", sent(), "Ann: GG!")
HardcoreCongratsButton:Run("OnClick", "LeftButton") -- a macro
check("a macro with nobody waiting", sent(), "Ann: GG!")

-- Moving, with Shift released after then before the mouse
for _, releaseFirst in ipairs({false, true}) do
    for _, part in ipairs({"button", "cross"}) do
        local label = "Shift + " .. part .. (releaseFirst and ", Shift released first" or "")
        wow.login()
        announce("Bob")
        wow.click(rows()[1][part], "LeftButton", "SHIFT", releaseFirst)
        check(label .. ": nobody leaves", names() .. sent(), "Bob")
        check(label .. ": dropped", HardcoreCongratsDragFrame.moving, false)
        check(label .. ": place saved", HardcoreCongratsDB.dragFramePosition[3], 10)
        wow.click(rows()[1].button)
        check(label .. ": the next click sends", sent(), "Bob: GG!")
    end
end
wow.login()
announce("Bob")
wow.press(rows()[1]:GetParent(), "SHIFT")
check("Shift + the background moves too", HardcoreCongratsDragFrame.moving, true)
wow.login()
announce("Bob")
wow.wait(5)
announce("Ann")
wow.press(rows()[2].button, "SHIFT")
wow.wait(5)
check("dropped when the row held goes away", HardcoreCongratsDragFrame.moving, false)
announce("Carl")
wow.click(rows()[2].button, "RightButton")
check("the next right-click counts", names(), "Ann")
wow.press(rows()[1].button, "SHIFT")
rows()[1].button:Run("OnMouseUp", "LeftButton") -- beside the button: no click follows
wow.click(rows()[1].button, "RightButton")
check("so does one after a release beside the button", names(), "")

announce("Bob")
local held = rows()[1].button
wow.press(held, "SHIFT")
wow.click(held, "RightButton") -- the other mouse button, during a move
held:Run("OnMouseUp", "LeftButton")
held:Run("OnClick", "LeftButton")
check("both mouse buttons: nobody leaves", names() .. sent(), "Bob")
wow.click(held)
check("then a click sends", sent(), "Bob: GG!")

-- The wait of each player
wow.login({memoryDuration = 10})
announce("Bob")
wow.wait(6)
announce("Ann")
rows()[1].button:Run("OnEnter")
check("the tooltip names the player", GameTooltip.lines[1], "Congratulate Bob")
wow.wait(4)
check("each player leaves in turn", names(), "Ann")
check("the tooltip follows", GameTooltip.lines[1], "Congratulate Ann")
wow.wait(6)
check("the list closes", HardcoreCongratsDragFrame:IsVisible(), false)

-- More players than rows; the game gives back the size it saved
wow.login()
HardcoreCongratsDragFrame.width = 150
announce("A", "B", "C", "D", "E", "F", "G")
check("five rows at most", names(), "A B C D E")
check("the width is the list's own", HardcoreCongratsDragFrame.width > 250, true)

-- The options
wow.login({serverMessage = "Zoe has reached level 60!"})
wow.inCombat = true
wow.command("")
check("in combat: closed", HardcoreCongratsConfigPanel:IsVisible(), false)
check("in combat: says why", wow.chat[1], "Not in combat")
wow.inCombat = false
wow.command("")
check("/hcc opens the options", HardcoreCongratsConfigPanel:IsVisible(), true)
local box = HardcoreCongratsLocaleOutput
check("last announcement, to copy", box.text, "Zoe has reached level 60!")
check("last announcement visible", box.blank, false)
wow.type(box, "oops")
check("it cannot be changed", box.text, "Zoe has reached level 60!")
announce("Bob")
check("it follows the game", box.text, "Bob has reached level 60!")
check("the list shows above the options", HardcoreCongratsDragFrame.strata, "DIALOG")
wow.click(rows()[1].cross)

local whisper = wow.control("Send nothing: open the whisper chat, I write it myself")
check("whisper option off", whisper.checked, false)
wow.click(wow.control("GG!").parent.check) -- the only ticked message
check("no message ticked: whisper option on", whisper.checked, true)
announce("Ann")
rows()[1].button:Run("OnEnter")
check("its tooltip", GameTooltip.lines[2], "Opens the whisper chat, for you to write")
wow.click(rows()[1].button)
check("whisper option: opened, nothing sent", wow.openedChat .. sent(), "Ann")
wow.click(whisper)
check("off again: a message of the list", HardcoreCongratsDB.messageType, 2)
announce("Ann")
rows()[1].button:Run("OnEnter")
check("the tooltip shows the message", GameTooltip.lines[2], "Whispers: GG!")
HardcoreCongratsDB.messages[2].on = true
rows()[1].button:Run("OnEnter")
check("or says it is drawn", GameTooltip.lines[2], "Whispers one of the ticked messages, at random")
HardcoreCongratsDB.messages = {{text = "", on = true}} -- while it is being written
rows()[1].button:Run("OnEnter")
check("or shows nothing yet", GameTooltip.lines[2], "Whispers: ")

-- Ann again, in the guild chat
local messages = HardcoreCongratsDB.messages
local guild = wow.control("Congratulate the members of my guild in the guild chat")
local function tooltip()
    rows()[1].button:Run("OnEnter")
    return GameTooltip.lines[2]
end
check("guild option off", guild.checked, false)
wow.click(guild)
HardcoreCongratsDB.messages = {{text = "GG <name>!", on = true}, {text = "Bravo!", on = false}}
check("guild member: its tooltip", tooltip(), "Writes in the guild chat: GG Ann!")
HardcoreCongratsDB.messages[2].on = true
check("guild member: drawn", tooltip(), "Writes one of the ticked messages in the guild chat, at random")
HardcoreCongratsDB.messageType = 4
check("guild member: no message ticked", tooltip(), "Opens the guild chat, for you to write")
HardcoreCongratsDB.messageType = 2
HardcoreCongratsDB.messages[2].on = false
wow.click(rows()[1].button)
check("guild member: sent to the guild", wow.whispers[#wow.whispers], "guild: GG Ann!")
announce("Bob")
check("someone else, guild option on", tooltip(), "Whispers: GG Bob!")
wow.click(rows()[1].cross)
wow.click(guild)
check("guild option off again", HardcoreCongratsDB.guildChat, false)
announce("Ann")
check("guild option off: whisper as before", tooltip(), "Whispers: GG Ann!")
HardcoreCongratsDB.messages = messages

local combat = wow.control("Wait for the end of combat")
check("combat option off", combat.checked, false)
wow.click(combat)
check("combat option saved", HardcoreCongratsDB.waitForCombatEnd, true)
HardcoreCongratsConfigPanel:Hide()
wow.command("")
check("combat option still on", combat.checked, true)
wow.fire("PLAYER_REGEN_DISABLED")
check("a fight empties the list", HardcoreCongratsDragFrame:IsVisible(), false)
wow.fire("PLAYER_REGEN_ENABLED")
check("its end brings them back", names(), "Ann")

wow.login({memoryDuration = 300}) -- possible up to 2.3, past the end of the slider
local slider = wow.control("Keep a player on screen")
for _ = 1, 2 do
    wow.command("")
    HardcoreCongratsConfigPanel:Hide()
end
check("an old duration stays", HardcoreCongratsDB.memoryDuration, 300)
wow.command("")
check("and shows", slider.label, "300 seconds")
slider:SetValue(45)
check("the slider sets the duration", HardcoreCongratsDB.memoryDuration, 45)
wow.command("reset")
check("the reset moves the slider", slider.value .. " " .. slider.label, "10 10 seconds")
check("the reset duration stays", HardcoreCongratsDB.memoryDuration, 10)

wow.login({messages = {{text = "Bravo!", on = true}}, serverMessage = "Bob has reached level 60!"})
wow.command("")
wow.click(wow.control("Show an example"))
check("an example shows", #rows(), 1)
wow.click(HardcoreCongratsButton)
check("an example is never whispered", sent(), "")
check("an example is not the last announcement", HardcoreCongratsDB.serverMessage, "Bob has reached level 60!")

HardcoreCongratsDB.guildChat = true
local guildDebug = wow.control("DEBUG (Guild)")
check("no debug button without the command", guildDebug:IsVisible(), false)
wow.command("debug")
check("/hcc debug shows the one for a guild member too", guildDebug:IsVisible(), true)
wow.click(guildDebug)
check("made-up guild member: its tooltip", tooltip(), "Writes in the guild chat: Bravo!")
wow.click(rows()[1].button)
check("made-up guild member: nothing sent", sent(), "")

wow.click(wow.control("Defaults"))
check("the reset asks first", HardcoreCongratsDB.messages[1].text, "Bravo!")
wow.accept()
check("then the first messages are back", #HardcoreCongratsDB.messages, 5)
HardcoreCongratsConfigPanel:Hide()
check("the list is back at its level", HardcoreCongratsDragFrame.strata, "HIGH")

wow.finish()

-- Settings must survive a login. The list of messages has its own test, messages.lua.
-- Run from the repo root: luajit tests/saved_settings.lua
local wow = dofile("tests/wow.lua")
local check = wow.check

local function position()
    local points = HardcoreCongratsDragFrame.points
    local p = points[#points]
    return #points .. " " .. tostring(p[1]) .. " " .. tostring(p[3]) .. " " ..
               tostring(p[4]) .. " " .. tostring(p[5])
end

-- Saved settings come back, on screen too
wow.login({selectedMessage = "w00t <3", customMessage = "Bravo!", messageType = 3,
           serverMessage = "Bob has reached level 60!", memoryDuration = 60,
           dragFramePosition = {"TOPLEFT", "TOPLEFT", 40, -50}, instructionShown = false})
check("custom message kept", HardcoreCongratsDB.customMessage, "Bravo!")
check("message type kept", HardcoreCongratsDB.messageType, 3)
check("memory duration kept", HardcoreCongratsDB.memoryDuration, 60)
check("hint not shown again", HardcoreCongratsDB.instructionShown, false)
check("list position restored", position(), "1 TOPLEFT TOPLEFT 40 -50")

check("new option off after an update", HardcoreCongratsDB.waitForCombatEnd, false)
check("the guild chat too", HardcoreCongratsDB.guildChat, false)
wow.command("") -- opens the options
check("custom message in the list", wow.control("Bravo!").blank, false)

-- First login: defaults, with nothing in them the client cannot write to disk
wow.login(nil)
check("default position", position(), "1 TOP TOP 0 -20")
for _, value in ipairs(HardcoreCongratsDB.dragFramePosition) do
    check("position is plain data", type(value) ~= "table", true)
end

-- 2.3 saved UIParent inside the default position; 1.0 had fewer settings
wow.login({selectedMessage = "GG!", memoryDuration = 30,
           dragFramePosition = {"CENTER", {}, "CENTER", 0, 0}})
check("2.3 position repaired", position(), "1 TOP TOP 0 -20")
check("old setting kept", HardcoreCongratsDB.memoryDuration, 30)
check("missing setting filled", HardcoreCongratsDB.messageType, 1)

-- Reset, with the options closed then open
for _, open in ipairs({false, true}) do
    local when = open and " (options open)" or " (options closed)"
    wow.login({customMessage = "Bravo!", dragFramePosition = {"TOPLEFT", "TOPLEFT", 40, -50}})
    if open then wow.command("") end
    wow.command("reset")
    if not open then wow.command("") end
    check("reset messages" .. when, #HardcoreCongratsDB.messages, 5)
    check("reset messages visible" .. when, wow.control("GG!").blank, false)
    check("reset position" .. when, position(), "1 TOP TOP 0 -20")
end

wow.finish()

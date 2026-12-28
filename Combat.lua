local _, ns = ...

-- The option to wait for the end of combat (off by default): during a fight the
-- players are kept here, off the button, so that none of them runs out of time

local inCombat = false
local held = {}
ns.heldPlayers = held

-- True when the player is kept for the end of the fight
function ns.holdPlayer(name, isTest)
    if not (inCombat and HardcoreCongratsDB.waitForCombatEnd) then
        return false
    end
    table.insert(held, {name = name, isTest = isTest})
    return true
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_REGEN_DISABLED")
f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:SetScript("OnEvent", function(_, event)
    inCombat = event == "PLAYER_REGEN_DISABLED"
    if not inCombat then
        while #held > 0 do
            local player = table.remove(held, 1)
            ns.addPlayer(player.name, player.isTest)
        end
    elseif HardcoreCongratsDB.waitForCombatEnd then
        -- The players already on the screen go away too
        while #ns.pendingPlayers > 0 do
            table.insert(held, table.remove(ns.pendingPlayers, 1))
        end
        ns.updatePopup()
    end
end)

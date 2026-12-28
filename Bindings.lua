local _, ns = ...
local L = ns.L

-- What Bindings.xml needs: it only sees global names. Functions rather than a
-- click on the button, where a key with Ctrl or Alt would skip the player.
BINDING_NAME_HARDCORECONGRATS_CONGRATULATE = L["Binding congratulate"]
BINDING_NAME_HARDCORECONGRATS_SKIP = L["Binding skip"]

function HardcoreCongrats_Congratulate()
    local player = ns.pendingPlayers[1]
    if player then ns.congratulate(player) end
end

function HardcoreCongrats_Skip()
    local player = ns.pendingPlayers[1]
    if player then ns.skip(player) end
end

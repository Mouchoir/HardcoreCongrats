local _, ns = ...

-- The option to congratulate the members of my guild in the guild chat (off by
-- default)

-- The game may not have the list of members yet, or an old one. Asked for when a
-- player is shown, it is there by the time of the click.
function ns.refreshGuild()
    if HardcoreCongratsDB.guildChat then C_GuildInfo.GuildRoster() end
end

-- True when the message for this player goes to the guild chat. A rank that
-- cannot write there whispers, as to anyone else.
function ns.goesToGuild(player)
    if not HardcoreCongratsDB.guildChat then return false end
    return player.isTest == "guild" or C_GuildInfo.CanSpeakInGuildChat() and
               C_GuildInfo.MemberExistsByName(player.name)
end

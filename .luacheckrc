-- luacheck configuration for the HardcoreCongrats WoW Classic addon.
-- Run:  luacheck .
std = "lua51"
exclude_files = {"tests"}

-- Addon-local globals that are intentionally shared or written.
globals = {
    "HardcoreCongratsDB",
    "HardcoreCongratsLocalization",
    "SLASH_HARDWARECONGRATS1",
    "SLASH_HARDWARECONGRATS2",
    "SlashCmdList",           -- the addon registers its handler here
    -- What Bindings.xml needs
    "HardcoreCongrats_Congratulate", "HardcoreCongrats_Skip",
    "BINDING_NAME_HARDCORECONGRATS_CONGRATULATE",
    "BINDING_NAME_HARDCORECONGRATS_SKIP",
}

-- WoW client API surface used by this addon (read-only globals).
read_globals = {
    -- Core API
    "CreateFrame", "GetLocale", "GetTime", "GetUnitName", "UIParent",
    "C_ChatInfo", "ChatFrameUtil", "DEFAULT_CHAT_FRAME", "issecretvalue",
    "IsShiftKeyDown", "IsControlKeyDown", "IsAltKeyDown",
    "InCombatLockdown", "tContains", "tDeleteItem", "unpack",
    "EventRegistry", "GetRealmName", "SecondsToTime", "time",
    "C_CVar", "C_GameRules", "C_GuildInfo",
    -- Texts of the game
    "BROADCAST_LEVELUP", "SHOW_MAX_LEVEL_ANNOUNCEMENT",
    "ERR_CHAT_PLAYER_NOT_FOUND_S", "SLASH_GUILD1", "ERR_NOT_IN_COMBAT",
    "D_SECONDS", "SETTINGS_DEFAULTS", "GUILD",
    -- Interface
    "GameTooltip", "MinimalSliderWithSteppersMixin", "ScrollUtil", "Settings",
    "StaticPopup_ShowGenericConfirmation",
    -- Named frames created via CreateFrame auto-create a matching _G entry;
    -- luacheck can't see that, so declare the ones referenced by name.
    "HardcoreCongratsDragFrame",
    -- Timers
    "C_Timer",
}

-- The addon has many long UI setup lines and texts; don't flag
-- line length, and allow the mixed-case slash-command globals.
max_line_length = false

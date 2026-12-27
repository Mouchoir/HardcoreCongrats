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
    -- Named frames created via CreateFrame auto-create a matching _G entry;
    -- luacheck can't see that, so declare the ones referenced by name.
    "HardcoreCongratsCustomMessageCheckbox",
    "HardcoreCongratsOpenWhisperCheckbox",
}

-- WoW client API surface used by this addon (read-only globals).
read_globals = {
    -- Core API
    "CreateFrame", "GetLocale", "GetTime", "GetUnitName", "UIParent",
    "C_ChatInfo", "ChatFrameUtil", "DEFAULT_CHAT_FRAME", "issecretvalue",
    "IsShiftKeyDown", "IsControlKeyDown", "IsAltKeyDown",
    "tDeleteItem", "unpack",
    "C_CVar", "C_GameRules",
    -- Texts of the game
    "BROADCAST_LEVELUP", "SHOW_MAX_LEVEL_ANNOUNCEMENT",
    -- Settings / Interface options
    "Settings", "InterfaceOptions_AddCategory", "InterfaceOptionsFrame",
    -- Dropdown menu API
    "UIDropDownMenu_SetWidth", "UIDropDownMenu_SetText",
    "UIDropDownMenu_Initialize", "UIDropDownMenu_CreateInfo",
    "UIDropDownMenu_AddButton",
    -- Timers
    "C_Timer",
}

-- The addon is a single large file with many long UI setup lines; don't flag
-- line length, and allow the mixed-case slash-command globals.
max_line_length = false

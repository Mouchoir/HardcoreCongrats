-- enUS always loads as the fallback base for every client locale.
HardcoreCongratsLocalization = HardcoreCongratsLocalization or {}

HardcoreCongratsLocalization["enUS"] = {
    alert = "%s has reached level %d!", -- the game's text, for a client that lacks it

    -- The list of players
    ["Level 60"] = "Level 60!",
    ["Player count"] = "%d players",
    ["Congratulate"] = "Congratulate!",
    ["Congratulate player"] = "Congratulate %s",
    ["Whispers"] = "Whispers: %s",
    ["Whispers at random"] = "Whispers one of the ticked messages, at random",
    ["Opens the whisper"] = "Opens the whisper chat, for you to write",
    ["Writes to the guild"] = "Writes in the guild chat: %s",
    ["Writes to the guild at random"] = "Writes one of the ticked messages in the guild chat, at random",
    ["Opens the guild chat"] = "Opens the guild chat, for you to write",
    ["Skip"] = "Skip without congratulating",
    ["Right-click instruction"] = "Right-click: skip without congratulating",
    ["Shift + drag instruction"] = "Shift + drag: move the list",

    -- The options
    ["Messages"] = "Messages",
    ["Messages help"] = "Tick several: only one is sent, drawn at random each time.",
    ["Custom message"] = "Type your custom message here",
    ["Add a message"] = "Add a message",
    ["Message names"] = "<name>: the player, <me>: your character",
    ["Message preview"] = "The player will read: %s",
    ["Open whisper"] = "Send nothing: open the whisper chat, I write it myself",
    ["Guild chat"] = "Congratulate the members of my guild in the guild chat",
    ["On screen"] = "On-screen list",
    ["Remember"] = "Keep a player on screen",
    ["Wait for the end of combat"] = "Wait for the end of combat",
    ["Preview"] = "Preview",
    ["Show an example"] = "Show an example",
    ["Preview help"] = "Nothing is sent. Shift + drag puts the list where you want it.",
    ["Event server message"] = "Last announcement",
    ["Awaiting for someone to reach level 60..."] = "Awaiting for someone to reach level 60...",
    ["Localization Note"] = "To translate the addon (game language: %s): click the text, press Ctrl+C, then paste it in the \"alert\" line of your file, as in enUS.lua.",
    ["Reset confirmation"] = "Put all the Hardcore Congrats settings back to default? Your messages, the place of the list and the players you missed will be lost.",

    -- The key bindings
    ["Binding congratulate"] = "Congratulate the first player waiting",
    ["Binding skip"] = "Skip the first player waiting",

    -- The chat
    ["Players awaiting"] = "Players awaiting congratulations:",
    ["No players awaiting"] = "No players are awaiting congratulations.",
    ["Player skipped"] = "%s has been skipped.",
    ["Debug message"] = "Example, nothing sent. %s would have received by whisper: %s",
    ["Debug message guild"] = "Example, nothing sent. %s would have received in the guild chat: %s",
    ["Message refused"] = "Nothing sent: check your messages in the options, 255 characters at most with the names in them (an accented letter counts as two).",
    ["Chat locked"] = "Nothing sent: the game blocks the messages of addons here.",
    ["Announcements off"] = "HardcoreCongrats: the game announces nobody while its option \"%s\" is off. Turn it on in Options, Interface.",
    ["Missed players"] = "Level 60 players you missed:",
    ["Missed player"] = "%s, %s ago",
    ["No longer missed"] = "%s is no longer in the list.",
    ["Player offline"] = "%s is offline and stays in /hcc list.",
    ["Reset information"] = "HardcoreCongrats settings have been reset to default.",
    ["hccongrats options instruction"] = "/hcc - Opens the options.",
    ["hccongrats list instruction"] = "/hcc list - Displays the players awaiting congratulations, and those you missed.",
    ["hccongrats reset instruction"] = "/hcc reset - Resets the addon to default options.",
    ["hccongrats debug button"] = "/hcc debug - Displays the debug buttons.",
    ["Hold shift instruction"] = "Shift + drag to move the list of players.",
    ["Alt or Ctrl + click instruction"] = "Right-click, Alt or Ctrl + click, or the cross: skips a player without congratulating.",
}

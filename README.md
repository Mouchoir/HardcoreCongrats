# Hardcore Congrats for World of Warcraft

The road to level 60 is a long and perilous one in World of Warcraft Hardcore.

Those who manage to reach the maximum level deserve a little recognition!

HardcoreCongrats is a WoW add-on that lets you congratulate the valiant warriors who have achieved this achievement.

*Keep in mind that lots of players reach level 60 while appearing off-line, so the game won't let you whisper them!*

Here's a little preview of what it looks like :


<img src="docs/list.png" width="672" alt="Three players just reached level 60: each has a button to congratulate, a cross to skip, and a bar for the time left">

<img src="docs/options.png" width="859" alt="The options: your own list of messages, how long a player stays on screen, and an example of the list">

## Features

- Automatically retrieves the names of people reaching level 60
- **NEW:** Lists them on screen, each with a button that sends a private message to congratulate the player
- **NEW:** Keep your own list of messages and tick the ones you like: with several ticked, each player gets one of them at random
- **Shift + drag** to move the list where you want it to be
- **Right-click**, or the cross, to remove a player from the list without congratulating (**Alt + click** and **Ctrl + click** work too)
- Each player leaves the list after a time you choose, shown by a bar under the name
- **NEW:** Nobody is lost: `/hcc list` shows the players you missed, or who were offline, each with a link to congratulate them
- **NEW:** Names in your messages: `<name>` is the player, `<me>` your character
- **NEW:** An option to wait for the end of combat to show the list
- **NEW:** An option to congratulate the members of your guild in the guild chat
- **NEW:** Two key bindings, to congratulate or to skip a player
- Possibility to open whisper chatbox and let you type the message you want
- Multi-language support
- Finds the level 60 announcement in every language of the game
- Automatically fetches the server alert message for easy localization
- /hcc to open the options, where a button shows an example of the list
- /hcc help to display the other commands

## Download
![GitHub all releases](https://img.shields.io/github/downloads/Mouchoir/HardcoreCongrats/total?label=GitHub&link=https%3A%2F%2Fgithub.com%2FMouchoir%2FHardcoreCongrats%2Freleases)
![CurseForge Downloads](https://img.shields.io/curseforge/dt/912849?label=CurseForge&link=https%3A%2F%2Flegacy.curseforge.com%2Fwow%2Faddons%2Fhardcore-congrats)



Download the .zip from the [latest release](https://github.com/Mouchoir/HardcoreCongrats/releases) or get the add-on from [CurseForge](https://legacy.curseforge.com/wow/addons/hardcore-congrats).



## Installation

Manually install the add-on by moving the files to the WoW directory. For example :
`C:\Program Files\Battle.net\World of Warcraft\_classic_era_\Interface\AddOns\HardcoreCongrats`.
This can vary depending on your WoW installation.


## Add your language

You can add support for your language by adding a new language file in /Localization/

The level 60 announcement is already found in every language, so the file only translates the add-on's own texts. Copy `/Localization/frFR.lua`, replace `frFR` with your language code and translate the few lines.

The `alert` line can stay as it is. If you want it in your language too, the server message is automatically fetched and displayed in the add-on options panel, so you can copy it from there. This will prevent you from having troubles because of the special characters Blizzard throw in there! Just replace the name of the character with `%s` and 60 with `%d`.

Once this is done, save the file in `/Localization/YOURLANGUAGECODE.lua`
Do not forget to add a line in `HardcoreCongrats.toc` and in `HardcoreCongrats_Camelot.toc`, the one for World of Warcraft Forever!
You can also make a PR or send me the file so I can add your language to the next release.

## Change the messages sent to the players

Everything is in the add-on options: add, edit or delete messages, and tick the ones to send. The change of version keeps the message you had chosen.

Write `<name>` where you want the name of the player, and `<me>` for the name of your character. Point at a message to read it as the player will.

With no message ticked, the button opens the whisper window, and you write to the player yourself.

With the guild option ticked, a member of your guild is congratulated in the guild chat instead. Put `<name>` in your messages, so that everyone knows who they are for.

To try your settings, type `/hcc debug`: one button shows a made-up player, the other a made-up member of your guild. Add a name, as in `/hcc debug Thrall`, to see if the game finds that player in your guild. Nothing is sent: the chat tells you what the player would have received, and how.

## Roadmap

- Remove the test parts of the code
- Add more languages

## Special thanks

 - [Tigralt](https://github.com/tigralt/) for your help, patience and amazing beard!
 - [Tignus](https://github.com/Tignus) who claims he did a better job than Tigralt
 - Anyone who can clean this mess of a code

## License

[GNU GPLv3](https://choosealicense.com/licenses/gpl-3.0/)


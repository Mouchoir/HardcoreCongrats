if GetLocale() ~= "frFR" then return end

HardcoreCongratsLocalization = HardcoreCongratsLocalization or {}

HardcoreCongratsLocalization["frFR"] = {
    alert = "%s a atteint le niveau %d !", -- the game's text, for a client that lacks it

    -- The list of players
    ["Level 60"] = "Niveau 60 !",
    ["Player count"] = "%d joueurs",
    ["Congratulate"] = "Féliciter !",
    ["Congratulate player"] = "Féliciter %s",
    ["Whispers"] = "Chuchote : %s",
    ["Whispers at random"] = "Chuchote un des messages cochés, au hasard",
    ["Opens the whisper"] = "Ouvre la fenêtre de chuchotement, à vous d'écrire",
    ["Writes to the guild"] = "Écrit dans le canal de guilde : %s",
    ["Writes to the guild at random"] = "Écrit dans le canal de guilde un des messages cochés, au hasard",
    ["Opens the guild chat"] = "Ouvre le canal de guilde, à vous d'écrire",
    ["Skip"] = "Passer sans féliciter",
    ["Right-click instruction"] = "Clic droit : passer sans féliciter",
    ["Shift + drag instruction"] = "Maj + glisser : déplacer la liste",

    -- The options
    ["Messages"] = "Messages",
    ["Messages help"] = "Cochez-en plusieurs : un seul part, tiré au hasard à chaque félicitation.",
    ["Custom message"] = "Entrez ici votre message personnalisé",
    ["Add a message"] = "Ajouter un message",
    ["Message names"] = "<name> : le joueur, <me> : votre personnage",
    ["Message preview"] = "Le joueur lira : %s",
    ["Open whisper"] = "Ne rien envoyer : ouvrir la fenêtre de chuchotement, j'écris moi-même",
    ["Guild chat"] = "Féliciter les membres de ma guilde dans le canal de guilde",
    ["On screen"] = "Annonce à l'écran",
    ["Remember"] = "Garder un joueur affiché",
    ["Wait for the end of combat"] = "Attendre la fin du combat",
    ["Preview"] = "Aperçu",
    ["Show an example"] = "Afficher un exemple",
    ["Preview help"] = "Rien n'est envoyé. Maj + glisser pour placer la liste où vous voulez.",
    ["Event server message"] = "Dernière annonce du jeu",
    ["Awaiting for someone to reach level 60..."] = "En attente d'un niveau 60...",
    ["Localization Note"] = "Pour traduire l'addon (langue du jeu : %s) : cliquez sur le texte, Ctrl+C, puis collez-le dans la ligne « alert » de votre fichier, comme dans enUS.lua.",
    ["Reset confirmation"] = "Remettre tous les réglages de Hardcore Congrats par défaut ? Vos messages, la place de la liste et les joueurs manqués seront perdus.",

    -- The key bindings
    ["Binding congratulate"] = "Féliciter le premier joueur en attente",
    ["Binding skip"] = "Passer le premier joueur en attente",

    -- The chat
    ["Players awaiting"] = "Joueurs en attente de félicitations:",
    ["No players awaiting"] = "Aucun joueur en attente de félicitations.",
    ["Player skipped"] = "%s a été ignoré.",
    ["Debug message"] = "Exemple, rien n'est envoyé. %s aurait reçu par MP : %s",
    ["Debug message guild"] = "Exemple, rien n'est envoyé. %s aurait reçu dans le canal de guilde : %s",
    ["Message refused"] = "Rien n'est envoyé : vérifiez vos messages dans les options, 255 caractères au plus avec les noms (une lettre accentuée compte pour deux).",
    ["Chat locked"] = "Rien n'est envoyé : le jeu bloque ici les messages des addons.",
    ["Announcements off"] = "HardcoreCongrats : le jeu n'annonce personne tant que son option « %s » est désactivée. Activez-la dans Options, Interface.",
    ["Missed players"] = "Joueurs passés 60 que vous avez manqués :",
    ["Missed player"] = "%s, il y a %s",
    ["No longer missed"] = "%s n'est plus dans la liste.",
    ["Player offline"] = "%s est hors ligne et reste dans /hcc list.",
    ["Reset information"] = "Les options d'HardcoreCongrats ont été réinitialisées.",
    ["hccongrats options instruction"] = "/hcc - Ouvre les options.",
    ["hccongrats list instruction"] = "/hcc list - Affiche les joueurs en attente de félicitations, et ceux que vous avez manqués.",
    ["hccongrats reset instruction"] = "/hcc reset - Réinitialise l'addon aux options par défaut.",
    ["hccongrats debug button"] = "/hcc debug - Affiche les boutons de debug.",
    ["Hold shift instruction"] = "Maj + glisser pour déplacer la liste des joueurs.",
    ["Alt or Ctrl + click instruction"] = "Clic droit, Alt ou Ctrl + clic, ou la croix : passe un joueur sans le féliciter.",
}

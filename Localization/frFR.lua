if GetLocale() ~= "frFR" then return end

HardcoreCongratsLocalization = HardcoreCongratsLocalization or {}

HardcoreCongratsLocalization["frFR"] = {
    alert = "%s a atteint le niveau %d !", -- the game's text, for a client that lacks it
    ["Congratulate"] = "Féliciter!",
    ["Detected Locale"] = "Langue détectée:",
    ["Last player to reach 60"] = "Dernier joueur à être passé 60:",
    ["Choose a congratulation message"] = "Choisissez un message de félicitations:",
    ["Pick one at random"] = "Choisissez-en un au hasard:",
    ["Random"] = "Aléatoire",
    ["Remember"] = "Se souvenir d'un joueur pendant",
    ["Event server message"] = "Message serveur",
    ["Awaiting for someone to reach level 60..."] = "En attente d'un niveau 60...",
    ["Localization Note"] = "Copiez/collez ceci pour créer votre propre fichier de localization car Blizzard utilise des caractères spéciaux tels que les non-breaking spaces. Remplacez le nom du personnage par %s et 60 par %d.",
    ["Randomly pick a message"] = "Choisir un message au hasard",
    ["Customize text"] = "Définir un message à envoyer",
    ["Custom message"] = "Entrez ici votre message personnalisé",
    ["Open whisper"] = "Ouvrir la fenêtre de chuchotement (n'envoie rien)",
    ["Shift+click instruction"] = "Shift+clic pour déplacer\nAlt ou Ctrl+clic pour retirer le joueur",
    ["Players awaiting"] = "Joueurs en attente de félicitations:",
    ["hccongrats list instruction"] = "/hcc list - Affiche la liste des joueurs en attente de félicitations.",
    ["hccongrats reset instruction"] = "/hcc reset - Réinitialise l'addon aux options par défaut.",
    ["Hold shift instruction"] = "Maintenez shift pour déplacer le bouton.",
    ["Alt or Ctrl + click instruction"] = "Alt ou Ctrl + clic sur le bouton pour retirer le joueur sans le féliciter.",
    ["Reset information"] = "Les options d'HardcoreCongrats ont été réinitialisées.",
    ["hccongrats debug button"] = "/hcc debug - Affiche le bouton de debug.",
    ["Player skipped"] = "%s a été ignoré.",
    ["Seconds"] = "sec.",
    ["No players awaiting"] = "Aucun joueur en attente de félicitations.",
    ["None"] = "Aucun",
    ["Debug message"] = "Debug, rien n'est envoyé. %s aurait reçu : %s",
    ["Message refused"] = "Rien n'est envoyé : écrivez votre message personnalisé dans les options, 255 caractères au plus (une lettre accentuée compte pour deux).",
    ["Chat locked"] = "Rien n'est envoyé : le jeu bloque ici les messages des addons.",
    ["Announcements off"] = "HardcoreCongrats : le jeu n'annonce personne tant que son option « %s » est désactivée. Activez-la dans Options, Interface.",
}

-- Itinéraire : démarrage, événements, calcul en tâche de fond, commandes.
local ADDON, ns = ...
ns.OWNER = "Itineraire"

-- Group.lua est un nouveau fichier : après une simple mise à jour + /reload, le jeu peut ne pas
-- l'avoir chargé (il faut relancer WoW). On remplace alors le module par une coquille vide.
local function Shell()
	return setmetatable({}, { __index = function()
		return function()
			return nil
		end
	end })
end
if not ns.Group then
	ns.groupMissing = true
	ns.Group = Shell()
end
-- Idem pour l'équipement (Gear.lua, GearUI.lua : nouveaux en 1.9.0).
if not ns.Gear then
	ns.gearMissing = true
	ns.Gear = Shell()
end
if not ns.GearUI then
	ns.GearUI = Shell()
end
-- Pilote.lua : nouveau en 2.1.0.
if not ns.Pilote then
	ns.piloteMissing = true
	ns.Pilote = Shell()
end
-- Autonomie.lua : nouveau en 2.4.0 (talents, équipement et sacs automatiques).
if not ns.Auto then
	ns.autoMissing = true
	ns.Auto = Shell()
end
-- DungeonJournal.lua : nouveau en 2.3.0.
if not ns.DJ then
	ns.djMissing = true
	ns.DJ = Shell()
end
-- Montee.lua, MonteeUI.lua, Controle.lua : nouveaux en 3.0.0 (frise, région suivante, filons, soirée, contrôle).
if not ns.Montee then
	ns.monteeMissing = true
	ns.Montee = Shell()
end
if not ns.MonteeUI then
	ns.monteeUIMissing = true
	ns.MonteeUI = Shell()
end
if not ns.Controle then
	ns.controleMissing = true
	ns.Controle = Shell()
end
-- Tri.lua : nouveau en 3.1.0 (faire le tri dans le journal, sur demande).
if not ns.Tri then
	ns.triMissing = true
	ns.Tri = Shell()
end
-- Sacs.lua : nouveau en 3.2.0 (vider les sacs de ce qui ne sert plus, sur demande).
if not ns.Sacs then
	ns.sacsMissing = true
	ns.Sacs = Shell()
end
-- Moteur.lua : nouveau en 3.3.0 (moteur interne sur QuestieDB ; sans lui, Data reprend les modules de Questie).
if not ns.Moteur then
	ns.moteurMissing = true
	ns.Moteur = Shell()
end
-- Farm.lua, Cible.lua (et Donnees/Camps.lua) : nouveaux en 3.4.0 (coins de farm, bouton « Cibler »).
if not ns.Farm then
	ns.farmMissing = true
	ns.Farm = Shell()
end
if not ns.Cible then
	ns.cibleMissing = true
	ns.Cible = Shell()
end

-- Dépôt public d'Itinéraire (paquet, installateur, nouveautés).
ns.HOME = "github.com/Calgar50/itineraire-wow-forever"
-- Version de l'installateur attendue par cette version d'Itinéraire (Installateur.lua est écrit par lui).
ns.INSTALLER_WANTED = 6
-- Nouveautés affichées une fois après une mise à jour (pas de flèches Unicode : police du jeu incertaine).
ns.NEWS = {
	["3.5.13"] = {
		"ÉQUIPEMENT AUTOMATIQUE : quand tu remettais tout de suite ton arme (une arme à deux mains, par exemple), Itinéraire insistait et remettait bouclier et épée plusieurs fois de suite. Maintenant, dès que tu enlèves un objet qu'il vient de mettre, il n'y touche plus jusqu'à ta prochaine connexion.",
		"COINS DE FARM à jour, d'après Forever Routes 0.4.9 : 299 coins au lieu de 274 (/iti farm).",
	},
	["3.5.7"] = {
		"QUESTIE RETENUE DEPUIS LE 9 DÉCEMBRE : ses versions 12.19 et 12.20 restaient « en attente des tests ». Rien de cassé en jeu : l'outil qui relit les listes de Questie butait sur une de ses nouveautés (les phases de contenu de Forever). Réparé, et une panne de ce genre ne retient plus rien : une Questie testée s'installe de nouveau toute seule.",
		"Itinéraire suit maintenant ces phases : les quêtes des raids pas encore ouverts sur Forever (Cœur du Magma, Repaire de l'Aile noire…) ne te sont plus proposées.",
		"QuestieDB change sa façon de se laisser lire par les autres addons : Itinéraire s'y est mis (sinon QuestieDB t'aurait bientôt demandé de le mettre à jour). Rien ne change pour toi.",
	},
	["3.5.3"] = {
		"Questie retenue en attendant les tests : Itinéraire te le dit maintenant dans le tchat (avant, seul Questie disait « pas à jour », sans explication). Les tests tournent désormais toutes les 4 h, et une nouvelle Questie validée s'installe toute seule.",
	},
	["3.5.0"] = {
		"CONTRÔLE AUTOMATIQUE : le /iti controle tourne tout seul à chaque connexion et à la déconnexion, sans rien afficher ; le résultat est gardé dans la sauvegarde (les 10 derniers). Le tchat ne parle que si quelque chose tombe EN PANNE. /iti controle auto pour couper.",
		"TEMPS JUSQU'AU 40 : la fenêtre dit dans combien de temps tu passes le niveau suivant et le niveau 40 (monture), à ton rythme.",
		"QUÊTES DE FOREVER INCONNUES DE LA BASE : Itinéraire retient où tu les prends et où tu les rends ; tes autres personnages en profitent (le trajet les y emmène).",
		"Plus sûr : une nouvelle version de Questie n'est installée qu'une fois que tous les tests d'Itinéraire sont passés avec elle (installateur 6 : relance une fois le paquet). Et les trajets sont maintenant testés chaque jour sur les vraies cartes (Hautebrande comprise).",
	},
	["3.4.1"] = {
		"DONNÉES TOUJOURS À JOUR : une veille tourne chaque jour sur GitHub (même PC éteint). Dès qu'une source change (listes de Questie, butins et objets, recettes, PNJ et marchands, camps de farm), les données sont vérifiées, testées puis publiées, et ta mise à jour automatique les installe. Aujourd'hui : butins, objets, recettes, PNJ et marchands de Forever rafraîchis (ils dataient du 17/11).",
		"/iti controle : nouvelle ligne « Données embarquées » (d'où viennent les données, et si Questie est plus récent que les listes d'Itinéraire).",
	},
	["3.4.0"] = {
		"BOUTON « CIBLER » (à côté du bouton d'objet ; raccourci : Échap > Options > Raccourcis > Itinéraire) : un clic vise le plus proche des monstres de ton étape et lui met un crâne ; à une étape « Prendre » ou « Rendre », quand tu es tout près, il vise le PNJ et lui met un triangle vert. Fini de chercher le bon monstre ou le donneur dans la foule. MAJ + glisser pour le déplacer ; /iti reglages > Pilote pour le couper.",
		"PLUS JAMAIS « RIEN À FAIRE » : quand aucune quête ne se fait maintenant (il te manque un niveau, un groupe…), le trajet ajoute en tête un COIN DE FARM de ton niveau, près de toi, avec l'XP de l'heure à ton rythme et le temps jusqu'au niveau suivant. Tes quêtes reviennent en tête dès qu'elles se font. /iti farm : les 3 meilleurs coins (XP) ; /iti farm or : les meilleurs pour l'or (monture !) ; /iti farm 2 pour en mettre un en tête ; /iti farm stop. Camps repris de Forever Routes (libre, GPL).",
		"Plus léger : une surveillance qui tournait à chaque image pour rien (talents en attente d'immobilité) ne tourne plus que quand il y a un talent à mettre.",
	},
	["3.3.4"] = {
		"QUÊTES REPOUSSÉES À TORT : la difficulté d'un objectif est maintenant le niveau TYPIQUE de ses monstres, pas celui du plus fort. Avant, un seul PNJ rare ou introuvable (niveau 35 pour « Souvenirs de morts », une quête de niveau 25) envoyait toute la quête en fin de trajet, et Itinéraire te faisait quitter la zone où tu étais. Les objectifs gardés par des élites (Dun Garok, par exemple) restent « à plusieurs ».",
	},
	["3.3.3"] = {
		"Plus jamais les quêtes de l'effort de guerre d'Ahn'Qiraj (« La Horde a besoin de… », niveau 60) : Questie les cache aussi.",
		"Objet de quête qui ne se trouve nulle part sur la carte (une potion, par exemple) : Itinéraire dit maintenant de quel métier il vient, pour l'acheter à l'hôtel des ventes ou le faire fabriquer.",
		"/iti controle : la comparaison avec Questie met à part les quêtes écartées exprès (répétables, JcJ, raids) et dit pourquoi pour les autres ; les vieilles erreurs déjà corrigées ne sont plus « à surveiller ».",
	},
	["3.3.2"] = {
		"QUESTIE BLOQUÉ (« Questie a été bloqué à cause d'une action… ») : Itinéraire ne touche plus au focus de Questie. Il suit toujours le bouton « focus » du suivi de Questie, mais ne le change plus lui-même : ce changement passe par le suivi de quêtes de Blizzard, et Forever peut alors bloquer Questie. Si le message revient : clique « Ignorer » (pas « Désactiver »), puis /reload ; /iti rapport dit maintenant quel addon a été bloqué.",
	},
	["3.3.1"] = {
		"Moteur interne : listes de quêtes jamais proposées et d'étiquettes (élite, donjon, JcJ) mises à jour d'après Questie 12.16 ; compatible avec QuestieDB 1.1.7 et Shortest Path 1.50.",
	},
	["3.3.0"] = {
		"NOTRE PROPRE MOTEUR : Itinéraire ne dépend plus des rouages internes de Questie (que son équipe veut verrouiller). Il lit seulement la base publique QuestieDB et calcule lui-même les quêtes que tu peux prendre, leurs positions, les zones, l'XP, les marchands et les aubergistes. Questie devient facultatif : garde-le pour ses icônes sur la carte, mais une mise à jour de Questie ne peut plus casser ton trajet. /iti moteur pour voir l'état (et /iti moteur questie pour revenir à l'ancien fonctionnement en secours) ; /iti controle compare les deux.",
		"FILONS : ils apparaissent enfin vraiment sur le trajet (Questie vidait leurs positions dans la base partagée ; le moteur interne reprend celles d'origine). Toujours au plus 3, à moins d'une minute de détour, et une pause de 10 min après chacun ; menu … pour les couper.",
	},
	["3.2.1"] = {
		"SUIVI DES QUÊTES : quand un objet de quête est dans tes sacs mais que le jeu ne l'a pas compté (« 0/1 » alors que tu l'as), Itinéraire ne te renvoie plus le chercher : il te mène au rendu et te le dit dans le tchat (/reload ou reconnexion si le PNJ ne prend pas la quête ; au bout de 20 min, il refait confiance au jeu).",
		"FILONS : moins de détours. Plus jamais vers l'argent (ses emplacements sont presque toujours vides), une pause de 10 min après chaque coin à filons, et le même coin gardé d'un calcul à l'autre (la flèche ne saute plus).",
	},
	["3.2.0"] = {
		"VIDER MES SACS (/iti sacs, ou menu … > « Vider mes sacs ») : ce qui ne te sert pas ou plus, avec la raison. Coché d'office : le gris, l'équipement lié moins bon que le tien ou que ta classe ne porte pas ; à toi de voir pour le reste (équipement pas encore lié, consommables de bas niveau, composants et recettes de métiers que tu n'as pas). « Vendre » : tout de suite chez un marchand ouvert, sinon au prochain (le trajet en ajoute un) ; rachetable chez ce marchand jusqu'à ta déconnexion. « Détruire » (2 clics) : seulement ce qui ne se vend pas. Jamais proposé : pierre de foyer, outils, objets de quête, améliorations, ce qui sert à tes métiers, sacs.",
	},
	["3.1.0"] = {
		"TRIER MON JOURNAL (/iti tri, ou menu … > « Trier mon journal ») : la liste des quêtes grises (trop basses pour te rapporter de l'XP), échouées ou qui ne te rapportent presque rien, avec la raison. Tu coches, tu confirmes (2 clics), elles sont abandonnées. Gardées d'office : ta quête suivie, les quêtes de classe ou de métier, celles dont la récompense t'améliore, celles qui mènent à une suite de ton niveau. Rien n'est abandonné sans ton clic.",
	},
	["3.0.0"] = {
		"MA SOIRÉE : dis combien de temps tu as (bouton « Zzz » en haut de la fenêtre, ou /iti soiree 1h30, /iti soiree 23h). Itinéraire garde les quêtes qui rapportent le plus d'XP dans ce temps et finit le trajet dans une auberge (repos 4 fois plus rapide ; la pierre de foyer t'y emmène si elle est prête). Le reste du journal passe après : aucune quête n'est écartée.",
		"LA SUITE APRÈS LA RÉGION : quand ton journal se vide, une étape « Nouvelle région » t'emmène dans la zone de ton niveau qui a le plus de quêtes à prendre. Et la FRISE jusqu'au niveau 60 (bouton PARCHEMIN, ou /iti montee) : quelle zone à quel niveau, avec les donjons au bon moment.",
		"MINAGE ET FORGE : les coins à filons qui te font monter (orange, jaune) s'ajoutent au trajet quand ils demandent moins de ~1 min de détour (menu … pour couper). Onglet « Minage et forge » : tes filons utiles, tes minerais, les recettes de forge qui font monter et ce qu'elles demandent.",
		"CONTRÔLE EN JEU : /iti controle vérifie pour de vrai chaque partie de l'addon (API de Forever, Shortest Path, talents, équipement, barres, pilote, DungeonJournal, métiers, mises à jour) et prépare un compte rendu à copier-coller.",
	},
	["2.8.0"] = {
		"Barres d'action : le rangement par posture, forme ou camouflage se fait TOUT SEUL (plus de question), puis il est entretenu. Il est refait une fois maintenant : les versions précédentes ne lisaient qu'un onglet du grimoire (Armes), et Vengeance, Cri de guerre, Désarmement… manquaient ou partaient sur la barre du dessus. /iti barres annuler pour revenir, /iti barres non pour ne plus ranger.",
		"Trajet selon ton niveau : une zone dont le plus bas niveau est 4 au-dessus du tien (comme le réglage de Shortest Path) n'est plus proposée : ni quête à prendre, ni marchand, ni maître, ni auberge là-bas. Une quête de ton journal qui ne se fait (ou ne se rend) que là passe à la fin du trajet, avec la raison (« zone niveau 30-40 : Désolace ») ; aucune n'est écartée.",
		"Installateur 5 : la mise à jour automatique passe vraiment (avant, elle attendait 10 min d'ordinateur inutilisé et ne tournait presque jamais) ; elle reste sans fenêtre et ne fait rien quand WoW est ouvert. Relance une fois l'installateur du paquet.",
	},
	["2.7.0"] = {
		"Barres rangées aussi pour le DRUIDE (par forme : humanoïde, félin, ours ; sélénien et félin en rôdant dès que le jeu leur donne une page) et le VOLEUR (camouflé ou non). Même rôle sur la même touche partout : 6 Lucioles dans toutes les formes, 1 Attaque pernicieuse / Coup bas, 2 Attaque sournoise / Embuscade… Exigences de forme de Forever (Lucioles et Charge farouche en forme animale, Préméditation sans camouflage). /iti barres pour voir chaque touche.",
	},
	["2.6.0"] = {
		"Guerrier : tes barres d'action RANGÉES PAR POSTURE. La barre principale change avec la posture ; chaque touche y garde le même rôle (1 Charge / Interception, 2 Frappe héroïque, 3 Fulgurance / Vengeance / Tourbillon, 5 Fracasser l'armure, 8 interrompre, 9 provoquer, 12 survie…) et les cris vont sur la barre du dessus. Une question au démarrage (Ranger / Plus tard / Jamais) ; /iti barres pour voir chaque touche, /iti barres annuler pour revenir.",
		"Ensuite le pilote entretient le rangement : un nouveau sort va à sa touche ; une case que tu changes reste à toi. Tes objets et macros sont déplacés vers une case libre, jamais effacés.",
		"Nouveau bouton LIVRE dans la barre de titre : il ouvre DungeonJournal sur le donjon où tu es, sinon sur le prochain donjon de ton trajet (clic droit : les donjons de ton niveau). Raccourci clavier possible : Échap > Raccourcis > Itinéraire.",
		"Corrigé : la note d'équipement (et donc l'équipement automatique) plantait quand le jeu cachait ton armure (valeur « secrète » de Forever).",
	},
	["2.5.0"] = {
		"Plans de talents pour TOUTES les classes et tous les rôles (tank, mêlée, distance, sorts, soins), écrits pour les arbres de Forever 1.60.1 ; choix du plan : /iti reglages > Pilote (ou /iti talents).",
		"Les barres d'action se remplissent seules : les sorts de ta classe qui n'y sont pas vont dans les cases vides, et un sort passe à son rang supérieur dès que tu l'apprends (à la même place). Un sort que tu enlèves n'y revient plus.",
	},
	["2.4.0"] = {
		"Le pilote met aussi tes TALENTS : il suit un plan selon ta classe et ton rôle (guerrier : Protection pour le tank, Armes sinon), arbres de Forever 1.60.1. Par défaut il demande avant chaque point (Apprendre / Plus tard / Toujours) ; /iti talents pour voir le plan.",
		"Il ÉQUIPE tout seul ce qui t'améliore dans tes sacs (hors combat) ; un objet lié quand équipé : il demande d'abord. Tu remets ton ancien objet : il n'y touche plus.",
		"Un sac dans tes sacs va dans un emplacement de sac libre. Tout se règle dans /iti reglages > Pilote.",
		"Ton rôle (pour noter l'équipement) est enfin lu dans tes talents de Forever : avant, un guerrier sans réglage était toujours noté « mêlée », même tank.",
	},
	["2.3.1"] = {
		"ForeverCore : Shortest Path inclut maintenant sa propre copie (plus récente). L'installateur 4 range l'ancien ForeverCore installé à part, qui déclenchait le message « ForeverCore … est plus ancien que le ForeverCore … inclus dans vos addons ».",
		"Relance une fois l'installateur à la main (paquet sur la page des versions) : l'installateur 3 ne savait pas que ForeverCore n'est plus livré à part.",
	},
	["2.3.0"] = {
		"DungeonJournal (ExehnTV) intégré, avec l'accord de son auteur : s'il est installé, Itinéraire lit ses donjons de Forever, boss, butins et quêtes de donjon pendant le jeu (donc toujours à jour avec lui).",
		"Équipement : butins de tous ses donjons (nouveaux donjons de Forever compris) et récompenses des quêtes de donjon, avec où prendre la quête. Clic droit : « Voir dans DungeonJournal ».",
		"Donjon ajouté au trajet : ses quêtes à prendre avant d'y aller sont ajoutées aussi. Quêtes de donjon que Questie ne connaît pas : lieu du rendu et entrée du donjon donnés par DungeonJournal.",
		"L'installateur (version 3) installe DungeonJournal et le met à jour avec le reste (relance-le une fois à la main). /iti dj ouvre le journal.",
	},
	["2.2.0"] = {
		"Nouveau look : cadres plats aux couleurs de ton thème, barre de titre avec des icônes (pilote, équipement, rendus, quête, recalcul, réglages), étape en cours soulignée, barre d'avancement des objectifs (fenêtre et bandeau).",
		"Le bandeau s'allume à chaque nouvelle étape, passe au vert quand tu es sur place et affiche « PILOTE » quand le pilote est actif.",
		"Fenêtre Équipement, réglages, assistant et rapport au même style ; le bouton de l'objet de quête montre ton raccourci. Style « Blizzard » au choix : /iti reglages > Fenêtre > Style des cadres.",
	},
	["2.1.0"] = {
		"PILOTE AUTOMATIQUE (comme les guides « autopilot ») : il prend et rend les quêtes, prend le vol prévu chez le maître de vol, passe les cinématiques, répare et vend les objets gris, apprend tes techniques chez le maître de classe.",
		"Bouton de l'objet de quête à utiliser maintenant (raccourci clavier dans Échap > Options > Raccourcis > Itinéraire).",
		"MAJ (Shift) en parlant à un PNJ : tu reprends la main. /iti pilote pour l'arrêter ou le relancer ; réglages : /iti reglages > Pilote.",
	},
	["2.0.0"] = {
		"Fusion des données des addons Forever : butins de TOUS les donjons et raids (boss par boss), recettes de tes métiers, vendeurs de Forever.",
		"Équipement, onglet Donjons : quel donjon faire pour ton équipement, et « Y aller » vers son entrée.",
		"Bulle des objets : « Itinéraire : +12 % pour toi » partout (sacs, butin, hôtel des ventes).",
		"Note des objets revue (poids par classe, armure en vie effective, armes) et récompense de quête marquée sans rien toucher à la fenêtre du jeu.",
		"Quêtes que Questie ne sait pas placer : Itinéraire prend le repère du jeu (et DonData s'il est installé).",
	},
	["1.9.0"] = {
		"Récompenses de quête : la meilleure pour ton rôle est mise en avant (et présélectionnée) au rendu.",
		"Équipement (/iti equipement) : tes améliorations à ton niveau, d'où elles viennent, et « Y aller » pour les ajouter au trajet.",
		"Mises à jour automatiques avec l'installateur : Itinéraire, Questie et Shortest Path restent à jour tout seuls.",
		"Les quêtes d'une autre classe ou d'une autre race ne sont plus jamais proposées.",
	},
}
ns.session = { skipped = {}, pinned = nil, previous = nil, paused = false, pauseWhy = nil, focus = nil, expanded = false }

local PREFIX = "|cff4fc3f7Itinéraire|r : "
function ns.Print(msg)
	DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. tostring(msg))
end

local DEFAULT_DB = {
	ui = { point = "LEFT", rel = "LEFT", x = 20, y = 120, shown = true },
	includeDungeons = true, -- aucune quête écartée par défaut
	includePickups = true, -- quêtes à prendre sur le trajet (et suites)
	includeServices = true, -- arrêt réparer / vendre quand il faut
	includeTrainer = true, -- visite au maître de classe aux niveaux pairs
	useHearth = true, -- conseils pierre de foyer
	groupShare = false, -- partage du trajet avec le groupe (2 à 5 joueurs)
	regionMode = true, -- finir la région où tu es (avec ses quêtes à prendre) avant d'en sortir
	includeMining = true, -- coins à filons qui font monter le minage, à moins de ~1 min de détour
	maxStops = 40,
}
local DEFAULT_CHAR = {}

local function Merge(dst, src)
	for k, v in pairs(src) do
		if type(v) == "table" then
			if type(dst[k]) ~= "table" then
				dst[k] = {}
			end
			Merge(dst[k], v)
		elseif dst[k] == nil then
			dst[k] = v
		end
	end
	return dst
end

-------------------------------------------------------------------------------
-- Calcul en tâche de fond (quelques millisecondes par image, jamais de saccade)
-------------------------------------------------------------------------------
local BUDGET_MS = 6
local job, dirty, timer
local deadline = 0
local runner = CreateFrame("Frame")
runner:Hide()

local function Yield()
	if coroutine.running() and debugprofilestop() > deadline then
		coroutine.yield()
	end
end

local lastError
local MAX_ERRORS = 8
local function OnError(err)
	err = tostring(err)
	if err ~= lastError then
		lastError = err
		ns.Print("|cffff5555erreur de calcul|r : " .. err:sub(1, 200))
	end
	if ns.char then
		local entry = { time = date("%Y-%m-%d %H:%M:%S"), text = err:sub(1, 600),
			version = ns.AddonVersion and ns.AddonVersion("Itineraire") or nil }
		ns.char.lastError = entry
		-- Les dernières erreurs (pour /iti rapport), la plus récente à la fin, sans doublon d'affilée.
		local list = type(ns.char.errors) == "table" and ns.char.errors or {}
		ns.char.errors = list
		local last = list[#list]
		if last and last.text == entry.text then
			last.time, last.count = entry.time, (last.count or 1) + 1
		else
			list[#list + 1] = entry
		end
		while #list > MAX_ERRORS do
			table.remove(list, 1)
		end
	end
end
ns.OnError = OnError

runner:SetScript("OnUpdate", function(self)
	if not job then
		self:Hide()
		return
	end
	deadline = debugprofilestop() + BUDGET_MS
	local ok, err = coroutine.resume(job)
	if not ok then
		job = nil
		self:Hide()
		OnError(err)
		return
	end
	if coroutine.status(job) == "dead" then
		job = nil
		self:Hide()
		if dirty then
			dirty = false
			ns.RequestPlan("dirty", 0.3)
		end
	end
end)

-------------------------------------------------------------------------------
-- Rythme mesuré du joueur : les temps deviennent plus justes au fil du jeu
-------------------------------------------------------------------------------
local RATE_TYPES = { monster = true, item = true, object = true, killcredit = true }
local MIN_SAMPLES = 3
local MAX_TARGETS = 300 -- monstres / objets mémorisés au plus (les plus anciens partent)
local ZONE_SHRINK = 3 -- une zone peu mesurée reste proche du rythme général

local function Calib()
	local c = ns.char.calib
	if type(c) ~= "table" then
		c = {}
		ns.char.calib = c
	end
	for _, key in ipairs({ "work", "travel", "targets", "slots", "zones" }) do
		if type(c[key]) ~= "table" then
			c[key] = {}
		end
	end
	return c
end

-- Moyenne glissante (les dernières mesures comptent le plus), bornée contre les valeurs absurdes.
-- `d` = écart moyen aux mesures : il donne les fourchettes (« 12-15 min »).
local function Learn(entry, sample, lo, hi)
	sample = math.max(lo, math.min(hi, sample))
	if (entry.n or 0) == 0 or type(entry.v) ~= "number" then
		entry.v = sample
	else
		local dev = math.abs(sample - entry.v)
		entry.d = type(entry.d) == "number" and (entry.d * 0.8 + dev * 0.2) or dev
		entry.v = entry.v * 0.8 + sample * 0.2
	end
	entry.n = (entry.n or 0) + 1
end

-- Secondes par monstre / objet / utilisation, une fois assez de mesures.
function ns.Rates()
	local rates = {}
	for kind, e in pairs(Calib().work) do
		if type(e) == "table" and (e.n or 0) >= MIN_SAMPLES and type(e.v) == "number" then
			rates[kind] = e.v
		end
	end
	return rates
end

-- Mesures par monstre / objet précis (« monster:3245 ») et par objectif de quête (« 882:1 ») : copiées,
-- le calcul en tâche de fond ne doit pas voir la table changer sous lui.
local function Copy(list)
	local out = {}
	for key, e in pairs(list) do
		if type(e) == "table" and type(e.v) == "number" and (e.n or 0) > 0 then
			out[key] = { v = e.v, n = e.n }
		end
	end
	return out
end

function ns.TargetRates()
	return Copy(Calib().targets)
end

function ns.SlotRates()
	return Copy(Calib().slots)
end

-- Facteur sur les temps de marche (1 = comme prévu).
function ns.Pace()
	local t = Calib().travel
	return (t.n or 0) >= MIN_SAMPLES and type(t.v) == "number" and t.v or 1
end

-- Facteur de marche par zone (relief, routes…), rapproché du facteur général tant qu'il y a peu de mesures.
function ns.ZonePace()
	local general, out = ns.Pace(), {}
	for zone, e in pairs(Calib().zones) do
		if type(zone) == "number" and type(e) == "table" and type(e.v) == "number" and (e.n or 0) > 0 then
			out[zone] = (e.n * e.v + ZONE_SHRINK * general) / (e.n + ZONE_SHRINK)
		end
	end
	return out
end

-- Écart relatif typique de tes temps (0,2 = ±20 %) : sur place et en déplacement.
local function Relative(e)
	if type(e) == "table" and (e.n or 0) >= MIN_SAMPLES and type(e.d) == "number" and type(e.v) == "number" and e.v > 0 then
		return math.max(0.08, math.min(0.6, e.d / e.v))
	end
	return nil
end

function ns.Spread()
	local c = Calib()
	local sum, weight = 0, 0
	for _, e in pairs(c.work) do
		local r = Relative(e)
		if r then
			sum, weight = sum + r * e.n, weight + e.n
		end
	end
	local travel = Relative(c.travel)
	-- Erreur « d'ensemble » (tout le trajet plus lent ou plus rapide que prévu) : grande tant que ton
	-- rythme n'est pas mesuré, petite ensuite.
	local measured = (weight > 0 and 1 or 0) + (travel and 1 or 0)
	return { work = weight > 0 and sum / weight or 0.35, travel = travel or 0.25, measured = measured > 0,
		system = measured == 2 and 0.08 or measured == 1 and 0.14 or 0.2 }
end

-- Ce qu'on chasse pour un objectif du journal (« monster:3245 »), d'après Questie.
local function TargetOf(questId, index, kind)
	local ok, quest = pcall(ns.Data.Quest, questId)
	if ok and quest then
		local ok2, key = pcall(ns.Data.ObjectiveTarget, quest, index, kind)
		return ok2 and key or nil
	end
	return nil
end

local function PruneTargets(targets)
	local count, oldest, oldestKey = 0, nil, nil
	for key, e in pairs(targets) do
		count = count + 1
		local t = type(e) == "table" and e.t or 0
		if not oldest or t < oldest then
			oldest, oldestKey = t, key
		end
	end
	if count > MAX_TARGETS and oldestKey then
		targets[oldestKey] = nil
	end
end

-- Temps entre deux progrès d'un même objectif (« 3/8 » puis « 4/8 ») : le vrai rythme de chasse.
local progress = {}
function ns.TrackProgress()
	if not (ns.char and C_QuestLog and C_QuestLog.GetNumQuestLogEntries) then
		return
	end
	local c = Calib()
	local now, seen, work = GetTime(), {}, c.work
	for i = 1, C_QuestLog.GetNumQuestLogEntries() or 0 do
		local info = C_QuestLog.GetInfo(i)
		if info and not info.isHeader and info.questID then
			local ok, objectives = pcall(C_QuestLog.GetQuestObjectives, info.questID)
			for idx, o in ipairs(ok and objectives or {}) do
				local key = info.questID .. ":" .. idx
				seen[key] = true
				local have = tonumber(o.numFulfilled) or 0
				local prev = progress[key]
				if prev and have > prev.have and RATE_TYPES[o.type] then
					local gap = now - prev.t
					-- Le 1er progrès après l'arrivée compte le trajet : on ne mesure qu'entre deux progrès.
					if prev.counted and gap <= 300 then
						local sample = gap / (have - prev.have)
						work[o.type] = type(work[o.type]) == "table" and work[o.type] or {}
						Learn(work[o.type], sample, 4, 180)
						-- Le même objectif (cette quête) et la même cible (ce monstre, cet objet) : plus précis.
						c.slots[key] = type(c.slots[key]) == "table" and c.slots[key] or {}
						Learn(c.slots[key], sample, 4, 180)
						local target = TargetOf(info.questID, idx, o.type)
						if target then
							c.targets[target] = type(c.targets[target]) == "table" and c.targets[target] or {}
							Learn(c.targets[target], sample, 4, 180)
							c.targets[target].t = time and time() or now
							PruneTargets(c.targets)
						end
					end
					progress[key] = { have = have, t = now, counted = true }
				elseif not prev or have ~= prev.have then
					progress[key] = { have = have, t = now, counted = false }
				end
			end
		end
	end
	for key in pairs(progress) do
		if not seen[key] then
			progress[key] = nil
		end
	end
	-- Objectifs qui ont quitté le journal : leur mesure ne sert plus (la cible, elle, reste apprise).
	-- (Journal vu vide = écran de chargement : on ne touche à rien.)
	if next(seen) then
		for key in pairs(c.slots) do
			if not seen[key] then
				c.slots[key] = nil
			end
		end
	end
end

-- Après un coin à filons (visité ou passé) : pas d'autre détour de minage pendant 10 min.
local MINE_REST = 600
local function MineRest()
	ns.session.mineRest = GetTime() + MINE_REST
end

-- Temps réel pour rejoindre l'étape en cours, comparé au temps prévu (trajets à pied seulement).
local trip
function ns.TrackTravel()
	local plan = ns.plan
	local s = plan and plan.order and plan.order[1]
	if not s or ns.session.paused or (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) then
		trip = nil
		return
	end
	local d = ns.Geo.Yards(ns.Geo.Player(), s)
	local near = d and d <= math.max(s.radius or 0, 25)
	-- Étapes qui se valident en arrivant : un coin à filons (après quelques secondes sur place : le temps de miner),
	-- l'auberge de fin de soirée (bilan).
	local service = s.kind == "service" and s.service
	if near and service and (service.kind == "mine" or service.kind == "inn") then
		if not ns.session.arrival or ns.session.arrival.key ~= s.key then
			ns.session.arrival = { key = s.key, at = GetTime() }
		elseif GetTime() - ns.session.arrival.at >= (service.kind == "mine" and 6 or 2) then
			ns.session.arrival = nil
			if service.kind == "inn" then
				ns.SoireeEnd()
			else
				MineRest()
				ns.SkipStop(s.key)
			end
			return
		end
	end
	if not trip or trip.key ~= s.key then
		-- Le facteur utilisé pour cette prévision (celui de la zone d'arrivée), pour en retrouver la mesure brute.
		trip = { key = s.key, start = GetTime(), predicted = s.legModel or s.leg, walk = s.legWalk, away = not near,
			pace = ns.Geo.PaceAt and ns.Geo.PaceAt(s) or ns.Pace(), zone = ns.Geo.Zone(s.map) }
		return
	end
	if near and trip.away and not trip.done then
		trip.done = true
		local elapsed = GetTime() - trip.start
		if trip.walk and trip.predicted and trip.predicted >= 30 and elapsed >= 10 and elapsed <= trip.predicted * 3 then
			local raw = elapsed / trip.predicted * trip.pace
			local c = Calib()
			Learn(c.travel, raw, 0.6, 2.5)
			if type(trip.zone) == "number" then
				c.zones[trip.zone] = type(c.zones[trip.zone]) == "table" and c.zones[trip.zone] or {}
				Learn(c.zones[trip.zone], raw, 0.6, 2.5)
			end
		end
	end
end

local function Factor(v)
	return (string.format("%.2f", v):gsub("%.", ","))
end

function ns.PaceText()
	local c = Calib()
	local parts = {}
	local t = c.travel
	if (t.n or 0) > 0 then
		local zones = 0
		for _ in pairs(c.zones) do
			zones = zones + 1
		end
		parts[#parts + 1] = "déplacements x" .. Factor(t.v) .. " (" .. t.n .. " mesure" .. (t.n > 1 and "s" or "")
			.. (zones > 0 and (", " .. zones .. " zone" .. (zones > 1 and "s" or "")) or "") .. ")"
	end
	local names = { monster = "par monstre", item = "par objet obtenu", object = "par objet utilisé", killcredit = "par objectif" }
	for _, kind in ipairs({ "monster", "item", "object", "killcredit" }) do
		local e = c.work[kind]
		if type(e) == "table" and (e.n or 0) > 0 then
			parts[#parts + 1] = string.format("%d s %s (%d)", math.floor(e.v + 0.5), names[kind], e.n)
		end
	end
	local targets = 0
	for _ in pairs(c.targets) do
		targets = targets + 1
	end
	if targets > 0 then
		parts[#parts + 1] = targets .. " cible" .. (targets > 1 and "s" or "") .. " apprise" .. (targets > 1 and "s" or "")
	end
	if #parts == 0 then
		return nil
	end
	return table.concat(parts, " · ")
end

-- Le détail (pour /iti rythme et le rapport) : zones et cibles les plus mesurées.
function ns.PaceDetails(limit)
	local c = Calib()
	local lines = {}
	local zones = {}
	for zone, e in pairs(c.zones) do
		if type(e) == "table" and type(e.v) == "number" then
			zones[#zones + 1] = { zone = zone, e = e }
		end
	end
	table.sort(zones, function(a, b)
		return (a.e.n or 0) > (b.e.n or 0)
	end)
	local zp = ns.ZonePace()
	for k = 1, math.min(#zones, limit or 6) do
		local z = zones[k]
		local name = ns.Geo.ZoneName(z.zone)
		lines[#lines + 1] = string.format("zone %s : x%s (%d mesure%s, utilisé x%s)", name ~= "" and name or tostring(z.zone),
			Factor(z.e.v), z.e.n or 0, (z.e.n or 0) > 1 and "s" or "", Factor(zp[z.zone] or z.e.v))
	end
	local targets = {}
	for key, e in pairs(c.targets) do
		if type(e) == "table" and type(e.v) == "number" then
			targets[#targets + 1] = { key = key, e = e }
		end
	end
	table.sort(targets, function(a, b)
		return (a.e.n or 0) > (b.e.n or 0)
	end)
	for k = 1, math.min(#targets, limit or 6) do
		local t = targets[k]
		local ok, name = pcall(ns.Data.TargetName, t.key)
		lines[#lines + 1] = string.format("%s : %d s l'unité (%d mesure%s)", ok and name or t.key, math.floor(t.e.v + 0.5),
			t.e.n or 0, (t.e.n or 0) > 1 and "s" or "")
	end
	return lines
end

function ns.ResetPace()
	ns.char.calib = nil
	progress, trip = {}, nil
end

-- Temps restant vers l'étape en cours selon Shortest Path (qui a cherché le vrai chemin).
local function FirstLeg()
	local api = ns.Geo.SPApi()
	local key = ns.session.previous
	if not (api and api.Journey and key) then
		return nil
	end
	local ok, journey = pcall(api.Journey)
	if ok and type(journey) == "table" and journey.owner == ns.OWNER and type(journey.secondsLeft) == "number"
		and journey.secondsLeft > 0 then
		return { key = key, seconds = journey.secondsLeft }
	end
	return nil
end

-- Quêtes proposées au calcul précédent (elles restent proposées tant qu'elles valent le coup).
local function PreviousCandidates()
	local ids = {}
	for _, q in ipairs(ns.plan and ns.plan.candidates or {}) do
		ids[q.id] = true
	end
	return ids
end

local function Grouped()
	return (IsInGroup and IsInGroup() and GetNumGroupMembers and (GetNumGroupMembers() or 0) >= 2) and true or false
end

-- Objets déjà dans les sacs que le journal du jeu ne compte pas (`plan.inBags`) : vus depuis quand (heure réelle,
-- gardé d'une session à l'autre). Au bout de 20 min, le trajet refait confiance au jeu.
local BAG_TRUST = 1200
local function BagGiveUp()
	local seen = ns.char and ns.char.inBags
	local now = time and time() or 0
	local out = {}
	for key, at in pairs(type(seen) == "table" and seen or {}) do
		if type(at) == "number" and now - at >= BAG_TRUST then
			out[key] = true
		end
	end
	return out
end

local function NoteBags(plan)
	ns.char.inBags = type(ns.char.inBags) == "table" and ns.char.inBags or {}
	local seen, now = ns.char.inBags, time and time() or 0
	for key in pairs(seen) do
		if not (plan.bagSeen or {})[key] then
			seen[key] = nil -- le jeu l'a compté (ou la quête n'est plus là)
		end
	end
	ns.session.bagTold = ns.session.bagTold or {}
	local trusted = {}
	for _, e in ipairs(plan.inBags or {}) do
		trusted[e.key] = true
		seen[e.key] = seen[e.key] or now
		if not ns.session.bagTold[e.key] then
			ns.session.bagTold[e.key] = true
			ns.Print(string.format("« %s » : %s est dans tes sacs mais le jeu compte %d/%d. Je ne te renvoie pas le "
				.. "chercher. Si le PNJ du rendu ne prend pas la quête : /reload, sinon déconnecte-toi et reviens.",
				tostring(e.title), tostring(e.name), e.counted or 0, e.need or 1))
		end
	end
	for key in pairs(plan.bagSeen or {}) do
		if not trusted[key] and seen[key] and now - seen[key] >= BAG_TRUST
			and not ns.session.bagTold["late:" .. key] then
			ns.session.bagTold["late:" .. key] = true
			ns.Print("Un objet de tes sacs n'est toujours pas compté par le jeu après 20 min : le trajet refait "
				.. "confiance au jeu et te renvoie le chercher (ce n'est peut-être pas le bon exemplaire).")
		end
	end
end

-- Coins à filons du calcul précédent (ils restent au trajet tant qu'ils valent à peu près le coup).
local function PreviousMines()
	local keys = {}
	for _, s in ipairs(ns.plan and ns.plan.order or {}) do
		if s.kind == "service" and s.service and s.service.kind == "mine" and s.service.key then
			keys[s.service.key] = true
		end
	end
	return keys
end

-- Coin de farm du calcul précédent (il reste au trajet tant qu'il vaut à peu près le meilleur).
local function PreviousFarm()
	for _, s in ipairs(ns.plan and ns.plan.order or {}) do
		if s.kind == "service" and s.service and s.service.kind == "farm" then
			return s.service.key
		end
	end
	return nil
end

-- Objets à vendre choisis dans « Vider mes sacs » (le trajet ajoute un marchand).
local function PendingSales()
	local ok, n = pcall(function()
		return ns.Sacs.PendingCount()
	end)
	return ok and type(n) == "number" and n or 0
end

local function Options()
	-- Guide d'un groupe : un trajet pour tout le monde, sans rien de personnel.
	local guide = ns.Group and ns.Group.IsGuide()
	local okGear, gear = pcall(ns.Gear.PlanOptions)
	gear = okGear and type(gear) == "table" and gear or {}
	return {
		gearGoals = gear.goals,
		wantedQuests = gear.wanted,
		gearQuests = gear.quests,
		groupMode = guide or nil,
		groupQuests = guide and ns.Group.QuestsForPlan() or nil,
		groupSize = guide and ns.Group.Size() or nil,
		me = ns.Group and ns.Group.Me() or nil,
		trainedAt = ns.char and ns.char.trainedAt or nil,
		regionMode = ns.db.regionMode ~= false,
		turninOnly = ns.session.turnins or nil,
		includeTrainer = ns.db.includeTrainer ~= false,
		useHearth = ns.db.useHearth ~= false,
		skipped = ns.session.skipped,
		pinned = ns.session.pinned,
		previous = ns.session.previous,
		includeDungeons = ns.db.includeDungeons,
		includePickups = ns.db.includePickups,
		includeServices = ns.db.includeServices,
		includeMining = ns.db.includeMining ~= false,
		forceSell = PendingSales(),
		bagGiveUp = BagGiveUp(),
		mineRest = ns.session.mineRest,
		prevMines = PreviousMines(),
		includeFarm = ns.db.includeFarm ~= false,
		farmPick = ns.session.farmPick,
		prevFarm = PreviousFarm(),
		soiree = ns.SoireeOptions(),
		prevSoiree = ns.plan and ns.plan.soireeIds or nil,
		serviceDoneAt = ns.session.serviceDoneAt,
		focus = ns.session.focus,
		rates = ns.Rates(),
		targets = ns.TargetRates(),
		slots = ns.SlotRates(),
		pace = ns.Pace(),
		zonePace = ns.ZonePace(),
		grouped = Grouped() or guide,
		firstLeg = FirstLeg(),
		prevCandidates = PreviousCandidates(),
		prevPromoted = ns.plan and ns.plan.promotedIds or nil,
	}
end

-- Réparer / vendre : on ne recalcule que si le besoin change (sacs et usure bougent tout le temps).
local lastService
local function CheckService()
	if not ns.db then
		return
	end
	local sig = ns.Planner.ServiceSignature(Options())
	if sig ~= lastService then
		lastService = sig
		ns.RequestPlan("équipement", 1)
	end
end

local lastPos
function ns.OnPlan(plan)
	if ns.Group and ns.Group.Following() then
		return -- un calcul lancé avant de recevoir le trajet du guide : ignoré
	end
	ns.plan = plan
	local first = plan.order[1]
	ns.session.previous = first and first.key
	local okBags, errBags = pcall(NoteBags, plan)
	if not okBags then
		OnError("objets dans les sacs : " .. tostring(errBags))
	end
	if ns.session.pinned then
		local still = false
		for _, s in ipairs(plan.order) do
			still = still or s.key == ns.session.pinned
		end
		if not still then
			ns.session.pinned = nil
		end
	end
	lastPos = plan.player
	if ns.session.focus and not plan.focusInLog then
		local title = ns.session.focusTitle
		ns.SetFocus(nil)
		ns.Print((title and ("« " .. title .. " »") or "La quête suivie") .. " n'est plus dans ton journal : retour au trajet complet.")
		return
	end
	ns.session.focusTitle = plan.focusTitle or ns.session.focusTitle
	plan.groupMode = ns.Group and ns.Group.IsGuide() or nil
	plan.groupSize = plan.groupMode and ns.Group.Size() or nil
	if plan.turninOnly and #plan.order == 0 then
		-- Tout est rendu : retour au trajet complet.
		ns.session.turnins = nil
		ns.Print("tout est rendu : retour au trajet complet.")
		ns.UI.SetTurnins(false)
		ns.RequestPlan("rendus", 0)
		return
	end
	ns.ShowPlan(plan)
	if ns.Group then
		local ok, err = pcall(ns.Group.OnPlan, plan)
		if not ok then
			OnError("groupe : " .. tostring(err))
		end
	end
end

-- La flèche d'abord (le plus important), puis le bandeau et la fenêtre : un souci d'affichage ne bloque
-- jamais le guidage.
function ns.ShowPlan(plan)
	ns.planAt = GetTime()
	for _, warning in ipairs(plan.warnings or {}) do
		OnError(warning)
	end
	local ok, err = pcall(ns.Guide.Apply, plan)
	if not ok then
		OnError("flèche : " .. tostring(err))
	end
	ok, err = pcall(ns.UI.RefreshBanner, plan)
	if not ok then
		OnError("bandeau : " .. tostring(err))
	end
	ok, err = pcall(ns.UI.Refresh, plan)
	if not ok then
		OnError("fenêtre : " .. tostring(err))
	end
	pcall(ns.Pilote.OnPlan) -- (bouton de l'objet de quête de l'étape)
	pcall(ns.Cible.Update) -- (bouton « Cibler » : monstres ou PNJ de l'étape)
end

-- Trajet reçu du guide du groupe.
function ns.OnGroupPlan(plan)
	ns.plan = plan
	local first = plan.order[1]
	ns.session.previous = first and first.key
	ns.ShowPlan(plan)
end

-- Empreinte rapide du journal : évite de tout recalculer quand QUEST_LOG_UPDATE ne change rien.
local lastLogSig
local function LogSignature()
	local parts = {}
	local n = C_QuestLog.GetNumQuestLogEntries() or 0
	for i = 1, n do
		local info = C_QuestLog.GetInfo(i)
		if info and not info.isHeader and info.questID then
			parts[#parts + 1] = info.questID
			for _, o in ipairs(C_QuestLog.GetQuestObjectives(info.questID) or {}) do
				parts[#parts + 1] = (o.numFulfilled or 0) .. (o.finished and "f" or "")
			end
		end
	end
	return table.concat(parts, ",")
end

local pendingReason
function ns.StartPlan()
	if not ns.ready then
		return
	end
	if ns.Group and ns.Group.Following() then
		return -- on suit le trajet du guide
	end
	if job then
		dirty = true
		return
	end
	local okSig, sig = pcall(LogSignature)
	if pendingReason == "QUEST_LOG_UPDATE" and okSig and sig == lastLogSig and ns.plan then
		return
	end
	lastLogSig = okSig and sig or nil
	local opts = Options()
	job = coroutine.create(function()
		local plan = ns.Planner.Build(opts, Yield)
		ns.OnPlan(plan)
	end)
	runner:Show()
end

function ns.RequestPlan(reason, delay)
	if not ns.ready then
		return
	end
	if job then
		dirty = true
		return
	end
	if timer then
		timer:Cancel()
		-- Une demande « forte » (rendu, déplacement…) ne doit pas être rétrogradée en simple mise à jour.
		if pendingReason ~= "QUEST_LOG_UPDATE" then
			reason = pendingReason
		end
	end
	pendingReason = reason
	timer = C_Timer.NewTimer(delay or 1, function()
		timer = nil
		ns.StartPlan()
	end)
end

-------------------------------------------------------------------------------
-- États
-------------------------------------------------------------------------------
function ns.SetPaused(paused, why)
	ns.session.paused = paused and true or false
	ns.session.pauseWhy = paused and why or nil
	ns.session.idleSince = nil
	if not paused then
		ns.Guide.Reset()
	end
	if ns.UI then
		ns.UI.SetStatus(ns.StatusText())
		pcall(ns.UI.RefreshBanner, ns.plan)
	end
end

-- Quête suivie : elle passe avant tout le reste (objectifs puis rendu), quels que soient les filtres.
-- Synchronisation dans UN SEUL sens (3.3.2) : Itinéraire suit le bouton « focus » de Questie, mais n'appelle plus
-- jamais le focus de Questie (TrackerUtils:FocusQuest/UnFocus). Ces fonctions changent le « suivi prioritaire » de
-- Blizzard (C_SuperTrack) ; appelées par un addon, elles contaminent le code de Blizzard (Questie le surveille avec son
-- TaintWatch) et Forever finit par bloquer Questie (« Questie a été bloqué à cause d'une action… », capture du 28/11 :
-- le message « Échec d'une action d'interface » tombait juste avant notre « n'est plus dans ton journal »).
local lastQuestieFocus

function ns.SetFocus(questId, source)
	if questId == ns.session.focus then
		return
	end
	ns.session.focus = questId
	ns.session.focusSource = questId and source or nil
	ns.session.focusTitle = nil
	ns.session.pinned = nil
	ns.SetPaused(false)
	ns.RequestPlan("focus", 0)
end

-- Actions bloquées ou interdites par le jeu, QUEL QUE SOIT l'addon (le message du jeu ne dit pas laquelle) : les 8
-- dernières sont gardées pour /iti rapport, avec la quête suivie à ce moment-là.
local blockWatch = CreateFrame("Frame")
blockWatch:RegisterEvent("ADDON_ACTION_BLOCKED")
blockWatch:RegisterEvent("ADDON_ACTION_FORBIDDEN")
blockWatch:SetScript("OnEvent", function(_, event, addon, func)
	if (event ~= "ADDON_ACTION_BLOCKED" and event ~= "ADDON_ACTION_FORBIDDEN") or type(ns.char) ~= "table" then
		return
	end
	if type(ns.char.blocks) ~= "table" then
		ns.char.blocks = {}
	end
	local list = ns.char.blocks
	list[#list + 1] = {
		at = date("%Y-%m-%d %H:%M:%S"),
		kind = event == "ADDON_ACTION_FORBIDDEN" and "interdite" or "bloquée",
		addon = tostring(addon or "?"):sub(1, 60),
		func = tostring(func or "?"):sub(1, 120),
		combat = InCombatLockdown() and true or nil,
		focus = ns.session and ns.session.focus or nil,
	}
	while #list > 8 do
		table.remove(list, 1)
	end
end)

function ns.BlocksText()
	local list = type(ns.char) == "table" and ns.char.blocks
	if type(list) ~= "table" or #list == 0 then
		return "aucune"
	end
	local out = {}
	for k = #list, math.max(1, #list - 2), -1 do
		local b = list[k]
		out[#out + 1] = string.format("%s %s par %s : %s%s", tostring(b.at), tostring(b.kind), tostring(b.addon),
			tostring(b.func), b.combat and " (combat)" or "")
	end
	return table.concat(out, " · ")
end

local function QuestInLog(id)
	local Q = C_QuestLog
	if not (Q and Q.GetLogIndexForQuestID) then
		return true
	end
	local ok, index = pcall(Q.GetLogIndexForQuestID, id)
	return not ok or index ~= nil
end

-- Le bouton « focus » à côté d'une quête dans le suivi de Questie pilote aussi Itinéraire (lecture seule). Un focus
-- de Questie resté sur une quête qui n'est plus au journal ne compte pas.
function ns.WatchQuestieFocus()
	C_Timer.NewTicker(1, function()
		local db = Questie and Questie.db and Questie.db.char
		local focus = db and db.TrackerFocus
		if type(focus) ~= "number" or not QuestInLog(focus) then
			focus = nil
		end
		if focus ~= lastQuestieFocus then
			local old = lastQuestieFocus
			lastQuestieFocus = focus
			if focus then
				ns.SetFocus(focus, "questie")
			elseif old and ns.session.focus == old then
				ns.SetFocus(nil, "questie")
			end
		end
	end)
end

function ns.SkipStop(key)
	if not key then
		return
	end
	ns.session.skipped[key] = true
	if tostring(key):find("^S:mine:") then
		MineRest()
	end
	if ns.session.pinned == key then
		ns.session.pinned = nil
	end
	ns.RequestPlan("skip", 0)
end

-------------------------------------------------------------------------------
-- /iti farm : les meilleurs coins de farm (XP ou or), en mettre un en tête du trajet
-------------------------------------------------------------------------------
function ns.FarmCommand(arg)
	if ns.farmMissing then
		ns.Print("les coins de farm arrivent avec de nouveaux fichiers : quitte et relance complètement WoW.")
		return
	end
	arg = (arg or ""):lower()
	if arg == "stop" or arg == "non" or arg == "fin" then
		ns.session.farmPick = nil
		ns.Print("farm : plus de coin imposé (le trajet en propose encore un quand aucune quête ne se fait ; /iti farm auto pour couper).")
		ns.RequestPlan("farm", 0)
		return
	elseif arg == "auto" then
		ns.db.includeFarm = ns.db.includeFarm == false
		ns.Print("farm automatique (quand aucune quête ne se fait maintenant) : "
			.. (ns.db.includeFarm ~= false and "|cff00ff00oui|r" or "|cffff9933non|r") .. ".")
		ns.RequestPlan("farm", 0)
		return
	end
	local mode = arg:find("^or") and "or" or "xp"
	local pick = tonumber(arg:match("(%d+)"))
	if (ns.Farm.Count() or 0) == 0 then
		ns.Print("farm : données des camps absentes (Donnees/Camps.lua) : réinstalle Itinéraire, puis relance complètement WoW.")
		return
	end
	local lines, list = ns.Farm.Lines(mode)
	if pick then
		local e = list[pick]
		if not e then
			ns.Print("farm : pas de coin n° " .. pick .. " (tape /iti farm" .. (mode == "or" and " or" or "") .. " pour la liste).")
			return
		end
		ns.session.farmPick = { mode = mode, key = e.key }
		ns.session.skipped["S:" .. e.key] = nil
		ns.Print("farm : |cff00ff00" .. tostring(lines[pick]):gsub("^%d+%. ", "") .. "|r en tête du trajet (/iti farm stop pour arrêter).")
		ns.RequestPlan("farm", 0)
		return
	end
	if #lines == 0 then
		ns.Print("farm : aucun coin de ton niveau sur ce continent.")
		return
	end
	ns.Print(mode == "or" and "les meilleurs coins pour l'OR (ton niveau ou en dessous, prix des marchands sauf avec Auctionator) :"
		or "les meilleurs coins pour l'XP (ton niveau, à ton rythme, trajet compris) :")
	for _, line in ipairs(lines) do
		ns.Print("  " .. line)
	end
	ns.Print("/iti farm" .. (mode == "or" and " or" or "") .. " 1 (2, 3) : le mettre en tête du trajet · "
		.. (mode == "or" and "/iti farm : pour l'XP" or "/iti farm or : pour l'or") .. " · /iti farm stop")
end

function ns.ResetChoices()
	wipe(ns.session.skipped)
	ns.session.pinned, ns.session.mineRest = nil, nil
	ns.RequestPlan("reset", 0)
end

-------------------------------------------------------------------------------
-- Soirée planifiée (« j'ai 1 h 30 ») : gardée par personnage (heure réelle), elle survit à un /reload
-------------------------------------------------------------------------------
local SOIREE_FORGET = 1800 -- une soirée finie depuis 30 min (et pas à l'auberge) est oubliée

local function Clock(t)
	return date("%H:%M", math.floor(t))
end

local function XPState()
	local xp = UnitXP and UnitXP("player")
	local max = UnitXPMax and UnitXPMax("player")
	local function Plain(v)
		if type(v) ~= "number" or (issecretvalue and issecretvalue(v)) then
			return 0
		end
		return v
	end
	return UnitLevel("player") or 1, Plain(xp), Plain(max)
end

function ns.SoireeActive()
	local s = ns.char and ns.char.soiree
	if type(s) ~= "table" or type(s.fin) ~= "number" then
		return nil
	end
	if time() > s.fin + SOIREE_FORGET then
		ns.char.soiree = nil
		return nil
	end
	return s
end

-- Ce que le calcul du trajet reçoit : le temps qu'il reste (0 si l'heure est passée : direction l'auberge).
function ns.SoireeOptions()
	local s = ns.SoireeActive()
	if not s then
		return nil
	end
	return { left = math.max(0, s.fin - time()), untilAt = s.fin, minutes = s.minutes }
end

-- `minutes` (10 à 360) à partir de maintenant, ou `untilAt` (heure réelle) si donné.
function ns.SoireeStart(minutes, untilAt)
	local now = time()
	if untilAt then
		minutes = math.floor((untilAt - now) / 60 + 0.5)
	end
	minutes = math.max(10, math.min(360, math.floor(tonumber(minutes) or 90)))
	local level, xp, max = XPState()
	ns.char.soiree = { debut = now, fin = untilAt or (now + minutes * 60), minutes = minutes, niveau = level, xp = xp,
		xpMax = max, rendues = 0 }
	ns.Print(string.format("soirée jusqu'à %s (%s) : les quêtes qui rapportent le plus d'XP d'abord, puis une auberge. "
		.. "Le reste de ton journal passe après (rien n'est écarté). |cff888888/iti soiree stop pour arrêter.|r",
		Clock(ns.char.soiree.fin), ns.MonteeUI.Minutes and ns.MonteeUI.Minutes(minutes * 60) or (minutes .. " min")))
	ns.SetPaused(false)
	ns.RequestPlan("soirée", 0)
end

function ns.SoireeStop(why)
	if not ns.SoireeActive() then
		ns.Print("pas de soirée en cours.")
		return
	end
	ns.char.soiree = nil
	ns.Print("soirée arrêtée : retour au trajet complet.")
	ns.RequestPlan("soirée", 0)
end

-- Arrivé à l'auberge de fin de soirée : le bilan, puis retour au trajet complet (pour la prochaine fois).
function ns.SoireeEnd()
	local s = ns.SoireeActive()
	if not s then
		return
	end
	local level, xp, max = XPState()
	local before = s.niveau and string.format("niveau %d (%d %%)", s.niveau, (s.xpMax or 0) > 0 and math.floor((s.xp or 0) / s.xpMax * 100) or 0) or "?"
	local now = string.format("niveau %d (%d %%)", level, max > 0 and math.floor(xp / max * 100) or 0)
	ns.char.soiree = nil
	ns.Print(string.format("|cffb48cfffin de soirée|r : tu es à l'auberge, déconnecte-toi ici (repos). Ce soir : %s -> %s, %d quête(s) rendue(s). Bonne nuit !",
		before, now, s.rendues or 0))
	ns.RequestPlan("soirée", 1)
end

-- Toutes les 5 s : le temps passe, la sélection de la soirée suit (un calcul toutes les 5 min au plus) ; l'heure
-- venue, une fois : direction l'auberge.
local SOIREE_REFRESH = 300
function ns.SoireeTick()
	local s = ns.SoireeActive()
	if not s or not ns.ready or ns.session.paused then
		return
	end
	if time() >= s.fin and not s.prevenu then
		s.prevenu = true
		ns.Print("|cffb48cffc'est l'heure|r : ta soirée est finie, direction l'auberge (le trajet y va d'abord).")
		ns.RequestPlan("soirée", 0)
	elseif ns.planAt and GetTime() - ns.planAt >= SOIREE_REFRESH then
		ns.RequestPlan("soirée", 0)
	end
end

-- « 90 », « 45min », « 1h30 », « 2h » : une durée ; « 23h », « 22h30 », « 23:15 », « à 23h » : jusqu'à cette heure.
-- Rend minutes, untilAt (l'un des deux) ou nil.
function ns.ParseSoiree(arg)
	-- (« à » retiré avant lower() : selon la locale, lower() et %s touchent aux octets d'un caractère accentué)
	arg = tostring(arg or ""):gsub("^%s*\195\160", ""):gsub("^%s*[aA]%s", "")
	arg = arg:lower():gsub("%s+", "")
	local h, m = arg:match("^(%d+)[h:](%d*)$")
	if h then
		h, m = tonumber(h), tonumber(m ~= "" and m or "0")
		if not (h and m) or m >= 60 then
			return nil
		end
		local clock = arg:find(":") or h >= 7
		if not clock then
			return h * 60 + m, nil
		end
		if h > 23 then
			return nil
		end
		local now = time()
		local t = date("*t", now)
		t.hour, t.min, t.sec = h, m, 0
		local at = time(t)
		if at <= now then
			at = at + 86400 -- (demain)
		end
		return nil, at
	end
	local n = tonumber(arg:match("^(%d+)m?i?n?$") or "")
	if n then
		return n, nil
	end
	return nil
end

-- Addons qui guident aussi (ils se disputeraient la flèche) ou inutiles ici : désactivés automatiquement.
local CONFLICTS = {
	"RXPGuides", "AdventureGuideForever", "Polestar", "Guidelime", "ForeverWisp", "QuestTrail",
	"ForeverRoute", "ForeverRoutes", "AzerothPilotReloaded", "ZygorGuidesViewer", "ZygorGuidesViewerClassic",
	"ZygorGuidesViewerForever", "Journey", "QuestieTrace", "Leveldon",
}
local conflicts = {}
local function Loaded(name)
	local fn = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
	return fn and fn(name) and true or false
end

local function DisableConflicts()
	if ns.db.ui.autoDisable == false then
		return
	end
	local disable = (C_AddOns and C_AddOns.DisableAddOn) or DisableAddOn
	local player = UnitName("player")
	for _, name in ipairs(CONFLICTS) do
		if Loaded(name) and disable then
			pcall(disable, name, player)
			conflicts[#conflicts + 1] = name
		end
	end
	if #conflicts > 0 then
		ns.Print("désactivé : |cffff9933" .. table.concat(conflicts, ", ") .. "|r (ils guidaient aussi). Tape |cffffff00/reload|r pour finir.")
	end
	-- Questdon garde sa liste de quêtes (utile) mais a sa propre flèche et marque aussi les récompenses : on prévient.
	if Loaded("Questdon") and not ns.db.questdonNoticed then
		ns.db.questdonNoticed = true
		ns.Print("Questdon est installé : sa flèche s'ajoute à celle de Shortest Path (|cffffff00/qd arrow|r pour la masquer),"
			.. " et il marque aussi les récompenses de quête (pièce d'or) : le cadre vert « Conseillé » est celui d'Itinéraire.")
	end
end

function ns.StatusText()
	if not ns.ready then
		return "En attente de la base de quêtes (QuestieDB)…"
	end
	local parts = {}
	if ns.session.focus then
		local title = ns.session.focusTitle or ("quête " .. ns.session.focus)
		if ns.plan and ns.plan.focus == ns.session.focus and not ns.plan.focusRouted then
			parts[#parts + 1] = "|cff66ccffSuivie :|r « " .. title .. " » — position inconnue (Questie n'a pas ses données)."
		else
			parts[#parts + 1] = "|cff66ccffSuivie :|r « " .. title .. " » passe en premier (Q pour arrêter)."
		end
	end
	if ns.session.paused then
		parts[#parts + 1] = "Guidage en pause (trajet remplacé ou effacé) : bouton R pour reprendre."
	end
	if not ns.Geo.SPApi() then
		parts[#parts + 1] = "Shortest Path absent : simple repère Blizzard."
	end
	if #conflicts > 0 then
		parts[#parts + 1] = "Désactivé : " .. table.concat(conflicts, ", ") .. ". Tape /reload pour finir."
	end
	if ns.groupMissing then
		parts[#parts + 1] = "Partage de groupe indisponible : quitte et relance WoW (nouveau fichier de l'addon)."
	end
	local group = ns.Group and ns.Group.StatusText()
	if group then
		parts[#parts + 1] = group
	end
	return table.concat(parts, "\n")
end

-------------------------------------------------------------------------------
-- Versions : ce qui a été mis à jour depuis la dernière fois, nouveautés, installateur
-------------------------------------------------------------------------------
local TRACKED = { "Itineraire", "Questie", "QuestieDB", "ShortestPathForever", "ForeverCore", "ForeverDungeonJournal" }
local TRACKED_NAMES = { Itineraire = "Itinéraire", ShortestPathForever = "Shortest Path", ForeverDungeonJournal = "DungeonJournal" }

local function AddonVersion(name)
	local fn = C_AddOns and C_AddOns.GetAddOnMetadata or rawget(_G, "GetAddOnMetadata")
	local ok, v = pcall(fn, name, "Version")
	return ok and type(v) == "string" and v ~= "" and v or nil
end
ns.AddonVersion = AddonVersion

-- Compare « 1.9.0 » et « 1.10.2 » : -1, 0 ou 1 (nil si illisible).
function ns.CompareVersions(a, b)
	if type(a) ~= "string" or type(b) ~= "string" then
		return nil
	end
	local pa, pb = {}, {}
	for n in a:gsub("^v", ""):gmatch("%d+") do
		pa[#pa + 1] = tonumber(n)
	end
	for n in b:gsub("^v", ""):gmatch("%d+") do
		pb[#pb + 1] = tonumber(n)
	end
	if #pa == 0 or #pb == 0 then
		return nil
	end
	for i = 1, math.max(#pa, #pb) do
		local x, y = pa[i] or 0, pb[i] or 0
		if x ~= y then
			return x < y and -1 or 1
		end
	end
	return 0
end

-- Ce que l'installateur a écrit (Installateur.lua) : { version, auto, verifie } ou nil (installé à la main).
function ns.InstallerInfo()
	local info = rawget(_G, "ItineraireInstallateur")
	if type(info) ~= "table" or type(info.version) ~= "number" then
		return nil
	end
	return info
end

-- Nouvelle Questie retenue par l'installateur tant que les tests d'Itinéraire ne sont pas passés avec elle
-- (« 12.17.1+v1.1.9 »), ou nil.
function ns.QuestieWaiting()
	local info = ns.InstallerInfo()
	local v = info and info.attente
	if type(v) == "string" and v:match("^[%d%.]+%+?v?[%d%.]*$") then
		return v
	end
	return nil
end

function ns.InstallerText()
	local info = ns.InstallerInfo()
	if not info then
		return "installé à la main (pas de mise à jour automatique)"
	end
	return string.format("installateur v%d · mise à jour automatique %s · dernière vérification %s%s%s", info.version,
		info.auto and "ACTIVE" or "désactivée", tostring(info.verifie or "?"),
		info.version < ns.INSTALLER_WANTED and " · INSTALLATEUR À METTRE À JOUR" or "",
		ns.QuestieWaiting() and (" · Questie " .. ns.QuestieWaiting() .. " en attente des tests") or "")
end

function ns.CheckVersions()
	local db = ns.db
	db.versions = type(db.versions) == "table" and db.versions or {}
	local changes = {}
	local mine = AddonVersion(ADDON)
	local previous = db.versions[ADDON]
	for _, name in ipairs(TRACKED) do
		local now = AddonVersion(name)
		local before = db.versions[name]
		if now and before and before ~= now then
			changes[#changes + 1] = (TRACKED_NAMES[name] or name) .. " " .. before .. " -> " .. now
		end
		db.versions[name] = now or before
	end
	if #changes > 0 then
		ns.Print("mis à jour depuis ta dernière session : " .. table.concat(changes, ", ") .. ".")
	end
	-- Nouveautés d'Itinéraire : une fois par version, toutes celles sautées depuis la dernière vue (pas à la toute
	-- première installation).
	local since = db.newsSeen or previous
	if mine and db.newsSeen ~= mine and (previous or db.wizardDone == true) then
		local versions = {}
		for v in pairs(ns.NEWS) do
			-- (sans repère : joueur d'une version d'avant ce suivi, on montre tout ce qui existe)
			if ns.CompareVersions(v, mine) ~= 1 and (v == mine or not since or ns.CompareVersions(v, since) == 1) then
				versions[#versions + 1] = v
			end
		end
		table.sort(versions, function(a, b)
			return ns.CompareVersions(a, b) == 1
		end)
		for _, v in ipairs(versions) do
			ns.Print("nouveautés de la version " .. v .. " :")
			for _, line in ipairs(ns.NEWS[v]) do
				ns.Print("  - " .. line)
			end
		end
	end
	db.newsSeen = mine or db.newsSeen
	local info = ns.InstallerInfo()
	local waiting = ns.QuestieWaiting()
	if waiting then
		ns.Print("Questie " .. waiting:gsub("%+v?", " (base " , 1) .. (waiting:find("%+") and ")" or "")
			.. " est sortie : Itinéraire la teste d'abord (toutes les 4 h sur GitHub) ; elle s'installera toute seule"
			.. " dès que les tests passent. Le message « Questie n'est pas à jour » d'ici là est normal.")
	end
	if info and info.version < ns.INSTALLER_WANTED then
		ns.Print("un nouvel installateur est sorti (6 : une nouvelle Questie attend que les tests d'Itinéraire passent avec elle) : télécharge le paquet sur " .. ns.HOME
			.. " (onglet Releases) et relance-le. En attendant, tes mises à jour continuent.")
	end
	if ns.gearMissing then
		ns.Print("nouveaux fichiers dans cette version : |cffffff00quitte et relance complètement WoW|r pour avoir l'équipement.")
	elseif ns.djMissing or ns.autoMissing or ns.monteeMissing or ns.monteeUIMissing or ns.controleMissing or ns.triMissing or ns.sacsMissing
		or ns.moteurMissing or ns.farmMissing or ns.cibleMissing then
		ns.Print("nouveau fichier dans cette version : |cffffff00quitte et relance complètement WoW|r (un /reload ne suffit pas).")
	end
end

-------------------------------------------------------------------------------
-- Démarrage
-------------------------------------------------------------------------------
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")

local function WaitForQuestie()
	local tries = 0
	local ticker
	ticker = C_Timer.NewTicker(1, function()
		tries = tries + 1
		if ns.Data.QuestieReady() and ns.Data.Modules() and ns.Geo.Init() then
			ticker:Cancel()
			ns.ready = true
			DisableConflicts()
			ns.UI.SetStatus(ns.StatusText())
			ns.WatchQuestieFocus()
			ns.session.grouped = Grouped()
			C_Timer.NewTicker(1, function()
				pcall(ns.TrackTravel)
			end)
			ns.Group.Init()
			local okV, errV = pcall(ns.CheckVersions)
			if not okV then
				OnError("versions : " .. tostring(errV))
			end
			-- Ligne « Itinéraire : +12 % pour toi » dans la bulle des objets.
			pcall(ns.Gear.HookTooltips)
			-- Pilote automatique (prise et rendu des quêtes, vols, marchand, maître, objet de quête…).
			local okP, errP = pcall(ns.Pilote.Init)
			if not okP then
				OnError("pilote : " .. tostring(errP))
			end
			local okC, errC = pcall(ns.Cible.Init)
			if not okC then
				OnError("bouton Cibler : " .. tostring(errC))
			end
			-- Recherche des améliorations d'équipement : après le 1er calcul du trajet (rien ne presse).
			C_Timer.After(25, function()
				pcall(ns.Gear.Rescan)
			end)
			-- Relevé des cartes du jeu (une fois par version du jeu, sans rien afficher : sert aux tests hors jeu)
			C_Timer.After(45, function()
				local okM, errM = pcall(ns.Geo.RecordMaps, ns.db)
				if not okM then
					OnError("relevé des cartes : " .. tostring(errM))
				end
			end)
			-- Contrôle automatique de la session (rien d'affiché, sauf une nouvelle panne)
			C_Timer.After(90, function()
				pcall(ns.Controle.Auto, "connexion")
			end)
			C_Timer.NewTicker(5, function()
				ns.Group.Tick()
				ns.AutoResume()
				ns.Guide.Flush() -- trajet mis de côté (combat, recherche de Shortest Path en cours)
				ns.UI.SetStatus(ns.StatusText())
				pcall(ns.SoireeTick)
			end)
			-- Frise et région suivante : la base de quêtes est indexée tranquillement après la connexion.
			pcall(ns.Montee.Init)
			ns.RequestPlan("login", 0.5)
			-- 1re fois : l'assistant de départ (solo/groupe, région, rendus auto, fenêtre).
			C_Timer.After(4, function()
				if ns.db.wizardDone ~= true and not ns.session.wizardLater then
					local ok, err = pcall(ns.Options.ShowWizard)
					if not ok then
						OnError("assistant : " .. tostring(err))
					end
				end
			end)
			-- Questie remplit les positions des objectifs peu après la connexion : un second passage.
			C_Timer.After(12, function()
				ns.RequestPlan("late", 0)
			end)
			-- Si on s'est beaucoup déplacé, on recalcule (zones de chasse les plus proches).
			C_Timer.NewTicker(15, function()
				local p = ns.Geo.Player()
				local d = lastPos and ns.Geo.Yards(lastPos, p)
				if (not d and p.wx) or (d and d > 300) then
					ns.RequestPlan("move", 0)
				end
			end)
		elseif tries >= 240 then
			ticker:Cancel()
			ns.UI.SetStatus("La base de quêtes ne répond pas : Itinéraire a besoin de l'addon QuestieDB (activé).")
		end
	end)
end

events:SetScript("OnEvent", function(self, event, arg1, arg2, arg3, arg4)
	if event == "ADDON_LOADED" and arg1 == ADDON then
		Merge(DEFAULT_DB.ui, ns.Options.DEFAULT_UI)
		ItineraireDB = Merge(type(ItineraireDB) == "table" and ItineraireDB or {}, DEFAULT_DB)
		ItineraireCharDB = Merge(type(ItineraireCharDB) == "table" and ItineraireCharDB or {}, DEFAULT_CHAR)
		ns.db, ns.char = ItineraireDB, ItineraireCharDB
		-- Journal d'erreurs partagé des addons Forever : il attrape aussi les erreurs hors calcul (fenêtre,
		-- événements), gardées d'une session à l'autre ; /iti rapport les affiche. ForeverCore installé à part est
		-- là tout de suite ; la copie incluse dans Shortest Path (depuis sa 1.43.9) n'est publiée qu'à la connexion :
		-- inscription quand son chargeur la dit prête.
		local function RegisterForever(core)
			if ns.forever or type(core) ~= "table" or type(core.Register) ~= "function" then
				return
			end
			ItineraireDB.forever = type(ItineraireDB.forever) == "table" and ItineraireDB.forever or {}
			local ok, ctx = pcall(core.Register, ADDON, { title = "Itinéraire", db = ItineraireDB.forever })
			ns.forever = ok and type(ctx) == "table" and ctx or nil
		end
		local core = rawget(_G, "ForeverCore")
		local loader = rawget(_G, "ForeverCoreLoader")
		if type(core) == "table" then
			RegisterForever(core)
		elseif type(loader) == "table" and type(loader.OnReady) == "function" then
			pcall(loader.OnReady, RegisterForever)
		end
	elseif event == "PLAYER_LOGIN" then
		ns.Geo.Init()
		ns.UI.Create()
		ns.Options.RegisterSettings()
		WaitForQuestie()
		self:RegisterEvent("PLAYER_REGEN_DISABLED")
		self:RegisterEvent("PLAYER_ENTERING_WORLD")
		self:RegisterEvent("QUEST_LOG_UPDATE")
		self:RegisterEvent("QUEST_ACCEPTED")
		self:RegisterEvent("QUEST_TURNED_IN")
		self:RegisterEvent("QUEST_REMOVED")
		self:RegisterEvent("PLAYER_LEVEL_UP")
		self:RegisterEvent("ZONE_CHANGED_NEW_AREA")
		self:RegisterEvent("PLAYER_REGEN_ENABLED")
		self:RegisterEvent("TAXIMAP_OPENED")
		self:RegisterEvent("UPDATE_INVENTORY_DURABILITY")
		self:RegisterEvent("BAG_UPDATE_DELAYED")
		self:RegisterEvent("MERCHANT_CLOSED")
		self:RegisterEvent("GROUP_ROSTER_UPDATE")
		self:RegisterEvent("CHAT_MSG_ADDON")
		self:RegisterEvent("TRAINER_SHOW")
		self:RegisterEvent("QUEST_COMPLETE")
		self:RegisterEvent("QUEST_FINISHED")
		self:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
		self:RegisterEvent("PLAYER_LOGOUT")
		for _, e in ipairs({ "ITEM_DATA_LOAD_RESULT", "GET_ITEM_INFO_RECEIVED", "TRADE_SKILL_SHOW",
			"TRADE_SKILL_LIST_UPDATE", "SKILL_LINES_CHANGED" }) do
			pcall(self.RegisterEvent, self, e) -- (un événement inconnu de cette version du jeu ne bloque rien)
		end
		-- 1re fois : on suppose tes techniques à jour (dernier niveau pair).
		if not ns.char.trainedAt then
			local level = UnitLevel("player") or 1
			ns.char.trainedAt = level - level % 2
		end
	elseif event == "GROUP_ROSTER_UPDATE" then
		local grouped = Grouped()
		if grouped ~= ns.session.grouped then
			ns.session.grouped = grouped
			ns.RequestPlan(event, 1)
		end
		ns.Group.OnRoster()
		ns.UI.SetStatus(ns.StatusText())
	elseif event == "CHAT_MSG_ADDON" then
		ns.Group.OnMessage(arg1, arg2, arg3, arg4)
	elseif event == "TRAINER_SHOW" then
		-- Maître de classe ouvert (pas un maître de métier) : techniques à jour pour ce niveau.
		if not (IsTradeskillTrainer and IsTradeskillTrainer()) then
			ns.char.trainedAt = UnitLevel("player")
			ns.RequestPlan(event, 1)
		end
	elseif event == "QUEST_COMPLETE" then
		-- Fenêtre des récompenses : la meilleure pour ton rôle (ou la plus chère à revendre).
		local ok, err = pcall(ns.Gear.OnQuestComplete)
		if not ok then
			OnError("récompense : " .. tostring(err))
		end
	elseif event == "QUEST_FINISHED" then
		pcall(ns.Gear.OnQuestFinished)
	elseif event == "ITEM_DATA_LOAD_RESULT" or event == "GET_ITEM_INFO_RECEIVED" then
		pcall(ns.Gear.OnItemData) -- (seulement si la fenêtre de récompenses attend un objet)
	elseif event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_LIST_UPDATE" or event == "SKILL_LINES_CHANGED" then
		-- Ta fenêtre de métier : recettes connues (et compétences), pour les objets à fabriquer.
		if not ns.session.tradeTimer then
			ns.session.tradeTimer = true
			C_Timer.After(1, function()
				ns.session.tradeTimer = nil
				local ok, learned = pcall(ns.Gear.ReadRecipes)
				if ok and learned and ns.Gear.results then
					pcall(ns.Gear.Rescan)
				end
			end)
		end
	elseif event == "PLAYER_EQUIPMENT_CHANGED" then
		-- (plusieurs objets changés d'affilée : une seule comparaison, un peu après)
		if not ns.session.gearTimer then
			ns.session.gearTimer = true
			C_Timer.After(3, function()
				ns.session.gearTimer = nil
				pcall(ns.Gear.OnEquipmentChanged)
			end)
		end
	elseif event == "UPDATE_INVENTORY_DURABILITY" or event == "BAG_UPDATE_DELAYED" then
		CheckService()
		if event == "BAG_UPDATE_DELAYED" then
			pcall(ns.Gear.CleanGoals) -- objet visé obtenu : retiré du trajet
		end
	elseif event == "MERCHANT_CLOSED" then
		-- Passage chez un marchand : l'étape réparer / vendre est faite (on n'insiste pas 15 min).
		ns.session.serviceDoneAt = GetTime()
		CheckService()
	elseif event == "QUEST_LOG_UPDATE" then
		pcall(ns.TrackProgress)
		ns.Group.ScheduleState()
		ns.RequestPlan(event, 1.5)
	elseif event == "QUEST_ACCEPTED" or event == "QUEST_REMOVED" then
		ns.RequestPlan(event, 0.5)
	elseif event == "QUEST_TURNED_IN" then
		local soiree = ns.SoireeActive()
		if soiree then
			soiree.rendues = (soiree.rendues or 0) + 1
		end
		ns.RequestPlan(event, 0.3)
	elseif event == "PLAYER_LEVEL_UP" or event == "ZONE_CHANGED_NEW_AREA" then
		ns.RequestPlan(event, 2)
		ns.UI.UpdateVisibility()
		if event == "PLAYER_LEVEL_UP" then
			C_Timer.After(8, function()
				pcall(ns.Gear.Rescan) -- nouveau niveau : nouveaux objets portables
			end)
		end
	elseif event == "PLAYER_LOGOUT" then
		-- Dernier contrôle de la session, gardé dans la sauvegarde (écrite juste après par le jeu)
		pcall(ns.Controle.Auto, "déconnexion")
	elseif event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_REGEN_DISABLED" then
		ns.UI.UpdateVisibility()
	elseif event == "TAXIMAP_OPENED" then
		-- Nouveaux vols possibles : on oublie les temps de trajet mémorisés.
		ns.Geo.ClearCache()
	elseif event == "PLAYER_REGEN_ENABLED" then
		ns.Guide.Flush()
		ns.UI.UpdateVisibility()
	end
end)

-------------------------------------------------------------------------------
-- Commandes
-------------------------------------------------------------------------------
-- En pause parce que le trajet a été effacé ou remplacé dans Shortest Path : dès que plus rien ne
-- guide (aucun trajet en cours depuis 10 s), on reprend tout seul. (« /iti stop » reste une vraie pause.)
function ns.AutoResume()
	if not ns.session.paused or ns.session.pauseWhy == "stop" then
		return
	end
	local api = ns.Geo.SPApi()
	local ok, journey = false, nil
	if api and api.Journey then
		ok, journey = pcall(api.Journey)
	end
	if ok and type(journey) == "table" and journey.goal then
		ns.session.idleSince = nil -- un autre trajet guide encore : on le laisse faire
		return
	end
	ns.session.idleSince = ns.session.idleSince or GetTime()
	if GetTime() - ns.session.idleSince >= 10 then
		ns.SetPaused(false)
		ns.Print("plus aucun trajet dans Shortest Path : guidage repris.")
		ns.RequestPlan("reprise", 0)
	end
end

-- Route des rendus : un trajet qui ne fait que rendre les quêtes terminées (re-cliquer pour revenir).
function ns.ToggleTurnins(on)
	if on == nil then
		on = not ns.session.turnins
	end
	ns.session.turnins = on and true or nil
	ns.session.pinned = nil
	ns.SetPaused(false)
	ns.UI.SetTurnins(on)
	ns.Print(on and "route des rendus : seulement tes quêtes terminées (bouton ? pour revenir au trajet complet)."
		or "retour au trajet complet.")
	ns.RequestPlan("rendus", 0)
end

-- Diagnostic rapide dans le tchat : pourquoi la flèche ne suit pas ?
function ns.PrintState()
	local api = ns.Geo.SPApi()
	local plan = ns.plan
	ns.Print("version " .. tostring(C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version") or "?")
		.. " · Questie " .. (ns.ready and "prêt" or "PAS PRÊT")
		.. " · Shortest Path " .. (api and "présent" or "ABSENT"))
	ns.Print("trajet : " .. (plan and (#plan.order .. " étape(s)") or "pas encore calculé")
		.. (ns.session.paused and " · |cffff9933EN PAUSE|r (bouton R)" or ""))
	local g = ns.guideState
	ns.Print("dernier envoi à la flèche : " .. (g and (g.result .. (g.at and (" à " .. g.at) or "")) or "aucun"))
	if api and api.Journey then
		local ok, journey = pcall(api.Journey)
		local owner = ok and type(journey) == "table" and journey.owner
		ns.Print("flèche de Shortest Path : " .. (type(journey) == "table" and ("active, pilotée par " .. tostring(owner or "toi (à la main)")) or "aucun trajet en cours"))
	end
	local err = ns.char and ns.char.lastError
	if err then
		ns.Print("dernière erreur (" .. tostring(err.time) .. ") : " .. tostring(err.text):sub(1, 180))
	end
	ns.Print("|cff888888(tout le détail à copier-coller : /iti rapport)|r")
end

-- Rapport complet à copier-coller (/iti rapport) : tout ce qu'il faut pour comprendre un souci, sans /reload.
local function Meta(name)
	local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or rawget(_G, "GetAddOnMetadata")
	local ok, v = false, nil
	if get then
		ok, v = pcall(get, name, "Version")
	end
	local loaded = Loaded(name)
	return (ok and v and tostring(v) or "?") .. (loaded and "" or " (NON CHARGÉ)")
end

-- ForeverCore : installé à part, ou la copie incluse dans un addon (Shortest Path) qui tourne pour la session.
local function ForeverCoreText()
	local loader = rawget(_G, "ForeverCoreLoader")
	local ok, sel = false, nil
	if type(loader) == "table" and type(loader.Selected) == "function" then
		ok, sel = pcall(loader.Selected)
	end
	local text = Meta("ForeverCore")
	if ok and type(sel) == "table" and type(sel.build) == "number" then
		local b = sel.build
		local running = string.format("%d.%d.%d", math.floor(b / 1000000), math.floor(b / 1000) % 1000, b % 1000)
		text = (Loaded("ForeverCore") and text or "pas à part") .. " · en service " .. running
			.. (sel.folder and (" (" .. tostring(sel.folder) .. ")") or "")
			.. (type(sel.newest) == "number" and " · PLUS ANCIEN qu'une copie incluse : relance l'installateur" or "")
	end
	return text
end

local function Secs(s)
	s = tonumber(s) or 0
	if s >= 3600 then
		return string.format("%dh%02d", math.floor(s / 3600), math.floor(s % 3600 / 60))
	elseif s >= 60 then
		return string.format("%dmin%02d", math.floor(s / 60), math.floor(s % 60))
	end
	return math.floor(s) .. "s"
end

local function OnOff(v)
	return v and "oui" or "non"
end

local function ForeverErrors(name, out, limit)
	local core = rawget(_G, "ForeverCore")
	if not (type(core) == "table" and type(core.Register) == "function") then
		return
	end
	local ctx = name == ADDON and ns.forever or select(2, pcall(core.Register, name))
	if type(ctx) ~= "table" or type(ctx.CaughtErrors) ~= "function" then
		return
	end
	local ok, list = pcall(ctx.CaughtErrors)
	if not ok or type(list) ~= "table" then
		return
	end
	for k = 1, math.min(#list, limit or 4) do
		local e = list[k]
		if type(e) == "table" then
			out[#out + 1] = string.format("  [%s%s x%s] %s", tostring(e.kind or "erreur"), e.fromSession and ", cette session" or "",
				tostring(e.count or 1), tostring(e.message or "?"):sub(1, 240))
			local stack = type(e.stack) == "string" and e.stack:gsub("\n", " / ") or nil
			if stack and stack ~= "" then
				out[#out + 1] = "    " .. stack:sub(1, 240)
			end
		end
	end
	if #list == 0 then
		out[#out + 1] = "  aucune"
	end
end

function ns.ReportText()
	local out = {}
	local function Add(line)
		out[#out + 1] = line
	end
	local plan = ns.plan
	Add("=== Rapport Itinéraire " .. Meta(ADDON) .. " · " .. date("%Y-%m-%d %H:%M:%S") .. " ===")
	local level = UnitLevel("player") or 0
	local xp, xpMax = UnitXP and UnitXP("player") or 0, UnitXPMax and UnitXPMax("player") or 0
	local rest = GetXPExhaustion and GetXPExhaustion() or nil
	local p = ns.Geo.Player()
	local region = p.map and ns.Geo.Zone(p.map)
	Add(string.format("Perso : niv %d (%d %%)%s · carte %s (%s) · région %s · %s", level,
		xpMax > 0 and math.floor(xp / xpMax * 100) or 0, rest and (" · repos " .. rest) or "", tostring(p.map),
		p.map and ns.Geo.ZoneName(p.map) or "?", region and ns.Geo.ZoneName(region) or "?",
		Grouped() and ("groupe de " .. (GetNumGroupMembers and GetNumGroupMembers() or "?")) or "solo"))
	Add("Addons : Questie " .. Meta("Questie") .. " · QuestieDB " .. Meta("QuestieDB") .. " · Shortest Path "
		.. Meta("ShortestPathForever") .. " · ForeverCore " .. ForeverCoreText())
	Add("Mises à jour : " .. ns.InstallerText())
	local ext = ns.Data.Ext()
	local nRecipes = 0
	for _ in pairs(ext.RECETTES or {}) do
		nRecipes = nRecipes + 1
	end
	local okD, dungeons = pcall(ns.Data.Dungeons)
	Add(string.format("Données reprises : %d donjons/raids · %d recettes · PNJ %s · marchandises %s · DonData %s",
		okD and #dungeons or 0, nRecipes, ext.PNJ_NB and tostring(ext.PNJ_NB) or "?",
		ext.MARCHANDISES_NB and tostring(ext.MARCHANDISES_NB) or "?",
		type(rawget(_G, "DonDataAPI")) == "table" and "présent" or "absent"))
	local okDJ, djLine = pcall(ns.DJ.ReportLine)
	Add(okDJ and djLine or ("DungeonJournal : " .. (ns.djMissing and "module absent (relancer WoW)" or tostring(djLine))))
	local okPilote, piloteLine = pcall(ns.Pilote.ReportLine)
	if okPilote and piloteLine then
		Add(piloteLine)
	end
	local okCible, cibleLine = pcall(ns.Cible.ReportLine)
	Add(okCible and cibleLine or ("Bouton Cibler : " .. (ns.cibleMissing and "Cible.lua absent (relancer WoW)" or tostring(cibleLine))))
	local pick = ns.session.farmPick
	Add("Farm : " .. (ns.farmMissing and "Farm.lua absent (relancer WoW)" or (tostring(ns.Farm.Count() or 0) .. " camps"
		.. " · auto " .. (ns.db.includeFarm ~= false and "oui" or "non")
		.. " · imposé " .. (pick and (tostring(pick.mode) .. " " .. tostring(pick.key)) or "aucun"))))
	local okAuto, autoLine = pcall(ns.Auto.ReportLine)
	Add(okAuto and autoLine and ("Autonomie : " .. autoLine) or ("Autonomie : " .. (ns.autoMissing and "fichier absent (relancer WoW)" or tostring(autoLine))))
	local okGear, gearLine = pcall(ns.Gear.ReportLine)
	Add(okGear and gearLine or ("Équipement : " .. (ns.gearMissing and "fichiers absents (relancer WoW)" or tostring(gearLine))))
	local api = ns.Geo.SPApi()
	local okMoteur, moteurLine = pcall(ns.Moteur.State)
	Add("Moteur : " .. tostring(ns.Data.Engine() or "aucun") .. " · " .. (ns.moteurMissing and "Moteur.lua absent (relancer WoW)"
		or (okMoteur and tostring(moteurLine) or "?")))
	Add("État : base " .. (ns.ready and "prête" or "PAS PRÊTE") .. " · API Shortest Path "
		.. (api and (tostring(api.version) .. "." .. tostring(api.minor or 0)) or "ABSENTE")
		.. " · pause " .. (ns.session.paused and tostring(ns.session.pauseWhy or "oui") or "non")
		.. " · quête suivie " .. tostring(ns.session.focus or "aucune")
		.. " · étape forcée " .. tostring(ns.session.pinned or "aucune"))
	Add("Actions bloquées par le jeu (dernières) : " .. ns.BlocksText())
	local soiree = ns.SoireeActive()
	local so = plan and plan.soiree
	Add("Soirée : " .. (soiree and (string.format("jusqu'à %s", date("%H:%M", soiree.fin))
		.. (so and string.format(" · %d quête(s) · fin à l'étape %s · %d étape(s) après", so.chosen or 0, tostring(so.innStep or "?"),
			so.afterCount or 0) or " · pas appliquée")) or "aucune"))
	local okM, state, count, zones = pcall(ns.Montee.IndexState)
	local mining, forge = ns.Montee.Skill(186), ns.Montee.Skill(164)
	Add("Montée : base " .. tostring(okM and state or "?") .. (count and (" (" .. count .. " quêtes, " .. tostring(zones) .. " zones)") or "")
		.. " · minage " .. (mining and (mining.rank .. "/" .. mining.max) or "non") .. " · forge "
		.. (forge and (forge.rank .. "/" .. forge.max) or "non") .. " · filons " .. OnOff(ns.db.includeMining ~= false))
	Add("Options : région " .. OnOff(ns.db.regionMode ~= false) .. " · propositions " .. OnOff(ns.db.includePickups)
		.. " · donjons " .. OnOff(ns.db.includeDungeons) .. " · réparer " .. OnOff(ns.db.includeServices ~= false)
		.. " · maître " .. OnOff(ns.db.includeTrainer ~= false) .. " · foyer " .. OnOff(ns.db.useHearth ~= false)
		.. " · groupe " .. OnOff(ns.db.groupShare) .. " · rendus seulement " .. OnOff(ns.session.turnins)
		.. " · bandeau " .. OnOff(ns.db.ui.banner ~= false) .. " · étapes " .. tostring(ns.db.ui.rows))
	local g = ns.guideState
	Add("Flèche (dernier envoi) : " .. (g and (tostring(g.result) .. " · " .. tostring(g.stops) .. " étapes à " .. tostring(g.at)) or "aucun"))
	if api and api.Journey then
		local ok, journey, why = pcall(api.Journey)
		if ok and type(journey) == "table" then
			local leg = type(journey.legs) == "table" and journey.legs[1]
			Add(string.format("Shortest Path : trajet de %s · étape %s · reste %s%s", tostring(journey.owner or "toi (à la main)"),
				tostring(journey.index or "?"), Secs(journey.secondsLeft), leg and (" · " .. tostring(leg.text or leg.mode)) or ""))
		else
			Add("Shortest Path : " .. (ok and ("aucun trajet (" .. tostring(why or "rien") .. ")") or ("erreur " .. tostring(journey))))
		end
	end
	local group = ns.Group and ns.Group.StatusText()
	if group then
		Add("Groupe : " .. group)
	end
	if plan then
		Add(string.format("Trajet : %d étapes · trajet %s + sur place %s · %s XP · %d quêtes au journal%s%s",
			#plan.order, Secs(plan.travel), Secs(plan.workTime), tostring(plan.xp or 0), plan.logCount or 0,
			plan.regionName and (" · région " .. plan.regionName) or "", plan.turninOnly and " · RENDUS SEULEMENT" or ""))
		for k = 1, math.min(#plan.order, 15) do
			local s = plan.order[k]
			local flags = {}
			for _, f in ipairs({ "legExact", "away", "promoted", "hearth", "focus", "afterSoiree" }) do
				if s[f] then
					flags[#flags + 1] = f
				end
			end
			if s.candidate then
				flags[#flags + 1] = "proposée"
			end
			if s.lateWhy then
				flags[#flags + 1] = "plus tard:" .. s.lateWhy
			end
			Add(string.format("  %d. [%s] %s · trajet %s%s · sur place %s · %s%s", k, tostring(s.kind), tostring(s.title),
				Secs(s.leg), s.legWalk and "" or " (vol/SP)", Secs(s.work), tostring(s.key),
				#flags > 0 and (" · " .. table.concat(flags, ",")) or ""))
		end
		if #plan.order > 15 then
			Add("  … " .. (#plan.order - 15) .. " étapes de plus")
		end
		local side = plan.side or {}
		local unknown = {}
		for _, u in ipairs(side.unknown or {}) do
			unknown[#unknown + 1] = (u.q and u.q.id or "?") .. " (" .. tostring(u.what) .. ")"
		end
		Add("Hors trajet : " .. #(side.pvp or {}) .. " JcJ · " .. #(side.failed or {}) .. " échouées · positions inconnues : "
			.. (#unknown > 0 and table.concat(unknown, ", ") or "aucune"))
		for _, e in ipairs(plan.inBags or {}) do
			Add(string.format("Dans les sacs, pas compté par le jeu : quête %s « %s » · %s (%d dans les sacs, le jeu compte %d/%d)",
				tostring(e.id), tostring(e.title), tostring(e.name), e.have or 0, e.counted or 0, e.need or 1))
		end
		for _, w in ipairs(plan.warnings or {}) do
			Add("Avertissement du calcul : " .. tostring(w))
		end
	else
		Add("Trajet : pas encore calculé")
	end
	Add("Rythme : " .. (ns.PaceText() or "pas encore de mesure"))
	for _, line in ipairs(ns.PaceDetails(5)) do
		Add("  " .. line)
	end
	local spread = ns.Spread()
	Add(string.format("Fourchettes : ±%d %% sur place, ±%d %% en déplacement%s", math.floor(spread.work * 100 + 0.5),
		math.floor(spread.travel * 100 + 0.5), spread.measured and "" or " (par défaut)"))
	Add("Erreurs d'Itinéraire (calcul) :")
	local errors = ns.char and ns.char.errors or {}
	for k = math.max(1, #errors - 4), #errors do
		local e = errors[k]
		Add(string.format("  %s%s : %s", tostring(e.time), (e.count or 1) > 1 and (" (x" .. e.count .. ")") or "", tostring(e.text):sub(1, 300)))
	end
	if #errors == 0 then
		Add("  aucune")
	end
	Add("Erreurs d'Itinéraire (journal Forever) :")
	ForeverErrors(ADDON, out, 5)
	Add("Erreurs de Shortest Path :")
	ForeverErrors("ShortestPathForever", out, 5)
	return table.concat(out, "\n")
end

function ns.ShowReport()
	local ok, text = pcall(ns.ReportText)
	if not ok then
		text = "Le rapport a planté : " .. tostring(text)
		OnError("rapport : " .. tostring(text))
	end
	ns.UI.ShowCopyBox("Rapport Itinéraire", "Ctrl+C pour copier (le texte est déjà sélectionné), puis colle-le dans ton message.", text)
end

local function Dump()
	local plan = ns.plan
	if not plan then
		ns.Print("pas encore de trajet calculé.")
		return
	end
	local out = { time = date("%Y-%m-%d %H:%M:%S"), level = plan.level, xp = plan.xp, travel = plan.travel,
		work = plan.workTime, estimates = plan.estimates, stops = {}, side = {} }
	for k, s in ipairs(plan.order) do
		local quests = {}
		for _, q in ipairs(s.quests) do
			quests[#quests + 1] = q.id
		end
		out.stops[k] = { key = s.key, kind = s.kind, title = s.title, sub = s.subtitle, map = s.map,
			x = s.x, y = s.y, leg = s.leg, work = s.work, quests = quests, details = s.details }
	end
	for name, list in pairs(plan.side) do
		local ids = {}
		for key, v in pairs(list) do
			local q = v.q or v
			ids[#ids + 1] = (q.id or key) .. " " .. (q.title or v.name or "") .. (v.why and (" " .. v.why) or "") .. (v.what and (" " .. v.what) or "")
		end
		out.side[name] = ids
	end
	out.calib = ns.char.calib
	out.guide = ns.guideState
	out.paused = ns.session.paused and (ns.session.pauseWhy or true) or nil
	out.warnings = plan.warnings
	out.version = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version") or nil
	ns.char.debug = out
	ns.Print("trajet enregistré : tape /reload pour l'écrire sur le disque.")
end

SLASH_ITINERAIRE1 = "/iti"
SLASH_ITINERAIRE2 = "/itineraire"
SlashCmdList.ITINERAIRE = function(msg)
	msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	if msg == "" then
		ns.UI.Toggle()
	elseif msg == "r" or msg == "calc" or msg == "recalc" then
		ns.SetPaused(false)
		ns.RequestPlan("slash", 0)
	elseif msg == "reset" then
		ns.ResetChoices()
		ns.Print("étapes passées réaffichées.")
	elseif msg == "donjons" then
		ns.db.includeDungeons = not ns.db.includeDungeons
		ns.Print("donjons " .. (ns.db.includeDungeons and "inclus" or "exclus") .. ".")
		ns.RequestPlan("slash", 0)
	elseif msg == "stop" then
		ns.Guide.Clear()
		ns.SetPaused(true, "stop")
		ns.Print("guidage arrêté (/iti r pour reprendre).")
	elseif msg == "debug" then
		Dump()
	elseif msg == "options" or msg == "o" then
		ns.Options.Toggle(true)
	elseif msg == "groupe" or msg == "groupe on" or msg == "groupe off" then
		local on = msg == "groupe on" or (msg == "groupe" and not ns.db.groupShare)
		ns.Group.SetEnabled(on)
		ns.Print("partage de groupe " .. (on and "activé" or "désactivé") .. ". "
			.. (ns.Group.StatusText() or "Tu suis ton propre trajet."))
	elseif msg == "rendus" or msg == "rendre" then
		ns.ToggleTurnins()
	elseif msg == "etat" or msg == "état" then
		ns.PrintState()
	elseif msg == "rythme" then
		ns.Print("ton rythme mesuré : " .. (ns.PaceText() or "pas encore de mesure (il apprend en jouant).")
			.. " |cff888888(/iti rythme reset pour repartir de zéro)|r")
		for _, line in ipairs(ns.PaceDetails(6)) do
			ns.Print("  " .. line)
		end
	elseif msg == "rythme reset" then
		ns.ResetPace()
		ns.Print("rythme remis à zéro : retour aux temps par défaut.")
		ns.RequestPlan("slash", 0)
	elseif msg == "rapport" or msg == "report" then
		ns.ShowReport()
	elseif msg == "assistant" or msg == "bienvenue" then
		ns.Options.ShowWizard()
	elseif msg == "reglages" or msg == "réglages" or msg == "config" then
		ns.Options.Toggle(true, "trajet")
	elseif msg == "bandeau" then
		ns.db.ui.banner = ns.db.ui.banner == false
		ns.UI.RefreshBanner(ns.plan)
		ns.Print("bandeau « prochaine étape » " .. (ns.db.ui.banner and "affiché" or "masqué") .. ".")
	elseif msg == "equipement" or msg == "équipement" or msg == "stuff" or msg == "e" then
		if ns.gearMissing then
			ns.Print("l'équipement arrive avec de nouveaux fichiers : quitte et relance complètement WoW.")
		else
			ns.GearUI.Toggle()
		end
	elseif msg == "pilote" or msg == "pilote on" or msg == "pilote off" or msg == "autopilote" then
		if ns.piloteMissing then
			ns.Print("le pilote arrive avec un nouveau fichier : quitte et relance complètement WoW.")
		else
			local on = msg == "pilote on" or ((msg == "pilote" or msg == "autopilote") and not ns.Pilote.Config().on)
			ns.Pilote.SetOn(on)
		end
	elseif msg == "version" or msg == "maj" then
		ns.Print("Itinéraire " .. tostring(AddonVersion(ADDON)) .. " · " .. ns.InstallerText() .. " · " .. ns.HOME)
	elseif msg == "talents" or msg == "talent" then
		if ns.autoMissing then
			ns.Print("les talents arrivent avec un nouveau fichier : quitte et relance complètement WoW.")
		else
			ns.Print(ns.Auto.TalentsText())
			ns.Auto.CheckTalents("demande")
		end
	elseif msg == "barres" or msg == "barre" or msg:match("^barres? ") then
		if ns.autoMissing then
			ns.Print("les barres d'action arrivent avec un nouveau fichier : quitte et relance complètement WoW.")
		else
			ns.Auto.BarsCommand(msg:match("^barres?%s+(%S+)"))
		end
	elseif msg == "soiree" or msg == "soirée" or msg:match("^soir[ée]e%s") then
		local arg = msg:match("^soir[ée]e%s+(.+)$")
		if not arg then
			if ns.monteeUIMissing then
				ns.Print("la soirée arrive avec de nouveaux fichiers : quitte et relance complètement WoW.")
			else
				ns.MonteeUI.Toggle(true, "soiree")
			end
		elseif arg == "stop" or arg == "fin" or arg == "arret" or arg == "arrêt" or arg == "off" then
			ns.SoireeStop("commande")
		else
			local minutes, untilAt = ns.ParseSoiree(arg)
			if minutes or untilAt then
				ns.SoireeStart(minutes, untilAt)
			else
				ns.Print("soirée : « /iti soiree 1h30 », « /iti soiree 45 » (minutes) ou « /iti soiree 23h » (jusqu'à 23 h) ; « /iti soiree stop » pour arrêter.")
			end
		end
	elseif msg == "montee" or msg == "montée" or msg == "frise" or msg == "minage" or msg == "forge" or msg == "metiers"
		or msg == "métiers" then
		if ns.monteeUIMissing then
			ns.Print("« Ma montée » arrive avec de nouveaux fichiers : quitte et relance complètement WoW.")
		else
			ns.MonteeUI.Toggle(true, (msg == "minage" or msg == "forge" or msg:find("tiers")) and "metiers" or "frise")
		end
	elseif msg == "sacs" or msg == "sac" or msg == "inventaire" or msg == "vider" then
		if ns.sacsMissing then
			ns.Print("« Vider mes sacs » arrive avec un nouveau fichier : quitte et relance complètement WoW.")
		else
			ns.Sacs.Toggle(true)
		end
	elseif msg == "moteur" or msg:match("^moteur ") then
		-- Moteur de la base de quêtes : interne (QuestieDB seul, par défaut) ou celui de Questie (secours).
		local want = msg:match("^moteur%s+(%S+)")
		if want == "questie" or want == "interne" then
			ns.db.moteur = want
			ns.Print("moteur « " .. want .. " » choisi : tape /reload pour l'appliquer.")
		else
			local ok, state = pcall(ns.Moteur.State)
			ns.Print("moteur utilisé : " .. tostring(ns.Data.Engine() or "aucun") .. " · " .. tostring(ok and state or "?")
				.. " · /iti moteur interne | questie")
		end
	elseif msg == "farm" or msg:match("^farm ") or msg == "grind" then
		ns.FarmCommand(msg:match("^farm%s+(.+)$") or "")
	elseif msg == "cible" or msg == "cibler" or msg:match("^cibler? ") then
		if ns.cibleMissing then
			ns.Print("le bouton « Cibler » arrive avec un nouveau fichier : quitte et relance complètement WoW.")
		else
			local cfg = ns.Pilote.Config()
			local arg = msg:match("^cibler?%s+(%S+)")
			if arg == "marques" or arg == "marque" then
				cfg.targetMark = cfg.targetMark == false
				ns.Print("bouton « Cibler » : marques (crâne, triangle) " .. (cfg.targetMark ~= false and "|cff00ff00mises|r" or "|cffff9933plus mises|r") .. ".")
			else
				cfg.targetButton = cfg.targetButton == false
				ns.Print("bouton « Cibler » " .. (cfg.targetButton ~= false and "|cff00ff00affiché|r" or "|cffff9933masqué|r")
					.. " (/iti cible marques : avec ou sans crâne).")
			end
			pcall(ns.Cible.Update)
		end
	elseif msg == "tri" or msg == "trier" or msg == "menage" or msg == "ménage" or msg == "nettoyer" then
		if ns.triMissing then
			ns.Print("le tri arrive avec un nouveau fichier : quitte et relance complètement WoW.")
		else
			ns.Tri.Toggle(true)
		end
	elseif msg == "controle auto" or msg == "contrôle auto" then
		ns.db.autoControle = ns.db.autoControle == false
		ns.Print("contrôle automatique à chaque session (gardé dans la sauvegarde, tchat seulement si une panne apparaît) : "
			.. (ns.db.autoControle ~= false and "|cff00ff00oui|r" or "|cffff9933non|r") .. ".")
	elseif msg == "controle" or msg == "contrôle" or msg == "test" or msg == "verifier" or msg == "vérifier" then
		if ns.controleMissing then
			ns.Print("le contrôle arrive avec un nouveau fichier : quitte et relance complètement WoW.")
		else
			ns.Controle.Show()
		end
	elseif msg == "dj" or msg:match("^dj ") or msg == "journal" then
		if ns.djMissing then
			ns.Print("DungeonJournal arrive avec un nouveau fichier d'Itinéraire : quitte et relance complètement WoW.")
		elseif not ns.DJ.NS() then
			ns.Print(ns.DJ.ReportLine() .. ". Relance l'installateur d'Itinéraire (il l'installe et le tient à jour) ou prends-le sur "
				.. ns.DJ.URL .. ".")
		else
			local wanted = msg:match("^dj%s+(.+)$")
			local key = wanted and ns.DJ.Find(wanted)
			if wanted and not key then
				ns.Print("aucun donjon de DungeonJournal ne s'appelle « " .. wanted .. " » : journal ouvert sur sa page d'accueil.")
			end
			if wanted then
				ns.DJ.Open(key)
			else
				ns.DJ.Button(false) -- le donjon où tu es, sinon celui de ton trajet
			end
		end
	else
		ns.Print("/iti (fenêtre) · /iti soiree [1h30 | 23h | stop] · /iti farm [or | 1-3 | stop | auto] · /iti cible · /iti montee (frise jusqu'au 60) · /iti minage · /iti tri (ménage du journal) · /iti sacs (vider les sacs) · /iti controle · /iti moteur · /iti pilote · /iti talents · /iti barres · /iti equipement · /iti dj [donjon] · /iti reglages · /iti assistant · /iti rapport · /iti bandeau · /iti r (recalculer) · /iti rendus · /iti reset · /iti rythme · /iti groupe · /iti donjons · /iti etat · /iti version · /iti stop · /iti debug")
	end
end

-------------------------------------------------------------------------------
-- Raccourcis clavier (Bindings.xml) et bouton du menu des addons
-------------------------------------------------------------------------------
BINDING_HEADER_ITINERAIRE = "Itinéraire"
BINDING_NAME_ITINERAIRE_TOGGLE = "Afficher / masquer la fenêtre"
BINDING_NAME_ITINERAIRE_RECALC = "Recalculer le trajet"
BINDING_NAME_ITINERAIRE_SKIP = "Passer l'étape en cours"
BINDING_NAME_ITINERAIRE_OPTIONS = "Ouvrir la personnalisation"
BINDING_NAME_ITINERAIRE_TURNINS = "Route des rendus (quêtes terminées)"
BINDING_NAME_ITINERAIRE_PILOTE = "Pilote automatique : marche / arrêt"
BINDING_NAME_ITINERAIRE_DJ = "Journal des donjons (DungeonJournal)"
_G["BINDING_NAME_CLICK ItineraireItemButton:LeftButton"] = "Utiliser l'objet de quête (pilote)"
_G["BINDING_NAME_CLICK ItineraireTargetButton:LeftButton"] = "Cibler le monstre (ou le PNJ) de l'étape"

function Itineraire_Pilote()
	if not ns.piloteMissing then
		ns.Pilote.SetOn(not ns.Pilote.Config().on)
	end
end

function Itineraire_DungeonJournal()
	if ns.djMissing then
		ns.Print("DungeonJournal arrive avec un nouveau fichier d'Itinéraire : quitte et relance complètement WoW.")
	else
		ns.DJ.Button(false)
	end
end

function Itineraire_Turnins()
	ns.ToggleTurnins()
end

function Itineraire_Toggle()
	ns.UI.Toggle()
end

function Itineraire_Recalc()
	ns.SetPaused(false)
	ns.RequestPlan("binding", 0)
end

function Itineraire_SkipCurrent()
	local first = ns.plan and ns.plan.order[1]
	if first then
		ns.SkipStop(first.key)
		ns.Print("étape passée : " .. first.title)
	end
end

function Itineraire_Options()
	ns.Options.Toggle()
end

function Itineraire_OnCompartmentClick(_, button)
	if button == "RightButton" then
		ns.Options.Toggle()
	else
		ns.UI.Toggle()
	end
end

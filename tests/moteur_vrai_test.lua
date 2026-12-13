-- Moteur interne (3.3.0) sur la VRAIE base QuestieDB de Forever, sans Questie : un tauren guerrier niveau 26 aux
-- Tarides. Lancer avec tests/run_lua_vraie.py. `VRAI_COMPLETES` (facultatif, posé par un test enveloppe hors du
-- dépôt) = quêtes déjà faites d'un vrai personnage ; sinon une petite liste publique.
dofile(TESTS .. "/wow_mock.lua")
dofile(TESTS .. "/vraie_questiedb.lua")
local LQ = ChargerVraieQuestieDB(QUESTIEDB)
if not LQ then
	print("SKIP vraie base absente")
	return
end
local hbd = QuestieLoader:ImportModule("HBD")
Questie, QuestieLoader = nil, nil -- pas de Questie
CreateVector2D = function(x, y) return { x = x, y = y } end
C_Map.GetWorldPosFromMapPos = function(map, v)
	local wx, wy, inst = hbd:GetWorldCoordinatesFromZone(v.x, v.y, map)
	if not wx then return nil end
	return inst, { GetXY = function() return wy, wx end }
end
NOW = 1800000000
time = function() return NOW end
date = function(fmt, t) return os.date(fmt, t or NOW) end
LEVEL = 26
function UnitLevel() return LEVEL end
function UnitClass() return "Guerrier", "WARRIOR", 1 end
function GetMaxPlayerLevel() return 60 end
function GetQuestGreenRange() return 9 end -- (niveau 26 en Classic : vertes jusqu'à 9 niveaux en dessous)
C_QuestLog.GetMaxNumQuestsCanAccept = function() return 25 end
local done = VRAI_COMPLETES or { 844, 845, 871, 869, 872, 5041, 819, 821, 870, 877, 848, 853, 962, 1492, 896, 895, 887,
	890, 892, 888, 891, 894, 900, 901, 902, 881, 3921, 1130, 1131, 1483, 429, 264, 430, 452, 516, 477, 478, 481, 482,
	479, 1098, 1013, 1014, 421, 422, 480, 235, 3281, 867, 865, 878, 5052, 5046, 5043, 1486, 1487 }
local doneList = {}
for k, v in pairs(done) do
	doneList[#doneList + 1] = type(k) == "number" and v == true and k or v
end
C_QuestLog.GetAllCompletedQuestIDs = function() return doneList end
function GetProfessions() return 1, 2, nil, nil, nil end
function GetProfessionInfo(i)
	if i == 1 then return "Minage", "icon", 95, 150, 0, 0, 186 end
	if i == 2 then return "Forge", "icon", 57, 150, 0, 0, 164 end
end
-- Journal : la réclamation de Gann (843) en cours
LOG[1] = { info = { questID = 843, title = "La réclamation de Gann", level = 23, suggestedGroup = 0 },
	objectives = {
		{ text = "Ouvrier de Bael'dun tué : 3/10", type = "monster", finished = false, numFulfilled = 3, numRequired = 10 },
		{ text = "Contremaître de Bael'dun tué : 1/3", type = "monster", finished = false, numFulfilled = 1, numRequired = 3 },
		{ text = "Journal de Khazgorm : 0/1", type = "item", finished = false, numFulfilled = 0, numRequired = 1 } },
	complete = false }
PLAYER.map, PLAYER.x, PLAYER.y = 1413, 0.46, 0.60

local ns = LoadAddon(ADDON_DIR, { "Donnees/Politique.lua", "Donnees/Recettes.lua", "Solver.lua", "Geo.lua", "Moteur.lua", "Data.lua",
	"Planner.lua", "Guide.lua", "UI.lua", "Options.lua", "Group.lua", "Gear.lua", "GearUI.lua", "Pilote.lua",
	"Autonomie.lua", "Montee.lua", "MonteeUI.lua", "Controle.lua", "Tri.lua", "Sacs.lua", "Core.lua" })
local t0 = os.clock()
Fire("ADDON_LOADED", "Itineraire")
Fire("PLAYER_LOGIN")
Advance(10)
assert(ns.Data.Engine() == "interne", "moteur : " .. tostring(ns.Data.Engine()))
print(string.format("prêt en %.2f s (processeur) · %s", os.clock() - t0, ns.Moteur.State()))

-- 1. Quêtes disponibles : plausibles, jamais faites / cachées / grises
local avail = ns.Data.AvailableQuests()
local n, barrens = 0, {}
local hidden = ns.ext.CACHEES
local doneSet = {}
for _, id in ipairs(doneList) do doneSet[id] = true end
for id in pairs(avail) do
	n = n + 1
	assert(not doneSet[id], "quête faite proposée : " .. id)
	assert(not hidden[id], "quête cachée proposée : " .. id)
	local q = ns.Data.Quest(id)
	assert(q and q.name, "quête inconnue : " .. id)
	if (q.zoneOrSort == 17) then
		barrens[#barrens + 1] = string.format("%d [%d] %s", id, q.level or 0, q.name)
	end
	local doable = ns.Data.CanTake(id, q)
	assert(doable, "disponible mais pas faisable : " .. id)
end
table.sort(barrens)
print(n .. " quêtes disponibles, dont aux Tarides :")
for _, line in ipairs(barrens) do print("  " .. line) end
assert(n >= 10 and n <= 600, "nombre de quêtes disponibles invraisemblable : " .. n)
assert(not avail[843], "quête du journal proposée")
-- 3.3.3 : effort de guerre d'Ahn'Qiraj caché (comme Questie par défaut) ; répétables = raison « répétable »
for _, id in ipairs({ 8580, 8582, 8588, 8590 }) do
	assert(hidden[id] and not avail[id], "effort de guerre d'AQ proposé : " .. id)
end
-- Une quête répétable n'est jamais proposée, et le moteur dit pourquoi. L'exemple est pris dans la base elle-même :
-- jusqu'à QuestieDB 1.1.11 c'étaient les « commissions d'artisan » (94332…), qui depuis la 1.1.12 ne sont plus ni
-- répétables ni quotidiennes (« Craftsman's Writ quests are no longer daily ») — un numéro écrit ici casserait la
-- veille à chaque retouche des données.
local rep
for _, id in ipairs(LQ.Quest.GetAllIds()) do
	if (tonumber(LQ.Quest.Get(id, "specialFlags")) or 0) % 2 == 1 and not hidden[id] and not doneSet[id] and id ~= 843
		and (not rep or id < rep) then
		rep = id
	end
end
assert(rep, "aucune quête répétable dans la base")
assert(ns.Moteur.Reason(rep) == "répétable" and not avail[rep],
	"quête répétable " .. rep .. " : " .. tostring(ns.Moteur.Reason(rep)) .. (avail[rep] and " (proposée)" or ""))
-- Les commissions d'artisan commencent par un objet (pas de donneur placé) : disponibles ou non selon la base, elles
-- n'entrent pas dans le trajet (vérifié plus bas : aucune étape ne les concerne).
local function Commission(id)
	local q = id and ns.Data.Quest(id)
	return q and q.zoneOrSort == 16941 -- (tri « Crafting » de Questie)
end
-- objet de quête sans position (515) : potion d'alchimie
assert(ns.Data.CraftedBy(3388) == "Alchimie", "potion de sang de troll forte : " .. tostring(ns.Data.CraftedBy(3388)))
assert(ns.Data.CraftedBy(3509) == nil, "écaille de Daguéchine : pas fabriquée")
-- 3.3.4 : difficulté = niveau typique des cibles (médiane pondérée par les apparitions), pas la plus forte
local function Meta(id, i)
	local _, meta = ns.Data.ObjectivePoints(ns.Data.Quest(id), i)
	return meta
end
local m546 = Meta(546, 1) -- Souvenirs de morts : 30 sources de 20 à 30 + Arados (35) et Thelgram (34) sans apparition
assert(m546.level and m546.level <= 27 and not m546.eliteLevel, "546 : niveau " .. tostring(m546.level) .. " élite " .. tostring(m546.eliteLevel))
local m547 = Meta(547, 1) -- Épée d'Humbert : que des élites de Dun Garok (28-30)
assert(m547.eliteLevel and m547.eliteLevel >= 28 and m547.eliteLevel <= 30, "547 : élite " .. tostring(m547.eliteLevel))
local m515 = Meta(515, 3) -- yeux d'Aileron déchiré : 28 à 32, plus Scargil (élite rare 30)
assert(m515.level and m515.level <= 30 and not m515.eliteLevel, "515 : niveau " .. tostring(m515.level) .. " élite " .. tostring(m515.eliteLevel))
print("difficulté : 546 niv " .. m546.level .. " · 547 élites " .. m547.eliteLevel .. " · 515 niv " .. m515.level)

-- 2. La quête 843 telle que la base la décrit
local q = ns.Data.Quest(843)
assert(q.ObjectiveData[1].Type == "monster" and q.ObjectiveData[3].Type == "item" and q.ObjectiveData[3].Id == 5006,
	"objectifs de 843")
local pts = ns.Data.ObjectivePoints(q, 3)
assert(#pts >= 1 and pts[1].map == 1413, "Khazgorm introuvable")
local fin = ns.Data.FinisherPoints(q)
assert(#fin >= 1 and fin[1].name == "Gann Stonespire" or fin[1].name, "rendu de 843")
print("843 : XP", ns.Data.QuestXP(843), "· rendu chez", fin[1].name)
assert(ns.Data.QuestXP(843) == 1850, "XP de 843 : " .. tostring(ns.Data.QuestXP(843)))

-- 3. Habitants des villes, maîtres, filons, zones
local repair = ns.Data.RepairPoints()
local inns = ns.Data.TownsfolkPoints("Innkeeper")
local innIds, repairIds = ns.Moteur.Townsfolk("Innkeeper"), ns.Moteur.Townsfolk("Repair")
print("réparateurs :", #repairIds, "PNJ,", #repair, "positions · aubergistes :", #innIds, "PNJ,", #inns,
	"positions (cartes connues du faux WoW seulement)")
assert(#repairIds >= 100 and #innIds >= 30 and #repair >= 20 and #inns >= 3, "habitants des villes")
local tin = ns.Data.ObjectPlaces(1732, 4000)
print("filons d'étain (cartes connues du faux WoW) :", #tin)
assert(#tin >= 10, "filons d'étain")
assert(ns.Data.ZoneOfArea(17) == ns.Geo.Zone(1413) or ns.Data.ZoneOfArea(17) == 1413, "zone des Tarides")

-- 4. Index de la frise, région suivante
local index = ns.Data.QuestIndex()
print("index :", index.count, "quêtes")
assert(index.count > 500, "index de la frise")

-- 5. Un trajet complet, sans Questie
ns.RequestPlan("t", 0)
Advance(5)
assert(ns.plan and #ns.plan.order > 0, "pas de trajet")
for k, s in ipairs(ns.plan.order) do
	if k <= 12 then print(k, s.kind, s.title) end
	for _, sq in ipairs(s.quests or {}) do
		assert(not Commission(sq.id), "commission d'artisan dans le trajet : " .. tostring(sq.id) .. " (" .. tostring(s.title) .. ")")
	end
end
-- 3.4.1 : chaque fichier de données note sa source ; /iti controle le dit (et compare la version de Questie)
local report = ns.Controle.Run()
local line = report:match("[^\n]*Données embarquées[^\n]*")
print(line)
assert(line and line:find("^%[OK%]") and line:find("listes de Questie %d+%.%d+") and line:find("guildon%-crafts@%x%x%x%x%x%x%x"),
	"contrôle des données : " .. tostring(line))
assert(ns.Controle.Newer("12.17", "12.16.0") and not ns.Controle.Newer("12.16.0", "12.16") and ns.Controle.Newer("12.16.1", "12.16"),
	"comparaison de versions")
local realAddonVersion = ns.AddonVersion
ns.AddonVersion = function(name) return name == "Questie" and "99.0.0" or realAddonVersion(name) end
line = ns.Controle.Run():match("[^\n]*Données embarquées[^\n]*")
assert(line:find("^%[À SURVEILLER%]") and line:find("Questie 99%.0%.0 est installé"), "Questie plus récent : " .. tostring(line))
ns.AddonVersion = realAddonVersion
print("OK moteur vrai")

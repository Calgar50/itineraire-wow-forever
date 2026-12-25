-- 3.4.0 : coins de farm (Farm.lua, Donnees/Camps.lua) et bouton « Cibler » (Cible.lua).
dofile(TESTS .. "/wow_mock.lua")

local function npc(id, name, area, pts, level)
	NPCS[id] = { id = id, name = name, spawns = { [area] = pts }, friendly = true, maxLevel = level, minLevel = level }
	return id
end
npc(1, "Rahauro", 17, { { 50.05, 40.0 } })
npc(201, "Ogre des Tarides", 17, { { 60, 45 }, { 61, 46 }, { 62, 44 } }, 40)
QUESTS[9001] = { Id = 9001, name = "Trop dure", level = 40, xp = 2000, Finisher = { NPC = { 1 } },
	Objectives = { { spawnList = { { Id = 201, Name = "Ogre des Tarides", Spawns = NPCS[201].spawns, Hostile = true } } } },
	ObjectiveData = {} }
LOG[1] = { info = { questID = 9001, title = "Trop dure", level = 40, suggestedGroup = 0 },
	objectives = { { text = "Ogre des Tarides tué : 0/8", type = "monster", finished = false, numFulfilled = 0, numRequired = 8 } },
	complete = false }

PLAYER.map, PLAYER.x, PLAYER.y = 1413, 0.50, 0.40
function UnitXP() return 1000 end
function UnitXPMax() return 9000 end
function UnitFactionGroup() return "Horde", "Horde" end

local ns = LoadAddon(ADDON_DIR, { "Donnees/Camps.lua", "Solver.lua", "Geo.lua", "Data.lua", "Planner.lua", "Guide.lua", "UI.lua",
	"Options.lua", "Group.lua", "Pilote.lua", "Cible.lua", "Farm.lua", "Core.lua" })
Fire("ADDON_LOADED", "Itineraire")
Fire("PLAYER_LOGIN")
Advance(5)

-- XP d'un monstre (jeu classique)
local F = ns.Farm
-- Les camps viennent de Forever Routes et la veille les met à jour toute seule : jamais de nombre figé ici (274 en 0.4.4,
-- 299 en 0.4.9 : la veille est restée bloquée du 23 au 25/12), mais assez de camps, tous lisibles par Farm.lua.
local camps = ns.ext.CAMPS.camps
assert(F.Count() == #camps and #camps >= 200, "camps : " .. tostring(F.Count()))
for i, c in ipairs(camps) do
	local ok = type(c.m) == "number" and type(c.x) == "number" and type(c.y) == "number" and c.x >= 0 and c.x <= 100
		and c.y >= 0 and c.y <= 100 and type(c.lo) == "number" and type(c.hi) == "number" and c.lo <= c.hi
		and type(c.n) == "number" and type(c.mobs) == "table" and type(c.ids) == "table" and #c.ids % 2 == 0
	assert(ok, "camp illisible : n° " .. i)
end
assert(F.KillXP(30, 30) == 195, "xp même niveau")
assert(math.abs(F.KillXP(30, 29) - 195 * (1 - 1 / 12)) < 1e-6, "xp un niveau en dessous")
assert(F.KillXP(30, 22) == 0 and F.GrayLevel(30) == 22, "gris")
assert(math.abs(F.KillXP(30, 32) - 195 * 1.1) < 1e-6, "xp au-dessus")
assert(F.KillXP(16, 16) == 125, "xp niv 16")

-- 1. Plus aucune quête faisable (la seule est niveau 40) : un coin de farm de ton niveau en tête
local plan = ns.plan
assert(plan and plan.order[1], "pas de trajet")
for k, s in ipairs(plan.order) do
	print(string.format("%d. [%s] %s (palier %s)", k, s.kind, tostring(s.title), tostring(s.tier)))
end
local first = plan.order[1]
assert(first.kind == "service" and first.service.kind == "farm", "1re étape : " .. tostring(first.title))
assert(first.title:find("^Farmer : "), first.title)
assert(first.tier == 0, "palier " .. tostring(first.tier))
local camp = first.service
assert(camp.mobs and #camp.mobs >= 1, "monstres du coin")
assert(first.details[1]:find("Plus aucune quête faisable"), first.details[1])
local lo, hi = first.title:match("niv (%d+)%-(%d+)")
assert(tonumber(lo) <= 17 and tonumber(hi) >= 16, "niveau du coin : " .. first.title)
-- la quête trop dure reste au trajet (rien n'est écarté), après le farm
local still = false
for _, s in ipairs(plan.order) do
	for _, q in ipairs(s.quests or {}) do
		still = still or q.id == 9001
	end
end
assert(still, "la quête trop dure a disparu du trajet")
-- Shortest Path reçoit une étape avec un rayon
local sent = SP_ROUTES[#SP_ROUTES]
assert(sent and sent[1].radius == 60, "rayon du coin envoyé à Shortest Path")

-- Le bouton « Cibler » vise les monstres du coin (crâne)
local ATTR, SETS = {}, 0
assert(ItineraireTargetButton, "bouton Cibler pas créé")
ItineraireTargetButton.SetAttribute = function(_, k, v)
	ATTR[k] = v
	SETS = SETS + 1
end
ns.Cible.Update()
assert(ATTR.macrotext == nil or ATTR.type == "macro", "type")
local what = ns.Cible.What()
assert(what and what.kind == "kill" and what.names[1] == camp.mobs[1], "Cibler sur le coin de farm")
-- (même macro qu'avant : rien n'est renvoyé au bouton ; on la reconstruit)
assert(ns.Cible.Macro({ "A", "B" }, 8) == "/cleartarget\n/targetexact [noexists] A\n/cleartarget [dead]\n/targetexact [noexists] B\n/cleartarget [dead]\n/stopmacro [noexists]\n/tm 8",
	"macro")
assert(ns.Cible.Clean("Ogre\n/run x") == "Ogre /run x" and ns.Cible.Clean("/run x") == nil and ns.Cible.Clean("") == nil, "noms nettoyés")

-- 2. /iti farm : la liste ; /iti farm or : pour l'or
local before = #PRINTED
ns.FarmCommand("")
assert(PRINTED[before + 1]:find("XP"), PRINTED[before + 1])
assert(PRINTED[before + 2]:find("1%. ") and PRINTED[before + 2]:find("XP de l'heure"), PRINTED[before + 2])
before = #PRINTED
ns.FarmCommand("or")
assert(PRINTED[before + 1]:find("OR"), PRINTED[before + 1])
assert(PRINTED[before + 2]:find("de l'heure"), PRINTED[before + 2])
local gold = F.Rank("or")
assert(#gold > 0 and gold[1].hour > 0, "farm d'or")

-- 3. La quête devient faisable (niveau 16) : plus de coin de farm (les quêtes d'abord)
QUESTS[9001].level = 16
LOG[1].info.level = 16
NPCS[201].maxLevel, NPCS[201].minLevel = 16, 16
ns.RequestPlan("test", 0)
Advance(5)
plan = ns.plan
for _, s in ipairs(plan.order) do
	assert(not (s.kind == "service" and s.service.kind == "farm"), "coin de farm alors qu'une quête se fait")
end
first = plan.order[1]
assert(first.kind == "area", "1re étape : " .. tostring(first.title))
-- Cibler vise les monstres de l'objectif
ns.Cible.Update()
what = ns.Cible.What()
assert(what and what.kind == "kill" and what.names[1] == "Ogre des Tarides", "Cibler sur l'objectif")
assert(ATTR.type == "macro" and ATTR.macrotext:find("/targetexact %[noexists%] Ogre des Tarides") and ATTR.macrotext:find("/tm 8$"),
	"macro de l'objectif : " .. tostring(ATTR.macrotext))
assert(ItineraireTargetButton:IsShown(), "bouton caché")

-- En combat : rien ne change ; à la sortie du combat : mis à jour
InCombatLockdown = function() return true end
LOG[1].objectives[1].finished = true
LOG[1].objectives[1].numFulfilled = 8
LOG[1].complete = true
local sets = SETS
ns.RequestPlan("test", 0)
Advance(5)
assert(SETS == sets, "attribut changé en combat")
InCombatLockdown = function() return false end
Fire("PLAYER_REGEN_ENABLED")
first = ns.plan.order[1]
assert(first.kind == "turnin", "1re étape : " .. tostring(first.title))
what = ns.Cible.What()
assert(what and what.kind == "talk" and what.names[1] == "Rahauro", "Cibler le PNJ tout près")
assert(ATTR.macrotext == "/cleartarget\n/targetexact Rahauro\n/stopmacro [noexists]\n/tm 4" or
	ATTR.macrotext == "/cleartarget\n/targetexact [noexists] Rahauro\n/cleartarget [dead]\n/stopmacro [noexists]\n/tm 4",
	"macro du PNJ : " .. tostring(ATTR.macrotext))
-- loin du PNJ : rien à viser, bouton caché
PLAYER.x = 0.30
ns.Cible.Update()
assert(ns.Cible.What() == nil and not ItineraireTargetButton:IsShown(), "bouton visible loin du PNJ")
PLAYER.x = 0.50

-- 4. /iti farm 2 : un coin imposé passe en tête, même avec des quêtes ; /iti farm stop
ns.FarmCommand("2")
assert(ns.session.farmPick and ns.session.farmPick.mode == "xp", "choix gardé")
Advance(5)
first = ns.plan.order[1]
assert(first.kind == "service" and first.service.kind == "farm" and first.tier == -0.5, "coin imposé : " .. tostring(first.title))
assert(first.service.key == ns.session.farmPick.key, "pas le coin n° 2")
ns.FarmCommand("stop")
Advance(5)
for _, s in ipairs(ns.plan.order) do
	assert(not (s.kind == "service" and s.service.kind == "farm"), "coin resté après /iti farm stop")
end

-- 5. /iti farm auto : plus de coin automatique
ns.FarmCommand("auto")
assert(ns.db.includeFarm == false, "réglage")
QUESTS[9001].level = 40
LOG[1].info.level = 40
LOG[1].objectives[1].finished = false
LOG[1].complete = false
ns.RequestPlan("test", 0)
Advance(5)
for _, s in ipairs(ns.plan.order) do
	assert(not (s.kind == "service" and s.service.kind == "farm"), "coin automatique malgré le réglage")
end
ns.FarmCommand("auto")
assert(ns.db.includeFarm == true, "réglage remis")

-- Journal vide, aucune quête à prendre : le trajet n'est plus vide, il propose un coin de farm
table.remove(LOG, 1)
ns.RequestPlan("test", 0)
Advance(5)
first = ns.plan.order[1]
assert(first and first.kind == "service" and first.service.kind == "farm", "journal vide : " .. tostring(first and first.title))
assert(#ns.plan.order == 1, "étapes : " .. #ns.plan.order)
assert(not ns.plan.warnings, "avertissement : " .. tostring(ns.plan.warnings and ns.plan.warnings[1]))

-- 6. Rapport : les lignes du bouton et du farm
local okR, report = pcall(ns.ReportText)
assert(okR and type(report) == "string", "rapport : " .. tostring(report))
assert(report:find("Bouton Cibler : actif"), "rapport sans bouton Cibler")
assert(report:find("Farm : " .. #camps .. " camps · auto oui", 1, true), "rapport sans farm")
print("OK farm")

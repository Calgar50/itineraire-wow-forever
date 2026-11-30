-- Trajet sur les VRAIES cartes (3.5.0) et la vraie base QuestieDB : un tauren guerrier niveau 28 à Moulin-de-Tarren
-- (Contreforts de Hautebrande), comme le rapport du 29/11 où toutes les premières étapes partaient en Kalimdor.
-- Lancer avec tests/run_lua_vraie.py. Sans cartes (ni tests/cartes.lua ni Shortest Path installé) : SKIP.
dofile(TESTS .. "/wow_mock.lua")
dofile(TESTS .. "/vraie_questiedb.lua")
dofile(TESTS .. "/cartes_reelles.lua")
local LQ = ChargerVraieQuestieDB(QUESTIEDB)
if not LQ then
	print("SKIP vraie base absente")
	return
end
Questie, QuestieLoader = nil, nil -- pas de Questie : le moteur interne et les cartes du jeu
local source = VraiesCartes()
if not source then
	print("SKIP cartes absentes")
	return
end
print("cartes : " .. source)
NOW = 1800000000
time = function() return NOW end
date = function(fmt, t) return os.date(fmt, t or NOW) end
function UnitLevel() return 28 end
function UnitClass() return "Guerrier", "WARRIOR", 1 end
function UnitRace() return "Tauren", "Tauren", 6 end
function UnitFactionGroup() return "Horde", "Horde" end
function GetMaxPlayerLevel() return 60 end
function GetQuestGreenRange() return 9 end
function UnitXP() return 20000 end
function UnitXPMax() return 41000 end
C_QuestLog.GetMaxNumQuestsCanAccept = function() return 25 end
local done = { 844, 845, 871, 869, 872, 5041, 819, 821, 870, 877, 848, 853, 962, 1492, 896, 895, 887, 890, 892, 888, 891,
	894, 900, 901, 902, 881, 3921, 1130, 1131, 1483, 429, 264, 430, 452, 516, 477, 478, 481, 482, 479, 1098, 1013, 1014,
	421, 422, 480, 235, 3281, 867, 865, 878, 5052, 5046, 5043, 1486, 1487, 493, 494, 501, 502, 498, 538, 537 }
C_QuestLog.GetAllCompletedQuestIDs = function() return done end
function GetProfessions() return 1, 2, nil, nil, nil end
function GetProfessionInfo(i)
	if i == 1 then return "Minage", "icon", 105, 150, 0, 0, 186 end
	if i == 2 then return "Forge", "icon", 71, 150, 0, 0, 164 end
end
PLAYER.map, PLAYER.x, PLAYER.y = 1424, 0.62, 0.20 -- Moulin-de-Tarren

local ns = LoadAddon(ADDON_DIR, { "Donnees/Politique.lua", "Donnees/Camps.lua", "Solver.lua", "Geo.lua", "Moteur.lua",
	"Data.lua", "Planner.lua", "Guide.lua", "UI.lua", "Options.lua", "Group.lua", "Gear.lua", "GearUI.lua", "Pilote.lua",
	"Cible.lua", "Autonomie.lua", "Montee.lua", "MonteeUI.lua", "Farm.lua", "Controle.lua", "Tri.lua", "Sacs.lua", "Core.lua" })
Fire("ADDON_LOADED", "Itineraire")
Fire("PLAYER_LOGIN")
Advance(10)

local here = ns.Geo.Player()
assert(here.wx and here.inst == 0, "position aux Contreforts : " .. tostring(here.wx) .. " / " .. tostring(here.inst))
assert(ns.Geo.Zone(1424) == 1424, "zone des Contreforts")

-- Journal du 29/11 : 4 quêtes des Contreforts (dont 2 gardées par les élites de Dun Garok) et 2 de Kalimdor.
local TYPES = { monster = "monster", item = "item", object = "object", killcredit = "monster", event = "event" }
local log = { 546, 515, 541, 547, 1131, 5062 }
for _, id in ipairs(log) do
	local quest = ns.Data.Quest(id)
	assert(quest, "quête inconnue de la base : " .. id)
	local objs = {}
	for i, o in ipairs(quest.ObjectiveData or {}) do
		objs[i] = { text = "objectif " .. i .. " : 0/8", type = TYPES[o.Type] or "monster", finished = false, numFulfilled = 0,
			numRequired = 8 }
	end
	if id == 546 then
		objs[1].text, objs[1].numFulfilled, objs[1].numRequired = "Crâne : 16/30", 16, 30
	end
	LOG[#LOG + 1] = { info = { questID = id, title = tostring(quest.name), level = tonumber(quest.level) or 25, suggestedGroup = 0 },
		objectives = objs, complete = false }
end
ns.RequestPlan("test", 0)
Advance(15)
local plan = ns.plan
assert(plan and #plan.order > 0, "pas de trajet")
assert(plan.region == 1424, "région : " .. tostring(plan.region))
for k, s in ipairs(plan.order) do
	if k <= 10 then
		print(string.format("%2d. [%s] %s · %s%s", k, s.kind, tostring(s.title), ns.Geo.ZoneName(ns.Geo.Zone(s.map) or s.map),
			s.tier == 1 and " (plus tard)" or (s.away and " (hors région)" or "")))
	end
end

-- 1. La 1re étape est aux Contreforts (avant : 15 étapes « away », la 1re à 19 min de vol en Kalimdor)
local first = plan.order[1]
assert(ns.Geo.Zone(first.map) == 1424, "1re étape hors des Contreforts : " .. tostring(first.title))
-- 2. « Souvenirs de morts » (546) se fait maintenant, aux Contreforts
local found
for _, s in ipairs(plan.order) do
	for _, q in ipairs(s.quests or {}) do
		if q.id == 546 and s.kind ~= "turnin" then
			found = s
		end
	end
end
assert(found and found.tier < 1 and ns.Geo.Zone(found.map) == 1424, "546 : " .. tostring(found and found.tier))
-- 3. Les étapes de Kalimdor passent après celles des Contreforts
local lastHere, firstAway = 0, nil
for k, s in ipairs(plan.order) do
	local inst = s.inst
	if ns.Geo.Zone(s.map) == 1424 and s.tier < 1 then
		lastHere = k
	end
	if inst == 1 and not firstAway then
		firstAway = k
	end
end
assert(not firstAway or firstAway > lastHere, string.format("Kalimdor (étape %s) avant la fin des Contreforts (%d)",
	tostring(firstAway), lastHere))
-- 4. Pas de coin de farm : il y a des quêtes à faire
for _, s in ipairs(plan.order) do
	assert(not (s.kind == "service" and s.service.kind == "farm"), "coin de farm alors que des quêtes se font")
end
-- 5. Bouton « Cibler » : la 1re étape d'objectif vise ses monstres
if first.kind == "area" then
	local what = ns.Cible.What()
	print("cibler : " .. tostring(what and what.label))
end
-- 6. Coins de farm de ton niveau sur ce continent (vraies distances)
local camps = ns.Farm.Rank("xp", plan)
assert(#camps > 0, "aucun coin de farm niveau 28 aux Royaumes de l'Est")
print(string.format("meilleur coin : %s (~%d XP/h, à %d min)", table.concat(ns.Farm.MobNames(camps[1].camp, 2), ", "),
	camps[1].hour, math.floor(camps[1].walk / 60 + 0.5)))
for _, e in ipairs(camps) do
	assert(e.point.inst == 0, "coin sur un autre continent")
end
print("OK trajet vrai")

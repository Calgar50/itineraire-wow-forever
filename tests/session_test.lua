-- 3.5.0 : contrôle automatique de chaque session, relevé des cartes, quêtes retenues en jouant, temps jusqu'au 40.
dofile(TESTS .. "/wow_mock.lua")

local function npc(id, name, area, pts, level)
	NPCS[id] = { id = id, name = name, spawns = { [area] = pts }, friendly = true, maxLevel = level, minLevel = level }
	return id
end
npc(1, "Rahauro", 17, { { 50.05, 40.0 } })
npc(201, "Ogre des Tarides", 17, { { 60, 45 }, { 61, 46 } }, 16)
QUESTS[9001] = { Id = 9001, name = "Des ogres", level = 16, xp = 2000, Starts = { NPC = { 1 } }, Finisher = { NPC = { 1 } },
	Objectives = { { spawnList = { { Id = 201, Name = "Ogre des Tarides", Spawns = NPCS[201].spawns, Hostile = true } } } },
	ObjectiveData = {} }
-- Une quête de Forever que la base connaît sans donneur ni receveur placés
QUESTS[9500] = { Id = 9500, name = "Nouveauté de Forever", level = 16, xp = 900, ObjectiveData = {} }
LOG[1] = { info = { questID = 9001, title = "Des ogres", level = 16, suggestedGroup = 0 },
	objectives = { { text = "Ogre des Tarides tué : 0/8", type = "monster", finished = false, numFulfilled = 0, numRequired = 8 } },
	complete = false }
PLAYER.map, PLAYER.x, PLAYER.y = 1413, 0.50, 0.40
function UnitXP() return 1000 end
function UnitXPMax() return 9000 end
function GetMaxPlayerLevel() return 60 end
function GetBuildInfo() return "1.60.1", "71139", "Nov 2026", 16001 end
-- cartes du faux WoW, à la façon du jeu (coins en coordonnées du monde)
CreateVector2D = function(x, y) return { x = x, y = y, GetXY = function(self) return self.x, self.y end } end
C_Map.GetWorldPosFromMapPos = function(map, v)
	local m = MAPS[map]
	if not m then return nil end
	return m.inst, CreateVector2D(m.oy + v.y * m.s, m.ox + v.x * m.s)
end
C_Map.GetMapInfo = function(map)
	return MAPS[map] and { mapID = map, name = MAPS[map].name, mapType = 3, parentMapID = MAPS[map].inst == 1 and 1414 or 1415 }
end
C_Map.GetMapLevels = function(map) if map == 1413 then return 10, 25 end end

local ns = LoadAddon(ADDON_DIR, { "Donnees/Camps.lua", "Solver.lua", "Geo.lua", "Data.lua", "Planner.lua", "Guide.lua", "UI.lua",
	"Options.lua", "Group.lua", "Gear.lua", "GearUI.lua", "Pilote.lua", "Cible.lua", "Autonomie.lua", "Montee.lua",
	"MonteeUI.lua", "Farm.lua", "Controle.lua", "Core.lua" })
Fire("ADDON_LOADED", "Itineraire")
Fire("PLAYER_LOGIN")
Advance(5)
assert(ns.plan and #ns.plan.order > 0, "pas de trajet")

-- 1. Relevé des cartes : une fois par version du jeu, en tâche de fond (45 s après le démarrage)
assert(not ns.db.cartes, "relevé trop tôt")
Advance(60)
local cartes = ns.db.cartes
assert(cartes and cartes.complet and cartes.build == "1.60.1.71139", "relevé des cartes : " .. tostring(cartes and cartes.build))
local barrens = cartes.maps[1413]
assert(barrens and barrens.n == "Les Tarides" and barrens.t == 3 and barrens.i == 1, "carte des Tarides")
assert(barrens.a[1] == 0 and barrens.a[2] == 0 and barrens.c[2] == 10000 and barrens.b[1] == 10000, "coins des Tarides")
assert(barrens.lo == 10 and barrens.hi == 25, "niveaux")
assert(cartes.nombre == 7, "cartes relevées : " .. tostring(cartes.nombre))
assert(ns.Geo.RecordMaps(ns.db) == false, "relevé refait pour la même version du jeu")

-- 2. Contrôle automatique (90 s après le démarrage) : gardé dans la sauvegarde, rien dans le tchat si tout va bien
local printed = #PRINTED
Advance(40)
local list = ns.char.controles
assert(type(list) == "table" and #list == 1 and list[1].moment == "connexion", "contrôle de connexion")
assert(type(list[1].ok) == "number" and list[1].ok > 0, "compteurs")
assert(type(ns.char.controle.report) == "string" and ns.char.controle.report:find("Contrôle en jeu Itinéraire"), "compte rendu complet")
-- (le faux WoW n'a pas QuestieDB : le moteur interne est « en panne » ; dit une fois, au 1er contrôle)
printed = #PRINTED
ns.Controle.Auto("test")
for k = printed + 1, #PRINTED do
	assert(not PRINTED[k]:find("contrôle automatique"), "panne déjà connue redite : " .. PRINTED[k])
end
-- une NOUVELLE panne : dite une fois dans le tchat, pas à chaque contrôle
ns.cibleMissing = true
printed = #PRINTED
ns.Controle.Auto("test")
local said = 0
for k = printed + 1, #PRINTED do
	if PRINTED[k]:find("contrôle automatique : en panne") then said = said + 1 end
end
assert(said == 1, "nouvelle panne annoncée : " .. said)
printed = #PRINTED
ns.Controle.Auto("test")
for k = printed + 1, #PRINTED do
	assert(not PRINTED[k]:find("contrôle automatique"), "panne répétée dans le tchat")
end
ns.cibleMissing = nil
-- à la déconnexion
Fire("PLAYER_LOGOUT")
assert(ns.char.controle.moment == "déconnexion" and ns.char.controles[#ns.char.controles].moment == "déconnexion", "contrôle de déconnexion")
-- au plus 10 gardés
for _ = 1, 12 do ns.Controle.Auto("test") end
assert(#ns.char.controles == 10, "historique borné")
-- /iti controle auto : coupe
SlashCmdList.ITINERAIRE("controle auto")
assert(ns.db.autoControle == false and ns.Controle.Auto("test") == nil, "contrôle automatique coupé")
SlashCmdList.ITINERAIRE("controle auto")
assert(ns.db.autoControle == true, "remis")

-- 3. Quêtes retenues en jouant : donneur et receveur que la base ne place pas
local QID = 9500
GetQuestID = function() return QID end
UnitGUID = function(unit) return unit == "npc" and "Creature-0-4372-1-1234-98765-0000ABCDEF" or nil end
UnitName = function(unit) return unit == "npc" and "Grand-mère Quenotte" or "Testeur" end
assert(#ns.Data.StarterPoints(ns.Data.Quest(QID)) == 0, "donneur déjà placé ?")
Fire("QUEST_DETAIL")
Fire("QUEST_ACCEPTED", 2, QID) -- (ligne du journal, puis l'identifiant)
local cap = ns.db.capture and ns.db.capture.starts[QID]
assert(cap and cap.npc == 98765 and cap.map == 1413 and math.abs(cap.x - 0.5) < 1e-6 and cap.name == "Grand-mère Quenotte",
	"donneur retenu")
local pts = ns.Data.StarterPoints(ns.Data.Quest(QID))
assert(#pts == 1 and pts[1].npc == 98765 and pts[1].hint == "capture" and pts[1].wx, "donneur retenu utilisé")
-- une quête que la base place déjà : rien de retenu
QID = 9001
Fire("QUEST_DETAIL")
Fire("QUEST_ACCEPTED", QID)
assert(not ns.db.capture.starts[9001], "quête déjà placée retenue")
-- rendu chez un PNJ inconnu de la base
QID = 9500
PLAYER.x = 0.55
Fire("QUEST_COMPLETE")
Fire("QUEST_TURNED_IN", QID, 900, 0)
local fin = ns.Data.FinisherPoints(ns.Data.Quest(QID))
assert(#fin == 1 and math.abs(fin[1].x - 0.55) < 1e-6 and fin[1].hint == "capture", "receveur retenu utilisé")
-- trop tard (plus de 5 min entre le dialogue et l'acceptation) : rien
QID = 9600
QUESTS[9600] = { Id = 9600, name = "Autre", level = 16, ObjectiveData = {} }
Fire("QUEST_DETAIL")
Advance(400)
Fire("QUEST_ACCEPTED", QID)
assert(not ns.db.capture.starts[9600], "retenue malgré le délai")
-- GUID secret ou illisible : quête retenue sans PNJ
UnitGUID = function() return "Player-1-00000001" end
QID = 9601
QUESTS[9601] = { Id = 9601, name = "Encore", level = 16, ObjectiveData = {} }
Fire("QUEST_DETAIL")
Fire("QUEST_ACCEPTED", QID)
assert(ns.db.capture.starts[9601] and ns.db.capture.starts[9601].npc == nil, "sans PNJ")

-- 4. Temps jusqu'au niveau suivant et jusqu'au 40 (monture), au rythme du trajet
ns.plan.xp, ns.plan.travel, ns.plan.workTime = 6000, 1800, 1800 -- 6 000 XP en 1 h
local eta = ns.Montee.ETA()
assert(eta and math.abs(eta.rate - 6000) < 1e-6, "rythme : " .. tostring(eta and eta.rate))
assert(math.abs(eta.next - 8000 / 6000 * 3600) < 1, "niveau suivant : " .. tostring(eta.next))
assert(eta.goal == 40 and eta.toGoal > eta.next * 5, "niveau 40 : " .. tostring(eta.toGoal))
ns.UI.Refresh(ns.plan)
print("OK session")

-- Moteur interne : comment il obtient la bibliothèque QuestieDB.
--   - QuestieDB d'avant le contrat 6 : le global LibQuestieDB + RequireContract(4) ;
--   - depuis le contrat 6 (QuestieDB 1.1.12) : GetLibQuestieDB(6, "Itineraire"), JAMAIS le global (il va disparaître,
--     et QuestieDB dit au joueur de mettre à jour tout addon qui le lit encore) ; un contrat refusé arrête le moteur
--     sans se rabattre sur le global.
dofile(TESTS .. "/wow_mock.lua")
Questie, QuestieLoader = nil, nil

local function Entite()
	return { Get = function() return nil end, GetAllIds = function() return {} end }
end
local function Base(contrat)
	return { contractVersion = contrat, Quest = Entite(), Npc = Entite(), Object = Entite(), Item = Entite() }
end
local function Moteur()
	return LoadAddon(ADDON_DIR, { "Moteur.lua" }).Moteur
end
-- Un global « piégé » : toute lecture dedans est une faute (c'est elle que QuestieDB reprochera au joueur).
local function GlobalPiege()
	return setmetatable({}, { __index = function(_, k) error("global LibQuestieDB lu (" .. tostring(k) .. ")", 2) end })
end

-- 1. Base d'avant le contrat 6 : global + RequireContract(4)
GetLibQuestieDB = nil
local demande
local ancienne = Base(5)
ancienne.RequireContract = function(v) demande = v; return v >= 1 and v <= 5 end
LibQuestieDB = ancienne
local m = Moteur()
assert(m.Lib() == ancienne and m.Ready() and m.Why() == nil, "base ancienne : " .. tostring(m.Why()))
assert(demande == 4, "contrat demandé à l'ancienne base : " .. tostring(demande))
print("ok  base d'avant le contrat 6 : global + RequireContract(" .. demande .. ")")

-- 2. Base ancienne qui refuse le contrat
ancienne.RequireContract = function() return false, "trop vieux" end
m = Moteur()
assert(m.Lib() == nil and not m.Ready() and tostring(m.Why()):find("trop vieux", 1, true), "refus ancien : " .. tostring(m.Why()))
print("ok  refus d'une base ancienne : " .. m.Why())

-- 3. Pas de QuestieDB du tout
LibQuestieDB = nil
m = Moteur()
assert(m.Lib() == nil and tostring(m.Why()):find("absent", 1, true), "absence : " .. tostring(m.Why()))
print("ok  QuestieDB absent : " .. m.Why())

-- 4. Contrat 6 : GetLibQuestieDB(6, "Itineraire"), sans toucher au global
local nouvelle, appels = Base(6), {}
LibQuestieDB = GlobalPiege()
GetLibQuestieDB = function(contrat, nom, alerte)
	appels[#appels + 1] = { contrat, nom, alerte }
	return nouvelle
end
m = Moteur()
assert(m.Lib() == nouvelle and m.Ready() and m.Why() == nil, "contrat 6 : " .. tostring(m.Why()))
assert(#appels == 1 and appels[1][1] == 6 and appels[1][2] == "Itineraire" and appels[1][3] == nil,
	"demande : " .. tostring(appels[1] and appels[1][1]) .. ", " .. tostring(appels[1] and appels[1][2]))
m.Lib(); m.Lib()
assert(#appels == 1, "bibliothèque redemandée : " .. #appels)
print("ok  contrat 6 : GetLibQuestieDB(" .. appels[1][1] .. ", \"" .. appels[1][2] .. "\"), global jamais lu, demandé une seule fois")

-- 5. Contrat refusé : arrêt, pas de repli sur le global (même s'il marcherait), et une seule demande par session
appels = {}
LibQuestieDB = ancienne
ancienne.RequireContract = function() return true end
GetLibQuestieDB = function(contrat, nom)
	appels[#appels + 1] = { contrat, nom }
	return nil, "QuestieDB ne prend plus le contrat " .. contrat
end
m = Moteur()
assert(m.Lib() == nil and not m.Ready(), "refus : la bibliothèque ne doit pas venir du global")
assert(tostring(m.Why()):find("ne prend plus le contrat 6", 1, true), "refus : " .. tostring(m.Why()))
m.Lib(); m.Lib()
assert(#appels == 1, "refus redemandé " .. #appels .. " fois")
print("ok  contrat refusé : " .. m.Why())

-- 6. GetLibQuestieDB qui plante : pas d'erreur vers le jeu
GetLibQuestieDB = function() error("boum") end
m = Moteur()
assert(m.Lib() == nil and tostring(m.Why()):find("boum", 1, true), "plantage : " .. tostring(m.Why()))
print("ok  GetLibQuestieDB en erreur : " .. m.Why())

-- 7. Bibliothèque rendue mais incomplète
GetLibQuestieDB = function() return { Quest = Entite() } end
m = Moteur()
assert(m.Lib() == nil and tostring(m.Why()):find("API incomplète", 1, true), "incomplète : " .. tostring(m.Why()))
print("ok  bibliothèque incomplète : " .. m.Why())
print("OK contrat")

-- Itinéraire : contrôle en jeu (/iti controle). Chaque partie de l'addon est vérifiée POUR DE VRAI dans ton jeu
-- (API de Forever, addons liés, données) ; le compte rendu (avec le rapport complet) est prêt à copier.
-- Lecture seule : rien n'est changé, rien n'est cliqué.
local _, ns = ...
local Controle = {}
ns.Controle = Controle

local OK, WATCH, BROKEN = "ok", "attention", "panne"
local LABEL = { ok = "[OK]", attention = "[À SURVEILLER]", panne = "[EN PANNE]" }

local function Call(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, a, b, c = pcall(fn, ...)
	if ok then
		return a, b, c
	end
	return nil
end

local function Secs(s)
	s = tonumber(s) or 0
	if s >= 3600 then
		return string.format("%d h %02d", math.floor(s / 3600), math.floor(s % 3600 / 60))
	elseif s >= 60 then
		return string.format("%d min %02d", math.floor(s / 60), math.floor(s % 60))
	end
	return math.floor(s) .. " s"
end

local CHECKS = {}
local function Check(name, fn)
	CHECKS[#CHECKS + 1] = { name = name, fn = fn }
end

Check("Fichiers de l'addon", function()
	local missing = {}
	for flag, file in pairs({ groupMissing = "Group.lua", gearMissing = "Gear.lua", piloteMissing = "Pilote.lua",
		autoMissing = "Autonomie.lua", djMissing = "DungeonJournal.lua", monteeMissing = "Montee.lua",
		monteeUIMissing = "MonteeUI.lua", triMissing = "Tri.lua", sacsMissing = "Sacs.lua", moteurMissing = "Moteur.lua",
		farmMissing = "Farm.lua", cibleMissing = "Cible.lua" }) do
		if ns[flag] then
			missing[#missing + 1] = file
		end
	end
	if #missing > 0 then
		table.sort(missing)
		return BROKEN, "pas chargés : " .. table.concat(missing, ", ") .. " -> quitte et relance complètement WoW"
	end
	return OK, "tous chargés (version " .. tostring(ns.AddonVersion and ns.AddonVersion("Itineraire") or "?") .. ")"
end)

Check("Base de quêtes", function()
	if not (ns.ready and ns.Data.Modules()) then
		return BROKEN, "pas prête (Itinéraire attend QuestieDB" .. (ns.Moteur.Why() and (" : " .. ns.Moteur.Why()) or "") .. ")"
	end
	local log = ns.Data.ReadLog()
	local engine = ns.Data.Engine()
	return engine == "interne" and OK or WATCH, string.format("moteur %s · QuestieDB %s · Questie %s · %d quête(s) au journal",
		engine == "interne" and "interne (Questie facultatif)" or "de Questie (secours : /iti moteur interne)",
		tostring(ns.AddonVersion("QuestieDB") or "?"), tostring(ns.AddonVersion("Questie") or "absent"), #log)
end)

-- Le moteur interne comparé à Questie (quand Questie est là) : mêmes quêtes disponibles ?
Check("Moteur interne", function()
	local M = ns.Moteur
	if not M.Ready() then
		return BROKEN, M.State()
	end
	if ns.Data.Engine() ~= "interne" then
		return WATCH, "pas utilisé · " .. M.State()
	end
	if M.Busy() or not M.availAt then
		return WATCH, M.State() .. " (relance le contrôle dans une minute)"
	end
	local ok, avail = pcall(function()
		return QuestieLoader:ImportModule("AvailableQuests").__availableQuests
	end)
	if not (ok and type(avail) == "table") then
		return OK, M.State()
	end
	local mine = M.Avail.__availableQuests
	-- Écartées EXPRÈS par Itinéraire (Questie les montre par défaut) : ce ne sont pas des écarts.
	local ON_PURPOSE = { ["répétable"] = true, ["JcJ"] = true, ["raid"] = true }
	local both, onlyMine, purpose, others, examples = 0, 0, {}, 0, {}
	local nPurpose = 0
	for id in pairs(mine) do
		if avail[id] then
			both = both + 1
		else
			onlyMine = onlyMine + 1
			if #examples < 4 then
				examples[#examples + 1] = "+" .. id
			end
		end
	end
	for id in pairs(avail) do
		if not mine[id] then
			local okR, why = pcall(M.Reason, id)
			why = okR and why or "?"
			if ON_PURPOSE[why] then
				purpose[why] = (purpose[why] or 0) + 1
				nPurpose = nPurpose + 1
			else
				others = others + 1
				if #examples < 8 then
					examples[#examples + 1] = "-" .. id .. (why and ("(" .. why .. ")") or "")
				end
			end
		end
	end
	local gaps = onlyMine + others
	local purposeText = ""
	if nPurpose > 0 then
		local parts = {}
		for _, k in ipairs({ "répétable", "JcJ", "raid" }) do
			if purpose[k] then
				parts[#parts + 1] = purpose[k] .. " " .. k .. (purpose[k] > 1 and k ~= "JcJ" and "s" or "")
			end
		end
		purposeText = string.format(" · %d %s exprès (%s)", nPurpose, nPurpose > 1 and "écartées" or "écartée",
			table.concat(parts, ", "))
	end
	return gaps <= math.max(3, (both + others) * 0.1) and OK or WATCH,
		string.format("%s · comparé à Questie : %d en commun, %d en plus, %d en moins%s%s", M.State(), both, onlyMine,
			others, purposeText, #examples > 0 and (" (" .. table.concat(examples, " ") .. ")") or "")
end)

Check("Base de quêtes (frise, région suivante)", function()
	local state, count, zones = ns.Montee.IndexState()
	if state == "prêt" then
		return count > 0 and OK or WATCH, string.format("%d quêtes pour ta classe et ta race, dans %d zones", count or 0, zones or 0)
	end
	pcall(ns.Montee.BuildIndex)
	return WATCH, tostring(state) .. " (relance le contrôle dans une minute)"
end)

Check("Shortest Path (flèche, temps de trajet)", function()
	local api = ns.Geo.SPApi()
	if not api then
		return BROKEN, "absent : simple repère Blizzard à la place de la flèche"
	end
	local text = "API " .. tostring(api.version) .. "." .. tostring(api.minor or 0) .. ", ShortestPathForever "
		.. tostring(ns.AddonVersion("ShortestPathForever") or "?")
	local first = ns.plan and ns.plan.order and ns.plan.order[1]
	if first then
		local est = ns.Geo.Estimate(ns.Geo.Player(), first)
		if type(est) ~= "number" then
			return WATCH, text .. " · pas d'estimation vers l'étape 1 (même carte ? hors ligne de vue ?)"
		end
		text = text .. " · étape 1 à " .. Secs(est)
	end
	local ok, journey = pcall(api.Journey)
	if ok and type(journey) == "table" then
		text = text .. " · trajet en cours : " .. tostring(journey.owner or "le tien (à la main)")
	end
	return OK, text
end)

Check("Trajet", function()
	local plan = ns.plan
	if not plan then
		return BROKEN, "pas encore calculé"
	end
	local age = ns.planAt and (GetTime() - ns.planAt) or nil
	local text = string.format("%d étape(s) · %s de trajet + %s sur place%s", #plan.order, Secs(plan.travel), Secs(plan.workTime),
		age and (" · calculé il y a " .. Secs(age)) or "")
	if plan.warnings and #plan.warnings > 0 then
		return WATCH, text .. " · avertissement : " .. tostring(plan.warnings[1])
	end
	local unknown = plan.side and plan.side.unknown or {}
	if #unknown > 0 then
		local ids, allCrafted = {}, true
		for k = 1, #unknown do
			allCrafted = allCrafted and unknown[k].crafted ~= nil
			if k <= 5 then
				ids[#ids + 1] = tostring(unknown[k].q and unknown[k].q.id) .. " (" .. tostring(unknown[k].what) .. ")"
			end
		end
		-- Un objet de métier n'a pas de position : ce n'est pas un manque de l'addon.
		return allCrafted and OK or WATCH, text .. " · positions inconnues : " .. table.concat(ids, ", ")
	end
	return OK, text
end)

Check("Flèche (dernier envoi)", function()
	local g = ns.guideState
	if not g then
		return WATCH, "rien envoyé pour l'instant"
	end
	return OK, tostring(g.result) .. " · " .. tostring(g.stops) .. " étape(s) à " .. tostring(g.at)
end)

Check("Niveau de ta zone", function()
	local p = ns.Geo.Player()
	if not p.map then
		return WATCH, "position inconnue (instance ?)"
	end
	local low, high = ns.Data.ZoneLevels(p.map)
	local name = ns.Geo.ZoneName(ns.Geo.Zone(p.map) or p.map)
	if not low then
		return WATCH, name .. " : niveaux inconnus (capitale ou zone nouvelle) : rien n'y est évité"
	end
	return OK, string.format("%s : niveaux %d-%d", name, low, high)
end)

Check("Pierre de foyer", function()
	local h = ns.Data.Hearth()
	if not h then
		return WATCH, "pas dans tes sacs"
	end
	local text = "liée à " .. tostring(h.name or "?") .. ((h.ready or 0) > 0 and (" · prête dans " .. Secs(h.ready)) or " · prête")
	if not h.point then
		return WATCH, text .. " · lieu exact inconnu (Shortest Path le lit à ta prochaine liaison chez un aubergiste)"
	end
	return OK, text
end)

Check("Aubergistes, marchands, maîtres", function()
	local inns = #ns.Data.TownsfolkPoints("Innkeeper")
	local repair = #ns.Data.TownsfolkPoints("Repair")
	local trainers = #ns.Data.TownsfolkPoints("Class Trainer")
	local text = string.format("%d aubergistes, %d réparateurs, %d maîtres de ta classe", inns, repair, trainers)
	return (inns > 0 and repair > 0 and trainers > 0) and OK or WATCH, text
end)

Check("Talents (API de Forever)", function()
	if ns.autoMissing then
		return BROKEN, "Autonomie.lua pas chargé"
	end
	local config = C_ClassTalents and Call(C_ClassTalents.GetActiveConfigID)
	if type(config) ~= "number" then
		return WATCH, "pas de configuration de talents lisible (avant le niveau 10 ?)"
	end
	local trees = ns.Auto.Trees()
	if type(trees) ~= "table" or #trees == 0 then
		return WATCH, "arbres illisibles"
	end
	local parts = {}
	for tab, t in ipairs(trees) do
		parts[#parts + 1] = tostring(t.name or tab) .. " " .. tostring(t.points)
	end
	return OK, table.concat(parts, " / ") .. " · libres " .. tostring(trees.free) .. " · " .. tostring(ns.Auto.TalentsText())
end)

Check("Équipement (rôle, notes)", function()
	if ns.gearMissing then
		return BROKEN, "Gear.lua pas chargé"
	end
	local role, why = ns.Gear.Role()
	local text = "rôle " .. tostring(role) .. " (" .. tostring(why) .. ")"
	local noted, failed = 0, 0
	for _, slot in ipairs({ 1, 5, 7, 16, 17 }) do
		local link = GetInventoryItemLink and Call(GetInventoryItemLink, "player", slot)
		if link then
			local ok, score = pcall(ns.Gear.Evaluate, link)
			if ok then
				noted = noted + 1
			else
				failed = failed + 1
				text = text .. " · erreur emplacement " .. slot .. " : " .. tostring(score):sub(1, 80)
			end
		end
	end
	text = text .. string.format(" · %d objet(s) portés notés sans erreur", noted)
	return failed == 0 and OK or BROKEN, text
end)

Check("Barres d'action", function()
	if ns.autoMissing then
		return BROKEN, "Autonomie.lua pas chargé"
	end
	local line = tostring(ns.Auto.ReportLine() or "")
	local bars = line:match("barres d'action ([^\n]*)") or "?"
	if bars:find("refus") or bars:find("erreur") then
		return WATCH, bars
	end
	return OK, bars
end)

Check("Pilote automatique", function()
	if ns.piloteMissing then
		return BROKEN, "Pilote.lua pas chargé"
	end
	local line = tostring(ns.Pilote.ReportLine() or ""):gsub("\n.*", "")
	if line:find("BLOQUÉ") then
		return WATCH, line .. " (le jeu a bloqué une partie : elle est coupée pour la session)"
	end
	return OK, line
end)

-- Versions comparées nombre par nombre (« 12.16.0 » < « 12.17 »).
local function Newer(a, b)
	local pa, pb = {}, {}
	for n in tostring(a or ""):gmatch("%d+") do
		pa[#pa + 1] = tonumber(n)
	end
	for n in tostring(b or ""):gmatch("%d+") do
		pb[#pb + 1] = tonumber(n)
	end
	for i = 1, math.max(#pa, #pb) do
		local x, y = pa[i] or 0, pb[i] or 0
		if x ~= y then
			return x > y
		end
	end
	return false
end
Controle.Newer = Newer

Check("Données embarquées (à jour ?)", function()
	local src = ns.ext and ns.ext.SOURCES or {}
	local lists = src.Questie
	local installed = ns.AddonVersion and ns.AddonVersion("Questie")
	local parts = { "listes de Questie " .. tostring(lists or "?"), "camps de Forever Routes " .. tostring(src["Forever Routes"] or "?") }
	local don = {}
	for key, commit in pairs(src) do
		if type(key) == "string" and key:find("/") then
			don[#don + 1] = key:match("^[^/]+") .. "@" .. tostring(commit)
		end
	end
	table.sort(don)
	if #don > 0 then
		parts[#parts + 1] = "DonCoohd " .. table.concat(don, " ")
	end
	local text = table.concat(parts, " · ") .. " (veille quotidienne sur GitHub, installée par la mise à jour automatique)"
	if not lists then
		return WATCH, text .. " : version des listes inconnue (Itinéraire d'avant la 3.4.1 ?)"
	end
	if installed and Newer(installed, lists) then
		return WATCH, text .. string.format(" : Questie %s est installé, les listes viennent de la %s ; la veille les reprend"
			.. " dans la journée (rien à faire)", tostring(installed), tostring(lists))
	end
	return OK, text
end)

Check("Bouton « Cibler »", function()
	if ns.cibleMissing then
		return BROKEN, "Cible.lua pas chargé"
	end
	if not rawget(_G, "ItineraireTargetButton") then
		return BROKEN, "bouton pas créé"
	end
	local what = ns.Cible.What()
	local line = tostring(ns.Cible.ReportLine() or "?")
	if what then
		local macro = ns.Cible.Macro(what.names, 8)
		if #macro > 1000 then
			return WATCH, line .. " (macro trop longue : " .. #macro .. " caractères)"
		end
	end
	return OK, line
end)

Check("Coins de farm", function()
	if ns.farmMissing then
		return BROKEN, "Farm.lua pas chargé"
	end
	local n = ns.Farm.Count() or 0
	if n == 0 then
		return BROKEN, "données des camps absentes (Donnees/Camps.lua) -> quitte et relance complètement WoW"
	end
	local list = ns.Farm.Rank("xp") or {}
	local best = list[1]
	local text = string.format("%d camps connus · %d de ton niveau sur ce continent", n, #list)
	if best then
		local names = ns.Farm.MobNames(best.camp, 2)
		text = text .. string.format(" · le meilleur : %s (~%s XP/h, à %s)", table.concat(names, ", "), ns.Farm.Thousands(best.hour),
			Secs(best.walk))
	end
	return #list > 0 and OK or WATCH, text
end)

Check("DungeonJournal", function()
	local line = tostring(ns.DJ.ReportLine() or "?")
	return ns.DJ.NS() and OK or WATCH, line
end)

Check("Métiers (minage, forge)", function()
	local mining, forge = ns.Montee.Skill(186), ns.Montee.Skill(164)
	if not (mining or forge) then
		return WATCH, "aucun métier lu (ouvre une fois ta fenêtre des métiers si tu en as)"
	end
	local parts = {}
	if mining then
		local points = #ns.Montee.OrePoints(ns.Montee.ORES[1])
		parts[#parts + 1] = string.format("minage %d/%d (%d emplacements de cuivre connus)", mining.rank or 0, mining.max or 0, points)
	end
	if forge then
		local recipes = ns.Montee.ForgeRecipes()
		parts[#parts + 1] = string.format("forge %d/%d (%d recette(s) qui font monter)", forge.rank or 0, forge.max or 0,
			recipes and #recipes or 0)
	end
	return OK, table.concat(parts, " · ")
end)

Check("Soirée", function()
	local s = ns.SoireeActive and ns.SoireeActive()
	if not s then
		return OK, "pas de soirée en cours (/iti soiree 1h30 pour en lancer une)"
	end
	local so = ns.plan and ns.plan.soiree
	return so and OK or WATCH, string.format("en cours jusqu'à %s%s", date("%H:%M", s.fin),
		so and string.format(" · %d quête(s) ce soir · fin à l'étape %s", so.chosen or 0, tostring(so.innStep or "?")) or " · pas encore appliquée au trajet")
end)

Check("Mise à jour automatique", function()
	local info = ns.InstallerInfo()
	if not info then
		return WATCH, "installé à la main : pas de mise à jour automatique"
	end
	local text = ns.InstallerText()
	if info.version < ns.INSTALLER_WANTED or not info.auto then
		return WATCH, text
	end
	return OK, text
end)

Check("Erreurs enregistrées", function()
	local list = ns.char and ns.char.errors or {}
	if #list == 0 then
		return OK, "aucune"
	end
	local last = list[#list]
	-- Plus de 7 jours sans nouvelle erreur : de l'histoire ancienne (corrigée depuis), pas une alerte.
	local cutoff = date("%Y-%m-%d %H:%M:%S", time() - 7 * 86400)
	local recent = tostring(last.time) >= cutoff
	return recent and WATCH or OK, string.format("%d%s (dernière %s%s : %s)", #list, recent and "" or " anciennes",
		tostring(last.time), last.version and (", version " .. tostring(last.version)) or "", tostring(last.text):sub(1, 160))
end)

-- Lance tous les contrôles : rend le texte du compte rendu, et les nombres ok / à surveiller / en panne.
function Controle.Run()
	local lines, counts = {}, { ok = 0, attention = 0, panne = 0 }
	for _, c in ipairs(CHECKS) do
		local ok, status, text = pcall(c.fn)
		if not ok then
			status, text = BROKEN, "erreur Lua : " .. tostring(status):sub(1, 200)
		end
		status = LABEL[status] and status or WATCH
		counts[status] = counts[status] + 1
		lines[#lines + 1] = string.format("%s %s : %s", LABEL[status], c.name, tostring(text or ""))
	end
	local head = string.format("=== Contrôle en jeu Itinéraire %s · %s ===", tostring(ns.AddonVersion and ns.AddonVersion("Itineraire") or "?"),
		date("%Y-%m-%d %H:%M:%S"))
	local summary = string.format("%d vérifications : %d OK · %d à surveiller · %d en panne", #CHECKS, counts.ok,
		counts.attention, counts.panne)
	table.insert(lines, 1, summary)
	table.insert(lines, 1, head)
	local okR, report = pcall(ns.ReportText)
	lines[#lines + 1] = ""
	lines[#lines + 1] = okR and report or ("(rapport impossible : " .. tostring(report) .. ")")
	return table.concat(lines, "\n"), counts, summary
end

-------------------------------------------------------------------------------
-- Contrôle automatique : à chaque session (après le démarrage) et à la déconnexion, sans rien afficher. Gardé dans
-- la sauvegarde du personnage : ItineraireCharDB.controle (le dernier compte rendu complet) et .controles (les 10
-- derniers en bref : compteurs et lignes à surveiller ou en panne). Le tchat ne prévient que pour une NOUVELLE panne.
-------------------------------------------------------------------------------
local AUTO_KEEP = 10

local function CheckName(line)
	return line:match("^%[[^%]]+%] (.-) : ") or line
end

function Controle.Auto(moment)
	if not ns.char or (ns.db and ns.db.autoControle == false) then
		return nil
	end
	local started = debugprofilestop and debugprofilestop() or 0
	local ok, report, counts = pcall(Controle.Run)
	if not ok or type(report) ~= "string" or type(counts) ~= "table" then
		if ns.OnError then
			ns.OnError("contrôle automatique : " .. tostring(report))
		end
		return nil
	end
	local problems = {}
	for line in report:gmatch("[^\n]+") do
		if line:find("^%[À SURVEILLER%]") or line:find("^%[EN PANNE%]") then
			problems[#problems + 1] = line:sub(1, 300)
		end
	end
	local list = type(ns.char.controles) == "table" and ns.char.controles or {}
	local before = {}
	local prev = list[#list]
	for _, line in ipairs(prev and type(prev.problems) == "table" and prev.problems or {}) do
		if line:find("^%[EN PANNE%]") then
			before[CheckName(line)] = true
		end
	end
	local fresh = {}
	for _, line in ipairs(problems) do
		local name = CheckName(line)
		if line:find("^%[EN PANNE%]") and not before[name] then
			fresh[#fresh + 1] = name
		end
	end
	local entry = {
		at = date("%Y-%m-%d %H:%M:%S"), moment = moment,
		version = ns.AddonVersion and ns.AddonVersion("Itineraire") or nil,
		ok = counts.ok, attention = counts.attention, panne = counts.panne, problems = problems,
		ms = debugprofilestop and math.floor(debugprofilestop() - started) or nil,
	}
	list[#list + 1] = entry
	while #list > AUTO_KEEP do
		table.remove(list, 1)
	end
	ns.char.controles = list
	ns.char.controle = { at = entry.at, moment = moment, report = report:sub(1, 40000) }
	if #fresh > 0 and moment ~= "déconnexion" then
		ns.Print("|cffff5555contrôle automatique : en panne|r : " .. table.concat(fresh, ", ") .. " (/iti controle pour le détail).")
	end
	return entry
end

function Controle.Show()
	local text, counts, summary = Controle.Run()
	ns.Print("contrôle en jeu : " .. summary .. (counts.panne + counts.attention > 0 and " (détail dans la fenêtre)" or "."))
	ns.UI.ShowCopyBox("Contrôle en jeu", "Tout a été vérifié dans ton jeu. Ctrl+C pour copier (déjà sélectionné), puis colle-le dans ton message.", text)
	return text, counts
end

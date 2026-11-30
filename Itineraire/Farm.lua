-- Itinéraire : où farmer (/iti farm), pour l'XP ou pour l'or, et le coin de farm du trajet quand plus aucune quête ne
-- se fait maintenant (niveau à atteindre, groupe à trouver…). Le trajet n'écarte jamais rien : le farm comble le vide.
-- Camps de monstres repris de Forever Routes (Donnees/Camps.lua, GPL-3.0-or-later) ; classement adapté de son
-- Core/Grind.lua et Core/Prices.lua : un camp est jugé sur ce qu'il rend en 30 min, trajet compris, et ne rend pas plus
-- vite que ses monstres ne réapparaissent. XP par monstre : formule du jeu classique ; vitesse : ton rythme mesuré.
local _, ns = ...
local Farm = {}
ns.Farm = Farm

local WINDOW = 1800 -- secondes sur lesquelles un camp est jugé (le trajet pour y aller compris)
local DEFAULT_RESPAWN = 300 -- réapparition d'un monstre sans donnée (s)
local KILL_SECONDS = 24 -- sans mesure : un monstre toutes les 24 s (seul, repos compris)
local GOLD_SPEEDUP = 1.2 -- farm d'or : des monstres un peu plus bas que toi, qui tombent plus vite
local GOLD_LEVELS_BELOW = 12 -- … mais pas trop bas (ils ne valent plus rien)
local STEADY_CHANCE = 1 -- % : un butin plus rare compte au prix marchand (pas à celui de l'hôtel des ventes)
local AH_CUT = 0.95 -- l'hôtel des ventes garde 5 %
local WORK_MIN, WORK_MAX = 300, 1800 -- durée affichée d'une étape de farm (jusqu'au niveau suivant, bornée)
local KEEP = 1.2 -- le coin déjà au trajet reste tant qu'il vaut au moins 1/1,2 du meilleur (pas de va-et-vient)
local SHOW = 3 -- coins listés par /iti farm
local NAMES = 4 -- monstres nommés (et visés par le bouton « Cibler ») au plus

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

local function Num(v)
	if type(v) ~= "number" or (issecretvalue and issecretvalue(v)) then
		return nil
	end
	return v
end

local function Data()
	local e = ns.ext and ns.ext.CAMPS
	return type(e) == "table" and type(e.camps) == "table" and e or nil
end

-- Nombre de camps connus (0 si les données manquent).
function Farm.Count()
	local d = Data()
	return d and #d.camps or 0
end

-------------------------------------------------------------------------------
-- XP d'un monstre (jeu classique)
-------------------------------------------------------------------------------
-- Niveau de monstre gris pour toi (plus aucune XP).
function Farm.GrayLevel(level)
	if level <= 5 then
		return 0
	elseif level <= 39 then
		return level - math.floor(level / 10) - 5
	elseif level <= 59 then
		return level - math.floor(level / 5) - 1
	end
	return level - 9
end

local function ZeroDiff(level)
	local steps = { { 7, 5 }, { 9, 6 }, { 11, 7 }, { 15, 8 }, { 19, 9 }, { 29, 11 }, { 39, 12 }, { 44, 13 }, { 49, 14 },
		{ 54, 15 }, { 59, 16 } }
	for _, s in ipairs(steps) do
		if level <= s[1] then
			return s[2]
		end
	end
	return 17
end

-- XP d'un monstre (non élite, sans repos) de niveau `mob` pour un personnage de niveau `level`.
function Farm.KillXP(level, mob)
	local base = level * 5 + 45
	if mob >= level then
		return base * (1 + 0.05 * math.min(mob - level, 4))
	end
	if mob <= Farm.GrayLevel(level) then
		return 0
	end
	return base * (1 - (level - mob) / ZeroDiff(level))
end

-------------------------------------------------------------------------------
-- Rendement d'un camp
-------------------------------------------------------------------------------
-- Les monstres du camp : { { id, n } } (n = apparitions), les plus nombreux d'abord.
local function Mix(camp)
	local out, ids = {}, type(camp.ids) == "table" and camp.ids or {}
	for i = 1, #ids - 1, 2 do
		if type(ids[i]) == "number" and type(ids[i + 1]) == "number" then
			out[#out + 1] = { id = ids[i], n = ids[i + 1] }
		end
	end
	table.sort(out, function(a, b)
		return a.n > b.n
	end)
	return out
end

-- Monstres par minute que le camp tient (au rythme de leurs réapparitions), au plus `perMin` (ta vitesse).
function Farm.KillRate(camp, perMin)
	local mobs = (Data() or {}).farmMobs or {}
	local total, respawn = 0, 0
	for _, m in ipairs(Mix(camp)) do
		total = total + m.n
		respawn = respawn + m.n * ((type(mobs[m.id]) == "table" and Num(mobs[m.id].r)) or DEFAULT_RESPAWN)
	end
	if total == 0 then
		return math.min(perMin, (camp.n or 0) / (DEFAULT_RESPAWN / 60))
	end
	return math.min(perMin, (camp.n or total) / (respawn / total / 60))
end

function Farm.XPPerHour(camp, level, perMin)
	local xp = (Farm.KillXP(level, camp.lo or level) + Farm.KillXP(level, camp.hi or level)) / 2
	return Farm.KillRate(camp, perMin) * 60 * xp
end

-- Prix d'un objet pour toi : hôtel des ventes (Auctionator, s'il est installé, moins 5 %) s'il paie mieux, sinon marchand.
local function Auction(itemID)
	local api = rawget(_G, "Auctionator") and Auctionator.API and Auctionator.API.v1
	if not (api and api.GetAuctionPriceByItemID) then
		return nil
	end
	return Num(Call(api.GetAuctionPriceByItemID, "Itineraire", itemID))
end

function Farm.ItemPrice(itemID)
	local items = (Data() or {}).farmItems or {}
	local info = type(items[itemID]) == "table" and items[itemID] or nil
	local vendor = info and Num(info.v) or 0
	local ah = Auction(itemID)
	if ah and ah * AH_CUT > vendor then
		return math.floor(ah * AH_CUT), "auction"
	end
	return vendor, "vendor"
end

-- Ce que vaut un monstre du camp en moyenne (cuivre) : pièces + butins (chance × nombre × prix) ; les meilleurs butins.
function Farm.WorthPerKill(camp)
	local d = Data() or {}
	local mobs, items = d.farmMobs or {}, d.farmItems or {}
	local total, worth, byItem, auction = 0, 0, {}, false
	for _, m in ipairs(Mix(camp)) do
		local info = type(mobs[m.id]) == "table" and mobs[m.id] or nil
		if info then
			total = total + m.n
			local each = Num(info.g) or 0
			local drops = type(info.d) == "table" and info.d or {}
			for i = 1, #drops - 2, 3 do
				local item, chance, count = drops[i], Num(drops[i + 1]) or 0, Num(drops[i + 2]) or 1
				local entry = type(items[item]) == "table" and items[item] or nil
				local price, source
				if chance >= STEADY_CHANCE and not (entry and entry.r) then
					price, source = Farm.ItemPrice(item)
				else
					price, source = entry and Num(entry.v) or 0, "vendor"
				end
				auction = auction or source == "auction"
				local value = chance / 100 * count * price
				each = each + value
				byItem[item] = (byItem[item] or 0) + value * m.n
			end
			worth = worth + each * m.n
		end
	end
	if total == 0 then
		return 0, {}, false
	end
	local best = {}
	for item, value in pairs(byItem) do
		best[#best + 1] = { item = item, value = value / total }
	end
	table.sort(best, function(a, b)
		return a.value > b.value
	end)
	return worth / total, best, auction
end

function Farm.GoldPerHour(camp, perMin)
	local worth, best, auction = Farm.WorthPerKill(camp)
	return Farm.KillRate(camp, perMin * GOLD_SPEEDUP) * 60 * worth, best, auction
end

-------------------------------------------------------------------------------
-- Noms (langue du jeu) et position
-------------------------------------------------------------------------------
-- Noms des monstres du camp, les plus nombreux d'abord (base de quêtes du jeu, sinon les noms anglais du camp).
function Farm.MobNames(camp, max)
	local names, seen = {}, {}
	local function Add(name)
		if type(name) == "string" and name ~= "" and not seen[name] and #names < (max or NAMES) then
			seen[name] = true
			names[#names + 1] = name
		end
	end
	for _, m in ipairs(Mix(camp)) do
		local npc = ns.Data and ns.Data.Npc and ns.Data.Npc(m.id)
		Add(type(npc) == "table" and npc.name or nil)
	end
	if #names == 0 then
		for _, name in ipairs(type(camp.mobs) == "table" and camp.mobs or {}) do
			Add(name)
		end
	end
	return names
end

-- Le camp est-il fait de monstres amicaux pour toi ? (son monstre le plus nombreux)
local function Friendly(camp)
	local first = Mix(camp)[1]
	local npc = first and ns.Data and ns.Data.Npc and ns.Data.Npc(first.id)
	local side = type(npc) == "table" and npc.friendlyToFaction or nil
	if side == "AH" then
		return true
	end
	local faction = Call(UnitFactionGroup, "player")
	return (side == "H" and faction == "Horde") or (side == "A" and faction == "Alliance") or false
end

local points = {}
local function PointOf(i, c)
	local p = points[i]
	if p == nil then
		local x, y = (Num(c.x) or 0) / 100, (Num(c.y) or 0) / 100
		local wx, wy, inst = ns.Geo.World(c.m, x, y)
		p = wx and { map = c.m, x = x, y = y, wx = wx, wy = wy, inst = inst } or false
		points[i] = p
	end
	return p or nil
end

local function KeyOf(mode, c)
	return (mode == "or" and "or:" or "farm:") .. tostring(c.m) .. ":" .. tostring(c.x) .. ":" .. tostring(c.y)
end

-- Secondes par monstre : ton rythme mesuré (objectifs « tuer »), sinon 24 s ; borné.
local function KillSeconds(opts)
	local rates = opts and opts.rates or (ns.Rates and ns.Rates()) or {}
	local v = Num(rates.monster) or KILL_SECONDS
	return math.max(12, math.min(90, v))
end

-- Coins de farm classés (le meilleur d'abord) : { camp, point, walk, hour, score, best, auction, key }.
-- `mode` = « xp » (ton niveau ou un au-dessus) ou « or » (ton niveau ou en dessous, jusqu'à 12 niveaux).
function Farm.Rank(mode, plan, opts, yield)
	local d = Data()
	if not d then
		return {}
	end
	plan = plan or {}
	local level = plan.level or Num(Call(UnitLevel, "player")) or 1
	local player = plan.player or ns.Geo.Player()
	if not (player and player.wx) then
		return {}
	end
	local speed = ns.Geo.Speed()
	local perMin = 60 / KillSeconds(opts)
	local out = {}
	for i, c in ipairs(d.camps) do
		if yield and i % 40 == 0 then
			yield()
		end
		local lo, hi = Num(c.lo), Num(c.hi)
		local fits = lo and hi and (mode == "or" and (hi <= level + 1 and lo >= level - GOLD_LEVELS_BELOW)
			or (mode ~= "or" and lo <= level + 1 and hi >= level))
		if fits and type(c.m) == "number" and not ns.Data.ZoneDanger(c.m, level) then
			local p = PointOf(i, c)
			local walk = p and p.inst == player.inst and ns.Geo.Walk(player, p, speed)
			if walk then
				local hour, best, auction
				if mode == "or" then
					hour, best, auction = Farm.GoldPerHour(c, perMin)
				else
					hour = Farm.XPPerHour(c, level, perMin)
				end
				local score = math.max(0, WINDOW - walk) / 3600 * hour
				if score > 0 and not Friendly(c) then
					out[#out + 1] = { camp = c, point = p, walk = walk, hour = hour, score = score, best = best,
						auction = auction, key = KeyOf(mode, c) }
				end
			end
		end
	end
	table.sort(out, function(a, b)
		if a.score ~= b.score then
			return a.score > b.score
		end
		return a.key < b.key
	end)
	return out
end

-------------------------------------------------------------------------------
-- Étape du trajet
-------------------------------------------------------------------------------
local function Thousands(n)
	local s = tostring(math.floor((n or 0) / 100 + 0.5) * 100)
	return (s:reverse():gsub("(%d%d%d)", "%1 "):reverse():gsub("^%s+", ""))
end
Farm.Thousands = Thousands

local function Money(copper)
	local ok, text = pcall(function()
		return ns.Gear.Money(copper)
	end)
	if ok and type(text) == "string" then
		return text
	end
	copper = math.floor(copper or 0)
	return string.format("%d po %d pa", math.floor(copper / 10000), math.floor(copper / 100) % 100)
end
Farm.Money = Money

local function ItemName(id)
	local name = Call((C_Item and C_Item.GetItemNameByID) or rawget(_G, "GetItemInfo"), id)
	if type(name) == "string" and name ~= "" then
		return name
	end
	local field = ns.Data and ns.Data.ItemField and Call(ns.Data.ItemField, id, "name")
	if type(field) == "string" and field ~= "" then
		return field
	end
	local items = (Data() or {}).farmItems or {}
	return type(items[id]) == "table" and items[id].n or ("objet " .. tostring(id))
end

-- Les meilleurs butins d'un camp (noms), pour le farm d'or.
function Farm.BestDrops(entry, n)
	local names = {}
	for k = 1, math.min(n or 2, #(entry.best or {})) do
		names[#names + 1] = ItemName(entry.best[k].item)
	end
	return #names > 0 and table.concat(names, ", ") or "pièces"
end

local function Rested()
	local xp = Num(Call(rawget(_G, "GetXPExhaustion")))
	return xp and xp > 0
end

-- L'étape « farm » (besoin pour Planner : kind, key, point, tier, work, title, why…) d'un coin classé.
function Farm.MakeNeed(entry, mode, plan, picked)
	local c = entry.camp
	local level = plan and plan.level or Num(Call(UnitLevel, "player")) or 1
	local names = Farm.MobNames(c)
	local xpMax, xpNow = Num(Call(UnitXPMax, "player")), Num(Call(UnitXP, "player"))
	local missing = xpMax and xpNow and (xpMax - xpNow) or nil
	local work = WORK_MAX / 2
	if mode ~= "or" and entry.hour > 0 and missing and missing > 0 then
		work = math.max(WORK_MIN, math.min(WORK_MAX, missing / entry.hour * 3600))
	end
	local why = {}
	if picked then
		why[#why + 1] = "Tu as choisi ce coin (/iti farm) : il reste en tête du trajet jusqu'à « /iti farm stop » (ou Clic droit > Passer l'étape)."
	else
		why[#why + 1] = "Plus aucune quête faisable maintenant (niveau, groupe…) : farme ici en attendant que tes prochaines quêtes s'ouvrent. Rien n'est écarté : elles reviennent en tête dès qu'elles se font."
	end
	if mode == "or" then
		why[#why + 1] = string.format("~%s de l'heure (%s). Le mieux ici : %s.", Money(entry.hour),
			entry.auction and "prix de l'hôtel des ventes d'Auctionator" or "prix des marchands ; Auctionator ajoute ceux de l'hôtel des ventes",
			Farm.BestDrops(entry, 2))
	else
		why[#why + 1] = string.format("~%s XP de l'heure à ton rythme (%d monstres de niveau %d à %d)%s.", Thousands(entry.hour),
			c.n or 0, c.lo or level, c.hi or level, Rested() and " ; ton repos double l'XP des monstres tant qu'il dure" or "")
		if missing and missing > 0 and entry.hour > 0 then
			why[#why + 1] = string.format("Niveau %d dans ~%d min ici.", level + 1, math.floor(missing / entry.hour * 60 + 0.5))
		end
	end
	why[#why + 1] = "Bouton « Cibler » : un clic vise le plus proche de ces monstres."
	if not picked then
		why[#why + 1] = "Pas envie ? Clic droit > Passer l'étape (réglage : /iti reglages > Trajet)."
	end
	local P = ns.Planner or {}
	local now = P.TIER_NOW or 0
	return {
		kind = "farm", mode = mode == "or" and "or" or "xp", key = entry.key, point = entry.point,
		tier = picked and (now - 0.5) or now, work = work, radius = 60,
		title = (mode == "or" and "Farm d'or : " or "Farmer : ") .. table.concat(names, ", ")
			.. string.format(" (niv %d-%d)", c.lo or level, c.hi or level),
		label = mode == "or" and "Farm d'or" or "Farm", mobs = names, hour = entry.hour, why = why,
	}
end

-- Le coin de farm du trajet, ou nil. Sans choix du joueur (`opts.farmPick`), seulement si aucune étape (hors arrêts de
-- service) ne se fait maintenant : toutes attendent un niveau, un groupe… Le coin déjà au trajet reste s'il vaut encore
-- à peu près le meilleur.
function Farm.Need(opts, plan, stops, order, yield)
	opts = opts or {}
	local pick = type(opts.farmPick) == "table" and opts.farmPick or nil
	if not pick then
		for _, s in ipairs(stops or {}) do
			if s.kind ~= "service" and (s.tier or 1) < 1 then
				return nil
			end
		end
	end
	local mode = pick and pick.mode == "or" and "or" or "xp"
	local list = Farm.Rank(mode, plan, opts, yield)
	local entry
	if pick and pick.key then
		for _, e in ipairs(list) do
			if e.key == pick.key then
				entry = e
				break
			end
		end
	end
	if not entry then
		entry = list[1]
		local prev = opts.prevFarm
		if entry and prev then
			for _, e in ipairs(list) do
				if e.key == prev and e.score * KEEP >= entry.score then
					entry = e
					break
				end
			end
		end
	end
	return entry and Farm.MakeNeed(entry, mode, plan, pick) or nil
end

-------------------------------------------------------------------------------
-- /iti farm
-------------------------------------------------------------------------------
-- Les meilleurs coins, en texte (une ligne par coin).
function Farm.Lines(mode, list)
	list = list or Farm.Rank(mode)
	local lines = {}
	for k = 1, math.min(SHOW, #list) do
		local e = list[k]
		local c = e.camp
		local zone = ns.Geo.ZoneName(ns.Geo.Zone(c.m) or c.m)
		local gain = mode == "or" and (Money(e.hour) .. " de l'heure (" .. Farm.BestDrops(e, 2) .. ")")
			or ("~" .. Thousands(e.hour) .. " XP de l'heure")
		lines[#lines + 1] = string.format("%d. %s (niv %d-%d) · %s · %s · à %d min", k, table.concat(Farm.MobNames(c, 2), ", "),
			c.lo or 0, c.hi or 0, zone ~= "" and zone or "?", gain, math.floor((e.walk or 0) / 60 + 0.5))
	end
	return lines, list
end

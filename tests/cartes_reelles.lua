-- Tests sur les VRAIES cartes du jeu (géométrie du monde réelle, Royaumes de l'Est compris) au lieu des quelques
-- cartes inventées du faux WoW. Source, dans l'ordre :
--   1. tests/cartes.lua : relevé fait en jeu par Itinéraire (Geo.RecordMaps, outils/cartes.py) : exact, toutes cartes ;
--   2. sinon Shortest Path Forever installé (SPDIR) : Data/Zones.lua, rectangle de chaque zone en mètres du monde
--      (lu sur place, rien n'est copié) : les zones et les capitales, sans sous-cartes.
-- VraiesCartes() remplace les fonctions de cartes du faux WoW et rend la source utilisée, ou nil (rien de disponible).
local CONTINENT = { [0] = 1415, [1] = 1414 }

local function FromShortestPath(dir)
	if not dir then
		return nil
	end
	local chunk = loadfile(dir .. "/Data/Zones.lua")
	if not chunk then
		return nil
	end
	local spns = {}
	local ok = pcall(chunk, "ShortestPathForever", spns)
	if not (ok and type(spns.Zones) == "table") then
		return nil
	end
	local maps = {
		[1414] = { n = "Kalimdor", t = 2, p = 947 },
		[1415] = { n = "Royaumes de l'Est", t = 2, p = 947 },
	}
	for id, z in pairs(spns.Zones) do
		if type(z) == "table" and z.minX and z.maxX and z.minY and z.maxY then
			maps[id] = {
				n = spns.ZoneNames and spns.ZoneNames[id] or ("Carte " .. id), t = 3, p = CONTINENT[z.map], i = z.map,
				-- coin nord-ouest (0,0), nord-est (1,0), sud-est (1,1) : x du monde vers le nord, y vers l'ouest
				a = { z.maxX, z.maxY }, c = { z.maxX, z.minY }, b = { z.minX, z.minY }, lo = z.low, hi = z.high,
			}
		end
	end
	return maps
end

local function Vector(x, y)
	return { x = x, y = y, GetXY = function(self) return self.x, self.y end }
end

-- Coordonnées du monde d'un point de carte : coin (0,0) + x × (coin (1,0) - coin (0,0)) + y × (coin (1,1) - coin (1,0)).
local function ToWorld(e, x, y)
	local ax, ay = e.a[1], e.a[2]
	local ux, uy = e.c[1] - ax, e.c[2] - ay
	local vx, vy = e.b[1] - e.c[1], e.b[2] - e.c[2]
	return ax + x * ux + y * vx, ay + x * uy + y * vy
end

local function FromWorld(e, X, Y)
	local ax, ay = e.a[1], e.a[2]
	local ux, uy = e.c[1] - ax, e.c[2] - ay
	local vx, vy = e.b[1] - e.c[1], e.b[2] - e.c[2]
	local det = ux * vy - uy * vx
	if det == 0 then
		return nil
	end
	local dx, dy = X - ax, Y - ay
	return (dx * vy - dy * vx) / det, (ux * dy - uy * dx) / det
end

function VraiesCartes()
	local maps, source = nil, nil
	if type(CARTES) ~= "table" then
		pcall(dofile, TESTS .. "/cartes.lua")
	end
	if type(CARTES) == "table" and next(CARTES) then
		maps, source = CARTES, "relevé en jeu (" .. tostring(CARTES_BUILD) .. ")"
	else
		maps = FromShortestPath(SPDIR)
		source = maps and "zones de Shortest Path (rectangles)" or nil
	end
	if not maps then
		return nil
	end
	CreateVector2D = Vector
	C_Map.GetMapInfo = function(id)
		local e = maps[id]
		return e and { mapID = id, name = e.n, mapType = e.t, parentMapID = e.p or 0 } or nil
	end
	C_Map.GetWorldPosFromMapPos = function(id, v)
		local e = maps[id]
		if not (e and e.a and e.c and e.b and v) then
			return nil
		end
		local x, y = v:GetXY()
		local X, Y = ToWorld(e, x, y)
		return e.i, Vector(X, Y)
	end
	C_Map.GetMapPosFromWorldPos = function(inst, v)
		local X, Y = v:GetXY()
		for id, e in pairs(maps) do
			if e.t == 3 and e.i == inst and e.a then
				local x, y = FromWorld(e, X, Y)
				if x and x >= 0 and x <= 1 and y >= 0 and y <= 1 then
					return id, Vector(x, y)
				end
			end
		end
		return nil
	end
	C_Map.GetMapLevels = function(id)
		local e = maps[id]
		return e and e.lo, e and e.hi
	end
	C_Map.GetBestMapForUnit = function()
		return PLAYER.map
	end
	C_Map.GetPlayerMapPosition = function()
		return Vector(PLAYER.x, PLAYER.y)
	end
	CARTES_SOURCE = source
	return source
end

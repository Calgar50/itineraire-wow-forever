-- Itinéraire : bouton « Cibler » (raccourci possible : Échap > Options > Raccourcis > Itinéraire). Un clic vise le plus
-- proche des monstres de l'étape en cours (objectif « tuer » ou objet qu'ils font tomber, ou coin de farm) et lui met un
-- crâne ; à une étape « Prendre », « Rendre » ou chez un PNJ de service, quand tu es tout près, il vise ce PNJ et lui met
-- un triangle vert. Les addons ne peuvent viser que sur un clic, par un bouton sécurisé : comme le bouton d'objet, il
-- n'est changé que hors combat, et c'est toujours toi qui cliques. Idée et macro reprises de Forever Routes
-- (UI/TargetButton.lua, GPL-3.0-or-later).
local _, ns = ...
local Cible = {}
ns.Cible = Cible

local SIZE = 34
local NEAR = 100 -- mètres : le PNJ à qui parler (plus loin, la flèche t'y mène)
local MAX_NAMES = 4
local MARK = { kill = 8, talk = 4 } -- crâne, triangle vert
local ICON = "Interface\\Icons\\Ability_Hunter_SniperShot"
local MARK_ICON = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_%d"
local KILL_TYPES = { monster = true, item = true, killcredit = true }

local button, pending, lastMacro, ticker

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

local function Cfg()
	local P = ns.Pilote
	local ok, cfg = pcall(function()
		return P.Config()
	end)
	return ok and type(cfg) == "table" and cfg or {}
end

local function InCombat()
	return InCombatLockdown and InCombatLockdown() and true or false
end

-- Un nom sûr dans une macro : une seule ligne, sans caractère de contrôle, pas trop long.
function Cible.Clean(name)
	if type(name) ~= "string" then
		return nil
	end
	name = name:gsub("%c", " "):gsub("^%s+", ""):gsub("%s+$", "")
	if name == "" or #name > 80 or name:find("^/") then
		return nil
	end
	return name
end

-- La macro du bouton : vider la cible, viser le plus proche vivant de chaque nom (dans l'ordre), puis le marquer.
function Cible.Macro(names, mark)
	local lines = { "/cleartarget" }
	for _, name in ipairs(names) do
		lines[#lines + 1] = "/targetexact [noexists] " .. name
		lines[#lines + 1] = "/cleartarget [dead]"
	end
	if mark then
		-- (rien trouvé : on s'arrête, plutôt que de marquer… rien)
		lines[#lines + 1] = "/stopmacro [noexists]"
		lines[#lines + 1] = "/tm " .. mark
	end
	return table.concat(lines, "\n")
end

-- Ce que le bouton vise pour l'étape en cours : { kind = « kill » | « talk », names, label } ou nil.
function Cible.What()
	local plan = ns.plan
	local s = plan and plan.order and plan.order[1]
	if not s or (ns.session and ns.session.paused) then
		return nil
	end
	local service = s.kind == "service" and s.service or nil
	if (s.kind == "turnin" or s.kind == "pickup" or (service and service.kind ~= "farm")) and s.npcName then
		local name = Cible.Clean(s.npcName)
		local d = ns.Geo.Yards(ns.Geo.Player(), s)
		if name and d and d <= NEAR then
			return { kind = "talk", names = { name }, label = name }
		end
		return nil
	end
	local names, seen = {}, {}
	local function Add(n)
		n = Cible.Clean(n)
		if n and not seen[n] and #names < MAX_NAMES then
			seen[n] = true
			names[#names + 1] = n
		end
	end
	if service and service.kind == "farm" then
		for _, n in ipairs(service.mobs or {}) do
			Add(n)
		end
	else
		for _, t in ipairs(s.tasks or {}) do
			local kind = t.objective and t.objective.type
			if KILL_TYPES[kind or ""] and not (t.objective and t.objective.finished) then
				for _, n in ipairs(t.mobs or {}) do
					Add(n)
				end
			end
		end
	end
	if #names == 0 then
		return nil
	end
	return { kind = "kill", names = names, label = table.concat(names, ", ") }
end

local function HotkeyText()
	local key = GetBindingKey and Call(GetBindingKey, "CLICK ItineraireTargetButton:LeftButton")
	if type(key) ~= "string" then
		return ""
	end
	return (key:gsub("SHIFT%-", "s-"):gsub("CTRL%-", "c-"):gsub("ALT%-", "a-"))
end

-- Remet le bouton à jour (hors combat seulement : en combat, ce sera à la sortie).
function Cible.Update()
	if not button then
		return
	end
	if InCombat() then
		pending = true
		return
	end
	pending = false
	local cfg = Cfg()
	local what = cfg.targetButton ~= false and Cible.What() or nil
	if what then
		local mark = cfg.targetMark ~= false and MARK[what.kind] or nil
		local macro = Cible.Macro(what.names, mark)
		if macro ~= lastMacro then
			button:SetAttribute("type", "macro")
			button:SetAttribute("macrotext", macro)
			lastMacro = macro
		end
		button.what = what
		button.icon:SetTexture(mark and MARK_ICON:format(mark) or ICON)
		button.hotkey:SetText(HotkeyText())
		if not button:IsShown() then
			button:Show()
		end
	else
		button.what = nil
		if lastMacro then
			button:SetAttribute("type", nil)
			button:SetAttribute("macrotext", nil)
			lastMacro = nil
		end
		if button:IsShown() then
			button:Hide()
		end
	end
end

local function SavePosition()
	local point, _, rel, x, y = button:GetPoint()
	if ns.db and ns.db.ui then
		ns.db.ui.targetButtonPos = { point, rel, x, y }
	end
end

function Cible.ResetPosition()
	if button and not InCombat() then
		if ns.db and ns.db.ui then
			ns.db.ui.targetButtonPos = nil
		end
		button:ClearAllPoints()
		button:SetPoint("TOP", UIParent, "TOP", -240, -154)
	end
end

function Cible.Create()
	if button then
		return button
	end
	button = CreateFrame("Button", "ItineraireTargetButton", UIParent, "SecureActionButtonTemplate")
	button:SetSize(SIZE, SIZE)
	button:RegisterForClicks("AnyUp", "AnyDown")
	button:SetMovable(true)
	button:RegisterForDrag("LeftButton")
	button:SetClampedToScreen(true)
	button.icon = button:CreateTexture(nil, "ARTWORK")
	button.icon:SetAllPoints()
	button.icon:SetTexture(ICON)
	button.hotkey = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmallGray")
	button.hotkey:SetPoint("TOPLEFT", 2, -2)
	if ns.UI and ns.UI.Skin then
		pcall(ns.UI.Skin.Border, button, 0, 0, 0, 1)
	end
	button:SetScript("OnDragStart", function(self)
		if IsShiftKeyDown() and not InCombat() then
			self:StartMoving()
		end
	end)
	button:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		SavePosition()
	end)
	button:SetScript("OnEnter", function(self)
		local what = self.what
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText("Cibler : " .. tostring(what and what.label or "?"), 1, 0.82, 0.3)
		if what and what.kind == "talk" then
			GameTooltip:AddLine("Clic (tu es tout près) : le jeu vise ce PNJ" .. (Cfg().targetMark ~= false and " et lui met un triangle vert." or "."),
				1, 1, 1, true)
		else
			GameTooltip:AddLine("Clic : le jeu vise le plus proche" .. (Cfg().targetMark ~= false and " et lui met un crâne." or "."), 1, 1, 1, true)
		end
		GameTooltip:AddLine("Raccourci : Échap > Options > Raccourcis > Itinéraire. MAJ + glisser : déplacer. /iti cible : masquer.",
			0.6, 0.8, 1, true)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	local pos = ns.db and ns.db.ui and ns.db.ui.targetButtonPos
	if type(pos) == "table" and type(pos[3]) == "number" and type(pos[4]) == "number" then
		button:SetPoint(pos[1] or "CENTER", UIParent, pos[2] or "CENTER", pos[3], pos[4])
	else
		button:SetPoint("TOP", UIParent, "TOP", -240, -154)
	end
	button:Hide()
	return button
end

-- Au démarrage : le bouton, puis un coup d'œil chaque seconde (le PNJ de l'étape : es-tu assez près ?).
function Cible.Init()
	Cible.Create()
	Cible.Update()
	if not ticker and C_Timer and C_Timer.NewTicker then
		ticker = C_Timer.NewTicker(1, function()
			if not InCombat() then
				local ok, err = pcall(Cible.Update)
				if not ok and ns.OnError then
					ns.OnError("bouton Cibler : " .. tostring(err))
				end
			end
		end)
	end
end

function Cible.ReportLine()
	local cfg = Cfg()
	local what = button and button.what
	return "Bouton Cibler : " .. (cfg.targetButton == false and "masqué" or "actif") .. (cfg.targetMark == false and " (sans marques)" or "")
		.. (what and (" · vise " .. what.kind .. " : " .. what.label) or " · rien à viser")
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("UPDATE_BINDINGS")
events:SetScript("OnEvent", function(_, event)
	if not ns.ready then
		return
	end
	if event == "UPDATE_BINDINGS" or pending then
		pcall(Cible.Update)
	end
end)

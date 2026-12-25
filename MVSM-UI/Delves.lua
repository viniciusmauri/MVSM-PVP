-- Painel de Delves: chaves do baú, linha do Great Vault e as Bountiful que ainda faltam hoje, com um clique
-- para marcar o caminho. Tudo vem do próprio jogo e só é lido com o painel aberto.
local _, ns = ...

local M = {}
ns.modules.delves = M

local SHARDS = 3310 -- Coffer Key Shards
local BOUNTIFUL = "delves-bountiful" -- ícone que o mapa do jogo usa enquanto a Bountiful está por fazer
local ROWS, WIDTH = 10, 270
-- zonas da Midnight; a do personagem entra sempre, para valer em zona nova
M.ZONES = { 2395, 2413, 2405, 2437, 2393, 2424, 2512 }
local window, onMap

--- Quantidade de uma moeda e o que ela deixa ganhar na semana (0 = sem limite).
local function Currency(id)
	local info = C_CurrencyInfo.GetCurrencyInfo(id)
	if not info or issecretvalue(info.quantity) then return 0, 0, 0 end
	return info.quantity, info.quantityEarnedThisWeek or 0, info.maxWeeklyQuantity or 0
end

--- Quantas Restored Coffer Keys o personagem tem.
function M.Keys()
	return (Currency(Constants.DelvesConsts.DELVES_NORMAL_KEY_CURRENCY_ID))
end

--- Bountiful por fazer: { name, zone, map, x, y }, sem repetir a que aparece em dois mapas.
function M.Bountiful()
	local list, seen, visited = {}, {}, {}
	local zones = { C_Map.GetBestMapForUnit("player") }
	for _, map in ipairs(M.ZONES) do zones[#zones + 1] = map end
	for _, map in ipairs(zones) do
		if not visited[map] then
			visited[map] = true
			for _, id in ipairs(C_AreaPoiInfo.GetDelvesForMap(map) or {}) do
				local info = not seen[id] and C_AreaPoiInfo.GetAreaPOIInfo(map, id)
				if info and info.atlasName == BOUNTIFUL then
					seen[id] = true
					local zone = C_Map.GetMapInfo(map)
					local x, y = info.position:GetXY()
					list[#list + 1] = { name = info.name, zone = zone and zone.name or "", map = map, x = x, y = y }
				end
			end
		end
	end
	table.sort(list, function(a, b)
		if a.zone ~= b.zone then return a.zone < b.zone end
		return a.name < b.name
	end)
	return list
end

--- Linha "Mundo" do Great Vault em texto: feito com o nível, ou quanto falta.
function M.Vault()
	local slots = C_WeeklyRewards.GetActivities(Enum.WeeklyRewardChestThresholdType.World) or {}
	table.sort(slots, function(a, b) return a.index < b.index end)
	local parts = {}
	for i, slot in ipairs(slots) do
		if slot.progress >= slot.threshold then
			parts[i] = ("|cff66ff66%s %d|r"):format(ns.T("Nível"), slot.level)
		else
			parts[i] = ("%d/%d"):format(slot.progress, slot.threshold)
		end
	end
	return #parts > 0 and table.concat(parts, "   ") or ns.T("sem dados ainda")
end

--- Põe o marcador do jogo na entrada da Delve.
function M.Go(delve)
	if not C_Map.CanSetUserWaypointOnMap(delve.map) then return ns.Print(ns.T("este mapa não aceita marcador.")) end
	C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(delve.map, delve.x, delve.y))
	C_SuperTrack.SetSuperTrackedUserWaypoint(true)
end

--- Redesenha o painel aberto.
function M.Draw()
	if not window or not window:IsShown() then return end
	local keys = M.Keys()
	local shards, earned, weekly = Currency(SHARDS)
	window.values:SetText(("%s%d|r\n%s\n%s"):format(keys > 0 and "|cff66ff66" or "|cffff6655", keys,
		weekly > 0 and ("%d  (%d/%d %s)"):format(shards, earned, weekly, ns.T("na semana")) or tostring(shards), M.Vault()))
	local list = M.Bountiful()
	local reset = C_DateAndTime.GetSecondsUntilDailyReset() or 0
	window.today:SetText(("%s  |cff999999%s|r"):format(ns.T("Bountiful por fazer hoje"),
		ns.T("troca em %dh%02d"):format(reset / 3600, reset / 60 % 60)))
	for i, row in ipairs(window.rows) do
		local delve = list[i]
		row.delve = delve
		row:SetShown(delve ~= nil)
		if delve then
			row.name:SetText(delve.name)
			row.zone:SetText(delve.zone)
		end
	end
	window.empty:SetShown(#list == 0)
	window:SetHeight(128 + math.max(1, math.min(ROWS, #list)) * 22)
end

local function Label(parent, font, size, point, x, y, justify)
	local text = parent:CreateFontString(nil, "OVERLAY", font)
	text:SetPoint(point, x, y)
	text:SetJustifyH(justify or "LEFT")
	return ns.Font(text, size)
end

-- só escutados com o painel aberto
local EVENTS = { "CURRENCY_DISPLAY_UPDATE", "WEEKLY_REWARDS_UPDATE", "AREA_POIS_UPDATED", "ZONE_CHANGED_NEW_AREA" }

local function Create()
	window = CreateFrame("Frame", "MVSMPVPDelves", UIParent)
	window:SetSize(WIDTH, 150)
	ns.Skin(window)
	local title = Label(window, "GameFontNormal", 14, "TOPLEFT", 10, -10)
	ns.ClassText(title)
	title:SetText("Delves")
	local close = ns.Flat(CreateFrame("Button", nil, window, "UIPanelCloseButton"), "close")
	close:SetPoint("TOPRIGHT", -4, -4)
	close:SetScript("OnClick", function() window:Hide() end)
	local labels = Label(window, "GameFontDisable", 13, "TOPLEFT", 10, -34)
	labels:SetSpacing(4)
	labels:SetText(ns.T("Chaves\nFragmentos\nGreat Vault"))
	window.values = Label(window, "GameFontHighlight", 13, "TOPRIGHT", -10, -34, "RIGHT")
	window.values:SetSpacing(4)
	window.today = Label(window, "GameFontNormal", 13, "TOPLEFT", 10, -96)
	window.empty = Label(window, "GameFontDisable", 12, "TOPLEFT", 10, -118)
	window.empty:SetText(ns.T("Nenhuma por fazer, ou o mapa ainda não carregou."))
	window.rows = {}
	for i = 1, ROWS do
		local row = CreateFrame("Button", nil, window)
		row:SetSize(WIDTH - 12, 22)
		row:SetPoint("TOPLEFT", 6, -114 - (i - 1) * 22)
		ns.modules.lines.Add(row)
		local hover = row:CreateTexture(nil, "HIGHLIGHT")
		hover:SetAllPoints()
		hover:SetTexture("Interface\\Buttons\\WHITE8X8")
		hover:SetVertexColor(1, 1, 1, 0.08)
		row.name = Label(row, "GameFontHighlight", 12, "LEFT", 4, 0)
		row.zone = Label(row, "GameFontDisable", 11, "RIGHT", -4, 0, "RIGHT")
		ns.modules.own.Grip(row, window)
		row:SetScript("OnClick", function(self) if self.delve then M.Go(self.delve) end end)
		window.rows[i] = row
	end
	window:SetScript("OnShow", function(self)
		for _, event in ipairs(EVENTS) do self:RegisterEvent(event) end
		M.Draw()
	end)
	window:SetScript("OnHide", function(self) self:UnregisterAllEvents() end)
	window:SetScript("OnEvent", function(self)
		-- vários avisos chegam juntos: um desenho só
		if self.waiting then return end
		self.waiting = true
		C_Timer.After(0.2, function()
			self.waiting = nil
			M.Draw()
		end)
	end)
	window:Hide()
	ns.modules.own.Add(window, { lock = { -32, -8 }, x = "delvesX", y = "delvesY", start = { 420, -120 }, half = 75,
		dock = function() return onMap end,
		home = function() window:SetPoint("TOPLEFT", WorldMapFrame, "TOPRIGHT", 4, 0) end,
		after = function() ns.modules.worldquests.Move() end }) -- a lista de missões pode estar embaixo desta
end

--- Posição: onde você a deixou; sem isso, ao lado do mapa, quando aberto por ele, ou onde o Editar UI mandou.
function M.Move()
	if window then ns.modules.own.Place(window) end
end

--- Abre ou fecha o painel.
function M.Toggle()
	if not window then Create() end
	onMap = false
	M.Move()
	window:SetShown(not window:IsShown())
end

--- Acompanha o mapa em janela; em tela cheia não há lugar ao lado.
local function FollowMap()
	local wanted = ns.db.delvesMap and WorldMapFrame:IsShown() and not WorldMapFrame:IsMaximized()
	if wanted and not (window and window:IsShown()) then
		if not window then Create() end
		onMap = true
		M.Move()
		window:Show()
	elseif not wanted and onMap and window then
		onMap = false
		window:Hide()
	end
end

-- Aviso na entrada -------------------------------------------------------------------------------

local warning

--- Diz se a janela de dificuldade aberta é de uma Bountiful.
local function IsBountiful()
	for _ in UIWidgetManager:EnumerateWidgetsByWidgetTag("delveBountiful") do return true end
	return false
end

--- Mostra, na janela de dificuldade do jogo, quantas chaves você tem para o baú.
function M.Warn()
	local picker = DelvesDifficultyPickerFrame
	if not picker or not picker:IsShown() then return end
	if not warning then
		warning = CreateFrame("Frame", nil, picker)
		warning:SetSize(420, 24)
		warning:SetPoint("BOTTOM", picker, "TOP", 0, 4)
		warning.text = Label(warning, "GameFontHighlight", 15, "CENTER", 0, 0, "CENTER")
	end
	local keys = M.Keys()
	warning:SetShown(ns.db.delvesKey and IsBountiful())
	warning.text:SetText(keys > 0 and ns.T("Bountiful: você tem %d chave(s) para o baú"):format(keys)
		or ns.T("Bountiful: você está SEM chave para o baú"))
	warning.text:SetTextColor(keys > 0 and 0.4 or 1, keys > 0 and 1 or 0.35, 0.35)
end

local function HookPicker()
	if not DelvesDifficultyPickerFrame then return false end
	-- o selo de Bountiful chega um instante depois da janela
	DelvesDifficultyPickerFrame:HookScript("OnShow", function() C_Timer.After(0.3, M.Warn) end)
	return true
end

table.insert(ns.modules.unlock.ELEMENTS, { "Painel de Delves", WIDTH, 150, function() return ns.db.delvesX, ns.db.delvesY end,
	function(x, y)
		ns.db.delvesX, ns.db.delvesY = x, y
		M.Move()
	end, { 420, -120 } })

function M.Init()
	if not ns.Enabled("delves") then return end
	if WorldMapFrame then
		WorldMapFrame:HookScript("OnShow", FollowMap)
		WorldMapFrame:HookScript("OnHide", FollowMap)
		hooksecurefunc(WorldMapFrame, "SynchronizeDisplayState", FollowMap)
	end
	if not HookPicker() then
		local events = CreateFrame("Frame")
		events:RegisterEvent("ADDON_LOADED")
		events:SetScript("OnEvent", function(self, _, name)
			if name == "Blizzard_DelvesDifficultyPicker" and HookPicker() then self:UnregisterEvent("ADDON_LOADED") end
		end)
	end
end

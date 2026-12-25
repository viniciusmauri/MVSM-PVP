-- Missões mundiais em lista, ao lado do mapa: recompensa, zona e tempo que falta, com filtros e ordem.
-- O jogo já mostra os pinos, filtra por tipo na zona e tem o rastreador; o que falta nele é ver o continente
-- inteiro de uma vez. Aqui só se lê o mapa: nada é posto nele, e seguir uma missão usa o rastreador do jogo.
local _, ns = ...

local M = {}
ns.modules.worldquests = M

local ROWS, WIDTH, HEIGHT = 12, 330, 34

-- tipo, nome no filtro. A primeira que servir dá a cara da linha.
M.KINDS = { { "gear", "Equipamento" }, { "gold", "Ouro" }, { "rep", "Reputação" }, { "mats", "Materiais" }, { "coin", "Moedas" },
	{ "pvp", "PvP" }, { "pet", "Batalha de mascotes" }, { "other", "Outras" } }

local SORTS = { { "time", "Acaba antes" }, { "zone", "Por zona" }, { "kind", "Por recompensa" }, { "route", "Pela rota" } }

local window, onMap
local offset = 0
local list = {}
local asked = {} -- recompensas já pedidas ao jogo

--- Zonas a ler: a do mapa aberto com o que há dentro, ou todas do continente.
function M.Zones(mapID)
	local info = mapID and C_Map.GetMapInfo(mapID)
	-- casa, masmorra ou andar: sobe até a zona
	while info and info.mapType > Enum.UIMapType.Zone and info.parentMapID > 0 do info = C_Map.GetMapInfo(info.parentMapID) end
	if not info or info.mapType < Enum.UIMapType.Continent then return {} end -- mapa do mundo: seria tudo do jogo
	if info.mapType == Enum.UIMapType.Zone then return { info } end
	return C_Map.GetMapChildrenInfo(info.mapID, Enum.UIMapType.Zone, true) or {}
end

--- Recompensas de uma missão: tipos, ícone e texto da principal, e uma linha por recompensa. nil se ainda não chegaram.
function M.Rewards(questID)
	if not HaveQuestRewardData(questID) then
		if not asked[questID] then
			asked[questID] = true
			C_TaskQuest.RequestPreloadRewardData(questID)
		end
		return
	end
	local kinds, lines, best, icon, text = {}, {}, nil, nil, nil
	local function Add(kind, rank, texture, short, line)
		kinds[kind] = true
		lines[#lines + 1] = line
		if not best or rank < best then best, icon, text = rank, texture, short end
	end
	for i = 1, GetNumQuestLogRewards(questID) do
		local name, texture, count, quality, _, itemID, level = GetQuestLogRewardInfo(i, questID)
		if itemID then
			local class = select(6, C_Item.GetItemInfoInstant(itemID))
			local color = ITEM_QUALITY_COLORS[quality or 1]
			local label = (color and color.hex or "|cffffffff") .. (name or "?") .. "|r"
			if class == Enum.ItemClass.Weapon or class == Enum.ItemClass.Armor then
				Add("gear", 1, texture, level and level > 0 and tostring(level) or "", label .. (level and level > 0 and " (" .. level .. ")" or ""))
			else
				local kind = class == Enum.ItemClass.Tradegoods and "mats" or "other"
				Add(kind, 4, texture, count and count > 1 and "x" .. count or "", label .. (count and count > 1 and " x" .. count or ""))
			end
		end
	end
	local money = GetQuestLogRewardMoney(questID)
	if money > 0 then
		local gold = ("%d g"):format(math.floor(money / 10000))
		Add("gold", 2, "Interface\\Icons\\INV_Misc_Coin_01", gold, gold)
	end
	for _, coin in ipairs(C_QuestLog.GetQuestRewardCurrencies(questID)) do
		local rep = C_CurrencyInfo.GetFactionGrantedByCurrency(coin.currencyID) ~= nil
		Add(rep and "rep" or "coin", rep and 5 or 3, coin.texture, tostring(coin.totalRewardAmount), ("%s x%d"):format(coin.name, coin.totalRewardAmount))
	end
	return kinds, icon, text, lines
end

--- Uma missão pronta para a lista, ou nil se não é mundial ou já acabou.
local function Read(poi, zone)
	local id = poi.questID
	local place = poi.mapID ~= zone.mapID and C_Map.GetMapInfo(poi.mapID) or zone
	if not C_QuestLog.IsWorldQuest(id) then return end
	local minutes = C_TaskQuest.GetQuestTimeLeftMinutes(id)
	if not minutes or minutes <= 0 then return end
	local kinds, icon, text, lines = M.Rewards(id)
	local quest = { id = id, map = zone.mapID, zone = place.name, x = poi.x, y = poi.y, minutes = minutes, waiting = not kinds,
		kinds = kinds or {}, icon = icon, text = text or "", lines = lines or {}, name = C_TaskQuest.GetQuestInfoByQuestID(id) or "..." }
	local tag = C_QuestLog.GetQuestTagInfo(id)
	quest.elite = tag and tag.isElite or false
	if tag and tag.worldQuestType == Enum.QuestTagType.PvP then quest.kinds.pvp = true end
	if tag and tag.worldQuestType == Enum.QuestTagType.PetBattle then quest.kinds.pet = true end
	if not next(quest.kinds) then quest.kinds.other = true end
	quest.rank = #M.KINDS
	for i, kind in ipairs(M.KINDS) do
		if quest.kinds[kind[1]] then quest.rank = i break end
	end
	return quest
end

--- Passa no filtro? Sem nada marcado, tudo serve; o que ainda carrega também.
local function Fits(quest)
	local wanted = ns.db.wqKinds
	if not next(wanted) or quest.waiting then return true end
	for kind in pairs(wanted) do
		if quest.kinds[kind] then return true end
	end
	return false
end

--- Missões do mapa dado, filtradas e em ordem. O segundo valor diz se ainda falta chegar recompensa.
function M.List(mapID)
	local out, seen, waiting = {}, {}, false
	for _, zone in ipairs(M.Zones(mapID)) do
		for _, poi in ipairs(C_TaskQuest.GetQuestsOnMap(zone.mapID) or {}) do
			-- o jogo repete a missão no mapa vizinho; valem a zona dela e os mapas dentro da zona
			if (poi.mapID == zone.mapID or poi.childDepth) and not seen[poi.questID] then
				seen[poi.questID] = true
				local quest = Read(poi, zone)
				if quest and Fits(quest) then
					out[#out + 1] = quest
					waiting = waiting or quest.waiting
				end
			end
		end
	end
	local sort = ns.db.wqSort
	table.sort(out, function(a, b)
		if sort == "zone" and a.zone ~= b.zone then return a.zone < b.zone end
		if sort == "route" then
			local one, two = ns.route.Index(a.id) or math.huge, ns.route.Index(b.id) or math.huge
			if one ~= two then return one < two end
		end
		if sort == "kind" and a.rank ~= b.rank then return a.rank < b.rank end
		if a.minutes ~= b.minutes then return a.minutes < b.minutes end
		return a.id < b.id
	end)
	return out, waiting
end

--- Tempo curto: "2 d 5 h", "3 h 20" ou "45 min".
function M.Time(minutes)
	if minutes >= 1440 then return ("%d d %d h"):format(minutes / 1440, minutes % 1440 / 60) end
	if minutes >= 60 then return ("%d h %02d"):format(minutes / 60, minutes % 60) end
	return ("%d min"):format(minutes)
end

local function Followed(id)
	return C_QuestLog.GetQuestWatchType(id) ~= nil
end

--- Segue no rastreador do jogo e aponta para ela.
function M.Follow(quest)
	if not Followed(quest.id) and not C_QuestLog.AddWorldQuestWatch(quest.id, Enum.QuestWatchType.Manual) then
		return ns.Print(ns.T("o rastreador do jogo está cheio: deixe de seguir uma missão antes."))
	end
	C_SuperTrack.SetSuperTrackedQuestID(quest.id)
end

--- Põe o marcador do jogo no lugar da missão; a seta do addon segue esse marcador.
function M.Pin(quest)
	if not C_Map.CanSetUserWaypointOnMap(quest.map) then return ns.Print(ns.T("este mapa não aceita marcador.")) end
	C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(quest.map, quest.x, quest.y))
	C_SuperTrack.SetSuperTrackedUserWaypoint(true)
end

-- Painel -------------------------------------------------------------------------------------------

--- Rodapé: a próxima parada e os botões que cabem agora.
local function Foot()
	local left, stop = ns.route.Left()
	window.next:SetText(stop and ns.T("Próxima: %s"):format(stop.name) or ns.T("Ctrl + clique põe uma missão na rota."))
	window.all.text:SetText(left > 0 and ns.T("Juntar a lista") or ns.T("Rota com a lista"))
	window.all:SetShown(#list > 0)
	window.skip:SetShown(left > 1)
	window.clear:SetShown(left > 0)
end

local function Rows()
	offset = math.max(0, math.min(offset, #list - ROWS))
	local c = ns.modules.style.Accent()
	for i, row in ipairs(window.rows) do
		local quest = list[offset + i]
		row.quest = quest
		row:SetShown(quest ~= nil)
		if quest then
			row.icon:SetTexture(quest.icon or 134400)
			row.icon:SetDesaturated(quest.waiting)
			local place = ns.route.Index(quest.id)
			row.name:SetText((place and "|cffffffff" .. place .. ".|r " or "") .. (quest.elite and "|cffffc733+|r " or "") .. quest.name)
			row.zone:SetText(quest.zone)
			row.reward:SetText(quest.text)
			row.time:SetText(M.Time(quest.minutes))
			local soon = quest.minutes < 90
			row.time:SetTextColor(soon and 1 or 0.65, soon and 0.45 or 0.65, soon and 0.35 or 0.65)
			row.mark:SetColorTexture(c.r, c.g, c.b, Followed(quest.id) and 1 or 0)
		end
	end
	window.count:SetText(#list > ROWS and ("%d-%d / %d"):format(offset + 1, offset + ROWS, #list) or tostring(#list))
	window.empty:SetShown(#list == 0)
	window:SetHeight(84 + math.max(1, math.min(ROWS, #list)) * HEIGHT + 56)
	Foot()
end

local tries = 0 -- voltas esperando recompensa; o jogo às vezes nunca responde

--- Relê as missões do painel aberto.
function M.Draw()
	if not window or not window:IsShown() then return end
	local mapID = onMap and WorldMapFrame:GetMapID() or C_Map.GetBestMapForUnit("player")
	local waiting
	list, waiting = M.List(mapID)
	Rows()
	if waiting and tries < 5 then
		tries = tries + 1
		window.Later(1)
	end
end

local function Reset()
	offset, tries = 0, 0
	wipe(asked)
	M.Draw()
end

local function Tooltip(row)
	local quest = row.quest
	if not quest then return end
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:SetText(quest.name)
	GameTooltip:AddLine(quest.zone .. ", " .. M.Time(quest.minutes), 0.8, 0.8, 0.8)
	for _, line in ipairs(quest.lines) do GameTooltip:AddLine(line, 1, 1, 1) end
	if quest.waiting then GameTooltip:AddLine(ns.T("Carregando a recompensa..."), 0.6, 0.6, 0.6) end
	GameTooltip:AddLine(ns.T("Clique: seguir. Direito: deixar de seguir. Shift: marcador no mapa. Ctrl: pôr ou tirar da rota."), 0.6, 0.6, 0.6, true)
	GameTooltip:Show()
end

local function Click(row, mouse)
	local quest = row.quest
	if not quest then return end
	if mouse == "RightButton" then
		C_QuestLog.RemoveWorldQuestWatch(quest.id)
	elseif IsControlKeyDown() then
		ns.route.Toggle(quest)
		if ns.db.wqSort == "route" then return M.Draw() end
	elseif IsShiftKeyDown() then
		M.Pin(quest)
	else
		M.Follow(quest)
	end
	Rows()
end

local function Label(parent, font, size, point, x, y, width, justify)
	local text = parent:CreateFontString(nil, "OVERLAY", font)
	text:SetPoint(point, x, y)
	text:SetJustifyH(justify or "LEFT")
	text:SetWordWrap(false)
	if width then text:SetWidth(width) end
	return ns.Font(text, size)
end

local function Row(i)
	local row = CreateFrame("Button", nil, window)
	row:SetSize(WIDTH - 12, HEIGHT - 2)
	row:SetPoint("TOPLEFT", 6, -76 - (i - 1) * HEIGHT)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	local back = row:CreateTexture(nil, "BACKGROUND")
	back:SetAllPoints()
	back:SetColorTexture(1, 1, 1, 0.04)
	local hover = row:CreateTexture(nil, "HIGHLIGHT")
	hover:SetAllPoints()
	hover:SetColorTexture(1, 1, 1, 0.08)
	row.mark = row:CreateTexture(nil, "BORDER")
	row.mark:SetPoint("TOPLEFT")
	row.mark:SetPoint("BOTTOMLEFT")
	row.mark:SetWidth(3)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(26, 26)
	row.icon:SetPoint("LEFT", 6, 0)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.name = Label(row, "GameFontHighlight", 12, "TOPLEFT", 38, -3, 196)
	row.zone = Label(row, "GameFontDisable", 11, "BOTTOMLEFT", 38, 3, 196)
	row.reward = Label(row, "GameFontHighlight", 12, "TOPRIGHT", -6, -3, 76, "RIGHT")
	row.time = Label(row, "GameFontDisable", 11, "BOTTOMRIGHT", -6, 3, 76, "RIGHT")
	ns.modules.own.Grip(row, window)
	row:SetScript("OnClick", Click)
	row:SetScript("OnEnter", Tooltip)
	row:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return row
end

local function Menus()
	local T = ns.T
	local filter = ns.Flat(CreateFrame("DropdownButton", nil, window, "WowStyle1DropdownTemplate"), "dropdown")
	filter:SetPoint("TOPLEFT", 8, -38)
	filter:SetWidth(154)
	filter:SetDefaultText(T("Todas as recompensas"))
	filter:SetupMenu(function(_, root)
		for _, kind in ipairs(M.KINDS) do
			local key = kind[1]
			root:CreateCheckbox(T(kind[2]), function() return ns.db.wqKinds[key] == true end, function()
				ns.db.wqKinds[key] = not ns.db.wqKinds[key] or nil
				Reset()
			end)
		end
	end)
	local sorts = {}
	for i, sort in ipairs(SORTS) do sorts[i] = { sort[1], T(sort[2]) } end
	ns.modules.options.kit.Choice(window, 168, -38, 154, sorts, "wqSort", Reset)
end

--- Botões da rota, no pé do painel.
local function RouteButtons()
	local T, Button = ns.T, ns.modules.options.kit.Button
	window.next = Label(window, "GameFontDisable", 12, "BOTTOMLEFT", 10, 38, WIDTH - 20)
	window.all = Button(window, "", 130, function()
		ns.route.AddAll(list)
		M.Draw()
	end)
	window.all:SetPoint("BOTTOMLEFT", 8, 8)
	window.skip = Button(window, T("Pular"), 80, function()
		ns.route.Skip()
		M.Draw()
	end)
	window.skip:SetPoint("BOTTOMRIGHT", -92, 8)
	window.clear = Button(window, T("Limpar"), 80, function()
		ns.route.Clear()
		M.Draw()
	end)
	window.clear:SetPoint("BOTTOMRIGHT", -8, 8)
end

-- só escutados com o painel aberto
local EVENTS = { "QUEST_LOG_UPDATE", "QUEST_WATCH_LIST_CHANGED", "QUEST_TURNED_IN", "ZONE_CHANGED_NEW_AREA" }

local function Create()
	window = CreateFrame("Frame", "MVSMPVPWorldQuests", UIParent)
	window:SetSize(WIDTH, 200)
	ns.Skin(window)
	window:EnableMouseWheel(true)
	window:SetScript("OnMouseWheel", function(_, delta)
		offset = offset - delta * 3
		Rows()
	end)
	local title = Label(window, "GameFontNormal", 14, "TOPLEFT", 10, -12)
	ns.ClassText(title)
	title:SetText(ns.T("Missões mundiais"))
	window.count = Label(window, "GameFontDisable", 12, "TOPRIGHT", -60, -13, nil, "RIGHT")
	local close = ns.Flat(CreateFrame("Button", nil, window, "UIPanelCloseButton"), "close")
	close:SetPoint("TOPRIGHT", -4, -4)
	close:SetScript("OnClick", function() window:Hide() end)
	Menus()
	window.empty = Label(window, "GameFontDisable", 12, "TOPLEFT", 10, -84, WIDTH - 20)
	window.empty:SetText(ns.T("Nenhuma missão aqui. Abra o mapa de uma zona ou continente."))
	RouteButtons()
	window.rows = {}
	for i = 1, ROWS do window.rows[i] = Row(i) end

	-- os avisos chegam em rajada: uma leitura só por vez
	local waiting
	function window.Later(seconds)
		if waiting then return end
		waiting = true
		C_Timer.After(seconds, function()
			waiting = nil
			M.Draw()
		end)
	end
	window:SetScript("OnShow", function(self)
		for _, event in ipairs(EVENTS) do self:RegisterEvent(event) end
		Reset()
	end)
	window:SetScript("OnHide", function(self) self:UnregisterAllEvents() end)
	window:SetScript("OnEvent", function(_, event)
		window.Later(event == "QUEST_TURNED_IN" and 1.2 or 0.5) -- a rota se refaz um segundo depois da entrega
	end)
	window:Hide()
	ns.modules.own.Add(window, { lock = { -32, -8 }, x = "wqX", y = "wqY", start = { 420, 120 }, half = 150,
		dock = function() return onMap end,
		home = function()
			local delves = MVSMPVPDelves
			if delves and delves:IsShown() and ns.db.delvesMap and not ns.db.windowSpots.MVSMPVPDelvesDock then
				window:SetPoint("TOPLEFT", delves, "BOTTOMLEFT", 0, -4)
			else
				window:SetPoint("TOPLEFT", WorldMapFrame, "TOPRIGHT", 4, 0)
			end
		end })
end

--- Posição: onde você a deixou; sem isso, ao lado do mapa (abaixo do painel de Delves, se ele estiver ali) ou onde o Editar UI mandou.
function M.Move()
	if window then ns.modules.own.Place(window) end
end

--- Abre ou fecha o painel solto, com as missões da zona do personagem.
function M.Toggle()
	if not window then Create() end
	local open = not window:IsShown()
	window:Hide()
	onMap = false
	M.Move()
	window:SetShown(open)
end

--- Acompanha o mapa em janela; em tela cheia não há lugar ao lado.
local function FollowMap()
	local wanted = ns.db.wqMap and WorldMapFrame:IsShown() and not WorldMapFrame:IsMaximized()
	if wanted then
		if not window then Create() end
		window:Hide()
		onMap = true
		M.Move()
		window:Show()
		C_Timer.After(0, M.Move) -- o painel de Delves pode abrir logo depois deste
	elseif onMap and window then
		onMap = false
		window:Hide()
	end
end

table.insert(ns.modules.unlock.ELEMENTS, { "Missões mundiais", WIDTH, 300, function() return ns.db.wqX, ns.db.wqY end,
	function(x, y)
		ns.db.wqX, ns.db.wqY = x, y
		M.Move()
	end, { 420, 120 } })

function M.Init()
	if not ns.Enabled("worldquests") or not WorldMapFrame then return end
	ns.route.Init()
	WorldMapFrame:HookScript("OnShow", FollowMap)
	WorldMapFrame:HookScript("OnHide", FollowMap)
	hooksecurefunc(WorldMapFrame, "SynchronizeDisplayState", FollowMap)
	hooksecurefunc(WorldMapFrame, "OnMapChanged", function()
		if onMap and window:IsShown() then Reset() end
	end)
end

-- Rota de missões mundiais: as que você escolheu na lista, na ordem do caminho mais curto a partir de onde você está.
-- A distância é em linha reta. O marcador é o do próprio jogo, e o addon só o muda quando uma parada da rota termina.
local _, ns = ...

local M = {}
ns.route = M

local MAX = 60
local events = CreateFrame("Frame")
local stops = {} -- em ordem; a primeira é a próxima. { id, map, x, y, name, ends, late = pulada }

--- Posição no mundo: continente, norte e oeste; nil quando o jogo não informa.
local function World(map, position)
	if not map or not position then return end
	local place, point = C_Map.GetWorldPosFromMapPos(map, position)
	if not point then return end
	local x, y = point:GetXY()
	return place, x, y
end

local function Player()
	local map = C_Map.GetBestMapForUnit("player")
	return World(map, map and C_Map.GetPlayerMapPosition(map, "player"))
end

local function Distance(a, b)
	return math.sqrt((a.wx - b.wx) ^ 2 + (a.wy - b.wy) ^ 2)
end

--- Caminho curto por um grupo de paradas: sempre a mais perto, e depois desfaz os cruzamentos.
-- from é o ponto de partida; sem ele, começa pela primeira do grupo.
function M.Path(group, from)
	local path, left = {}, { unpack(group) }
	local here = from
	while #left > 0 do
		local best = 1
		if here then
			for i = 2, #left do
				if Distance(here, left[i]) < Distance(here, left[best]) then best = i end
			end
		end
		here = table.remove(left, best)
		path[#path + 1] = here
	end
	local better, turns = true, 0
	while better and turns < 20 do
		better, turns = false, turns + 1
		for i = 1, #path - 1 do
			local before = path[i - 1] or from
			for j = i + 1, #path do
				local after = path[j + 1]
				local old = (before and Distance(before, path[i]) or 0) + (after and Distance(path[j], after) or 0)
				local new = (before and Distance(before, path[j]) or 0) + (after and Distance(path[i], after) or 0)
				if new < old - 0.01 then -- inverte o trecho
					local a, b = i, j
					while a < b do
						path[a], path[b] = path[b], path[a]
						a, b = a + 1, b - 1
					end
					better = true
				end
			end
		end
	end
	return path
end

--- Refaz a ordem: o continente em que você está, os outros e, por fim, as puladas.
-- Onde o jogo não dá a sua posição (instância), a ordem fica como estava.
local function Sort()
	if #stops == 0 then return end
	local here, x, y = Player()
	if not here then return end
	local groups, order, late, lost = {}, {}, {}, {}
	for _, stop in ipairs(stops) do
		local place
		place, stop.wx, stop.wy = World(stop.map, CreateVector2D(stop.x, stop.y))
		if stop.late then
			late[#late + 1] = stop
		elseif not place then
			lost[#lost + 1] = stop
		else
			if not groups[place] then
				groups[place] = {}
				if place ~= here then order[#order + 1] = place end
			end
			table.insert(groups[place], stop)
		end
	end
	if groups[here] then table.insert(order, 1, here) end
	wipe(stops)
	for _, place in ipairs(order) do
		for _, stop in ipairs(M.Path(groups[place], place == here and { wx = x, wy = y } or nil)) do stops[#stops + 1] = stop end
	end
	for _, group in ipairs({ lost, late }) do
		for _, stop in ipairs(group) do stops[#stops + 1] = stop end
	end
end

local function Find(id)
	for i, stop in ipairs(stops) do
		if stop.id == id then return i, stop end
	end
end

--- Tira as que acabaram ou que você já fez.
local function Clean()
	for i = #stops, 1, -1 do
		if stops[i].ends < time() or C_QuestLog.IsQuestFlaggedCompleted(stops[i].id) then
			table.remove(stops, i)
		end
	end
end

--- Guarda a rota deste personagem e só escuta o jogo enquanto houver uma.
local function Save()
	local route = ns.db.wqRoute
	route[ns.modules.stats.Me()] = #stops > 0 and stops or nil
	if #stops > 0 then events:RegisterEvent("QUEST_TURNED_IN") else events:UnregisterEvent("QUEST_TURNED_IN") end
end

--- Aponta o marcador do jogo para a próxima parada.
local function Aim()
	local stop = stops[1]
	if not stop then return end
	-- o rastreador pode estar cheio: o marcador funciona mesmo assim
	if C_QuestLog.GetQuestWatchType(stop.id) == nil then C_QuestLog.AddWorldQuestWatch(stop.id, Enum.QuestWatchType.Automatic) end
	C_SuperTrack.SetSuperTrackedQuestID(stop.id)
end

--- Ordena, guarda e, se a primeira parada mudou, aponta para ela.
local function Update()
	local first = stops[1]
	Clean()
	Sort()
	Save()
	if stops[1] and (stops[1] ~= first or C_SuperTrack.GetSuperTrackedQuestID() ~= stops[1].id) then Aim() end
end

local function Stop(quest)
	return { id = quest.id, map = quest.map, x = quest.x, y = quest.y, name = quest.name, ends = time() + quest.minutes * 60 }
end

--- Põe uma missão da lista na rota, ou tira.
function M.Toggle(quest)
	local index = Find(quest.id)
	if index then
		table.remove(stops, index)
	elseif #stops >= MAX then
		return ns.Print(ns.T("a rota aceita até %d paradas."):format(MAX))
	else
		stops[#stops + 1] = Stop(quest)
	end
	Update()
end

--- Junta à rota todas as missões da lista aberta.
function M.AddAll(list)
	for _, quest in ipairs(list) do
		if #stops >= MAX then
			ns.Print(ns.T("a rota aceita até %d paradas."):format(MAX))
			break
		end
		if not Find(quest.id) then stops[#stops + 1] = Stop(quest) end
	end
	Update()
end

--- Deixa a próxima parada para o fim.
function M.Skip()
	if #stops < 2 then return end
	local stop = table.remove(stops, 1)
	stop.late = true
	stops[#stops + 1] = stop
	for _, other in ipairs(stops) do
		if not other.late then return Update() end
	end
	-- todas já foram puladas: roda a fila, sem reordenar
	Save()
	Aim()
end

--- Apaga a rota e solta o marcador, se ele estava nela.
function M.Clear()
	local _, current = Find(C_SuperTrack.GetSuperTrackedQuestID())
	wipe(stops)
	Save()
	if current then C_SuperTrack.SetSuperTrackedQuestID(0) end
end

--- Lugar da missão na rota (1 é a próxima), ou nil.
function M.Index(id)
	return (Find(id))
end

--- Quantas paradas faltam e a próxima.
function M.Left()
	return #stops, stops[1]
end

--- Mapa e posição de uma parada, para a seta: o jogo só informa a missão no mapa em que você está.
function M.Spot(id)
	local _, stop = Find(id)
	if stop then return stop.map, stop.x, stop.y end
end

--- Uma parada terminou: segue para a próxima, a não ser que você tenha marcado outra coisa no jogo.
local function Done(id)
	local index = Find(id)
	if not index then return end
	table.remove(stops, index)
	Save()
	C_Timer.After(1, function() -- o jogo solta o marcador da missão entregue logo depois do aviso
		if #stops == 0 then return ns.Print(ns.T("rota de missões mundiais concluída.")) end
		local tracked = C_SuperTrack.GetSuperTrackedQuestID()
		local other = C_SuperTrack.IsSuperTrackingAnything() and not Find(tracked)
		Clean()
		Sort()
		Save()
		if other then return end
		if not stops[1] or tracked == stops[1].id then return end
		Aim()
		ns.Print(ns.T("próxima da rota: %s (faltam %d)."):format(stops[1].name, #stops))
	end)
end

--- Retoma a rota guardada deste personagem.
function M.Init()
	events:SetScript("OnEvent", function(_, event, id)
		if event == "QUEST_TURNED_IN" then return Done(id) end
		events:UnregisterEvent("PLAYER_ENTERING_WORLD")
		C_Timer.After(2, function() -- missões e posição chegam depois da tela de carregamento
			Clean()
			Sort()
			Save()
			if stops[1] and not C_SuperTrack.IsSuperTrackingAnything() then Aim() end
		end)
	end)
	stops = ns.db.wqRoute[ns.modules.stats.Me()] or {}
	if #stops > 0 then
		events:RegisterEvent("PLAYER_ENTERING_WORLD")
		events:RegisterEvent("QUEST_TURNED_IN")
	end
end

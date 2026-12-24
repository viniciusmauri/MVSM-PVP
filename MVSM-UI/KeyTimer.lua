-- Cronômetro de Mítica+: tempo restante, cortes de +2 e +3, chefes, mortes e tropas inimigas.
-- Fica no lugar do bloco do próprio jogo, que some enquanto a chave corre; o relógio só existe com chave ativa.
local _, ns = ...

local M = {}
ns.modules.keytimer = M

local WIDTH, BAR = 240, 8
local PERIL, PERIL_TIME = 152, 90 -- Challenger's Peril soma 90 s que não entram na conta dos cortes
local frame, ticker, timerID, testing
local limit, level, map = 0, 0, nil
local bosses, forces, bossesReady = {}, nil, false

local function Clock(seconds) return ns.modules.queue.Clock(seconds) end

--- Valor que dá para usar em conta; secreto ou ausente vira nil.
local function Number(value)
	if value == nil or issecretvalue(value) then return end
	return tonumber(value)
end

--- Segundos máximos para +2 e +3 (80% e 60% do tempo da masmorra).
function M.Cuts(total, affixes)
	local fixed = 0
	for _, id in ipairs(affixes or {}) do
		if id == PERIL then fixed = PERIL_TIME end
	end
	return (total - fixed) * 0.8 + fixed, (total - fixed) * 0.6 + fixed
end

--- Porcentagem das tropas. O texto do jogo traz a contagem exata; quantity é a mesma coisa arredondada.
function M.Percent(info)
	local rounded, total = Number(info.quantity), Number(info.totalQuantity)
	local text = info.quantityString
	local exact = text and not issecretvalue(text) and tonumber((tostring(text):match("%d+")))
	if exact and total and total > 0 then
		local percent = exact / total * 100
		if not rounded or math.abs(percent - rounded) <= 1.5 then return math.min(100, percent) end
	end
	return rounded
end

--- Melhor corrida guardada para comparar: mesmo nível, senão o mais próximo abaixo, senão o mais próximo acima.
function M.Best(mapID, keyLevel)
	local runs = ns.db.keyBest[mapID]
	local found
	for at in pairs(runs or {}) do
		if at == keyLevel then return runs[at], at end
		local better = not found or (at < keyLevel and (found > keyLevel or at > found)) or (at > keyLevel and found > keyLevel and at < found)
		if better then found = at end
	end
	if found then return runs[found], found end
end

--- Guarda a corrida se for a mais rápida daquela masmorra naquele nível. Diz se foi recorde.
function M.Save(mapID, keyLevel, time, splits)
	local runs = ns.db.keyBest[mapID] or {}
	ns.db.keyBest[mapID] = runs
	if runs[keyLevel] and runs[keyLevel].time <= time then return false end
	runs[keyLevel] = { time = time, splits = CopyTable(splits) }
	return true
end

-- Tela -------------------------------------------------------------------------------------------

local function Line(font, size, point, x, y)
	local text = frame:CreateFontString(nil, "OVERLAY", font)
	text:SetPoint(point, x, y)
	text:SetJustifyH(point:find("RIGHT") and "RIGHT" or "LEFT")
	ns.Font(text, size)
	return text
end

local function Block(layer, r, g, b, a)
	local texture = frame:CreateTexture(nil, layer)
	texture:SetTexture("Interface\\Buttons\\WHITE8X8")
	texture:SetVertexColor(r, g, b, a or 1)
	texture:SetHeight(BAR)
	return texture
end

local function Create()
	if frame then return end
	frame = CreateFrame("Frame", "MVSMPVPKeyTimer", UIParent)
	frame:SetSize(WIDTH, 180)
	frame.title = Line("GameFontNormal", 13, "TOPLEFT", 0, 0)
	frame.title:SetWidth(WIDTH - 60)
	frame.title:SetWordWrap(false)
	ns.ClassText(frame.title)
	frame.deaths = Line("GameFontHighlight", 12, "TOPRIGHT", 0, 0)
	frame.time = Line("GameFontHighlight", 20, "TOPLEFT", 0, -18)
	frame.used = Line("GameFontDisable", 12, "TOPRIGHT", 0, -24)
	local back = Block("BACKGROUND", 0.11, 0.11, 0.12, 0.9)
	back:SetPoint("TOPLEFT", 0, -44)
	back:SetWidth(WIDTH)
	frame.bar = Block("ARTWORK", 1, 1, 1)
	frame.bar:SetPoint("TOPLEFT", 0, -44)
	frame.marks = {}
	for i = 1, 2 do
		frame.marks[i] = Block("OVERLAY", 1, 1, 1, 0.9)
		frame.marks[i]:SetWidth(2)
	end
	frame.cuts = Line("GameFontHighlight", 12, "TOPLEFT", 0, -57)
	frame.names = Line("GameFontHighlight", 12, "TOPLEFT", 0, -76)
	frame.names:SetSpacing(4)
	frame.names:SetWordWrap(false)
	frame.times = Line("GameFontHighlight", 12, "TOPRIGHT", 0, -76)
	frame.times:SetSpacing(4)
	frame:Hide()
end

--- Esconde ou devolve o bloco do jogo. Só a transparência muda, para não tocar no código da Blizzard.
local function GameBlock(shown)
	if ScenarioObjectiveTracker then ScenarioObjectiveTracker:SetAlpha(shown and 1 or 0) end
end

--- Aplica a posição: por cima do bloco do jogo ou no lugar escolhido no Editar UI.
function M.Move()
	if not frame then return end
	frame:ClearAllPoints()
	if ns.db.keyDock and ScenarioObjectiveTracker then
		frame:SetPoint("TOPLEFT", ScenarioObjectiveTracker, "TOPLEFT", 10, -4)
	else
		frame:SetPoint("CENTER", UIParent, "CENTER", ns.db.keyX, ns.db.keyY)
	end
end

local GOOD, BAD, GRAY = "|cff66ff66", "|cffff6655", "|cff999999"

--- Diferença para a melhor corrida: verde adiantado, vermelho atrasado.
local function Delta(time, best)
	if not time or not best then return "" end
	local diff = time - best
	return (" %s%s%s|r"):format(diff <= 0 and GOOD or BAD, diff <= 0 and "-" or "+", Clock(math.abs(diff)))
end

--- Redesenha tudo para o tempo dado.
function M.Draw(elapsed, affixes)
	local two, three = M.Cuts(limit, affixes)
	local left = limit - elapsed
	frame.title:SetText(("+%d %s"):format(level, frame.name or ""))
	frame.time:SetText((left < 0 and "+" or "") .. Clock(math.abs(left)))
	local color = left < 0 and { 1, 0.4, 0.33 } or elapsed <= three and { 0.4, 1, 0.4 } or elapsed <= two and { 0.6, 0.85, 1 } or { 1, 0.82, 0.3 }
	frame.time:SetTextColor(color[1], color[2], color[3])
	frame.used:SetText(("%s / %s"):format(Clock(elapsed), Clock(limit)))
	frame.bar:SetVertexColor(color[1], color[2], color[3])
	frame.bar:SetWidth(math.max(1, WIDTH * math.min(1, limit > 0 and elapsed / limit or 0)))
	local cuts = {}
	for i, cut in ipairs({ three, two }) do
		frame.marks[i]:ClearAllPoints()
		frame.marks[i]:SetPoint("TOPLEFT", limit > 0 and WIDTH * cut / limit or 0, -44)
		cuts[i] = cut >= elapsed and ("+%d  %s"):format(4 - i, Clock(cut - elapsed)) or ("%s+%d|r"):format(GRAY, 4 - i)
	end
	frame.cuts:SetText(table.concat(cuts, "     "))

	local best = M.Best(map, level)
	local names, times = {}, {}
	for i, boss in ipairs(bosses) do
		names[i] = boss.done and GOOD .. boss.name .. "|r" or boss.name
		local record = best and best.splits[boss.name]
		if boss.time then
			times[i] = Clock(boss.time) .. Delta(boss.time, record)
		else
			times[i] = boss.done and "" or record and GRAY .. Clock(record) .. "|r" or ""
		end
	end
	if forces then
		names[#names + 1] = ns.T("Tropas inimigas")
		times[#times + 1] = forces >= 100 and GOOD .. "100%|r" or ("%.1f%%"):format(forces)
	end
	if best then
		names[#names + 1] = GRAY .. ns.T("Melhor") .. "|r"
		times[#times + 1] = GRAY .. Clock(best.time) .. "|r"
	end
	-- linha vazia precisa de um espaço, senão as duas colunas desencontram
	for i, text in ipairs(times) do
		if text == "" then times[i] = " " end
	end
	frame.names:SetText(table.concat(names, "\n"))
	frame.times:SetText(table.concat(times, "\n"))
end

-- Leitura ----------------------------------------------------------------------------------------

--- Tempo corrido da chave, direto do jogo (já com a punição das mortes).
local function Elapsed()
	local _, elapsed, kind = GetWorldElapsedTime(timerID)
	if issecretvalue(kind) or kind ~= Enum.WorldElapsedTimerTypes.ChallengeMode then return end
	return Number(elapsed)
end

local function FindTimer()
	for _, id in ipairs({ GetWorldElapsedTimers() }) do
		local _, _, kind = GetWorldElapsedTime(id)
		if not issecretvalue(kind) and kind == Enum.WorldElapsedTimerTypes.ChallengeMode then return id end
	end
end

--- Lê chefes e tropas. O tempo de cada chefe é o do momento em que ele cai com a gente olhando.
local function ReadCriteria()
	local elapsed = Elapsed()
	local run = ns.db.keyRun
	if not elapsed or not run then return end
	local count = Number((select(3, C_Scenario.GetStepInfo()))) or 0
	local list = {}
	for i = 1, count do
		local info = C_ScenarioInfo.GetCriteriaInfo(i)
		if info and not issecretvalue(info.description) and not issecretvalue(info.completed) then
			if info.isWeightedProgress then
				forces = info.completed and 100 or M.Percent(info) or forces
			else
				local name = info.description
				if info.completed and not run.splits[name] and bossesReady then run.splits[name] = elapsed end
				list[#list + 1] = { name = name, done = info.completed, time = run.splits[name] }
			end
		end
	end
	if #list > 0 then bosses, bossesReady = list, true end
end

local function ReadDeaths()
	local deaths, lost = C_ChallengeMode.GetDeathCount()
	deaths, lost = Number(deaths) or 0, Number(lost) or 0
	frame.deaths:SetText(deaths == 0 and "" or (lost > 0 and "%s%d %s  -%s|r" or "%s%d %s|r"):format(
		BAD, deaths, ns.T(deaths == 1 and "morte" or "mortes"), Clock(lost)))
end

local affixes

local function Tick()
	local elapsed = Elapsed()
	if not elapsed then return end
	if ns.db.keyRun then ns.db.keyRun.last = elapsed end
	GameBlock(false)
	M.Draw(elapsed, affixes)
end

local function StopClock()
	if ticker then ticker:Cancel() end
	ticker = nil
end

--- Tira o quadro da tela e devolve o do jogo.
local function Stop()
	StopClock()
	testing, timerID = nil, nil
	if frame and frame:IsShown() then
		frame:Hide()
		GameBlock(true)
	end
end

--- Liga se houver chave correndo; serve ao começo da chave e à volta de um /reload.
local function Start()
	local id = C_ChallengeMode.IsChallengeModeActive() and FindTimer()
	map = id and C_ChallengeMode.GetActiveChallengeMapID()
	if not map then return Stop() end
	Create()
	testing, timerID = nil, id
	level, affixes = C_ChallengeMode.GetActiveKeystoneInfo()
	local name, _, total = C_ChallengeMode.GetMapUIInfo(map)
	frame.name, limit = name, total or 0
	local elapsed, run = Elapsed() or 0, ns.db.keyRun
	-- mesma chave de antes do /reload? o tempo só anda para a frente
	if not run or run.map ~= map or run.level ~= level or elapsed < (run.last or 0) then
		ns.db.keyRun = { map = map, level = level, splits = {}, last = elapsed }
	end
	bosses, forces, bossesReady = {}, nil, elapsed < 5
	ReadCriteria()
	ReadDeaths()
	M.Move()
	frame:Show()
	Tick()
	ticker = ticker or C_Timer.NewTicker(0.5, Tick)
end

--- Fim da chave: guarda a corrida e deixa o resultado na tela até sair da masmorra.
local function Complete()
	local info = C_ChallengeMode.GetChallengeCompletionInfo()
	local run = ns.db.keyRun
	if not info or not run or not frame or not ticker then return end
	StopClock()
	local time = (Number(info.time) or 0) / 1000
	for _, boss in ipairs(bosses) do
		if not boss.done then boss.done, boss.time = true, time end
		if boss.time then run.splits[boss.name] = boss.time end
	end
	forces = forces and 100
	ns.db.keyRun = nil
	if time <= 0 then return end
	M.Draw(time, affixes)
	if info.practiceRun then return end
	local old = ns.db.keyBest[map] and ns.db.keyBest[map][level]
	local before = old and old.time
	if M.Save(map, level, time, run.splits) then
		ns.Print(before and ns.T("melhor tempo seu em %s +%d: %s (antes %s)."):format(frame.name, level, Clock(time), Clock(before))
			or ns.T("primeiro tempo guardado em %s +%d: %s."):format(frame.name, level, Clock(time)))
	end
end

--- Põe a pedra da masmorra no pedestal. Começar continua sendo com você.
function M.Slot()
	if not ns.db.keySlot or InCombatLockdown() or C_ChallengeMode.HasSlottedKeystone() or CursorHasItem() then return end
	for bag = 0, NUM_BAG_SLOTS do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local id = C_Container.GetContainerItemID(bag, slot)
			if id and C_Item.IsItemKeystoneByID(id) and C_ChallengeMode.CanUseKeystoneInCurrentMap(ItemLocation:CreateFromBagAndSlot(bag, slot)) then
				C_Container.PickupContainerItem(bag, slot)
				if CursorHasItem() then C_ChallengeMode.SlotKeystone() end
				return
			end
		end
	end
end

--- Mostra um exemplo por alguns segundos, sem gravar nada.
function M.Test()
	if ticker then return end
	Create()
	testing = true
	map, level, limit, forces = 0, 12, 1980, 63.4
	frame.name = ns.T("Masmorra de teste")
	bosses = { { name = ns.T("Primeiro chefe"), done = true, time = 412 }, { name = ns.T("Segundo chefe") }, { name = ns.T("Terceiro chefe") } }
	frame.deaths:SetText(("%s2 %s  -0:30|r"):format(BAD, ns.T("mortes")))
	M.Move()
	M.Draw(1105)
	frame:Show()
	GameBlock(false)
	C_Timer.After(8, function()
		if testing then Stop() end
	end)
end

--- Chamado pelas opções: muda de lugar na hora.
function M.Refresh()
	M.Move()
end

--- Apaga os tempos guardados.
function M.Forget()
	wipe(ns.db.keyBest)
	ns.Print(ns.T("tempos de Mítica+ apagados."))
end

table.insert(ns.modules.unlock.ELEMENTS, { "Cronômetro de M+", WIDTH, 180, function() return ns.db.keyX, ns.db.keyY end,
	function(x, y)
		ns.db.keyX, ns.db.keyY = x, y
		ns.db.keyDock = x == 420 and y == 100 -- arrastou: sai do lugar do bloco do jogo; voltou ao padrão: volta
		M.Move()
	end, { 420, 100 } })

function M.Init()
	if not ns.Enabled("keytimer") then return end
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "CHALLENGE_MODE_START", "CHALLENGE_MODE_COMPLETED", "CHALLENGE_MODE_RESET",
		"CHALLENGE_MODE_DEATH_COUNT_UPDATED", "CHALLENGE_MODE_KEYSTONE_RECEPTABLE_OPEN", "SCENARIO_CRITERIA_UPDATE", "WORLD_STATE_TIMER_START" }) do
		events:RegisterEvent(event)
	end
	events:SetScript("OnEvent", function(_, event)
		if event == "CHALLENGE_MODE_COMPLETED" then
			Complete()
		elseif event == "CHALLENGE_MODE_RESET" then
			ns.db.keyRun = nil
			Stop()
		elseif event == "CHALLENGE_MODE_DEATH_COUNT_UPDATED" then
			if ticker then ReadDeaths() end
		elseif event == "CHALLENGE_MODE_KEYSTONE_RECEPTABLE_OPEN" then
			C_Timer.After(0, M.Slot) -- a janela do jogo se limpa ao abrir; a pedra entra depois
		elseif event == "SCENARIO_CRITERIA_UPDATE" then
			if ticker then ReadCriteria() end
		elseif event == "WORLD_STATE_TIMER_START" then
			if not ticker then Start() end
		else
			Start()
		end
	end)
end

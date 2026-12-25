-- Análise das suas partidas de arena: Solo Shuffle, 2v2 e 3v3 ranqueados.
-- Durante a partida só guarda quem jogou com você em cada round e quem do seu lado morreu; o placar é lido no
-- fim, quando o jogo o libera. O jogo não conta quem ganhou cada round do Shuffle: isso sai do total de rounds
-- ganhos de cada jogador, e o round que ainda assim fica em dúvida não entra na conta.
local _, ns = ...

local M = {}
ns.modules.matches = M

local LIMIT = 500 -- partidas guardadas, na conta toda
M.BRACKETS = { { "shuffle", "Solo Shuffle" }, { "2v2", "2v2" }, { "3v3", "3v3" } }

local function Plain(value)
	if issecretvalue and issecretvalue(value) then return nil end
	return value
end

local function InArena()
	local _, instance = IsInInstance()
	return instance == "arena"
end

--- Modalidade ranqueada em curso, ou nil.
local function Bracket()
	if C_PvP.IsRatedSoloShuffle() then return "shuffle" end
	if C_PvP.IsRatedArena() and not C_PvP.IsSoloShuffle() then return "arena" end
end

-- Spec pelo nome que o placar mostra ----------------------------------------------------------------

local specs

--- O placar traz o nome da spec no idioma do cliente; daqui sai o número dela.
local function SpecID(class, name)
	if not specs then
		specs = {}
		for id in pairs(ns.modules.talentcodes.SPECS) do
			for sex = 2, 3 do -- em alguns idiomas o nome muda com o gênero
				local _, label, _, _, _, file = GetSpecializationInfoByID(id, sex)
				if label then specs[file .. label] = id end
			end
		end
	end
	return class and name and specs[class .. name] or 0
end

-- Rounds ---------------------------------------------------------------------------------------------

local SIDE = { "player", "party1", "party2" }

--- Começa um round: quem está do seu lado.
local function StartRound()
	local kind = Bracket()
	if not kind or not InArena() then return end
	local open = ns.db.matchOpen
	if not open then
		open = { kind = kind, time = time(), map = select(8, GetInstanceInfo()), spec = PlayerUtil.GetCurrentSpecID(), rounds = {} }
		ns.db.matchOpen = open
	end
	local last = open.rounds[#open.rounds]
	if last and not last.closed then return end
	open.rounds[#open.rounds + 1] = { allies = {} }
end

--- Relê os aliados enquanto o round corre; o nome pode demorar a chegar.
local function Allies()
	local open = ns.db.matchOpen
	local round = open and open.rounds[#open.rounds]
	if not round or round.closed then return end
	for i = 1, 2 do
		local name, realm = UnitFullName("party" .. i)
		name, realm = Plain(name), Plain(realm)
		if name and name ~= UNKNOWNOBJECT then
			-- se um aliado sai, o outro muda de posição: os dois continuam sendo deste round
			name = ns.modules.stats.FullName(name, realm)
			if #round.allies < 2 and round.allies[1] ~= name then table.insert(round.allies, name) end
		end
	end
end

--- Fecha o round. Alguém do seu lado morto quer dizer que foi perdido.
local function EndRound()
	local open = ns.db.matchOpen
	local round = open and open.rounds[#open.rounds]
	if not round or round.closed then return end
	round.closed, round.won = true, true
	for _, unit in ipairs(SIDE) do
		if UnitExists(unit) and Plain(UnitIsDeadOrGhost(unit)) and not Plain(UnitIsFeignDeath(unit)) then round.won = false end
	end
end

--- Acha o resultado de cada round pelo total de cada jogador. rounds = { { a = { [nome] = true }, won = palpite } },
-- totals = { [nome] = rounds ganhos }. Devolve { true, false ou nil por round }.
function M.Solve(rounds, totals, me)
	local count = #rounds
	local best, score, fits = nil, -1, {}
	for mask = 0, 2 ^ count - 1 do
		local wins, result, value = {}, {}, mask
		for i = 1, count do
			result[i] = value % 2 == 1
			value = math.floor(value / 2)
		end
		for name in pairs(totals) do wins[name] = 0 end
		for i, round in ipairs(rounds) do
			for name in pairs(totals) do
				if (name == me or round.a[name] or false) == result[i] then wins[name] = wins[name] + 1 end
			end
		end
		local ok, seen = true, 0
		for name, total in pairs(totals) do ok = ok and wins[name] == total end
		if ok then
			for i, round in ipairs(rounds) do
				if round.won == result[i] then seen = seen + 1 end
			end
			if seen > score then best, score, fits = result, seen, { result }
			elseif seen == score then fits[#fits + 1] = result end
		end
	end
	if not best then return end
	local final = {}
	for i = 1, count do
		final[i] = best[i]
		for _, other in ipairs(fits) do
			if other[i] ~= best[i] then final[i] = nil end
		end
	end
	return final
end

-- Fim da partida ---------------------------------------------------------------------------------------

--- Lê o placar. nil enquanto o jogo não o libera.
local function ReadScore()
	local players, stat = {}, C_PvP.GetCustomVictoryStatID()
	for i = 1, GetNumBattlefieldScores() do
		local score = C_PvP.GetScoreInfo(i)
		if not score or not Plain(score.name) or Plain(score.damageDone) == nil or Plain(score.rating) == nil then return end
		local won
		for _, entry in ipairs(score.stats or {}) do
			if entry.pvpStatID == stat then won = Plain(entry.pvpStatValue) end
		end
		players[i] = { n = ns.modules.stats.FullName(score.name), c = score.classToken, s = SpecID(score.classToken, Plain(score.talentSpec)),
			f = score.faction, r = score.rating + (Plain(score.ratingChange) or 0), d = Plain(score.ratingChange) or 0,
			m = Plain(score.postmatchMMR), dmg = score.damageDone, heal = Plain(score.healingDone), w = won }
	end
	return #players > 1 and players or nil
end

--- Monta o registro da partida. Rounds: a = posição dos aliados na lista de jogadores, w = 1 ganho, 0 perdido.
local function Build(open, players)
	local me, index, mine = ns.modules.stats.Me(), {}, nil
	for i, player in ipairs(players) do
		index[player.n] = i
		if player.n == me then mine = player end
	end
	if not mine then return end
	local match = { t = open.time, me = me, spec = open.spec, map = open.map, players = players, rounds = {}, r = mine.r, d = mine.d, m = mine.m }
	if open.kind == "shuffle" then
		match.b = "shuffle"
		local rounds, totals = {}, {}
		for i, round in ipairs(open.rounds) do
			local a = {}
			for _, name in ipairs(round.allies) do a[name] = true end
			rounds[i] = { a = a, won = round.won }
		end
		for _, player in ipairs(players) do totals[player.n] = player.w or 0 end
		local result = M.Solve(rounds, totals, me)
		for i, round in ipairs(rounds) do
			local allies = {}
			for name in pairs(round.a) do allies[#allies + 1] = index[name] end
			local won = result and result[i]
			if not result then won = round.won end
			match.rounds[i] = { a = allies, w = won == true and 1 or won == false and 0 or nil }
		end
		match.w, match.g = mine.w or 0, #rounds
	else
		match.b = #players > 4 and "3v3" or "2v2"
		local allies, winner = {}, C_PvP.GetActiveMatchWinner()
		for i, player in ipairs(players) do
			if player.f == mine.f and player ~= mine then allies[#allies + 1] = i end
		end
		local won = (winner == 0 or winner == 1) and winner == GetBattlefieldArenaFaction()
		match.rounds[1] = { a = allies, w = won and 1 or 0 }
		match.w, match.g = won and 1 or 0, 1
	end
	return match
end

local reading

--- A partida acabou: tenta ler o placar por alguns segundos, porque rating e MMR chegam um pouco depois.
local function Finish()
	EndRound()
	local open = ns.db.matchOpen
	if not open or reading then return end
	reading = true
	local tries, record = 0, nil
	local function Try()
		tries = tries + 1
		local players = InArena() and ReadScore()
		local match = players and Build(open, players)
		if match then
			local list = ns.db.matchLog
			if record then
				list[#list] = match
			else
				list[#list + 1] = match
				if #list > LIMIT then table.remove(list, 1) end
			end
			record = match
		end
		if tries < 5 and InArena() then
			C_Timer.After(1, Try)
		else
			reading = nil
			ns.db.matchOpen = nil
			M.Refresh()
		end
	end
	Try()
end

--- O jogo mudou de fase: porta aberta, fim de round ou fim da partida.
local function State()
	local state = C_PvP.GetActiveMatchState()
	if state == Enum.PvPMatchState.Engaged then
		StartRound()
		Allies()
		C_Timer.After(2, Allies)
	elseif state == Enum.PvPMatchState.PostRound then
		EndRound()
	elseif state == Enum.PvPMatchState.Complete then
		Finish()
	end
end

-- Contas ------------------------------------------------------------------------------------------------

--- Partidas do filtro aberto na janela, da mais nova para a mais velha.
function M.Filtered()
	local list, me, spec = {}, ns.modules.stats.Me(), PlayerUtil.GetCurrentSpecID()
	for i = #ns.db.matchLog, 1, -1 do
		local match = ns.db.matchLog[i]
		local scope = ns.db.matchScope
		if match.b == ns.db.matchBracket and (scope == "all" or scope == "spec" and match.spec == spec or scope == "char" and match.me == me) then
			list[#list + 1] = match
		end
	end
	return list
end

--- Nome e ícone de uma spec, com a cor da classe.
local function Spec(id)
	local _, name, _, icon, role, class = GetSpecializationInfoByID(id)
	if not name then return ns.T("Spec desconhecida"), 134400 end
	local color = C_ClassColor.GetClassColor(class)
	return color and color:WrapTextInColorCode(name) or name, icon, role
end

--- Soma um resultado a uma linha.
local function Count(rows, key, won)
	local row = rows[key]
	if not row then
		row = { key = key, won = 0, played = 0 }
		rows[key] = row
	end
	row.played, row.won = row.played + 1, row.won + won
	return row
end

--- Linhas de uma aba: por spec inimiga, comp inimiga, spec aliada ou mapa, com rounds ganhos e jogados.
function M.Group(kind)
	local rows, total = {}, 0
	for _, match in ipairs(M.Filtered()) do
		local me = match.me
		for _, round in ipairs(match.rounds) do
			if round.w then
				total = total + 1
				local ally = {}
				for _, i in ipairs(round.a) do ally[i] = true end
				if kind == "map" then
					Count(rows, match.map or 0, round.w)
				else
					local comp = {}
					for i, player in ipairs(match.players) do
						if player.n ~= me then
							if kind == "with" then
								if ally[i] then Count(rows, player.s, round.w) end
							elseif not ally[i] then
								if kind == "against" then Count(rows, player.s, round.w) else comp[#comp + 1] = player.s end
							end
						end
					end
					if kind == "comp" and #comp > 0 then
						table.sort(comp)
						Count(rows, table.concat(comp, "-"), round.w).comp = comp
					end
				end
			end
		end
	end
	local list = {}
	for _, row in pairs(rows) do list[#list + 1] = row end
	table.sort(list, function(a, b)
		if a.played ~= b.played then return a.played > b.played end
		return tostring(a.key) < tostring(b.key)
	end)
	return list, total
end

--- Uma linha por personagem e modalidade: rating, melhor, MMR, aproveitamento e a sequência das últimas partidas.
function M.Summary()
	local list = {}
	for name, char in pairs(ns.db.chars) do
		for key, info in pairs(char.ratings) do
			if info.played > 0 then
				local row = { char = name, class = char.class, bracket = key, rating = info.rating, best = info.best or 0, won = info.won, played = info.played, streak = 0 }
				for i = #char.history, 1, -1 do
					local entry = char.history[i]
					if entry.key == key then
						row.mmr = row.mmr or entry.mmr
						local sign = entry.delta > 0 and 1 or entry.delta < 0 and -1 or 0
						if sign == 0 or (row.streak ~= 0 and (row.streak > 0) ~= (sign > 0)) then break end
						row.streak = row.streak + sign
					end
				end
				list[#list + 1] = row
			end
		end
	end
	table.sort(list, function(a, b)
		if a.rating ~= b.rating then return a.rating > b.rating end
		return a.char .. a.bracket < b.char .. b.bracket
	end)
	return list
end

-- Janela --------------------------------------------------------------------------------------------------

local window

local function Percent(won, played)
	return math.floor(100 * won / math.max(1, played) + 0.5)
end

--- Texto e barra de aproveitamento: verde de metade para cima, vermelho para baixo.
local function PaintRate(row, won, played)
	local rate = won / math.max(1, played)
	row.right:SetText(Percent(won, played) .. "%")
	row.under:SetText(ns.T("%d de %d"):format(won, played))
	row.bar:SetWidth(math.max(1, row:GetWidth() * rate))
	if rate >= 0.5 then row.bar:SetColorTexture(0.2, 0.6, 0.25, 0.28) else row.bar:SetColorTexture(0.7, 0.2, 0.18, 0.28) end
	row.bar:Show()
end

local function MapName(id)
	return id and id ~= 0 and GetRealZoneText(id) or ns.T("Mapa desconhecido")
end

local function PaintClass(icon, class)
	icon:SetAtlas("classicon-" .. (class or "priest"):lower())
end

local function Paint(row, item)
	row.bar:Hide()
	row.icon:SetTexCoord(0, 1, 0, 1)
	if ns.db.matchTab == "summary" then
		PaintClass(row.icon, item.class)
		local color = C_ClassColor.GetClassColor(item.class or "PRIEST")
		local short = item.char:match("^[^-]+") or item.char
		row.name:SetText((color and color:WrapTextInColorCode(short) or short) .. "  " .. item.bracket)
		local streak = item.streak
		row.sub:SetText(ns.T("melhor %d"):format(item.best) .. (item.mmr and "  MMR " .. item.mmr or "")
			.. (math.abs(streak) > 1 and "  " .. ns.T(streak > 0 and "%d subindo" or "%d caindo"):format(math.abs(streak)) or ""))
		PaintRate(row, item.won, item.played)
		row.right:SetText(item.rating)
		row.under:SetText(("%d%% (%d/%d)"):format(Percent(item.won, item.played), item.won, item.played))
	elseif ns.db.matchTab == "list" then
		local spec, icon = Spec(item.spec or 0)
		row.icon:SetTexture(icon)
		row.name:SetText(MapName(item.map))
		row.sub:SetText(date("%d/%m %H:%M", item.t) .. "  " .. spec)
		PaintRate(row, item.w, item.g)
		row.right:SetText(("%d (%+d)"):format(item.r, item.d))
	elseif ns.db.matchTab == "comp" then
		row.icon:SetTexture(select(2, Spec(item.comp[1])))
		local names = {}
		for i, id in ipairs(item.comp) do names[i] = (Spec(id)) end
		row.name:SetText(table.concat(names, ", "))
		row.sub:SetText("")
		PaintRate(row, item.won, item.played)
	elseif ns.db.matchTab == "map" then
		row.icon:SetTexture(132147) -- espadas cruzadas
		row.name:SetText(MapName(item.key))
		row.sub:SetText("")
		PaintRate(row, item.won, item.played)
	else
		local name, icon = Spec(item.key)
		row.icon:SetTexture(icon)
		row.name:SetText(name)
		local _, _, _, _, _, _, class = GetSpecializationInfoByID(item.key)
		row.sub:SetText(class or "")
		PaintRate(row, item.won, item.played)
	end
end

local function Short(value)
	value = value or 0
	return value >= 1e6 and ("%.1fM"):format(value / 1e6) or value >= 1e3 and ("%dK"):format(value / 1e3) or tostring(value)
end

--- Detalhe de uma partida: placar e, no Shuffle, com quem você caiu em cada round.
local function Tip(_, item)
	local tab = ns.db.matchTab
	if tab == "list" then
		GameTooltip:SetText(MapName(item.map))
		if item.m and item.m > 0 then GameTooltip:AddLine("MMR " .. item.m, 1, 1, 1) end
		for _, player in ipairs(item.players) do
			GameTooltip:AddDoubleLine(("%s  %s"):format(player.n:match("^[^-]+") or player.n, (Spec(player.s))),
				ns.T("%d  dano %s  cura %s"):format(player.r, Short(player.dmg), Short(player.heal)), 1, 1, 1, 0.8, 0.8, 0.8)
		end
		if #item.rounds > 1 then
			GameTooltip:AddLine(" ")
			for i, round in ipairs(item.rounds) do
				local names = {}
				for _, index in ipairs(round.a) do names[#names + 1] = (Spec(item.players[index].s)) end
				local result = round.w == 1 and "|cff4fbf4f" .. ns.T("ganho") or round.w == 0 and "|cffd8524a" .. ns.T("perdido") or "|cffaaaaaa?"
				GameTooltip:AddDoubleLine(ns.T("Round %d com %s"):format(i, table.concat(names, ", ")), result .. "|r", 1, 1, 1)
			end
		end
	elseif tab == "summary" then
		GameTooltip:SetText(item.char)
		GameTooltip:AddLine(item.bracket, 1, 1, 1)
	elseif tab == "comp" then
		for _, id in ipairs(item.comp) do GameTooltip:AddLine((Spec(id))) end
	else
		GameTooltip:SetText(tab == "map" and MapName(item.key) or (Spec(item.key)))
		GameTooltip:AddLine(ns.T("%d rounds ganhos de %d"):format(item.won, item.played), 1, 1, 1)
	end
end

local FEW = 30 -- abaixo disto a porcentagem ainda diz pouco

local function Create()
	local T, kit = ns.T, ns.modules.options.kit
	window = ns.ListWindow("MVSMPVPMatches", {
		title = "Análise das partidas", key = "matchTab", rows = 10, seconds = 60, home = { "CENTER", 0, 40 },
		width = 500, tabWidth = 80, top = 96,
		tabs = { { "summary", "Resumo" }, { "list", "Partidas" }, { "against", "Contra" }, { "comp", "Comps" }, { "with", "Com" }, { "map", "Mapas" } },
		events = { "PVP_RATED_STATS_UPDATE" },
		OnShow = function() RequestRatedInfo() end,
		Read = function(tab)
			for _, filter in ipairs(window.filters) do filter:SetShown(tab ~= "summary") end
			if tab == "summary" then
				return M.Summary(), "Entre em cada personagem uma vez para ele aparecer aqui."
			end
			local empty = "Nenhuma partida ranqueada guardada com este filtro. A contagem começa na próxima que você jogar."
			if tab == "list" then return M.Filtered(), empty end
			local list, total = M.Group(tab)
			return list, empty, total > 0 and total < FEW and T("%d rounds: ainda é pouco para tirar conclusão."):format(total) or nil
		end,
		Paint = Paint, Tip = Tip,
	})
	window.filters = {
		kit.Choice(window, 10, -62, 150, M.BRACKETS, "matchBracket", window.Refresh),
		kit.Choice(window, 170, -62, 190, { { "spec", T("Só esta spec") }, { "char", T("Este personagem") }, { "all", T("Todos os personagens") } }, "matchScope", window.Refresh),
	}
end

function M.Refresh()
	if window then window.Refresh() end
end

--- Abre ou fecha a janela.
function M.Toggle()
	if not window then Create() end
	window:SetShown(not window:IsShown())
end

function M.Init()
	if not ns.Enabled("matches") then return end
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PVP_MATCH_STATE_CHANGED", "PVP_MATCH_COMPLETE", "GROUP_ROSTER_UPDATE" }) do events:RegisterEvent(event) end
	events:SetScript("OnEvent", function(_, event, _, reload)
		if event == "PLAYER_ENTERING_WORLD" then
			-- partida aberta só continua depois de um /reload dentro da arena
			if not (reload and InArena()) then ns.db.matchOpen = nil else State() end
		elseif event == "GROUP_ROSTER_UPDATE" then
			if ns.db.matchOpen then Allies() end
		elseif event == "PVP_MATCH_COMPLETE" then
			Finish()
		else
			State()
		end
	end)
end

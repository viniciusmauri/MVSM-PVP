-- Painel semanal: uma linha por personagem com rating, partidas da semana, Honor, Conquest, Great Vault e chave de M+.
-- Cada personagem grava os próprios dados quando está logado; os outros aparecem como estavam na última vez.
local _, ns = ...

local M = {}
ns.modules.weekly = M

local HONOR, CONQUEST = 1792, 1602
local ROWS, LINE, WIDTH = 14, 22, 776
-- título, posição e largura
M.COLUMNS = { { "Personagem", 10, 130 }, { "iLvl", 144, 40 }, { "Solo Shuffle", 188, 80 }, { "Rounds na semana", 272, 110 },
	{ "Honor", 386, 56 }, { "Conquest", 446, 96 }, { "Great Vault", 546, 110 }, { "M+", 660, 106 } }
local VAULT = { { "Raid", "R" }, { "Activities", "M" }, { "World", "D" }, { "RankedPvP", "P" } }
local window, offset = nil, 0
local rated, keysReady, queued = false, false, false

local function Plain(value)
	if issecretvalue(value) then return nil end
	return value
end

--- Diz se os dados da semana ainda valem.
function M.Fresh(week)
	return week.reset ~= nil and time() < week.reset
end

--- Quantidade, ganho e limite de uma moeda. O limite do Conquest conta o que já foi ganho, não o que sobrou.
local function Currency(id)
	local info = C_CurrencyInfo.GetCurrencyInfo(id)
	local quantity = info and Plain(info.quantity)
	if not quantity then return end
	local max = Plain(info.maxQuantity) or 0
	return quantity, max > 0 and (info.useTotalEarnedForMaxQty and Plain(info.totalEarned) or quantity) or nil, max > 0 and max or nil
end

--- Grava o personagem logado. Dado que o jogo ainda não carregou não apaga o que já estava guardado.
local function Save()
	local stats = ns.modules.stats
	local char = stats.Char()
	local week = char.week or {}
	char.week = week
	if not M.Fresh(week) then week.games, week.vault, week.key = nil, nil, nil end
	local left = C_DateAndTime.GetSecondsUntilWeeklyReset()
	if left and left > 0 then week.reset = time() + left end
	week.seen = time()
	local _, equipped, pvp = GetAverageItemLevel()
	week.level, week.pvpLevel = Plain(equipped) or week.level, Plain(pvp) or week.pvpLevel
	week.honor = Currency(HONOR) or week.honor
	local conquest, earned, max = Currency(CONQUEST)
	if conquest then week.conquest, week.earned, week.max = conquest, earned, max end
	if rated then -- antes da resposta do servidor tudo vem zerado
		rated = false
		week.games = week.games or {}
		for _, bracket in ipairs(stats.BRACKETS) do
			local info = { GetPersonalRatedInfo(bracket.index) }
			local played, won = Plain(info[bracket.week]), Plain(info[bracket.week + 1])
			if played then week.games[stats.Key(bracket)] = played > 0 and { played = played, won = won or 0 } or nil end
		end
	end
	local slots = C_WeeklyRewards.GetActivities() or {}
	if #slots > 0 then
		week.vault = {}
		for _, slot in ipairs(slots) do
			local row = week.vault[slot.type] or { done = 0, total = 0 }
			week.vault[slot.type] = row
			row.total = row.total + 1
			if slot.progress >= slot.threshold then row.done = row.done + 1 end
		end
		week.chest = C_WeeklyRewards.HasAvailableRewards() or nil
	end
	local level, map = C_MythicPlus.GetOwnedKeystoneLevel(), C_MythicPlus.GetOwnedKeystoneChallengeMapID()
	if level and level > 0 and map then
		week.key = { level = level, name = C_ChallengeMode.GetMapUIInfo(map) or "?" }
	elseif keysReady then
		week.key = nil
	end
	M.Draw()
end

--- Junta os avisos do jogo em uma gravação só; em combate ou dentro da partida, fica para depois.
local function Queue()
	if queued then return end
	queued = true
	C_Timer.After(1, function()
		queued = false
		local _, kind = IsInInstance()
		if InCombatLockdown() or kind == "arena" or kind == "pvp" then return end
		Save()
	end)
end

--- Maior rating de Solo Shuffle entre as specs, e os rounds da semana somados.
function M.Shuffle(char)
	local best, played, won = 0, 0, 0
	for key, rating in pairs(char.ratings or {}) do
		if key:find("^Solo Shuffle") and rating.played > 0 then best = math.max(best, rating.rating) end
	end
	if M.Fresh(char.week) then
		for key, games in pairs(char.week.games or {}) do
			if key:find("^Solo Shuffle") then played, won = played + games.played, won + games.won end
		end
	end
	return best, played, won
end

--- Great Vault em texto curto: "R 0/3 M 1/3 D 2/3"; depois do reset, diz se ficou baú para abrir.
function M.Vault(week)
	local fresh, parts, done = M.Fresh(week), {}, 0
	for _, entry in ipairs(VAULT) do
		local row = week.vault and week.vault[Enum.WeeklyRewardChestThresholdType[entry[1]]]
		if row then
			done = done + row.done
			parts[#parts + 1] = ("%s%s %d|r"):format(row.done > 0 and "|cff66ff66" or "|cff999999", entry[2], row.done)
		end
	end
	if (fresh and week.chest) or (not fresh and (done > 0 or week.chest)) then return "|cffffd100" .. ns.T("abrir o baú") .. "|r" end
	return fresh and #parts > 0 and table.concat(parts, "  ") or "-"
end

--- Personagens gravados: o logado em cima, depois por rating de Solo Shuffle.
function M.List()
	local list, me = {}, ns.modules.stats.Me()
	for name, char in pairs(ns.db.chars) do
		if char.week then list[#list + 1] = { name = name, char = char, rating = M.Shuffle(char), me = name == me } end
	end
	table.sort(list, function(a, b)
		if a.me ~= b.me then return a.me end
		if a.rating ~= b.rating then return a.rating > b.rating end
		return a.name < b.name
	end)
	return list
end

--- Tira um personagem do painel (o rating continua em Estatísticas); ele volta quando logar.
function M.Forget(name)
	if name == ns.modules.stats.Me() then return end
	ns.db.chars[name].week = nil
	M.Draw()
end

local function Tooltip(row)
	local entry = row.entry
	if not entry or not entry.char.week then return end -- linha de um personagem já removido
	local week, fresh = entry.char.week, M.Fresh(entry.char.week)
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:AddLine(entry.name)
	GameTooltip:AddDoubleLine(ns.T("Visto em"), date("%d/%m %H:%M", week.seen), 1, 1, 1, 1, 1, 1)
	if week.pvpLevel then GameTooltip:AddDoubleLine(ns.T("iLvl em PvP"), ("%.1f"):format(week.pvpLevel), 1, 1, 1, 1, 1, 1) end
	local keys = {}
	for key, rating in pairs(entry.char.ratings or {}) do
		if rating.played > 0 then keys[#keys + 1] = key end
	end
	table.sort(keys)
	for _, key in ipairs(keys) do
		local games = fresh and week.games and week.games[key]
		GameTooltip:AddDoubleLine(key, ("%d  |cff999999%s|r"):format(entry.char.ratings[key].rating,
			games and ns.T("semana: %d de %d"):format(games.won, games.played) or ns.T("sem jogar na semana")), 1, 1, 1, 1, 1, 1)
	end
	if not entry.me then GameTooltip:AddLine(ns.T("Clique direito: tirar do painel"), 0.6, 0.6, 0.6) end
	GameTooltip:Show()
end

--- Redesenha o painel aberto.
function M.Draw()
	if not window or not window:IsShown() then return end
	local list = M.List()
	offset = math.max(0, math.min(offset, #list - ROWS))
	for i, row in ipairs(window.rows) do
		local entry = list[i + offset]
		row.entry = entry
		row:SetShown(entry ~= nil)
		if entry then
			local week, cells = entry.char.week, row.cells
			local fresh = M.Fresh(week)
			local rating, played, won = M.Shuffle(entry.char)
			local color = C_ClassColor.GetClassColor(entry.char.class or "PRIEST")
			local short = entry.name:match("^[^-]+") or entry.name
			cells[1]:SetText((color and color:WrapTextInColorCode(short) or short) .. (entry.me and " *" or ""))
			cells[2]:SetText(week.level and ("%d"):format(week.level) or "-")
			cells[3]:SetText(rating > 0 and tostring(rating) or "-")
			cells[4]:SetText(played > 0 and ns.T("%d de %d"):format(won, played) or "-")
			cells[5]:SetText(week.honor and BreakUpLargeNumbers(week.honor) or "-")
			cells[6]:SetText(week.conquest and (BreakUpLargeNumbers(week.conquest)
				.. (week.max and (" |cff999999%d/%d|r"):format(week.earned, week.max) or "")) or "-")
			cells[7]:SetText(M.Vault(week))
			cells[8]:SetText(fresh and week.key and ("+%d %s"):format(week.key.level, week.key.name) or "-")
		end
	end
	window.empty:SetShown(#list == 0)
	local shown = math.max(1, math.min(ROWS, #list))
	window.foot:SetText(#list > ROWS and ns.T("%d a %d de %d. Role para ver mais."):format(offset + 1, offset + shown, #list)
		or ns.T("Great Vault: R raide, M Mítica+, D Delves e mundo, P PvP. Cada personagem precisa logar uma vez."))
	window:SetHeight(84 + shown * LINE)
end

local function Label(parent, font, size, x, y, width)
	local text = parent:CreateFontString(nil, "OVERLAY", font)
	text:SetPoint("TOPLEFT", x, y)
	text:SetJustifyH("LEFT")
	if width then
		text:SetWidth(width)
		text:SetWordWrap(false)
	end
	return ns.Font(text, size)
end

local function Create()
	window = CreateFrame("Frame", "MVSMPVPWeekly", UIParent)
	window:SetSize(WIDTH, 120)
	window:SetFrameStrata("HIGH")
	ns.Skin(window)
	window:EnableMouseWheel(true)
	window:SetScript("OnMouseWheel", function(_, delta)
		offset = offset - delta
		M.Draw()
	end)
	local title = Label(window, "GameFontNormal", 14, 10, -10)
	ns.ClassText(title)
	title:SetText(ns.T("Semana dos personagens"))
	local close = ns.Flat(CreateFrame("Button", nil, window, "UIPanelCloseButton"), "close")
	close:SetPoint("TOPRIGHT", -4, -4)
	close:SetScript("OnClick", function() window:Hide() end)
	for _, column in ipairs(M.COLUMNS) do
		Label(window, "GameFontDisable", 11, column[2], -36, column[3]):SetText(ns.T(column[1]))
	end
	window.rows = {}
	for i = 1, ROWS do
		local row = CreateFrame("Button", nil, window)
		row:SetSize(WIDTH - 8, LINE)
		row:SetPoint("TOPLEFT", 4, -54 - (i - 1) * LINE)
		row:RegisterForClicks("RightButtonUp")
		ns.modules.lines.Add(row)
		local hover = row:CreateTexture(nil, "HIGHLIGHT")
		hover:SetAllPoints()
		hover:SetTexture("Interface\\Buttons\\WHITE8X8")
		hover:SetVertexColor(1, 1, 1, 0.08)
		row.cells = {}
		for c, column in ipairs(M.COLUMNS) do
			row.cells[c] = Label(row, "GameFontHighlight", 12, column[2] - 4, -5, column[3])
		end
		ns.modules.own.Grip(row, window)
		row:SetScript("OnEnter", Tooltip)
		row:SetScript("OnLeave", function() GameTooltip:Hide() end)
		row:SetScript("OnClick", function(self)
			GameTooltip:Hide()
			if self.entry then M.Forget(self.entry.name) end
		end)
		window.rows[i] = row
	end
	window.empty = Label(window, "GameFontDisable", 12, 10, -59)
	window.empty:SetText(ns.T("Entre em cada personagem uma vez para ele aparecer aqui."))
	window.foot = window:CreateFontString(nil, "OVERLAY", "GameFontDisable")
	window.foot:SetPoint("BOTTOMLEFT", 10, 9)
	ns.Font(window.foot, 11)
	table.insert(UISpecialFrames, "MVSMPVPWeekly") -- fecha com Esc
	window:SetScript("OnShow", M.Draw)
	window:Hide()
	ns.modules.own.Add(window, { lock = { -32, -8 }, x = "weeklyX", y = "weeklyY", start = { 0, 60 }, half = 100 })
end

--- Posição escolhida no Editar UI.
function M.Move()
	if window then ns.modules.own.Place(window) end
end

--- Abre ou fecha o painel.
function M.Toggle()
	if not window then Create() end
	window:SetShown(not window:IsShown())
end

table.insert(ns.modules.unlock.ELEMENTS, { "Semana dos personagens", WIDTH, 200, function() return ns.db.weeklyX, ns.db.weeklyY end,
	function(x, y)
		ns.db.weeklyX, ns.db.weeklyY = x, y
		M.Move()
	end, { 0, 60 } })

function M.Init()
	if not ns.Enabled("weekly") then return end
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "PVP_RATED_STATS_UPDATE", "WEEKLY_REWARDS_UPDATE",
		"CHALLENGE_MODE_MAPS_UPDATE", "CURRENCY_DISPLAY_UPDATE", "PLAYER_AVG_ITEM_LEVEL_UPDATE" }) do
		events:RegisterEvent(event)
	end
	events:SetScript("OnEvent", function(_, event)
		if event == "PVP_RATED_STATS_UPDATE" then rated = true end
		if event == "CHALLENGE_MODE_MAPS_UPDATE" then keysReady = true end
		Queue()
	end)
	C_MythicPlus.RequestMapInfo() -- traz a chave; a resposta chega em CHALLENGE_MODE_MAPS_UPDATE
end

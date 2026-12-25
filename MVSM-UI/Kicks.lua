-- Kicks usados na arena (dos inimigos e do grupo) e o trinket PvP dos aliados, na ideia do MiniAuras.
-- No 12.x o addon não lê quem deu o kick em você: mostra o nome que o jogo entrega e conta a recarga.
local _, ns = ...

local M = {}
ns.modules.kicks = M

-- spec -> { magia do kick, recarga }
local KICK = {
	[71] = { 6552, 15 }, [72] = { 6552, 15 }, [73] = { 6552, 15 }, [250] = { 47528, 15 }, [251] = { 47528, 15 }, [252] = { 47528, 15 },
	[577] = { 183752, 15 }, [581] = { 183752, 15 }, [1480] = { 183752, 15 }, [268] = { 116705, 15 }, [269] = { 116705, 15 },
	[66] = { 96231, 15 }, [70] = { 96231, 15 }, [102] = { 78675, 60 }, [103] = { 106839, 15 }, [104] = { 106839, 15 },
	[253] = { 147362, 24 }, [254] = { 147362, 24 }, [255] = { 187707, 15 }, [62] = { 2139, 20 }, [63] = { 2139, 20 }, [64] = { 2139, 20 },
	[265] = { 132409, 24 }, [266] = { 132409, 30 }, [267] = { 132409, 24 }, [262] = { 57994, 12 }, [263] = { 57994, 12 }, [264] = { 57994, 30 },
	[258] = { 15487, 45 }, [259] = { 1766, 15 }, [260] = { 1766, 15 }, [261] = { 1766, 15 }, [1467] = { 351338, 20 },
}
M.KICK = KICK -- as barras entre classes também usam
local OWN = { [119910] = true, [19647] = true } -- kick do Warlock pelo pet
for _, kick in pairs(KICK) do OWN[kick[1]] = true end

local UNKNOWN, DEFAULT = 134400, 15 -- ícone de interrogação; a recarga mais comum
local ICON, SLOTS = 30, 3
local rows = {} -- "enemy" e "ally" -> { frame, list }
M.rows = rows
local last, mine = {}, 0

local function Secret(v)
	return issecretvalue and issecretvalue(v)
end

local function Arena()
	local _, instance = IsInInstance()
	return instance == "arena"
end

--- Ícone com recarga e nome embaixo.
local function Icon(parent, size)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(size, size)
	f.icon = f:CreateTexture(nil, "ARTWORK")
	f.icon:SetAllPoints()
	f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	f.cooldown = CreateFrame("Cooldown", nil, f, "CooldownFrameTemplate")
	f.cooldown:SetAllPoints()
	f.name = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	f.name:SetPoint("TOP", f, "BOTTOM", 0, -1)
	f.name:SetWidth(size + 26)
	f.name:SetWordWrap(false)
	return f
end

local function Draw(key)
	local row, now = rows[key], GetTime()
	for i = #row.list, 1, -1 do
		if row.list[i].start + row.list[i].duration <= now then table.remove(row.list, i) end
	end
	row.title:SetShown(#row.list > 0)
	for i, f in ipairs(row.icons) do
		local kick = row.list[i]
		f:SetShown(kick ~= nil)
		if kick then
			f.icon:SetTexture(kick.icon)
			f.cooldown:SetCooldown(kick.start, kick.duration)
			f.name:SetText(kick.name)
		end
	end
end

local function Add(key, name, icon, duration, guess)
	local list = rows[key].list
	table.insert(list, 1, { start = GetTime(), duration = duration, icon = icon, name = name, guess = guess })
	list[SLOTS + 1] = nil
	Draw(key)
	C_Timer.After(duration + 0.1, function() Draw(key) end)
end

--- Entre as specs possíveis: um só kick dá ícone e recarga; vários dão "?" e a maior recarga, para não
--- marcar o kick como pronto antes da hora.
local function Guess(specs)
	local spell, longest, same = nil, nil, true
	for _, spec in ipairs(specs) do
		local kick = KICK[spec]
		if kick then
			if spell and (spell ~= kick[1] or longest ~= kick[2]) then same = false end
			spell, longest = spell or kick[1], math.max(longest or 0, kick[2])
		end
	end
	if not spell then return UNKNOWN, DEFAULT end
	return same and C_Spell.GetSpellTexture(spell) or UNKNOWN, longest
end

--- A classe de quem interrompeu só é legível quando o interrompido é você.
local function EnemyKick(class)
	local specs = {}
	for i = 1, 3 do
		local spec = GetArenaOpponentSpec(i)
		if Secret(spec) then
			-- sem saber a spec, valem todas as da classe (ou todas as que existem)
			for id in pairs(KICK) do
				if not class or Secret(class) or select(6, GetSpecializationInfoByID(id)) == class then specs[#specs + 1] = id end
			end
		elseif spec and KICK[spec] and (not class or Secret(class) or select(6, GetSpecializationInfoByID(spec)) == class) then
			specs[#specs + 1] = spec
		end
	end
	return Guess(specs)
end

--- Aliado: as specs que têm a classe e a função de party1 e party2.
local function AllyKick()
	local specs = {}
	for i = 1, 2 do
		local _, class = UnitClass("party" .. i)
		local role = UnitGroupRolesAssigned("party" .. i)
		for spec in pairs(KICK) do
			local _, _, _, _, specRole, specClass = GetSpecializationInfoByID(spec)
			if specClass == class and specRole == role then specs[#specs + 1] = spec end
		end
	end
	return Guess(specs)
end

--- Uma conjuração parou. by só vem preenchido quando foi interrompida.
function M.Interrupted(unit, by)
	if by == nil or not ns.Enabled("kicks") or not Arena() then return end
	local now = GetTime()
	if last[unit] and now - last[unit] < 0.5 then return end
	last[unit] = now
	local name = UnitNameFromGUID(by)
	if unit:find("^arena") then
		if now - mine > 0.6 then -- o seu já entrou pelo UseOwn
			local icon, duration = AllyKick()
			Add("ally", name, icon, duration, true)
		end
	else
		local class = select(2, UnitClassFromGUID(by))
		local icon, duration = EnemyKick(class)
		Add("enemy", name, icon, duration)
	end
end

--- O seu kick (ou o do seu pet): aqui a magia é legível.
function M.UseOwn(spellID)
	if Secret(spellID) or not OWN[spellID] or not ns.Enabled("kicks") or not Arena() then return end
	mine = GetTime()
	-- o jogo às vezes avisa a interrupção antes da sua magia: tira o palpite
	local newest = rows.ally.list[1]
	if newest and newest.guess and mine - newest.start < 0.6 then table.remove(rows.ally.list, 1) end
	local spec = PlayerUtil.GetCurrentSpecID()
	Add("ally", UnitName("player"), C_Spell.GetSpellTexture(spellID), spec and KICK[spec] and KICK[spec][2] or DEFAULT)
end

-- trinket dos aliados

local allies = {}

function M.Trinkets()
	if not allies.frame then return end
	local on = ns.Enabled("allytrinket") and Arena()
	for i, f in ipairs(allies) do
		local unit = "party" .. i
		f:SetShown(on and UnitExists(unit) or false)
		if f:IsShown() then
			f.name:SetText(UnitName(unit))
			local duration = C_PvP.GetArenaCrowdControlDuration(unit)
			if duration then f.cooldown:SetCooldownFromDurationObject(duration) else f.cooldown:Clear() end
		end
	end
end

local function Place(frame, x, y)
	frame:ClearAllPoints()
	frame:SetPoint("CENTER", UIParent, "CENTER", x, y)
end

local function Create()
	for _, key in ipairs({ "enemy", "ally" }) do
		local frame = CreateFrame("Frame", nil, UIParent)
		frame:SetSize(SLOTS * (ICON + 30), ICON)
		rows[key] = { frame = frame, list = {}, icons = {} }
		for i = 1, SLOTS do
			local f = Icon(frame, ICON)
			f:SetPoint("LEFT", (i - 1) * (ICON + 30) + 15, 0)
			f:Hide()
			rows[key].icons[i] = f
		end
		local title = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		title:SetPoint("RIGHT", frame, "LEFT", 4, 0)
		title:SetText(ns.T(key == "enemy" and "Kick inimigo" or "Kick do grupo"))
		title:SetTextColor(key == "enemy" and 1 or 0.3, key == "enemy" and 0.3 or 1, 0.3)
		rows[key].title = title
		title:Hide()
	end
	allies.frame = CreateFrame("Frame", nil, UIParent)
	allies.frame:SetSize(80, ICON)
	for i = 1, 2 do
		local f = Icon(allies.frame, ICON)
		f:SetPoint("LEFT", (i - 1) * 50, 0)
		f.icon:SetTexture(1322720)
		f:Hide()
		allies[i] = f
	end
end

function M.Move()
	if not allies.frame then return end
	Place(rows.enemy.frame, ns.db.kicksX, ns.db.kicksY)
	Place(rows.ally.frame, ns.db.kicksX, ns.db.kicksY - 50)
	Place(allies.frame, ns.db.trinketsX, ns.db.trinketsY)
end

--- Exemplo por alguns segundos, em qualquer lugar.
function M.Test()
	Add("enemy", "Inimigo", C_Spell.GetSpellTexture(1766), 6)
	Add("ally", UnitName("player"), C_Spell.GetSpellTexture(6552), 6)
	allies[1]:Show()
	allies[1].name:SetText(UnitName("player"))
	allies[1].cooldown:SetCooldown(GetTime(), 6)
	C_Timer.After(6, M.Trinkets)
end

function M.Init()
	Create()
	M.Move()
	local elements = ns.modules.unlock.ELEMENTS
	table.insert(elements, { "Kicks usados", 200, 60, function() return ns.db.kicksX, ns.db.kicksY end,
		function(x, y) ns.db.kicksX, ns.db.kicksY = x, y M.Move() end, { 0, -110 } })
	table.insert(elements, { "Trinket dos aliados", 90, 44, function() return ns.db.trinketsX, ns.db.trinketsY end,
		function(x, y) ns.db.trinketsX, ns.db.trinketsY = x, y M.Move() end, { -300, -40 } })

	-- um quadro por unidade: RegisterUnitEvent não aceita a lista toda
	for _, unit in ipairs({ "player", "party1", "party2", "arena1", "arena2", "arena3" }) do
		local f = CreateFrame("Frame")
		for _, event in ipairs({ "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_EMPOWER_STOP" }) do
			f:RegisterUnitEvent(event, unit)
		end
		f:SetScript("OnEvent", function(_, event, _, _, _, a, b)
			-- no empower, o 4º dado é "completou" e quem interrompeu vem depois
			if event == "UNIT_SPELLCAST_EMPOWER_STOP" then M.Interrupted(unit, b) else M.Interrupted(unit, a) end
		end)
	end
	local own = CreateFrame("Frame")
	own:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "pet")
	own:SetScript("OnEvent", function(_, _, _, _, spellID) M.UseOwn(spellID) end)

	local arena = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE", "ARENA_COOLDOWNS_UPDATE",
		"ARENA_CROWD_CONTROL_SPELL_UPDATE", "PVP_MATCH_STATE_CHANGED", "ARENA_PREP_OPPONENT_SPECIALIZATIONS" }) do
		arena:RegisterEvent(event)
	end
	arena:SetScript("OnEvent", function(_, event, unit, spellID)
		if event == "ARENA_CROWD_CONTROL_SPELL_UPDATE" then
			for i, f in ipairs(allies) do
				-- a magia pode ser secreta: só é repassada
				if unit == "party" .. i then f.icon:SetTexture(C_Spell.GetSpellTexture(spellID)) end
			end
		elseif event == "PLAYER_ENTERING_WORLD" or event == "ARENA_PREP_OPPONENT_SPECIALIZATIONS" then
			-- a solo shuffle troca de rodada sem tela de carregamento
			-- partida nova: nada de recarga antiga na tela
			for key in pairs(rows) do
				wipe(rows[key].list)
				Draw(key)
			end
		end
		if Arena() and event ~= "ARENA_CROWD_CONTROL_SPELL_UPDATE" and event ~= "ARENA_COOLDOWNS_UPDATE" then
			for i = 1, #allies do C_PvP.RequestCrowdControlSpell("party" .. i) end
		end
		M.Trinkets()
	end)
end

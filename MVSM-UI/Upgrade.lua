-- Melhoria de itens (ideia do Pawn): diz se uma peça é melhor que a equipada para a spec em uso, qual atributo
-- vem primeiro e qual gema pôr. Aqui ficam as contas; as marcas na tela estão em UpgradeUI.lua.
-- Não simula o combate: soma os atributos da peça vezes o peso de cada um. Gema, encantamento, efeito de
-- berloque e bônus de conjunto ficam de fora da soma.
local _, ns = ...

local M = {}
ns.modules.upgrade = M

M.DATE, M.PATCH = "25/12/2026", "12.1.7" -- quando a referência abaixo foi conferida e o patch dos guias

-- chave, nome e como reconhecer num texto colado, em inglês ou português
M.STATS = {
	{ "vers", "Versatilidade", { "versat", "%f[%a]vers%f[%A]" } },
	{ "haste", "Aceleração", { "haste", "acelera" } },
	{ "mastery", "Maestria", { "mastery", "maestria" } },
	{ "crit", "Acerto crítico", { "crit", "crít" } },
}
local GAME = { vers = "VERSATILITY", haste = "HASTE", mastery = "MASTERY", crit = "CRIT", dps = "DAMAGE_PER_SECOND" }
local PRIMARY = { [LE_UNIT_STAT_STRENGTH or 1] = "STRENGTH", [LE_UNIT_STAT_AGILITY or 2] = "AGILITY", [LE_UNIT_STAT_INTELLECT or 4] = "INTELLECT" }

-- Ordem em PvP por spec e as gemas, escrita a partir de dois guias de PvP por spec (30/11 e 21/08/2026) ou de um
-- guia e das escolhas de jogadores de 3v3 alto. split: as duas fontes discordam na ordem; vale a mais recente.
local ENDURING, COGNITIVE = 241144, 241143 -- só uma destas por vez; a segunda dá Precognition a quem conjura
local LAPIS_H, LAPIS_M, PERIDOT_V, AMETHYST_V = 240916, 240918, 240894, 240902
M.REFERENCE = {
	[103] = { "vers mastery haste crit", AMETHYST_V, COGNITIVE },
	[254] = { "vers mastery haste crit", AMETHYST_V, ENDURING },
	[70] = { "vers mastery crit haste", AMETHYST_V, ENDURING, split = true },
	[71] = { "vers haste mastery crit", AMETHYST_V, ENDURING },
	[72] = { "vers mastery haste crit", AMETHYST_V, ENDURING, split = true },
	[265] = { "vers haste crit mastery", LAPIS_H, COGNITIVE, split = true },
	[267] = { "haste vers mastery crit", LAPIS_H, COGNITIVE, split = true },
	[251] = { "vers mastery haste crit", LAPIS_M, ENDURING },
	[269] = { "vers mastery haste crit", AMETHYST_V, ENDURING, split = true },
	[577] = { "vers mastery haste crit", AMETHYST_V, ENDURING },
	[62] = { "haste vers mastery crit", LAPIS_H, COGNITIVE, split = true },
	[63] = { "haste vers mastery crit", LAPIS_H, COGNITIVE, split = true },
	[64] = { "haste vers mastery crit", LAPIS_H, COGNITIVE },
	[256] = { "vers mastery haste crit", AMETHYST_V, COGNITIVE, split = true },
	[257] = { "vers mastery haste crit", AMETHYST_V, COGNITIVE, split = true, patch = "12.1.5" },
	[264] = { "vers mastery haste crit", AMETHYST_V, COGNITIVE },
}

-- gemas de dois atributos: maior -> menor -> item (qualidade 2). A maior dá 16 e a menor 7.
local GEMS = {
	haste = { crit = 240890, mastery = 240892, vers = 240894 }, mastery = { crit = 240898, haste = 240900, vers = 240902 },
	crit = { haste = 240906, mastery = 240908, vers = 240910 }, vers = { crit = 240914, haste = 240916, mastery = 240918 },
}
-- gemas de que só cabe uma no personagem
local UNIQUE = { [241142] = true, [241143] = true, [241144] = true, [240966] = true, [240967] = true, [240968] = true,
	[240969] = true, [240970] = true, [240971] = true, [240982] = true, [240983] = true }

-- Peso inicial de cada lugar da ordem, com o atributo principal valendo 1. É ponto de partida, não simulação.
local RANK = { 0.6, 0.5, 0.45, 0.35 }
-- quanto cresce por nível de item, nas tabelas do 12.1.7: principal, secundários e secundários de anel e colar
local GROW, GROW_SECOND, GROW_JEWEL = 1.00936, 1.0045, 1.0064

local ARMOR = { WARRIOR = 4, PALADIN = 4, DEATHKNIGHT = 4, HUNTER = 3, SHAMAN = 3, EVOKER = 3,
	ROGUE = 2, DRUID = 2, MONK = 2, DEMONHUNTER = 2, MAGE = 1, PRIEST = 1, WARLOCK = 1 }
local SLOTS = { INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 },
	INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 },
	INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 }, INVTYPE_WEAPON = { 16, 17 },
	INVTYPE_2HWEAPON = { 16 }, INVTYPE_RANGED = { 16 }, INVTYPE_RANGEDRIGHT = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 },
	INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 } }
local FURY, WAND = 72, 19

local cache, count = {}, 0 -- link -> resultado da comparação
local parts = {} -- link -> atributos lidos

--- Spec em uso e atributo principal dela; nil no personagem sem spec.
function M.Spec()
	local index = C_SpecializationInfo.GetSpecialization()
	if not index then return end
	local id, name, _, _, _, primary = C_SpecializationInfo.GetSpecializationInfo(index)
	if not id or id == 0 then return end
	return id, name, PRIMARY[primary]
end

-- Pesos --------------------------------------------------------------------------------------------

--- "vers haste" -> pesos na ordem.
local function Ranked(order)
	local weights, i = {}, 0
	for key in order:gmatch("%a+") do
		i = i + 1
		weights[key] = RANK[i]
	end
	return weights
end

--- Pesos da spec no conteúdo escolhido, e se foram mudados pela pessoa.
function M.Weights(spec, primary)
	local mode = ns.db.upMode
	local saved = ns.db.upWeights[spec] and ns.db.upWeights[spec][mode]
	if saved then return saved, true end
	local reference = mode == "pvp" and M.REFERENCE[spec]
	local weights = Ranked(reference and reference[1] or "")
	for _, stat in ipairs(M.STATS) do
		-- sem referência: em PvP, Versatility na frente; no resto, tudo igual
		weights[stat[1]] = weights[stat[1]] or (mode == "pvp" and stat[1] == "vers" and RANK[1]) or 0.45
	end
	weights.primary = 1
	weights.dps = primary == "INTELLECT" and 0 or 6 -- um de dano por segundo na arma vale 6 de poder de ataque
	return weights, false
end

--- Muda um peso; a primeira mudança copia os que estavam valendo.
function M.SetWeight(key, value)
	local spec, _, primary = M.Spec()
	if not spec then return end
	local weights, own = M.Weights(spec, primary)
	if not own then
		ns.db.upWeights[spec] = ns.db.upWeights[spec] or {}
		ns.db.upWeights[spec][ns.db.upMode] = weights
	end
	weights[key] = math.max(0, math.floor(value * 100 + 0.5) / 100)
	M.Changed()
end

function M.Default()
	local spec = M.Spec()
	if spec and ns.db.upWeights[spec] then ns.db.upWeights[spec][ns.db.upMode] = nil end
	M.Changed()
end

--- Lê pesos ("Haste=0.7, CritRating=0.5") ou só a ordem ("Vers > Haste > Mastery > Crit"). nil se não entender.
function M.Parse(text)
	text = text:lower()
	local numbers, found = {}, {}
	for name, value in text:gmatch("(%a+)%s*=%s*(%d+%.?%d*)") do
		if name == "strength" or name == "agility" or name == "intellect" then
			numbers.primary = math.max(numbers.primary or 0, tonumber(value))
		elseif name == "dps" or name == "mainhanddps" or name == "rangeddps" then
			numbers.dps = tonumber(value)
		end
		for _, stat in ipairs(M.STATS) do
			for _, word in ipairs(stat[3]) do
				if name:find(word) then numbers[stat[1]] = tonumber(value) end
			end
		end
	end
	if numbers.vers and numbers.haste and numbers.mastery and numbers.crit then return numbers end
	if text:find("=") then return end
	for _, stat in ipairs(M.STATS) do
		local first
		for _, word in ipairs(stat[3]) do
			local at = text:find(word)
			if at and (not first or at < first) then first = at end
		end
		if not first then return end
		found[#found + 1] = { stat[1], first }
	end
	table.sort(found, function(a, b) return a[2] < b[2] end)
	return Ranked(found[1][1] .. " " .. found[2][1] .. " " .. found[3][1] .. " " .. found[4][1])
end

--- Aplica um texto colado na spec e conteúdo atuais. true se deu certo.
function M.Paste(text)
	local spec, _, primary = M.Spec()
	local read = spec and M.Parse(text)
	if not read then return false end
	local base = {}
	for key, value in pairs((M.Weights(spec, primary))) do base[key] = value end
	-- os números de fora podem vir em outra escala: aqui o principal vale sempre 1
	local scale = read.primary and read.primary > 0 and read.primary or 1
	for key, value in pairs(read) do base[key] = math.floor(value / scale * 100 + 0.5) / 100 end
	base.primary = 1
	ns.db.upWeights[spec] = ns.db.upWeights[spec] or {}
	ns.db.upWeights[spec][ns.db.upMode] = base
	M.Changed()
	return true
end

--- Secundários do maior peso para o menor: { chave, ... }. Vazio quando não há ordem conhecida.
function M.Order()
	local spec, _, primary = M.Spec()
	if not spec then return {} end
	local weights, own = M.Weights(spec, primary)
	if not own and not (ns.db.upMode == "pvp" and M.REFERENCE[spec]) then return {} end
	local order = {}
	for i, stat in ipairs(M.STATS) do order[i] = stat[1] end
	table.sort(order, function(a, b)
		if weights[a] ~= weights[b] then return weights[a] > weights[b] end
		return a < b
	end)
	return order
end

function M.Name(key)
	for _, stat in ipairs(M.STATS) do
		if stat[1] == key then return ns.T(stat[2]) end
	end
end

--- De onde vem a ordem em uso, para mostrar na tela.
function M.Source()
	local T, spec, _, primary = ns.T, M.Spec()
	if not spec then return T("Personagem sem spec.") end
	local _, own = M.Weights(spec, primary)
	if own then return T("Pesos seus.") end
	local reference = ns.db.upMode == "pvp" and M.REFERENCE[spec]
	if not reference then return T("Sem referência conferida para esta spec: ponto de partida neutro.") end
	local text = T("Referência de PvP conferida em %s, patch %s."):format(M.DATE, reference.patch or M.PATCH)
	return reference.split and text .. " " .. T("Os guias discordam em parte da ordem.") or text
end

-- Gemas --------------------------------------------------------------------------------------------

local function HasUnique()
	for slot = 1, 17 do
		local link = GetInventoryItemLink("player", slot)
		for i = 1, link and 3 or 0 do
			if UNIQUE[C_Item.GetItemGemID(link, i) or 0] then return true end
		end
	end
end

--- Gema sugerida para os espaços comuns e, em PvP, a de que só cabe uma. IDs de item; nil sem ordem.
function M.Gems()
	local spec, _, primary = M.Spec()
	local order = M.Order()
	if not order[1] then return end
	local _, own = M.Weights(spec, primary)
	local reference = ns.db.upMode == "pvp" and M.REFERENCE[spec]
	local gem = not own and reference and reference[2] or GEMS[order[1]][order[2]]
	local unique
	if ns.db.upMode == "pvp" then
		unique = reference and reference[3] or primary == "INTELLECT" and COGNITIVE or ENDURING
	end
	return gem, unique
end

--- A próxima a pôr num espaço vazio.
function M.NextGem()
	local gem, unique = M.Gems()
	return unique and not HasUnique() and unique or gem
end

-- Comparação ---------------------------------------------------------------------------------------

--- O mesmo item sem encantamento e sem gemas, para comparar peça com peça.
local function Bare(link)
	return (link:gsub("(item:%d+):[^:|]*:[^:|]*:[^:|]*:[^:|]*:[^:|]*", "%1:::::", 1))
end

local pattern
--- Nível da peça em arena e BG, lido do texto do jogo; o normal se ela não tiver um próprio.
local function PvpLevel(link, level)
	if pattern == nil then
		local text = PVP_ITEM_LEVEL_TOOLTIP
		pattern = text and text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("([%^%$%(%)%.%[%]%*%+%-%?])", "%%%1")
			:gsub("%%%d*%%?%$?d", "(%%d+)") or false
	end
	local data = pattern and C_TooltipInfo.GetHyperlink(link)
	for _, line in ipairs(data and data.lines or {}) do
		local text = line.leftText
		if text and not issecretvalue(text) then
			local found = tonumber(text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):match(pattern))
			if found then return math.max(found, level) end
		end
	end
	return level
end

--- Tudo que a conta usa de uma peça, ou nil enquanto o jogo não a carregou.
local function Read(link)
	local item = parts[link]
	if item then return item end
	local id, _, _, place, _, class, subclass = C_Item.GetItemInfoInstant(link)
	local level = id and C_Item.IsItemDataCachedByID(id) and C_Item.GetDetailedItemLevelInfo(link)
	if not level then return end
	local stats = C_Item.GetItemStats(Bare(link)) or {} -- já carregado e sem atributos, como peça de aparência
	item = { id = id, place = place, class = class, subclass = subclass, level = level, values = {}, set = select(16, C_Item.GetItemInfo(link)) }
	item.minLevel = select(5, C_Item.GetItemInfo(link)) or 0
	item.two = place == "INVTYPE_2HWEAPON" or place == "INVTYPE_RANGED" or place == "INVTYPE_RANGEDRIGHT" and subclass ~= WAND
	item.pvp = PvpLevel(link, level)
	for name, value in pairs(stats) do
		for key, word in pairs(GAME) do
			if name:find(word, 1, true) then item.values[key] = (item.values[key] or 0) + value end
		end
		for _, word in pairs(PRIMARY) do -- "Agilidade ou Intelecto" vale para as duas
			if name:find(word, 1, true) then item.values[word] = math.max(item.values[word] or 0, value) end
		end
	end
	parts[link] = item
	return item
end

--- Nível que conta no conteúdo escolhido.
local function Level(item)
	return ns.db.upMode == "pvp" and item.pvp or item.level
end

--- Atributos vezes pesos. Em PvP, os atributos são levados ao nível que a peça tem lá (estimativa).
local function Score(item, weights, primary)
	local extra = Level(item) - item.level
	local second = (item.place == "INVTYPE_NECK" or item.place == "INVTYPE_FINGER") and GROW_JEWEL or GROW_SECOND
	local main = (item.values[primary] or 0) * weights.primary + (item.values.dps or 0) * (weights.dps or 0)
	local sum = 0
	for _, stat in ipairs(M.STATS) do sum = sum + (item.values[stat[1]] or 0) * (weights[stat[1]] or 0) end
	return main * GROW ^ extra + sum * second ^ extra
end

--- A peça serve para esta classe e spec?
local function Fits(link, item, spec)
	local _, class = UnitClass("player")
	if item.class == 4 and item.subclass >= 1 and item.subclass <= 4 and item.place ~= "INVTYPE_CLOAK" and item.subclass ~= ARMOR[class] then
		return false
	end
	local specs = C_Item.GetItemSpecInfo(link)
	if not specs or #specs == 0 then return true end
	for _, id in ipairs(specs) do
		if id == spec then return true end
	end
	return false
end

--- Espaços a comparar; nil quando trocaria de arma de duas mãos para uma, que não dá para comparar peça a peça.
local function Places(item, spec, worn)
	local slots = SLOTS[item.place]
	local main, off = worn(16), worn(17)
	if item.place == "INVTYPE_2HWEAPON" and spec == FURY then return { 16, 17 } end
	if slots[1] < 16 or item.two then return slots end
	if main and main.two and spec ~= FURY then return end
	if item.place == "INVTYPE_WEAPON" and not (off and off.class == 2) then return { 16 } end
	if item.place == "INVTYPE_RANGEDRIGHT" then return { 16 } end
	return slots
end

local function Compute(link, id)
	local spec, _, primary = M.Spec()
	if not spec or not primary then return false end
	local item = Read(link)
	if not item then return end
	if not Fits(link, item, spec) then return { kind = "other" } end
	local pending
	local function Worn(slot)
		local now = GetInventoryItemLink("player", slot)
		local data = now and Read(now)
		if now and not data then pending = true end
		return data
	end
	local places = Places(item, spec, Worn)
	if pending then return end
	if not places then return { kind = "swap" } end
	-- já usa uma igual: anel e berloque quase sempre só cabem um, então ela troca com a própria
	if #places == 2 and item.place ~= "INVTYPE_2HWEAPON" and item.place ~= "INVTYPE_WEAPON" then
		for _, slot in ipairs(places) do
			if GetInventoryItemID("player", slot) == id then places = { slot } break end
		end
	end
	local weights = M.Weights(spec, primary)
	local trinket = item.place == "INVTYPE_TRINKET"
	local best
	for _, slot in ipairs(places) do
		local worn = Worn(slot)
		if pending then return end
		local value = worn and (trinket and Level(worn) or Score(worn, weights, primary)) or 0
		if slot == 16 and item.two and spec ~= FURY then
			local off = Worn(17)
			value = value + (off and Score(off, weights, primary) or 0)
		end
		if not best or value < best.value then best = { value = value, slot = slot, worn = worn } end
	end
	if pending then return end
	local result = { kind = "same", slot = best.slot, levels = Level(item) - (best.worn and Level(best.worn) or 0),
		later = item.minLevel > UnitLevel("player") }
	if trinket then
		result.kind = "trinket" -- o que vale nele é o efeito, que não entra na conta
		return result
	end
	if best.value <= 0 then
		result.kind = Score(item, weights, primary) > 0 and "up" or "same"
		result.empty = true
		return result
	end
	result.percent = (Score(item, weights, primary) / best.value - 1) * 100
	if result.percent >= 1 then result.kind = "up" elseif result.percent <= -1 then result.kind = "down" end
	result.breaks = best.worn and best.worn.set and best.worn.set ~= item.set or nil
	return result
end

--- Compara um item com o equipado. nil: ainda carregando; false: não é equipamento ou já está em uso.
-- kind: up, down, same, trinket (só o nível), swap (duas mãos por uma) ou other (não é da spec).
function M.Compare(link)
	if not link or issecretvalue(link) then return false end
	if cache[link] ~= nil then return cache[link] end
	local id, _, _, place = C_Item.GetItemInfoInstant(link)
	local result
	if not id or not SLOTS[place] then
		result = false
	else
		for slot = 1, 17 do
			if GetInventoryItemLink("player", slot) == link then result = false end
		end
		if result == nil then result = Compute(link, id) end
	end
	if result == nil then return end
	if count > 600 then
		wipe(cache) wipe(parts)
		count = 0
	end
	count = count + 1
	cache[link] = result
	return result
end

--- É melhoria de verdade, para marcar e avisar? Quem quebra bônus de conjunto fica de fora: a conta não o vê.
function M.Better(link)
	local result = M.Compare(link)
	return result and result.kind == "up" and not result.breaks and not result.later and result or nil
end

--- "6%" para a marca na recompensa; no berloque, os níveis a mais. nil se não melhora.
function M.Short(link)
	local result = M.Compare(link)
	if not result or result.later or result.breaks then return end
	if result.kind == "trinket" then return result.levels > 0 and tostring(result.levels) or nil end
	if result.kind ~= "up" then return end
	return result.empty and tostring(result.levels) or ("%d%%"):format(result.percent + 0.5)
end

--- Esquece as comparações (troca de equipamento, spec ou peso) e refaz o que estiver aberto.
function M.Changed()
	wipe(cache)
	count = 0
	if M.Refresh then M.Refresh() end
end

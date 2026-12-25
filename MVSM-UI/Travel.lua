-- Viagem rápida (/mvsm viagem): tudo que leva o personagem a outro lugar, em uma janela. A lista sai do que ele
-- já tem: pedra de regresso, casa, brinquedos, feitiços de classe e raça, teleportes e portais de mago e os de masmorra.
-- Usar feitiço ou brinquedo é ação protegida: as linhas são o botão de ação do próprio jogo, que só funciona fora de combate.
local _, ns = ...

local M = {}
ns.modules.travel = M

local window
local houses = {}

-- Brinquedos: só aparecem os que você tem. Os da primeira lista fazem o mesmo que a pedra de regresso e dividem a recarga dela.
M.HEARTH = { 54452, 64488, 93672, 142542, 162973, 163045, 165669, 165670, 165802, 166746, 166747, 168907, 172179, 180290, 182773, 183716,
	184353, 188952, 190196, 190237, 193588, 200630, 206195, 208704, 209035, 210455, 212337, 228940, 235016, 236687, 245970, 246565,
	257736, 263489 }
M.TOYS = { 140192, 110560, 253629, -- Dalaran, guarnição, Arcantina
	248485, 221966, 198156, 172924, 168807, 168808, 151652, 112059, 87215, 48933, 30542, 30544, 18984, 18986 } -- engenharia, do novo ao antigo
local HEARTHSTONE = 6948

-- xamã, cavaleiro da morte, monge, druida (dois), anão Ferro Negro, vulpera, haranir
M.SPELLS = { 556, 50977, 126892, 193753, 18960, 265225, 312372, 1238686 }

-- um feitiço de cada grupo de mago, por facção: Ventobravo e Orgrimmar, teleporte e portal
local MAGE = { 3561, 3567, 10059, 11417 }
local HOUR = 3600000

--- Segundos de recarga que faltam, ou nil.
local function Left(start, duration)
	if not start or issecretvalue(start) or issecretvalue(duration) or start == 0 or duration <= 2 then return end -- 2: recarga global
	local left = start + duration - GetTime()
	return left > 0 and left or nil
end

local function SpellLeft(id)
	local info = C_Spell.GetSpellCooldown(id)
	if info then return Left(info.startTime, info.duration) end
end

local function OneLine(text)
	return (text or ""):gsub("|n", " "):gsub("%s+", " ")
end

local function Toy(id)
	local _, name, icon = C_ToyBox.GetToyInfo(id)
	return { type = "toy", id = id, name = name or "?", icon = icon, sub = ns.T("Brinquedo"), left = Left(C_Item.GetItemCooldown(id)) }
end

local function Spell(id)
	return { type = "spell", id = id, name = C_Spell.GetSpellName(id) or "?", icon = C_Spell.GetSpellTexture(id),
		sub = OneLine(C_Spell.GetSpellDescription(id)), left = SpellLeft(id) }
end

--- Pedras de regresso que você tem: a comum e os brinquedos iguais a ela.
function M.Hearths()
	local owned = {}
	if C_Item.GetItemCount(HEARTHSTONE) > 0 then owned[1] = HEARTHSTONE end
	for _, id in ipairs(M.HEARTH) do
		if PlayerHasToy(id) then owned[#owned + 1] = id end
	end
	return owned
end

--- A pedra escolhida, ou a primeira.
local function Hearth()
	local owned = M.Hearths()
	local id = owned[1]
	for _, other in ipairs(owned) do
		if other == ns.db.travelHearth then id = other end
	end
	if not id then return end
	local entry = id == HEARTHSTONE and { type = "item", id = id, name = C_Item.GetItemNameByID(id) or "Hearthstone",
		icon = C_Item.GetItemIconByID(id), left = Left(C_Item.GetItemCooldown(id)) } or Toy(id)
	entry.sub, entry.hearth, entry.more = GetBindLocation() or "", true, #owned > 1
	return entry
end

--- Troca a aparência da pedra pela próxima que você tem.
function M.NextHearth()
	local owned = M.Hearths()
	local at = 1
	for i, id in ipairs(owned) do
		if id == ns.db.travelHearth then at = i end
	end
	ns.db.travelHearth = owned[at % #owned + 1]
	window.Refresh()
end

local function Home()
	local out = { Hearth() }
	for _, house in ipairs(houses) do
		if house.houseGUID and house.neighborhoodGUID then
			local info = C_Housing.GetVisitCooldownInfo()
			out[#out + 1] = { type = "teleporthome", house = house, name = house.houseName or ns.T("Minha casa"), atlas = "housing-icon-dashboard",
				sub = house.neighborhoodName or "", left = info and Left(info.startTime, info.duration) }
		end
	end
	for _, id in ipairs(M.SPELLS) do
		if C_SpellBook.IsSpellKnown(id) then out[#out + 1] = Spell(id) end
	end
	for _, id in ipairs(M.TOYS) do
		if PlayerHasToy(id) and C_ToyBox.IsToyUsable(id) ~= false then out[#out + 1] = Toy(id) end
	end
	return out
end

--- Um grupo do grimório é de cidade, de masmorra ou nenhum dos dois.
local function Kind(flyout, general, first)
	for _, id in ipairs(MAGE) do
		if C_Flyout.FlyoutHasSpell(flyout, id) then return "city" end
	end
	-- os de masmorra ficam na aba Geral e recarregam em horas
	if general and (not GetSpellBaseCooldown or (GetSpellBaseCooldown(first) or 0) >= HOUR) then return "dungeon" end
end

--- Teleportes que o grimório guarda em grupos: os das cidades (mago) e os das masmorras.
function M.Flyouts(wanted)
	local out = {}
	for line = 1, 2 do -- 1 é a aba Geral, 2 a da classe
		local book = C_SpellBook.GetSpellBookSkillLineInfo(line)
		for slot = book and book.itemIndexOffset + 1 or 1, book and book.itemIndexOffset + book.numSpellBookItems or 0 do
			local item = C_SpellBook.GetSpellBookItemInfo(slot, Enum.SpellBookSpellBank.Player)
			if item and item.itemType == Enum.SpellBookItemType.Flyout then
				local flyout = C_Flyout.GetFlyoutInfo(item.actionID)
				local known = {}
				for i = 1, flyout and flyout.numSlots or 0 do
					local spell = C_Flyout.GetFlyoutSlotInfo(item.actionID, i)
					if spell and spell.isKnown then known[#known + 1] = spell.spellID end
				end
				if known[1] and Kind(item.actionID, line == 1, known[1]) == wanted then
					for _, id in ipairs(known) do out[#out + 1] = Spell(id) end
				end
			end
		end
	end
	return out
end

--- As masmorras de Mítica+ da temporada vão para o topo, com o nome da masmorra.
local function Dungeons()
	local out, season = M.Flyouts("dungeon"), {}
	for _, id in ipairs(C_ChallengeMode.GetMapTable() or {}) do
		local name = C_ChallengeMode.GetMapUIInfo(id)
		if name then season[#season + 1] = name end
	end
	for i, entry in ipairs(out) do
		entry.order = i + 1000
		for _, name in ipairs(season) do
			if entry.sub:find(name, 1, true) then
				entry.order, entry.name, entry.sub = i, name, entry.name
				entry.season = true
			end
		end
	end
	table.sort(out, function(a, b) return a.order < b.order end)
	return out
end

local READ = {
	home = function() return Home(), "Nenhum atalho de viagem neste personagem." end,
	dungeon = function() return Dungeons(), "Nenhum teleporte de masmorra ainda. O jogo dá um por masmorra concluída em Mítica+ alta." end,
	city = function() return M.Flyouts("city"), "Teleportes de cidade são do mago." end,
}

local function Time(seconds)
	if seconds >= 3600 then return ("%d h %02d"):format(seconds / 3600, seconds / 60 % 60) end
	return seconds >= 60 and ("%d min"):format(seconds / 60) or ("%d s"):format(seconds)
end

local function Paint(row, entry)
	if entry.atlas then
		row.icon:SetAtlas(entry.atlas)
	else
		row.icon:SetTexture(entry.icon)
		row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	end
	row.icon:SetDesaturated(entry.left ~= nil)
	row.name:SetText(entry.name)
	row.sub:SetText(entry.sub)
	row.right:SetText(entry.left and "|cff999999" .. Time(entry.left) .. "|r" or ns.T("Pronto"))
	row.under:SetText(entry.season and ns.T("Temporada") or "")
	if InCombatLockdown() then return end
	row:SetAttribute("type1", entry.type)
	row:SetAttribute(entry.type .. "1", entry.type == "item" and "item:" .. entry.id or entry.id)
	if entry.house then
		row:SetAttribute("house-neighborhood-guid", entry.house.neighborhoodGUID)
		row:SetAttribute("house-guid", entry.house.houseGUID)
		row:SetAttribute("house-plot-id", entry.house.plotID)
	end
end

local function Tip(_, entry)
	if entry.type == "spell" then
		GameTooltip:SetSpellByID(entry.id)
	elseif entry.type == "toy" then
		GameTooltip:SetToyByItemID(entry.id)
	elseif entry.type == "item" then
		GameTooltip:SetItemByID(entry.id)
	else
		GameTooltip:SetText(entry.name)
		GameTooltip:AddLine(entry.sub, 0.6, 0.6, 0.6)
	end
	if entry.more then GameTooltip:AddLine(ns.T("Botão direito: usar outra das suas pedras."), 0.6, 0.6, 0.6, true) end
end

local function Create()
	window = ns.ListWindow("MVSMPVPTravel", {
		title = "Viagem rápida", key = "travelTab", rows = 10, seconds = 5, home = { "CENTER", 420, 60 },
		tabs = { { "home", "Geral" }, { "dungeon", "Masmorras" }, { "city", "Cidades" } },
		template = "InsecureActionButtonTemplate", -- a ação protegida, na versão do jogo para fora de combate
		events = { "PLAYER_HOUSE_LIST_UPDATED", "SPELLS_CHANGED", "TOYS_UPDATED", "SPELL_UPDATE_COOLDOWN", "PLAYER_REGEN_DISABLED" },
		Setup = function(row)
			row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
			row:SetAttribute("useOnKeyDown", false)
			row:HookScript("OnClick", function(self, button)
				if button == "RightButton" and self.item and self.item.more then M.NextHearth() end
			end)
		end,
		OnShow = function() C_Housing.GetPlayerOwnedHouses() end, -- a resposta vem no PLAYER_HOUSE_LIST_UPDATED
		OnEvent = function(event, infos)
			if event == "PLAYER_HOUSE_LIST_UPDATED" then houses = infos or {} end
			if event == "PLAYER_REGEN_DISABLED" then window:Hide() end
		end,
		Read = function(tab) return (READ[tab] or READ.home)() end,
		Paint = Paint, Tip = Tip,
	})
end

--- Abre ou fecha a janela.
function M.Toggle()
	if InCombatLockdown() then return ns.Print(ns.T("saia do combate para viajar.")) end
	if not window then Create() end
	window:SetShown(not window:IsShown())
end

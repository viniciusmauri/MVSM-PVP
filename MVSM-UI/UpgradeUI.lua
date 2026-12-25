-- Melhoria de itens, parte da tela: seta nas bolsas, linha no tooltip, aviso ao coletar uma peça melhor e, na tela
-- de personagem, a ordem dos atributos e a gema. Nada aqui roda em combate: o aviso espera a luta e a partida.
local _, ns = ...

local M = ns.modules.upgrade
local style = ns.modules.style
local GREEN, GREY = { 0.45, 0.9, 0.45 }, { 0.68, 0.68, 0.68 }
local WIDTH, HEIGHT, SECONDS = 320, 64, 12

local arrows = setmetatable({}, { __mode = "k" }) -- botão -> seta
local ranks = setmetatable({}, { __mode = "k" }) -- linha da tela do jogo -> número
local hosts = {} -- janela de bolsa do jogo -> função que marca
local known, dirty, queue = {}, {}, {} -- peças já vistas (GUID), bolsas mexidas e avisos à espera
local toast, button, waiting, seeded
local tries = {} -- item -> pedidos feitos ao jogo

-- Marcas -------------------------------------------------------------------------------------------

--- Ainda carregando: refaz as marcas uma vez só, quando chegar.
local function Later(link)
	if waiting then return end
	local id = C_Item.GetItemInfoInstant(link)
	tries[id] = (tries[id] or 0) + 1
	if tries[id] > 10 then return end -- o servidor não respondeu: desiste em vez de insistir com a bolsa aberta
	waiting = true
	C_Item.RequestLoadItemDataByID(id)
	C_Timer.After(0.5, function()
		waiting = nil
		M.Refresh()
	end)
end

--- Seta no canto do ícone, se o item for melhor que o equipado.
function M.Mark(slot, link)
	local on = ns.db.upBags and link and M.Better(link)
	if ns.db.upBags and link and M.Compare(link) == nil then Later(link) end
	local arrow = arrows[slot]
	if not on then
		if arrow then arrow:Hide() end
		return
	end
	if not arrow then
		arrow = slot:CreateTexture(nil, "OVERLAY", nil, 7)
		arrow:SetAtlas("bags-greenarrow")
		arrow:SetSize(14, 16)
		arrow:SetPoint("TOPLEFT", 1, -1)
		arrows[slot] = arrow
	end
	arrow:Show()
end

local function PaintBag(frame)
	if not frame:IsVisible() then return end
	for _, slot in frame:EnumerateValidItems() do
		M.Mark(slot, C_Container.GetContainerItemLink(slot:GetBagID(), slot:GetID()))
	end
end

local function PaintBank(panel)
	if not panel:IsVisible() then return end
	for slot in panel:EnumerateValidItems() do
		M.Mark(slot, C_Container.GetContainerItemLink(slot:GetBankTabID(), slot:GetContainerSlotID()))
	end
end

-- Tooltip ------------------------------------------------------------------------------------------

local function Verdict(result)
	local T = ns.T
	if result.kind == "swap" then return T("não dá para comparar: troca duas mãos por uma"), GREY end
	if result.kind == "trinket" then
		return T("berloque: %+d de nível; o efeito não entra na conta"):format(result.levels), GREY
	end
	if result.empty then return T("espaço vazio"), GREEN end
	if result.breaks then return T("%+.1f%%, mas tira uma peça de conjunto"):format(result.percent), GREY end
	if result.kind == "same" then return T("igual ao equipado"), GREY end
	return ("%+.1f%%"):format(result.percent), result.kind == "up" and GREEN or { 0.9, 0.5, 0.45 }
end

local function GemName(id)
	local name = C_Item.GetItemNameByID(id)
	if not name then C_Item.RequestLoadItemDataByID(id) end
	return name or "item " .. id
end

local function Tooltip(tooltip, data)
	if not ns.db.upTooltip or tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return end
	if not data or not data.id or issecretvalue(data.id) then return end
	local _, link = TooltipUtil.GetDisplayedItem(tooltip)
	if not link or issecretvalue(link) then return end
	local result = M.Compare(link)
	if result and result.kind ~= "other" then
		local text, color = Verdict(result)
		local _, name = M.Spec()
		tooltip:AddDoubleLine(("%s (%s)"):format(name or "", ns.db.upMode == "pvp" and "PvP" or "PvE"), text, 0.87, 0.87, 0.87, color[1], color[2], color[3])
	end
	for _, line in ipairs(data.lines or {}) do
		if line.type == Enum.TooltipDataLineType.GemSocket and not line.gemIcon then
			local gem = M.NextGem()
			if gem then tooltip:AddDoubleLine(ns.T("Gema sugerida"), GemName(gem), 0.87, 0.87, 0.87, 1, 1, 1) end
			return
		end
	end
end

-- Aviso ao coletar ---------------------------------------------------------------------------------

local function Busy()
	local _, instance = IsInInstance()
	return InCombatLockdown() or instance == "arena" or instance == "pvp"
end

--- Posição salva, a partir do centro da tela.
function M.Move()
	if toast then ns.modules.own.Place(toast) end
end

--- Equipa pelo clique da pessoa; o jogo ainda pergunta se a peça for ficar vinculada.
local function Equip()
	local entry = toast.entry
	if InCombatLockdown() or not entry or not entry.bag then return end
	if C_Container.GetContainerItemLink(entry.bag, entry.index) == entry.link then
		ClearCursor()
		C_Container.PickupContainerItem(entry.bag, entry.index)
		EquipCursorItem(entry.slot)
	end
	M.Next()
end

local function Create()
	if toast then return end
	toast = CreateFrame("Frame", "MVSMPVPUpgrade", UIParent)
	toast:SetSize(WIDTH, HEIGHT)
	toast:SetFrameStrata("HIGH")
	style.Box(toast, 0, 0, 0, 0)
	toast.icon = toast:CreateTexture(nil, "ARTWORK")
	toast.icon:SetSize(40, 40)
	toast.icon:SetPoint("LEFT", 12, 0)
	toast.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local function Line(font, size, y, width)
		local text = ns.Font(toast:CreateFontString(nil, "OVERLAY", font), size)
		text:SetPoint("TOPLEFT", 62, y)
		text:SetWidth(width)
		text:SetJustifyH("LEFT")
		text:SetWordWrap(false)
		return text
	end
	toast.title = Line("GameFontHighlight", 14, -10, 208)
	toast.title:SetTextColor(1, 1, 1)
	toast.name = Line("GameFontHighlight", 13, -28, 240)
	toast.note = Line("GameFontHighlightSmall", 11, -45, 160)
	toast.note:SetTextColor(GREY[1], GREY[2], GREY[3])
	local equip = ns.Flat(CreateFrame("Button", nil, toast, "UIPanelButtonTemplate"), "button")
	equip:SetSize(76, 20)
	equip:SetPoint("BOTTOMRIGHT", -8, 8)
	equip:SetText(ns.T("Equipar"))
	equip:SetScript("OnClick", Equip)
	local close = ns.Flat(CreateFrame("Button", nil, toast, "UIPanelCloseButton"), "close")
	close:SetSize(22, 22)
	close:SetPoint("TOPRIGHT", -2, -2)
	close:SetScript("OnClick", function() M.Next() end)
	toast:SetScript("OnEnter", function(self)
		if not self.entry then return end
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetHyperlink(self.entry.link)
		GameTooltip:Show()
	end)
	toast:SetScript("OnLeave", function() GameTooltip:Hide() end)
	toast:Hide()
	ns.modules.own.Add(toast, { lock = { -26, -3 }, x = "upX", y = "upY", start = { 0, -230 }, half = HEIGHT / 2 })
end

--- Mostra o próximo aviso da fila, ou some.
function M.Next()
	Create()
	if toast.timer then toast.timer:Cancel() end
	toast.timer, toast.entry = nil, nil
	if Busy() then return toast:Hide() end
	local T, entry, result = ns.T, nil, nil
	repeat -- a peça pode ter saído da bolsa ou deixado de ser melhor enquanto esperava
		entry = table.remove(queue, 1)
		result = entry and (entry.test or C_Container.GetContainerItemLink(entry.bag, entry.index) == entry.link and M.Better(entry.link))
	until result or not entry
	if not entry then return toast:Hide() end
	entry.slot = result.slot
	toast.entry = entry
	local _, spec = M.Spec()
	toast.icon:SetTexture(C_Item.GetItemIconByID(entry.link))
	toast.title:SetText(result.empty and T("Melhor para %s"):format(spec or "")
		or T("Melhor para %s: %+.0f%%"):format(spec or "", result.percent))
	toast.name:SetText(entry.link)
	toast.note:SetText(("%s, %+d %s"):format(ns.db.upMode == "pvp" and "PvP" or "PvE", result.levels, T("de nível")))
	toast:Show()
	toast.timer = C_Timer.NewTimer(SECONDS, function() M.Next() end)
end

--- Exemplo com o que você tem no peito ou na mão.
function M.Test()
	local link = GetInventoryItemLink("player", 5) or GetInventoryItemLink("player", 16)
	if not link then return ns.Print(ns.T("equipe uma peça para ver o teste.")) end
	wipe(queue)
	queue[1] = { link = link, test = { slot = 5, percent = 6, levels = 9 } }
	M.Next()
end

--- Procura peças novas numa bolsa. quiet: só anota, sem avisar.
local function Scan(bag, quiet)
	for index = 1, C_Container.GetContainerNumSlots(bag) do
		local id = C_Container.GetContainerItemID(bag, index)
		if id and C_Item.IsEquippableItem(id) then
			local guid = C_Item.GetItemGUID(ItemLocation:CreateFromBagAndSlot(bag, index))
			if guid and not known[guid] then
				known[guid] = true
				if not quiet then
					local link = C_Container.GetContainerItemLink(bag, index)
					local entry = { link = link, bag = bag, index = index }
					local result = M.Compare(link)
					if result == nil then -- o jogo ainda não carregou: tenta de novo em 1 segundo
						C_Item.RequestLoadItemDataByID(id)
						C_Timer.After(1, function()
							if M.Better(link) then
								queue[#queue + 1] = entry
								if not toast or not toast.entry then M.Next() end
							end
						end)
					elseif M.Better(link) then
						queue[#queue + 1] = entry
					end
				end
			end
		end
	end
end

--- O que você tira do corpo não é novidade.
local function SeeWorn()
	for slot = 1, 17 do
		local where = ItemLocation:CreateFromEquipmentSlot(slot)
		if where:IsValid() then known[C_Item.GetItemGUID(where)] = true end
	end
end

local function Bags()
	if not seeded or InCombatLockdown() then return end -- a luta acaba e as bolsas mexidas são vistas
	local quiet = not ns.db.upAlert or BankPanel and BankPanel:IsVisible() -- tirar do banco não é coletar
	for bag in pairs(dirty) do Scan(bag, quiet) end
	wipe(dirty)
	if queue[1] and not (toast and toast.entry) then M.Next() end
end

-- Tela de personagem -------------------------------------------------------------------------------

--- Número da ordem nas linhas que o jogo acabou de montar. Ele reaproveita as linhas, então todas são refeitas.
local function Rows()
	local place = {}
	for i, key in ipairs(M.Order()) do place[key] = i end
	local names = { vers = STAT_VERSATILITY, haste = STAT_HASTE, mastery = STAT_MASTERY, crit = STAT_CRITICAL_STRIKE }
	for row in CharacterStatsPane.statsFramePool:EnumerateActive() do
		local label, rank = row.Label:GetText(), nil
		if label and not issecretvalue(label) then
			for key, name in pairs(names) do
				if label == STAT_FORMAT:format(name) then rank = place[key] end
			end
		end
		if rank or ranks[row] then
			if not ranks[row] then
				ranks[row] = ns.Font(row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), 12)
				ranks[row]:SetPoint("LEFT", 2, 0)
			end
			ranks[row]:SetText(rank or "")
		end
	end
	button.text:SetText(ns.db.upMode == "pvp" and "PvP" or "PvE")
end

--- Ordem e gemas em texto, para o botão e a aba de opções.
function M.Describe()
	local T, names = ns.T, {}
	for i, key in ipairs(M.Order()) do names[i] = M.Name(key) end
	local gem, unique = M.Gems()
	return names[1] and table.concat(names, " > ") or T("Sem ordem definida."),
		gem and GemName(gem), unique and GemName(unique)
end

local function ShowOrder(self)
	local T = ns.T
	local order, gem, unique = M.Describe()
	local _, spec = M.Spec()
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetText(("%s, %s"):format(spec or "", ns.db.upMode == "pvp" and "PvP" or "PvE"), 1, 1, 1)
	GameTooltip:AddLine(order, 0.87, 0.87, 0.87, true)
	if unique then GameTooltip:AddDoubleLine(T("Gema (só uma)"), unique, 0.68, 0.68, 0.68, 1, 1, 1) end
	if gem then GameTooltip:AddDoubleLine(T("Nos outros espaços"), gem, 0.68, 0.68, 0.68, 1, 1, 1) end
	GameTooltip:AddLine(M.Source(), 0.68, 0.68, 0.68, true)
	GameTooltip:AddLine(T("Clique para mudar."), 0.68, 0.68, 0.68)
	GameTooltip:Show()
end

local function Pane()
	local pane = CharacterStatsPane
	if not (pane and pane.EnhancementsCategory and PaperDollFrame_UpdateStatsInternal) then return end
	button = CreateFrame("Button", nil, pane.EnhancementsCategory)
	button:SetSize(40, 18)
	button:SetPoint("RIGHT", -8, 1)
	style.Box(button, 0, 0, 0, 0, 0.17, 0.17, 0.18)
	style.Hover(button, 1, -1, -1, 1)
	style.done[button] = true
	button.text = ns.Font(button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), 12)
	button.text:SetPoint("CENTER")
	button:SetScript("OnClick", function() ns.modules.options.Open("upgrade") end)
	button:SetScript("OnEnter", ShowOrder)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	hooksecurefunc("PaperDollFrame_UpdateStatsInternal", Rows)
end

--- Refaz o que estiver aberto.
function M.Refresh()
	if not ns.Enabled("upgrade") then return end
	for frame, paint in pairs(hosts) do paint(frame) end
	ns.modules.bagwindow.Refresh()
	if button and PaperDollFrame:IsVisible() then Rows() end
end

local pending
--- Várias mudanças seguidas (troca de conjunto, entrada no mundo) viram uma só.
local function Soon()
	if pending then return end
	pending = true
	C_Timer.After(0.3, function()
		pending = nil
		SeeWorn()
		M.Changed()
	end)
end

function M.Init()
	table.insert(ns.modules.unlock.ELEMENTS, { "Item melhor", WIDTH, HEIGHT, function() return ns.db.upX, ns.db.upY end,
		function(x, y) ns.db.upX, ns.db.upY = x, y M.Move() end, { 0, -230 } })
	if not ns.Enabled("upgrade") then return end
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, Tooltip)
	Pane()
	hosts[ContainerFrameCombinedBags] = PaintBag
	for i = 1, 13 do
		if _G["ContainerFrame" .. i] then hosts[_G["ContainerFrame" .. i]] = PaintBag end
	end
	for frame in pairs(hosts) do hooksecurefunc(frame, "UpdateItems", PaintBag) end
	if BankPanel then
		hosts[BankPanel] = PaintBank
		hooksecurefunc(BankPanel, "GenerateItemSlotsForSelectedTab", PaintBank)
		hooksecurefunc(BankPanel, "RefreshAllItemsForSelectedTab", PaintBank)
	end
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_SPECIALIZATION_CHANGED", "PLAYER_LEVEL_UP",
		"BAG_UPDATE", "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED" }) do events:RegisterEvent(event) end
	events:SetScript("OnEvent", function(_, event, bag)
		if event == "BAG_UPDATE" then
			if type(bag) == "number" and bag >= 0 and bag <= 4 then dirty[bag] = true end
		elseif event == "BAG_UPDATE_DELAYED" then
			Bags()
		elseif event == "PLAYER_REGEN_ENABLED" then
			Bags()
			if queue[1] and not (toast and toast.entry) then M.Next() end
		elseif event == "PLAYER_ENTERING_WORLD" then
			C_Timer.After(3, function() -- o que já estava com você não é novidade
				if not seeded then
					SeeWorn()
					for i = 0, 4 do Scan(i, true) end
					seeded = true
				end
				wipe(dirty)
				M.Changed()
				if queue[1] and not (toast and toast.entry) then M.Next() end
			end)
		else
			Soon()
		end
	end)
end

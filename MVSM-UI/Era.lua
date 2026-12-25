-- Expansão dos itens: linha no tooltip, sigla no ícone e filtro nas bolsas, no banco, na Brigada e no banco da guilda.
-- A expansão vem do próprio jogo. Quais profissões usam um reagente ele só conta com a janela da profissão aberta:
-- o addon anota ao abrir cada uma, uma vez por versão do jogo, e guarda para todos os personagens.
local _, ns = ...

local M = {}
ns.modules.era = M

-- expansão -> sigla e cor; o nome vem do jogo, no idioma dele
local ERAS = {
	[0] = { "CLA", 0.90, 0.80, 0.55 }, { "TBC", 0.55, 0.85, 0.30 }, { "WLK", 0.45, 0.75, 1.00 }, { "CAT", 1.00, 0.50, 0.20 },
	{ "MOP", 0.25, 0.85, 0.60 }, { "WOD", 0.80, 0.50, 0.35 }, { "LEG", 0.65, 0.95, 0.25 }, { "BFA", 0.95, 0.75, 0.25 },
	{ "SL", 0.65, 0.70, 0.90 }, { "DF", 0.95, 0.45, 0.40 }, { "TWW", 0.95, 0.60, 0.25 }, { "MID", 0.70, 0.50, 1.00 },
}
local HELD = { shift = IsShiftKeyDown, ctrl = IsControlKeyDown, alt = IsAltKeyDown }

local filter = false -- expansão escolhida; false mostra todas
local menus, hosts = {}, {} -- menus de filtro; janela do jogo -> função que marca os botões dela
local shades, tags = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })

--- Expansão de um item (link ou itemID); nil enquanto o jogo não carregou o item ou não sabe.
function M.Of(item)
	local id = item and select(15, C_Item.GetItemInfo(item))
	return ERAS[id] and id or nil
end

local function Name(id)
	return _G["EXPANSION_NAME" .. id] or ERAS[id][1]
end

--- Opções do filtro: todas e, da mais nova para a mais antiga, cada expansão.
function M.Choices()
	local choices = { { false, ns.T("Todas as expansões") } }
	for id = math.min(LE_EXPANSION_LEVEL_CURRENT, #ERAS), 0, -1 do
		local era = ERAS[id]
		choices[#choices + 1] = { id, ("|cff%02x%02x%02x%s|r"):format(era[2] * 255, era[3] * 255, era[4] * 255, Name(id)) }
	end
	return choices
end

function M.Get() return filter end

--- Diz se o filtro apaga este item. Espaço vazio nunca é apagado.
function M.Hides(item)
	return filter ~= false and item ~= nil and M.Of(item) ~= filter
end

--- Sigla da expansão no canto do ícone, se ligada nas opções.
function M.Tag(button, item)
	local id = ns.db.eraTag and M.Of(item)
	local tag = tags[button]
	if not id then
		if tag then tag:Hide() end
		return
	end
	if not tag then
		tag = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall", 7)
		tag:SetPoint("BOTTOMLEFT", 2, 2)
		ns.Font(tag, 10)
		tags[button] = tag
	end
	tag:SetText(ERAS[id][1])
	tag:SetTextColor(ERAS[id][2], ERAS[id][3], ERAS[id][4])
	tag:Show()
end

--- Botão do jogo: sigla e uma sombra nossa por cima. A sombra da busca do jogo não é tocada.
local function Mark(button, item)
	M.Tag(button, item)
	local shade = shades[button]
	if M.Hides(item) then
		if not shade then
			shade = button:CreateTexture(nil, "OVERLAY", nil, 7)
			shade:SetAllPoints()
			shade:SetColorTexture(0, 0, 0, 0.8)
			shades[button] = shade
		end
		shade:Show()
	elseif shade then
		shade:Hide()
	end
end

local function Repaint()
	for frame, paint in pairs(hosts) do
		if frame:IsVisible() then paint(frame) end
	end
end

--- Redesenha as janelas abertas, as do jogo e a nossa.
function M.Refresh()
	Repaint()
	ns.modules.bagwindow.Refresh()
end

--- Troca a expansão em todas as janelas de uma vez.
function M.Set(value)
	filter = value
	for _, menu in ipairs(menus) do menu:GenerateMenu() end
	M.Refresh()
end

--- Acompanha um menu de filtro: mudou em uma janela, muda nas outras; fechar a janela limpa o filtro.
function M.Watch(menu, frame)
	menus[#menus + 1] = menu
	frame:HookScript("OnHide", function()
		if filter ~= false then M.Set(false) end
	end)
end

--- Menu de filtro numa janela do jogo.
local function Attach(frame, paint, width, ...)
	hosts[frame] = paint
	local menu = ns.Flat(CreateFrame("DropdownButton", nil, frame, "WowStyle1DropdownTemplate"), "dropdown")
	menu:SetPoint(...)
	menu:SetWidth(width)
	menu:SetupMenu(function(_, root)
		for _, choice in ipairs(M.Choices()) do
			root:CreateRadio(choice[2], function() return filter == choice[1] end, function() M.Set(choice[1]) end, choice[1])
		end
	end)
	M.Watch(menu, frame)
end

local function PaintBag(frame)
	for _, button in frame:EnumerateValidItems() do
		Mark(button, C_Container.GetContainerItemID(button:GetBagID(), button:GetID()))
	end
end

local function PaintBank(panel)
	for button in panel:EnumerateValidItems() do
		Mark(button, C_Container.GetContainerItemID(button:GetBankTabID(), button:GetContainerSlotID()))
	end
end

local function PaintGuild(frame)
	local tab = GetCurrentGuildBankTab()
	for c, column in ipairs(frame.Columns) do
		for i, button in ipairs(column.Buttons) do Mark(button, GetGuildBankItemLink(tab, (c - 1) * #column.Buttons + i)) end
	end
end

--- Profissões que usam o reagente, pelas que você já abriu.
function M.Uses(itemID)
	local names = {}
	for profession, items in pairs(ns.db.eraUses) do
		if items[itemID] then names[#names + 1] = C_TradeSkillUI.GetTradeSkillDisplayName(profession) end
	end
	table.sort(names)
	return names
end

local learning = false

--- Anota os reagentes de todas as receitas da profissão aberta, aos poucos para não travar a tela.
local function Learn()
	if learning or not C_TradeSkillUI.IsTradeSkillReady() then return end
	local info = C_TradeSkillUI.GetBaseProfessionInfo()
	local profession, build = info and info.professionID or 0, select(4, GetBuildInfo())
	if profession == 0 or ns.db.eraBuild[profession] == build then return end
	local recipes = C_TradeSkillUI.GetAllRecipeIDs()
	if not recipes or #recipes == 0 then return end
	learning = true
	local items, at = {}, 0
	local function Step()
		for _ = 1, 40 do
			at = at + 1
			if not recipes[at] then
				ns.db.eraUses[profession], ns.db.eraBuild[profession], learning = items, build, false
				return
			end
			local schematic = C_TradeSkillUI.GetRecipeSchematic(recipes[at], false)
			for _, slot in ipairs(schematic and schematic.reagentSlotSchematics or {}) do
				for _, reagent in ipairs(slot.reagents) do
					if reagent.itemID then items[reagent.itemID] = true end
				end
			end
		end
		C_Timer.After(0, Step)
	end
	Step()
end

local function Tooltip(tooltip, data)
	if not data or not data.id or issecretvalue(data.id) then return end
	local held = HELD[ns.db.eraKey]
	if held and not held() then return end
	local id = ns.db.eraTooltip and M.Of(data.id)
	if id then tooltip:AddDoubleLine(ns.T("Expansão"), Name(id), 0.7, 0.7, 0.7, ERAS[id][2], ERAS[id][3], ERAS[id][4]) end
	if not ns.db.eraProfessions then return end
	local names = M.Uses(data.id)
	if #names > 0 then tooltip:AddLine(ns.T("Usado em: %s"):format(table.concat(names, ", ")), 0.7, 0.7, 0.7, true) end
end

--- Prepara o tooltip e os filtros das janelas do jogo. A nossa janela de bolsas usa Choices, Get, Set, Hides e Tag.
function M.Init()
	if not ns.Enabled("era") then return end
	for _, kind in ipairs({ "Item", "Toy" }) do TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType[kind], Tooltip) end

	-- bolsas do jogo, para quem não usa a janela única; o menu fica em cima, onde o jogo não põe nada
	for _, frame in ipairs({ ContainerFrameCombinedBags, ContainerFrame1 }) do
		Attach(frame, PaintBag, 160, "BOTTOMRIGHT", frame, "TOPRIGHT", 0, 4)
	end
	for i = 2, 13 do
		if _G["ContainerFrame" .. i] then hosts[_G["ContainerFrame" .. i]] = PaintBag end
	end
	for frame in pairs(hosts) do hooksecurefunc(frame, "UpdateItems", PaintBag) end

	Attach(BankPanel, PaintBank, 170, "TOPLEFT", 72, -30)
	hooksecurefunc(BankPanel, "GenerateItemSlotsForSelectedTab", PaintBank)
	hooksecurefunc(BankPanel, "RefreshAllItemsForSelectedTab", PaintBank)

	EventUtil.ContinueOnAddOnLoaded("Blizzard_GuildBankUI", function()
		Attach(GuildBankFrame, PaintGuild, 170, "TOPLEFT", 18, -30)
		hooksecurefunc(GuildBankFrame, "Update", PaintGuild)
	end)

	local events, waiting = CreateFrame("Frame"), false
	events:RegisterEvent("TRADE_SKILL_LIST_UPDATE")
	events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
	events:SetScript("OnEvent", function(_, event)
		if event == "TRADE_SKILL_LIST_UPDATE" then return Learn() end
		if waiting or not (filter ~= false or ns.db.eraTag) then return end
		waiting = true
		C_Timer.After(0.2, function() -- o jogo avisa item por item quando os dados chegam
			waiting = false
			M.Refresh()
		end)
	end)
end

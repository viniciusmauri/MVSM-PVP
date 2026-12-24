-- Casa de leilões: lista de compras, venda pelo menor preço, meus leilões e último preço no tooltip.
-- A compra em si é a tela do jogo; aqui nada é comprado, postado ou cancelado sem um clique seu.
local _, ns = ...

local M = {}
ns.modules.auction = M

local ROWS, HEIGHT, SILVER, CAP = 14, 20, 100, 4000
local DURATIONS = { "12 h", "24 h", "48 h" }
local LIVE = { "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", "AUCTION_HOUSE_BROWSE_RESULTS_ADDED", "COMMODITY_SEARCH_RESULTS_UPDATED",
	"ITEM_SEARCH_RESULTS_UPDATED", "OWNED_AUCTIONS_UPDATED", "AUCTION_HOUSE_THROTTLED_SYSTEM_READY", "ITEM_KEY_ITEM_INFO_RECEIVED",
	"AUCTION_HOUSE_AUCTION_CREATED", "AUCTION_CANCELED", "BAG_UPDATE_DELAYED" }

local events = CreateFrame("Frame")
local panel, rows, list, offset, mode, searched, pending, sell, isOpen
local SORTS

--- Preços vistos neste reino: itemID -> { preço, hora }.
local function Prices()
	local realm = GetRealmName()
	ns.db.prices[realm] = ns.db.prices[realm] or {}
	return ns.db.prices[realm]
end

--- Guarda o menor preço visto de um item (mascotes ficam fora: todos dividem o mesmo itemID).
function M.Record(itemKey, price)
	if not (itemKey and price and price > 0) or (itemKey.battlePetSpeciesID or 0) > 0 then return end
	Prices()[itemKey.itemID] = { price, time() }
end

--- Corta os preços mais antigos para o arquivo salvo não crescer sem limite.
local function Trim()
	local prices, ids = Prices(), {}
	for id in pairs(prices) do ids[#ids + 1] = id end
	if #ids <= CAP then return end
	table.sort(ids, function(a, b) return prices[a][2] > prices[b][2] end)
	for i = CAP + 1, #ids do prices[ids[i]] = nil end
end

--- Faz a consulta agora ou quando o jogo liberar a próxima (uma de cada vez).
local function Query(send)
	if C_AuctionHouse.IsThrottledMessageSystemReady() then
		pending = nil
		send()
	else
		pending = send
	end
end

--- Preço de venda: 1 prata abaixo do menor; se o menor já é seu, o mesmo. Sempre em pratas inteiras.
function M.Suggest(lowest, mine)
	if not lowest then return end
	local price = mine and lowest or lowest - SILVER
	return math.max(SILVER, math.floor(price / SILVER) * SILVER)
end

--- "12,50" (ouro) -> cobre em pratas inteiras; nil se não der para vender por esse valor.
function M.Parse(text)
	local gold = tonumber(((text or ""):gsub(",", ".")))
	if not gold or gold <= 0 then return end
	local price = math.floor(gold * 100 + 0.5) * SILVER
	return price > 0 and price or nil
end

local function Money(value)
	return GetMoneyString(value or 0, true)
end

local function Name(itemKey)
	local info = C_AuctionHouse.GetItemKeyInfo(itemKey)
	return info and info.itemName or ("item " .. itemKey.itemID)
end

--- Desenha a parte visível da lista.
local function Draw()
	offset = math.max(0, math.min(offset, #list - ROWS))
	for i, row in ipairs(rows) do
		local entry = list[i + offset]
		row.entry = entry
		row:SetShown(entry ~= nil)
		if entry then
			row.left:SetText(entry.text)
			row.right:SetText(entry.note or "")
		end
	end
end

local function Fill(entries, empty)
	list = entries
	panel.empty:SetText(#entries == 0 and empty or "")
	Draw()
end

--- Lista de compras salva.
local function ShowSaved()
	searched = nil
	local entries = {}
	for i, term in ipairs(ns.db.auctionList) do
		entries[i] = { text = term, note = ns.T("buscar"), click = function(button)
			if button == "RightButton" then
				table.remove(ns.db.auctionList, i)
				ShowSaved()
			else
				panel.search:SetText(term)
				M.Search(term)
			end
		end }
	end
	Fill(entries, ns.T("Lista vazia. Busque um item e clique em Salvar. Clique direito remove."))
end

local function ShowResults()
	local entries = {}
	for _, result in ipairs(C_AuctionHouse.GetBrowseResults()) do
		M.Record(result.itemKey, result.totalQuantity > 0 and result.minPrice or nil)
		entries[#entries + 1] = { text = Name(result.itemKey), note = result.totalQuantity .. "x  " .. Money(result.minPrice),
			click = function()
				-- a tela de compra é a do próprio jogo, com a confirmação dela
				if AuctionHouseFrame and AuctionHouseFrame:IsShown() then AuctionHouseFrame:SelectBrowseResult(result) end
			end }
	end
	Fill(entries, ns.T("Nada encontrado."))
end

--- Procura um nome na casa de leilões; vazio volta para a lista salva.
function M.Search(term)
	term = strtrim(term or "")
	if term == "" or not isOpen then return ShowSaved() end
	searched = term
	Fill({}, ns.T("Procurando..."))
	Query(function()
		C_AuctionHouse.SendBrowseQuery({ searchString = term, sorts = SORTS, filters = {}, itemClassFilters = {} })
	end)
end

--- Itens das bolsas que a casa de leilões aceita; os empilháveis do mesmo item somam numa linha.
local function ShowBags()
	local entries, seen = {}, {}
	for bag = 0, 5 do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local location = info and ItemLocation:CreateFromBagAndSlot(bag, slot)
			if location and C_Item.DoesItemExist(location) and C_AuctionHouse.IsSellItemValid(location, false) then
				local commodity = C_AuctionHouse.GetItemCommodityStatus(location) == Enum.ItemCommodityStatus.Commodity
				local entry = commodity and seen[info.itemID]
				if entry then
					entry.count = entry.count + info.stackCount
				else
					entry = { text = info.hyperlink, count = info.stackCount }
					entry.click = function() M.Pick(location, entry, commodity) end
					if commodity then seen[info.itemID] = entry end
					entries[#entries + 1] = entry
				end
			end
		end
	end
	for _, entry in ipairs(entries) do entry.note = entry.count > 1 and entry.count .. "x" or "" end
	Fill(entries, ns.T("Nada nas bolsas que dê para leiloar."))
end

--- Atualiza o total; mudou algo, a confirmação pendente cai.
local function Total()
	local price, quantity = M.Parse(panel.price:GetText()), tonumber(panel.quantity:GetText())
	if sell then sell.confirm = nil end
	panel.post:SetText(ns.T("Postar"))
	panel.total:SetText(price and quantity and ns.T("Total: %s"):format(Money(price * quantity)) or "")
end

--- Escolhe um item das bolsas e pergunta o preço atual à casa.
function M.Pick(location, entry, commodity)
	if not isOpen then return end
	local key = C_AuctionHouse.GetItemKeyFromItem(location)
	sell = { location = location, itemID = key.itemID, key = key, commodity = commodity }
	panel.item:SetText(entry.text)
	panel.price:SetText("")
	panel.quantity:SetText(tostring(commodity and entry.count or 1))
	panel.lowest:SetText(ns.T("Procurando..."))
	Total()
	Query(function() C_AuctionHouse.SendSearchQuery(key, SORTS, true) end)
end

--- Chegou o resultado da busca do item escolhido: preenche o preço sugerido.
local function Priced()
	if not sell or sell.priced then return end
	local lowest, mine
	if sell.commodity then
		local result = C_AuctionHouse.GetNumCommoditySearchResults(sell.itemID) > 0
			and C_AuctionHouse.GetCommoditySearchResultInfo(sell.itemID, 1)
		if result then lowest, mine = result.unitPrice, result.containsOwnerItem end
	else
		for i = 1, C_AuctionHouse.GetNumItemSearchResults(sell.key) do
			local result = C_AuctionHouse.GetItemSearchResultInfo(sell.key, i)
			if result and result.buyoutAmount then
				lowest, mine = result.buyoutAmount, result.containsOwnerItem
				break
			end
		end
	end
	sell.priced = true -- não apaga depois o preço que você digitar
	M.Record(sell.key, lowest)
	panel.lowest:SetText(lowest and ns.T("Menor preço: %s"):format(Money(lowest)) or ns.T("Ninguém vendendo: escolha o preço."))
	local price = M.Suggest(lowest, mine)
	if price then panel.price:SetText(("%.2f"):format(price / 10000)) end
	Total()
end

--- Posta o item escolhido. Se o jogo pedir confirmação, o segundo clique confirma.
function M.Post()
	if not (sell and isOpen) then return end
	if not C_Item.DoesItemExist(sell.location) or C_Item.GetItemID(sell.location) ~= sell.itemID then
		return ns.Print(ns.T("o item mudou de lugar: escolha de novo."))
	end
	local price, quantity = M.Parse(panel.price:GetText()), tonumber(panel.quantity:GetText())
	if not price or not quantity or quantity < 1 or quantity % 1 ~= 0 then return ns.Print(ns.T("preencha preço e quantidade.")) end
	local args = sell.confirm
	if args then
		if sell.commodity then
			C_AuctionHouse.ConfirmPostCommodity(args[1], args[2], args[3], args[4])
		else
			C_AuctionHouse.ConfirmPostItem(args[1], args[2], args[3], nil, args[4])
		end
		sell.confirm = nil
		panel.post:SetText(ns.T("Postar"))
		return
	end
	args = { sell.location, ns.db.auctionDuration, quantity, price }
	local needs
	if sell.commodity then
		needs = C_AuctionHouse.PostCommodity(args[1], args[2], args[3], args[4])
	else
		needs = C_AuctionHouse.PostItem(args[1], args[2], args[3], nil, args[4])
	end
	if needs then
		sell.confirm = args
		panel.post:SetText(ns.T("Confirmar"))
	end
end

--- Meus leilões ativos; marca os que têm alguém mais barato no último preço visto.
local function ShowOwned()
	local entries = {}
	for i = 1, C_AuctionHouse.GetNumOwnedAuctions() do
		local auction = C_AuctionHouse.GetOwnedAuctionInfo(i)
		if auction and auction.status == Enum.AuctionStatus.Active then
			local seen = Prices()[auction.itemKey.itemID]
			local price = auction.buyoutAmount or auction.bidAmount
			local beaten = seen and price and seen[1] < price
			local entry = { text = (auction.itemLink or Name(auction.itemKey)) .. (auction.quantity > 1 and " x" .. auction.quantity or ""),
				note = (beaten and "|cffe05545" .. ns.T("superado") .. "|r " or "") .. Money(price) }
			-- cancelar perde o depósito: o primeiro clique só arma
			entry.click = function()
				if not isOpen or not C_AuctionHouse.CanCancelAuction(auction.auctionID) then return end
				if entry.armed then
					C_AuctionHouse.CancelAuction(auction.auctionID)
				else
					entry.armed, entry.note = true, "|cffe05545" .. ns.T("clique de novo para cancelar") .. "|r"
					Draw()
				end
			end
			entries[#entries + 1] = entry
		end
	end
	Fill(entries, ns.T("Você não tem leilões ativos."))
end

--- Troca de aba: 1 comprar, 2 vender, 3 meus leilões.
function M.Show(tab)
	mode, offset, sell = tab, 0, nil
	for i, button in ipairs(panel.tabs) do button:SetEnabled(i ~= tab) end
	for _, widget in ipairs(panel.buy) do widget:SetShown(tab == 1) end
	for _, widget in ipairs(panel.sell) do widget:SetShown(tab == 2) end
	if tab == 1 then
		ShowSaved()
	elseif tab == 2 then
		panel.item:SetText(ns.T("Clique num item abaixo."))
		panel.lowest:SetText("")
		panel.total:SetText("")
		ShowBags()
	else
		ShowOwned()
		if isOpen then Query(function() C_AuctionHouse.QueryOwnedAuctions(SORTS) end) end
	end
end

local function Button(parent, label, width, point, x, y, onClick)
	local button = ns.Flat(CreateFrame("Button", nil, parent, "UIPanelButtonTemplate"), "button")
	button:SetSize(width, 22)
	button:SetPoint(point, x, y)
	button:SetText(label)
	button:SetScript("OnClick", onClick)
	return button
end

local function Input(parent, width, x, y)
	local box = ns.Flat(CreateFrame("EditBox", nil, parent, "InputBoxTemplate"), "input")
	box:SetSize(width, 22)
	box:SetPoint("TOPLEFT", x, y)
	box:SetAutoFocus(false)
	box:SetScript("OnEscapePressed", box.ClearFocus)
	return box
end

local function Label(parent, font, x, y, text)
	local label = parent:CreateFontString(nil, "OVERLAY", font)
	label:SetPoint("TOPLEFT", x, y)
	label:SetText(text or "")
	return label
end

--- Monta o painel uma vez.
local function Create()
	local T = ns.T
	panel = CreateFrame("Frame", "MVSMPVPAuction", UIParent)
	ns.Skin(panel)
	panel:SetSize(330, 470)
	panel:SetFrameStrata("HIGH")
	panel:EnableMouse(true)
	panel:SetClampedToScreen(true)
	panel:Hide()
	ns.Flat(CreateFrame("Button", nil, panel, "UIPanelCloseButton"), "close"):SetPoint("TOPRIGHT", -4, -4)
	local title = Label(panel, "GameFontNormal", 12, -12, T("Leilões"))
	ns.ClassText(title)
	ns.Font(title, 16)

	panel.tabs = {}
	for i, label in ipairs({ T("Comprar"), T("Vender"), T("Meus") }) do
		panel.tabs[i] = Button(panel, label, 100, "TOPLEFT", 12 + (i - 1) * 103, -36, function() M.Show(i) end)
	end

	panel.search = Input(panel, 180, 18, -66)
	panel.search:SetScript("OnEnterPressed", function(box) box:ClearFocus() M.Search(box:GetText()) end)
	local find = Button(panel, T("Buscar"), 58, "TOPLEFT", 204, -66, function() M.Search(panel.search:GetText()) end)
	local save = Button(panel, T("Salvar"), 58, "TOPLEFT", 264, -66, function()
		local term = strtrim(panel.search:GetText() or "")
		if term == "" then return end
		for _, saved in ipairs(ns.db.auctionList) do
			if saved == term then return ShowSaved() end
		end
		table.insert(ns.db.auctionList, term)
		ShowSaved()
	end)
	panel.buy = { panel.search, find, save }

	panel.item = Label(panel, "GameFontHighlight", 12, -68)
	panel.lowest = Label(panel, "GameFontDisableSmall", 12, -86)
	local priceName = Label(panel, "GameFontDisableSmall", 12, -108, T("Preço (ouro)"))
	panel.price = Input(panel, 90, 92, -102)
	local countName = Label(panel, "GameFontDisableSmall", 194, -108, T("Qtd."))
	panel.quantity = Input(panel, 80, 230, -102)
	panel.price:SetScript("OnTextChanged", Total)
	panel.quantity:SetScript("OnTextChanged", Total)
	local duration
	duration = Button(panel, DURATIONS[ns.db.auctionDuration], 60, "TOPLEFT", 12, -130, function()
		ns.db.auctionDuration = ns.db.auctionDuration % 3 + 1
		duration:SetText(DURATIONS[ns.db.auctionDuration])
		Total()
	end)
	panel.total = Label(panel, "GameFontHighlightSmall", 80, -135)
	panel.post = Button(panel, T("Postar"), 90, "TOPRIGHT", -12, -130, M.Post)
	panel.sell = { panel.item, panel.lowest, priceName, panel.price, countName, panel.quantity, duration, panel.total, panel.post }

	panel.empty = Label(panel, "GameFontDisable", 16, -168)
	panel.empty:SetWidth(298)
	rows = {}
	for i = 1, ROWS do
		local row = CreateFrame("Button", nil, panel)
		row:SetSize(306, HEIGHT)
		row:SetPoint("TOPLEFT", 12, -164 - (i - 1) * HEIGHT)
		row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		local light = row:CreateTexture(nil, "HIGHLIGHT")
		light:SetAllPoints()
		light:SetColorTexture(1, 1, 1, 0.08)
		row.right = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		row.right:SetPoint("RIGHT", -2, 0)
		row.left = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		row.left:SetPoint("LEFT", 2, 0)
		row.left:SetPoint("RIGHT", row.right, "LEFT", -6, 0)
		row.left:SetJustifyH("LEFT")
		row.left:SetWordWrap(false)
		row:SetScript("OnClick", function(self, button) if self.entry then self.entry.click(button) end end)
		rows[i] = row
	end
	panel:EnableMouseWheel(true)
	panel:SetScript("OnMouseWheel", function(_, delta)
		offset = offset - delta * 3
		Draw()
	end)
	list, offset = {}, 0
end

--- Mostra o painel ao lado da casa de leilões (ou no meio da tela, no teste).
function M.Open()
	if not panel then Create() end
	panel:ClearAllPoints()
	if AuctionHouseFrame and AuctionHouseFrame:IsShown() then
		panel:SetPoint("TOPLEFT", AuctionHouseFrame, "TOPRIGHT", 4, 0)
	else
		panel:SetPoint("CENTER")
	end
	panel:Show()
	M.Show(mode or 1)
end

local function Opened()
	if isOpen then return end
	isOpen = true
	for _, event in ipairs(LIVE) do events:RegisterEvent(event) end
	-- a janela do jogo é carregada nesta mesma hora: um quadro depois ela já existe
	C_Timer.After(0, function() if isOpen then M.Open() end end)
end

local function Closed()
	isOpen, pending, sell = false, nil, nil
	for _, event in ipairs(LIVE) do events:UnregisterEvent(event) end
	if panel then panel:Hide() end
	Trim()
end

local function OnEvent(_, event)
	if event == "AUCTION_HOUSE_SHOW" then
		-- o Auctionator monta as abas neste mesmo evento: meio segundo depois elas já existem
		if ns.db.auctionSkin and C_AddOns.IsAddOnLoaded("Auctionator") then C_Timer.After(0.5, M.SkinAuctionator) end
		if ns.Enabled("auction") then Opened() end
		return
	end
	if event == "AUCTION_HOUSE_CLOSED" then return Closed() end
	if event == "AUCTION_HOUSE_THROTTLED_SYSTEM_READY" then
		if pending then Query(pending) end
		return
	end
	if not (panel and panel:IsShown()) then return end
	if mode == 1 then
		if searched and (event == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" or event == "AUCTION_HOUSE_BROWSE_RESULTS_ADDED"
			or event == "ITEM_KEY_ITEM_INFO_RECEIVED") then ShowResults() end
	elseif mode == 2 then
		if event == "COMMODITY_SEARCH_RESULTS_UPDATED" or event == "ITEM_SEARCH_RESULTS_UPDATED" then
			Priced()
		elseif event == "BAG_UPDATE_DELAYED" or event == "AUCTION_HOUSE_AUCTION_CREATED" then
			ShowBags()
		end
	elseif event == "OWNED_AUCTIONS_UPDATED" or event == "ITEM_KEY_ITEM_INFO_RECEIVED" then
		ShowOwned()
	elseif event == "AUCTION_CANCELED" then
		Query(function() C_AuctionHouse.QueryOwnedAuctions(SORTS) end)
	end
end

-- as abas que o Auctionator cria dentro da casa de leilões
local AUCTIONATOR = { "AuctionatorShoppingFrame", "AuctionatorSellingFrame", "AuctionatorCancellingFrame", "AuctionatorConfigFrame" }
local skinned = setmetatable({}, { __mode = "k" })

--- Que componente clássico é este, se for um.
local function Kind(frame)
	local kind = frame:GetObjectType()
	if kind == "CheckButton" then return frame:GetNormalTexture() and "check" end
	if kind == "Button" and frame.Left and frame.Middle and frame.Right then return "button" end
	if kind == "EditBox" and frame.Left and frame.Right then return "input" end
	if frame.Background and frame.Arrow then return "dropdown" end
	if kind == "Frame" and frame.NineSlice then return "inset" end
end

local function Walk(frame)
	for _, child in ipairs({ frame:GetChildren() }) do
		if not child:IsForbidden() then
			if not skinned[child] then
				skinned[child] = true
				local kind = Kind(child)
				if kind then ns.Flat(child, kind) end
			end
			Walk(child)
		end
	end
end

--- Aplica o visual do addon nas telas do Auctionator (uma vez por componente; as linhas das listas ficam como estão).
function M.SkinAuctionator()
	for _, name in ipairs(AUCTIONATOR) do
		if _G[name] then Walk(_G[name]) end
	end
end

--- Botão de teste das opções: o painel no meio da tela, sem precisar ir à casa de leilões.
function M.Test()
	M.Open()
end

--- Escuta a casa de leilões e mostra o último preço visto no tooltip.
function M.Init()
	events:RegisterEvent("AUCTION_HOUSE_SHOW")
	events:SetScript("OnEvent", OnEvent)
	if not ns.Enabled("auction") then return end
	SORTS = { { sortOrder = Enum.AuctionHouseSortOrder.Price, reverseSort = false } }
	events:RegisterEvent("AUCTION_HOUSE_CLOSED")
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
		if not ns.db.auctionTooltip or not data or not data.id or issecretvalue(data.id) then return end
		local seen = Prices()[data.id]
		if not seen then return end
		local days = math.floor((time() - seen[2]) / 86400)
		local age = days == 0 and ns.T("hoje") or ns.T("há %d dia(s)"):format(days)
		tooltip:AddDoubleLine(ns.T("Leilão, menor preço visto"), Money(seen[1]) .. " (" .. age .. ")", 0.6, 0.8, 1, 1, 1, 1)
	end)
end

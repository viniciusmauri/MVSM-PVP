-- Custo de fabricação: na receita aberta, quanto custam os reagentes na casa de leilões e o que sobra vendendo.
local _, ns = ...

local M = {}
ns.modules.auctioncraft = M

local CUT = 0.95 -- a casa fica com 5% da venda
local line, current

--- Soma da receita pelos preços guardados: custo, venda (já sem os 5%) e quantos reagentes estão sem preço.
function M.Sum(schematic)
	local cost, missing = 0, 0
	for _, slot in ipairs(schematic.reagentSlotSchematics) do
		if slot.required and slot.reagentType == Enum.CraftingReagentType.Basic then
			local best
			-- as qualidades do mesmo reagente dividem o espaço: vale a mais barata
			for _, reagent in ipairs(slot.reagents) do
				local price = ns.prices.Seen(reagent.itemID)
				if price and (not best or price < best) then best = price end
			end
			if best then cost = cost + best * slot.quantityRequired else missing = missing + 1 end
		end
	end
	local price = ns.prices.Seen(schematic.outputItemID)
	return cost, price and math.floor(price * schematic.quantityMin * CUT), missing
end

--- Nomes dos reagentes obrigatórios, sem repetir as qualidades.
local function Reagents(schematic)
	local terms, seen = {}, {}
	for _, slot in ipairs(schematic.reagentSlotSchematics) do
		if slot.required and slot.reagentType == Enum.CraftingReagentType.Basic then
			local itemID = slot.reagents[1] and slot.reagents[1].itemID
			local name = itemID and C_Item.GetItemNameByID(itemID)
			if name and not seen[name] then
				seen[name] = true
				terms[#terms + 1] = { text = '"' .. name .. '"' }
			end
		end
	end
	return terms
end

local function Money(value)
	return GetMoneyString(math.floor(value / 100) * 100, true)
end

--- Texto da linha, ou nil se não há nada a dizer.
function M.Text(schematic)
	local cost, sale, missing = M.Sum(schematic)
	if cost == 0 then return end
	local text = ns.T("Reagentes %s"):format(Money(cost))
	if missing > 0 then
		text = text .. ns.T(" (faltam %d preços)"):format(missing)
	elseif sale then
		local gain = sale - cost
		local color = gain >= 0 and "|cff7fbf7f" or "|cffe05545"
		text = text .. "   " .. (gain >= 0 and ns.T("Lucro %s") or ns.T("Prejuízo %s")):format(color .. Money(math.abs(gain)) .. "|r")
	end
	return text
end

local function Create(form)
	line = CreateFrame("Button", nil, form)
	line:SetPoint("BOTTOMLEFT", 30, 4) -- faixa livre embaixo da caixa "usar a melhor qualidade"
	line:SetSize(420, 16)
	line.text = line:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	line.text:SetPoint("LEFT")
	line:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
		GameTooltip:SetText(ns.T("Preços da última busca, com os reagentes mais baratos"))
		GameTooltip:AddLine(ns.T("Clique para pôr os reagentes numa lista de compras."), 0.68, 0.68, 0.68)
		GameTooltip:Show()
	end)
	line:SetScript("OnLeave", GameTooltip_Hide)
	line:SetScript("OnClick", function()
		local terms = current and Reagents(current) or {}
		if #terms > 0 and ns.modules.auction.AddList(current.name, terms) then
			ns.Print(ns.T("lista de compras criada: %s."):format(current.name))
		end
	end)
end

local function Update(form, info)
	current = nil
	if ns.db.auctionCraft and info and not info.isRecraft and not ProfessionsUtil.IsCraftingMinimized() then
		current = C_TradeSkillUI.GetRecipeSchematic(info.recipeID, false)
	end
	local text = current and M.Text(current)
	if text and not line then Create(form) end
	if not line then return end
	line:SetShown(text ~= nil)
	if text then line.text:SetText(text) end
end

local function Hook()
	local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
	if page and page.SchematicForm then hooksecurefunc(page.SchematicForm, "Init", Update) end
end

--- A janela de profissões só existe depois de aberta a primeira vez.
function M.Init()
	if not ns.Enabled("auction") then return end
	EventUtil.ContinueOnAddOnLoaded("Blizzard_Professions", Hook)
end

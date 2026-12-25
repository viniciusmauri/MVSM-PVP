-- Filtro de grupos: painel ao lado da busca do Premade Groups. Apaga (ou esconde) o que não serve.
-- Informação que o jogo esconder conta como "serve": melhor mostrar demais do que sumir com um grupo.
local _, ns = ...

local M = {}
ns.modules.lfg = M

local panel, count

--- Valor legível, ou nil se o jogo o esconder.
local function Read(value)
	if value ~= nil and not issecretvalue(value) then return value end
end

--- Maior rating de PvP do líder; nil se não der para saber.
local function LeaderRating(info)
	local list = Read(info.leaderPvpRatingInfo)
	if not list then return end
	local best
	for _, entry in ipairs(list) do
		local rating = Read(entry.rating)
		if rating and (not best or rating > best) then best = rating end
	end
	return best or Read(list.rating)
end

--- Diz se um grupo passa pelos filtros.
function M.Fits(id)
	local db = ns.db
	if not C_LFGList.HasSearchResultInfo(id) then return true end
	local info = C_LFGList.GetSearchResultInfo(id)
	if not info then return true end
	local _, status = C_LFGList.GetApplicationInfo(id)
	if status and not issecretvalue(status) and status ~= "none" then return true end -- já me inscrevi: sempre à vista
	if db.lfgRating > 0 then
		local rating = LeaderRating(info)
		if rating and rating < db.lfgRating then return false end
	end
	if not ns.modules.regions.Fits(info.leaderName) then return false end
	if db.lfgScore > 0 then
		local score = Read(info.leaderOverallDungeonScore)
		if score and score < db.lfgScore then return false end
	end
	if db.lfgAge > 0 then
		local age = Read(info.age)
		if age and age > db.lfgAge * 60 then return false end
	end
	local counts = Read(C_LFGList.GetSearchResultMemberCounts(id))
	if counts then
		local healer, tank = Read(counts.HEALER), Read(counts.TANK)
		if db.lfgHealer and healer == 0 then return false end
		if db.lfgTank and tank == 0 then return false end
		if db.lfgRole then
			local role = GetSpecializationRole(C_SpecializationInfo.GetSpecialization())
			local left = role and Read(counts[role .. "_REMAINING"])
			if left == 0 then return false end
		end
	end
	if db.lfgClass then
		local _, mine = UnitClass("player")
		for i = 1, Read(info.numMembers) or 0 do
			local member = C_LFGList.GetSearchResultPlayerInfo(id, i)
			if member and Read(member.classFilename) == mine then return false end
		end
	end
	return true
end

local function Active()
	local db = ns.db
	return db.lfgRating > 0 or db.lfgScore > 0 or db.lfgAge > 0 or db.lfgHealer or db.lfgTank or db.lfgRole or db.lfgClass
		or next(db.lfgRegions) ~= nil and ns.modules.regions.Running()
end

--- Apaga a linha que não serve.
local function Row(button)
	if not button.resultID then return end
	button:SetAlpha((ns.db.lfgHide or M.Fits(button.resultID)) and 1 or 0.25)
end

--- Conta os que servem e, no modo "esconder", tira os outros da lista que o jogo vai mostrar.
local function Sort(search)
	if not search.results then return end
	local fit = 0
	for i = #search.results, 1, -1 do
		if M.Fits(search.results[i]) then
			fit = fit + 1
		elseif ns.db.lfgHide then
			table.remove(search.results, i)
		end
	end
	if count then count:SetText(Active() and ns.T("Servem: %d"):format(fit) or "") end
end

--- Repinta as linhas à vista. Não refaz a lista: isso deixaria a inscrição nas mãos do addon.
function M.Refresh()
	local search = LFGListFrame and LFGListFrame.SearchPanel
	if not (search and search:IsShown() and search.results) then return end
	search.ScrollBox:ForEachFrame(Row)
	local fit = 0
	for _, id in ipairs(search.results) do
		if M.Fits(id) then fit = fit + 1 end
	end
	if count then count:SetText(Active() and ns.T("Servem: %d"):format(fit) or "") end
end

--- Regiões aceitas; nenhuma marcada é qualquer uma.
local function Regions(y)
	local T, regions = ns.T, ns.modules.regions
	local menu = ns.Flat(CreateFrame("DropdownButton", nil, panel, "WowStyle1DropdownTemplate"), "dropdown")
	menu:SetPoint("TOPLEFT", 14, y)
	menu:SetWidth(262)
	menu:SetDefaultText(T("Região: qualquer uma"))
	menu:SetupMenu(function(_, root)
		for _, region in ipairs(regions.LIST) do
			local key = region[1]
			root:CreateCheckbox(T(region[2]), function() return ns.db.lfgRegions[key] == true end, function()
				ns.db.lfgRegions[key] = not ns.db.lfgRegions[key] or nil
				M.Refresh()
			end)
		end
	end)
end

--- Painel com os filtros, encostado na janela de grupos.
local function Create()
	local T, kit = ns.T, ns.modules.options.kit
	panel = CreateFrame("Frame", "MVSMPVPGroupFilter", LFGListFrame.SearchPanel)
	local regions = ns.modules.regions.Running() and GetCurrentRegion() == 1 -- a lista de reinos é a das Américas
	local extra = regions and 36 or 0
	panel:SetSize(290, 396 + extra)
	ns.Skin(panel)
	ns.modules.own.Add(panel, { lock = { -10, -9 }, home = function() panel:SetPoint("TOPLEFT", PVEFrame, "TOPRIGHT", 4, 0) end })
	kit.Section(panel, 14, -14, T("Filtro de grupos"))
	kit.Stepper(panel, 14, -40, T("Rating do líder"), "lfgRating", 100, 0, 3000, M.Refresh)
	kit.Stepper(panel, 14, -72, T("Pontos de M+"), "lfgScore", 250, 0, 4000, M.Refresh)
	kit.Stepper(panel, 14, -104, T("Idade (min)"), "lfgAge", 5, 0, 120, M.Refresh)
	kit.Toggle(panel, "lfgRole", 14, -140, T("Tem vaga para mim"), nil, M.Refresh)
	kit.Toggle(panel, "lfgHealer", 14, -176, T("Já tem healer"), nil, M.Refresh)
	kit.Toggle(panel, "lfgTank", 14, -212, T("Já tem tank"), nil, M.Refresh)
	kit.Toggle(panel, "lfgClass", 14, -248, T("Sem a minha classe"), nil, M.Refresh)
	kit.Toggle(panel, "lfgHide", 14, -290, T("Esconder em vez de apagar"), T("Vale na próxima busca"), M.Refresh)
	if regions then Regions(-332) end
	count = kit.Text(panel, "GameFontHighlight", 14, -336 - extra, "")
	kit.Text(panel, "GameFontDisableSmall", 14, -362 - extra, T("0 = sem limite"))
end

function M.Init()
	if not ns.Enabled("lfg") then return end
	local function Hook()
		if panel or not (LFGListFrame and LFGListFrame.SearchPanel) then return end
		Create()
		hooksecurefunc("LFGListUtil_SortSearchResults", Sort)
		hooksecurefunc("LFGListSearchEntry_Update", Row)
	end
	Hook()
	if panel then return end
	local loader = CreateFrame("Frame")
	loader:RegisterEvent("ADDON_LOADED")
	loader:SetScript("OnEvent", function()
		Hook()
		if panel then loader:UnregisterAllEvents() end
	end)
end

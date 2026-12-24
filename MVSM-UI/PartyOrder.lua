-- Ordem dos frames de grupo: você em cima, no meio ou embaixo, nos frames do próprio jogo.
-- Só reancora, e só fora de combate; quem é quem continua sendo decisão do jogo.
local _, ns = ...

local M = {}
ns.modules.party = M

local waiting

--- Lista com o jogador na posição pedida ("top", "middle", "bottom"); os outros mantêm a ordem.
function M.Order(frames, isPlayer, mode)
	local others, me = {}, nil
	for _, frame in ipairs(frames) do
		if not me and isPlayer(frame) then me = frame else others[#others + 1] = frame end
	end
	if not me then return others end
	local index = mode == "top" and 1 or mode == "bottom" and #others + 1 or math.floor(#others / 2) + 1
	table.insert(others, index, me)
	return others
end

local function IsPlayer(frame)
	local unit = frame.unit
	if not unit or issecretvalue(unit) then return false end
	if unit == "player" then return true end
	local same = UnitIsUnit(unit, "player")
	return not issecretvalue(same) and same or false
end

--- Reancora os frames visíveis, um depois do outro.
function M.Apply()
	local party = CompactPartyFrame
	if not M.running or ns.db.partyPlace == "game" or not party or not party.memberUnitFrames then return end
	if InCombatLockdown() then
		waiting = true
		return
	end
	waiting = nil
	local shown = {}
	for _, frame in ipairs(party.memberUnitFrames) do
		if frame:IsShown() then shown[#shown + 1] = frame end
	end
	if #shown < 2 then return end
	local horizontal = EditModeManagerFrame:ShouldRaidFrameUseHorizontalRaidGroups(party.groupType)
	local top = -party.title:GetHeight()
	local last
	for _, frame in ipairs(M.Order(shown, IsPlayer, ns.db.partyPlace)) do
		frame:ClearAllPoints()
		if not last then
			if horizontal then frame:SetPoint("TOPLEFT", party, "TOPLEFT", 0, top) else frame:SetPoint("TOP", party, "TOP", 0, top) end
		elseif horizontal then
			frame:SetPoint("LEFT", last, "RIGHT", 0, 0)
		else
			frame:SetPoint("TOP", last, "BOTTOM", 0, 0)
		end
		last = frame
	end
	-- os pets ficam depois do último da ordem nova (com borda, o jogo já os prende nela)
	local pet = party.petUnitFrames and party.petUnitFrames[1]
	if pet and pet:IsShown() and not horizontal and not party.borderFrame:IsShown() then
		pet:ClearAllPoints()
		pet:SetPoint("TOP", last, "BOTTOM")
	end
end

--- Volta à ordem do jogo ou aplica a escolhida.
function M.Refresh()
	if InCombatLockdown() or not CompactPartyFrame then return end
	if ns.db.partyPlace == "game" then CompactPartyFrame:UpdateLayout() else M.Apply() end
end

function M.Init()
	if not ns.Enabled("party") or not CompactPartyFrame then return end
	M.running = true
	hooksecurefunc(CompactPartyFrame, "UpdateLayout", M.Apply)
	hooksecurefunc(CompactPartyFrame, "RefreshMembers", M.Apply) -- este usa a referência guardada do UpdateLayout
	local events = CreateFrame("Frame")
	events:RegisterEvent("PLAYER_REGEN_ENABLED")
	events:RegisterEvent("GROUP_ROSTER_UPDATE")
	events:SetScript("OnEvent", function(_, event)
		if event == "GROUP_ROSTER_UPDATE" then
			C_Timer.After(0, M.Apply) -- depois de o jogo trocar as unidades
		elseif waiting then
			M.Apply()
		end
	end)
	M.Apply()
end

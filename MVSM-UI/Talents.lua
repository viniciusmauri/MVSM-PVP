-- Talentos: aplica os builds salvos no jogo com os talentos de PvP junto e lembra quando o build
-- escolhido para arena, BG, dungeon ou mundo não é o que está ativo. Só fora de combate.
local _, ns = ...

local M = {}
ns.modules.talents = M

M.PLACES = { { "arena", "Arena" }, { "pvp", "Campo de batalha" }, { "party", "Dungeon e raide" }, { "none", "Mundo" } }
local pending, reminder

--- Dados deste personagem.
local function Mine()
	local guid = UnitGUID("player")
	local mine = ns.db.builds[guid] or {}
	ns.db.builds[guid] = mine
	mine.pvp, mine.use = mine.pvp or {}, mine.use or {}
	return mine
end

local function Spec()
	return PlayerUtil.GetCurrentSpecID()
end

--- Builds da spec atual: lista de { id, nome }.
function M.List()
	local list = {}
	for _, id in ipairs(C_ClassTalents.GetConfigIDsBySpecID(Spec()) or {}) do
		local info = C_Traits.GetConfigInfo(id)
		if info then list[#list + 1] = { id, info.name } end
	end
	return list
end

function M.Active()
	return C_ClassTalents.GetLastSelectedSavedConfigID(Spec())
end

--- Talentos de PvP escolhidos agora, por espaço.
local function Slots()
	local slots = {}
	for slot = 1, 3 do
		local info = C_SpecializationInfo.GetPvpTalentSlotInfo(slot)
		slots[slot] = info and info.selectedTalentID or 0
	end
	return slots
end

--- Guarda os talentos de PvP atuais junto do build.
function M.SavePvp(id)
	Mine().pvp[id] = Slots()
	ns.Print(ns.T("talentos de PvP guardados neste build."))
end

function M.HasPvp(id)
	return Mine().pvp[id] ~= nil
end

--- Põe os talentos de PvP do build; a ordem dos espaços não importa.
local function ApplyPvp(id)
	local wanted = Mine().pvp[id]
	if not wanted or InCombatLockdown() then return end
	local current, have, need = Slots(), {}, {}
	for _, talent in pairs(current) do have[talent] = true end
	for _, talent in pairs(wanted) do need[talent] = true end
	local missing = {}
	for _, talent in ipairs(wanted) do
		if talent ~= 0 and not have[talent] then missing[#missing + 1] = talent end
	end
	for slot = 1, 3 do
		if #missing == 0 then return end
		if not need[current[slot]] or current[slot] == 0 then LearnPvpTalent(table.remove(missing), slot) end
	end
end

--- Build e atividade do lugar atual.
local function Here()
	local _, instance = IsInInstance()
	if instance == "raid" or instance == "scenario" then instance = "party" end
	return instance
end

function M.Use(place)
	local use = Mine().use[Spec()]
	return use and use[place] or 0
end

function M.SetUse(place, id)
	local use = Mine().use
	use[Spec()] = use[Spec()] or {}
	use[Spec()][place] = id ~= 0 and id or nil
end

local function Finish(id)
	pending = nil
	C_ClassTalents.UpdateLastSelectedSavedConfigID(Spec(), id)
	ApplyPvp(id)
	if reminder then reminder:Hide() end
	local info = C_Traits.GetConfigInfo(id)
	ns.Print(ns.T("build aplicado: %s."):format(info and info.name or "?"))
end

--- Aplica um build. Precisa ser chamado por um clique.
function M.Apply(id)
	if InCombatLockdown() then return ns.Print(ns.T("saia do combate para trocar de talentos.")) end
	local can, _, reason = C_ClassTalents.CanChangeTalents()
	if not can then return ns.Print(reason or ns.T("o jogo não deixa trocar de talentos aqui.")) end
	ApplyPvp(id) -- no clique; o que faltar entra depois da troca
	local result, reason2 = C_ClassTalents.LoadConfig(id, true)
	if result == Enum.LoadConfigResult.Error then
		ns.Print(reason2 or ns.T("o jogo recusou a troca de talentos."))
	elseif result == Enum.LoadConfigResult.NoChangesNecessary then
		Finish(id)
	else
		pending = id
	end
end

local function Create()
	reminder = CreateFrame("Frame", "MVSMPVPBuild", UIParent)
	reminder:SetSize(300, 78)
	reminder:SetFrameStrata("HIGH")
	ns.Skin(reminder)
	reminder.text = reminder:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	reminder.text:SetPoint("TOP", 0, -14)
	reminder.text:SetWidth(240)
	reminder.text:SetWordWrap(false)
	ns.Font(reminder.text)
	local function Button(label, x, onClick)
		local button = ns.Flat(CreateFrame("Button", nil, reminder, "UIPanelButtonTemplate"), "button")
		button:SetSize(130, 24)
		button:SetPoint("BOTTOM", x, 10)
		button:SetText(label)
		button:SetScript("OnClick", onClick)
	end
	Button(ns.T("Aplicar"), -70, function() M.Apply(reminder.build) end)
	Button(ns.T("Agora não"), 70, function() reminder:Hide() end)
	reminder:Hide()
	ns.modules.own.Add(reminder, { lock = { -6, -6 }, home = function() reminder:SetPoint("TOP", 0, -170) end })
end

--- Mostra o lembrete se o build do lugar não é o ativo.
function M.Check()
	if reminder then reminder:Hide() end
	if InCombatLockdown() or not ns.db.talentRemind then return end
	local id = M.Use(Here())
	if id == 0 or id == M.Active() then return end
	local info = C_Traits.GetConfigInfo(id)
	if not info then return end -- o build foi apagado no jogo
	if not reminder then Create() end
	reminder.build = id
	reminder.text:SetText(ns.T("Build deste lugar: %s"):format(info.name))
	reminder:Show()
end

function M.Init()
	if not ns.Enabled("talents") then return end
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "TRAIT_CONFIG_UPDATED", "CONFIG_COMMIT_FAILED" }) do
		events:RegisterEvent(event)
	end
	events:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_ENTERING_WORLD" then
			C_Timer.After(2, M.Check) -- os talentos chegam um pouco depois da tela
		elseif event == "PLAYER_REGEN_DISABLED" then
			if reminder then reminder:Hide() end
		elseif pending then
			if event == "CONFIG_COMMIT_FAILED" then
				pending = nil
				ns.Print(ns.T("a troca de talentos foi interrompida."))
			else
				Finish(pending)
			end
		end
	end)
end

-- Texto na tela quando o healer do grupo está fora de alcance, só na arena e só se você não for o healer.
-- Mensagem, tamanho, altura e cor são escolhidos na aba Healer.
local _, ns = ...

local M = {}
ns.modules.healer = M

M.COLORS = { { 1, 0.2, 0.2 }, { 1, 0.6, 0.1 }, { 1, 0.95, 0.2 }, { 0.3, 1, 0.3 }, { 1, 1, 1 } }

local warning, text
local testUntil = 0

--- Acha o healer do grupo de arena.
local function FindHealer()
	for i = 1, GetNumGroupMembers() - 1 do
		local unit = "party" .. i
		if UnitGroupRolesAssigned(unit) == "HEALER" then return unit end
	end
end

--- Cria o aviso uma vez, acima da janela do addon para o teste aparecer.
local function Create()
	if warning then return end
	warning = CreateFrame("Frame", nil, UIParent)
	warning:SetSize(1, 1)
	warning:SetFrameStrata("FULLSCREEN_DIALOG")
	text = warning:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
	text:SetPoint("CENTER")
	warning:Hide()
end

local cc, sample -- contêiner do controle no healer e o ícone de teste

--- Ícone e texto do aviso de healer em controle.
local function Decorate(frame)
	local icon = frame:CreateTexture(nil, "ARTWORK")
	icon:SetAllPoints(frame)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local label = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	label:SetPoint("BOTTOM", frame, "TOP", 0, 4)
	label:SetTextColor(1, 0.2, 0.2)
	label:SetText(ns.T("HEALER EM CC"))
	return icon
end

local function Place(frame)
	frame:SetSize(48, 48)
	frame:ClearAllPoints()
	frame:SetPoint("CENTER", UIParent, "CENTER", ns.db.healerX - 230, ns.db.healerY - 60) -- fora dos debuffs e do burst
	frame:SetFrameStrata("HIGH")
end

--- Quem o ícone observa. O jogo desenha quando há controle: o addon não lê a aura.
function M.CC()
	local _, instanceType = IsInInstance()
	local healer = ns.db.healerCC and ns.Enabled("healer") and instanceType == "arena"
		and UnitGroupRolesAssigned("player") ~= "HEALER" and FindHealer()
	if not healer then
		if cc then cc:Hide() end
		return
	end
	if not cc then
		cc = CreateFrame("AuraContainer", nil, UIParent, "CustomAuraContainerTemplate")
		cc:Hide()
		Place(cc)
		cc:SetUnit(healer)
		cc:AddAuraGroup("cc", "HARMFUL|CROWD_CONTROL", {
			maxFrameCount = 1,
			sortMethod = AuraContainerSortMethod.AuraInstanceIDOnly,
			sortDirection = AuraContainerSortDirection.Normal,
			initializeFrame = function(button)
				button:SetIcon(Decorate(button))
				local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
				cooldown:SetAllPoints(button)
				button:SetDurationCooldown(cooldown)
			end,
			layout = { elementWidth = 48, elementHeight = 48, elementSpacing = 0, lineSpacing = 0, layoutIndex = 1 },
		})
	end
	cc:Hide() -- mostrar de novo relê as auras: outro healer pode cair no mesmo party1
	cc:SetUnit(healer)
	cc:Show()
end

--- Aplica a mensagem e a aparência escolhidas.
function M.Style()
	if not warning then return end
	local db = ns.db
	warning:ClearAllPoints()
	warning:SetPoint("CENTER", UIParent, "CENTER", db.healerX, db.healerY)
	text:SetFont(STANDARD_TEXT_FONT, db.healerSize, "OUTLINE")
	local color = M.COLORS[db.healerColor] or M.COLORS[1]
	text:SetTextColor(color[1], color[2], color[3])
	text:SetText(db.healerText ~= "" and db.healerText or ns.T("HEALER FORA DE ALCANCE"))
end

--- Atualiza o aviso. O valor de UnitInRange pode ser secreto, então só é repassado, nunca testado.
local function Update()
	if GetTime() < testUntil then return end
	local _, instanceType = IsInInstance()
	local healer = ns.Enabled("healer") and instanceType == "arena"
		and UnitGroupRolesAssigned("player") ~= "HEALER" and FindHealer()
	if not healer then
		warning:Hide()
		return
	end
	local inRange = UnitInRange(healer)
	warning:Show()
	warning:SetAlphaFromBoolean(inRange, 0, 1)
end

--- Mostra a mensagem configurada por alguns segundos, em qualquer lugar.
function M.Test()
	Create()
	M.Style()
	testUntil = GetTime() + 4
	if ns.db.healerCC then
		if not sample then
			sample = CreateFrame("Frame", nil, UIParent)
			Decorate(sample):SetTexture(136071) -- ovelha
		end
		Place(sample)
		sample:Show()
		C_Timer.After(4, function() sample:Hide() end)
	end
	warning:SetAlpha(1)
	warning:Show()
	C_Timer.After(4.1, Update)
end

--- Cria o aviso e checa o alcance algumas vezes por segundo.
function M.Init()
	if not ns.Enabled("healer") then return end
	Create()
	M.Style()
	C_Timer.NewTicker(0.3, Update)
	local events = CreateFrame("Frame")
	events:RegisterEvent("PLAYER_ENTERING_WORLD")
	events:RegisterEvent("GROUP_ROSTER_UPDATE")
	events:RegisterEvent("PLAYER_ROLES_ASSIGNED")
	events:SetScript("OnEvent", M.CC)
	M.CC()
end

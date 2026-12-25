-- Alerta de burst: quando um inimigo da arena está com um buff ofensivo grande, mostra o ícone dele e os
-- seus defensivos, por ordem de prioridade. Só informa; não usa magia nenhuma.
-- No 12.x o addon não lê o buff do inimigo nem sabe que ele apareceu. O painel fica montado dentro do
-- botão da aura, que é o jogo quem mostra e esconde: por isso há uma cópia igual do painel por inimigo,
-- todas no mesmo lugar.
local _, ns = ...

local M = {}
ns.modules.burst = M

local ENEMIES, ICON, GAP, PAD = 3, 32, 4, 8
-- buffs que o jogo marca como importantes nos inimigos, sem os defensivos
local FILTER = "HELPFUL|IMPORTANT|!BIG_DEFENSIVE|!EXTERNAL_DEFENSIVE"
local LONGEST = 60 -- segundos; tira forma, aura e outros buffs sem fim
local SOUND = 567397 -- aviso de raide do próprio jogo

-- Spec -> defensivos na ordem sugerida: primeiro os de recarga curta, a imunidade por último.
-- O que a pessoa não tiver nos talentos sai da lista sozinho.
M.SPELLS = {
	[250] = { 55233, 48707, 48792, 49039, 51052 }, [251] = { 48707, 48792, 49039, 51052, 48743 }, [252] = { 48707, 48792, 49039, 51052, 48743 },
	[577] = { 198589, 196718, 196555 }, [581] = { 204021, 187827, 196718 }, [1480] = { 198589, 196718 },
	[102] = { 22812, 108238, 22842 }, [103] = { 61336, 22812, 108238, 22842 }, [104] = { 22812, 61336, 200851, 22842 }, [105] = { 102342, 22812, 108238, 22842 },
	[1467] = { 363916, 374348, 374227 }, [1468] = { 357170, 363916, 374348, 374227 }, [1473] = { 363916, 374348, 374227 },
	[253] = { 264735, 109304, 53480, 186265 }, [254] = { 264735, 109304, 53480, 186265 }, [255] = { 264735, 109304, 53480, 186265 },
	[62] = { 235450, 342245, 110959, 55342, 414658, 45438 }, [63] = { 235313, 342245, 55342, 414658, 45438 }, [64] = { 11426, 342245, 55342, 414658, 45438 },
	[268] = { 115203, 122278, 115176 }, [269] = { 122470, 115203, 243435, 122783, 122278 }, [270] = { 116849, 115203, 243435, 122783, 122278 },
	[65] = { 498, 6940, 1022, 642 }, [66] = { 31850, 86659, 6940, 204018, 1022, 642 }, [70] = { 403876, 184662, 6940, 1022, 642 },
	[256] = { 33206, 62618, 19236, 586, 108968 }, [257] = { 47788, 19236, 586, 108968 }, [258] = { 47585, 19236, 586, 108968 },
	[259] = { 5277, 31224, 1966, 185311 }, [260] = { 5277, 31224, 1966, 185311 }, [261] = { 5277, 31224, 1966, 185311 },
	[262] = { 108271, 108270, 409293 }, [263] = { 108271, 108270, 409293 }, [264] = { 98008, 108271, 198838, 108270, 409293, 108280 },
	[265] = { 104773, 108416, 212295 }, [266] = { 104773, 108416, 212295 }, [267] = { 104773, 108416, 212295 },
	[71] = { 118038, 97462, 383762, 23920 }, [72] = { 184364, 97462, 383762, 23920 }, [73] = { 871, 12975, 23920 },
}
-- estes vão num aliado
M.ALLY = { [102342] = true, [33206] = true, [47788] = true, [116849] = true, [6940] = true, [1022] = true,
	[204018] = true, [53480] = true, [357170] = true, [108968] = true }

local root, sample
local panels = {} -- as cópias dentro dos botões do jogo
local list, ready = {}, {} -- magias da spec em uso (id, ícone) e as prontas agora
local shown -- o que está desenhado, para só mexer quando muda
local handles = {}

local function Known(id)
	return C_SpellBook.IsSpellKnown(id) or C_SpellBook.IsSpellInSpellBook(id)
end

--- Magias que o personagem tem na spec atual, na ordem escolhida: { { id, nome, ícone, ligada } }.
function M.List()
	local spec = PlayerUtil.GetCurrentSpecID()
	local base, order, result, seen = M.SPELLS[spec] or {}, ns.db.burstOrder[spec] or {}, {}, {}
	local off = ns.db.burstOff[spec] or {}
	local function Add(id)
		if seen[id] or not Known(id) then return end
		seen[id] = true
		local name = C_Spell.GetSpellName(id)
		if not name or seen[name] then return end
		seen[name] = true
		result[#result + 1] = { id = id, name = name, icon = C_Spell.GetSpellTexture(id), on = not off[id] }
	end
	local valid = {}
	for _, id in ipairs(base) do valid[id] = true end
	for _, id in ipairs(order) do if valid[id] then Add(id) end end
	for _, id in ipairs(base) do Add(id) end
	return result
end

--- Sobe uma magia na ordem da spec atual.
function M.Up(index)
	local current = M.List()
	if index < 2 or not current[index] then return end
	local ids = {}
	for i, spell in ipairs(current) do ids[i] = spell.id end
	ids[index], ids[index - 1] = ids[index - 1], ids[index]
	ns.db.burstOrder[PlayerUtil.GetCurrentSpecID()] = ids
	M.Reload()
end

--- Liga ou desliga uma magia na spec atual.
function M.Switch(id)
	local spec = PlayerUtil.GetCurrentSpecID()
	if not spec or not id then return end -- personagem sem spec
	local off = ns.db.burstOff[spec] or {}
	ns.db.burstOff[spec] = off
	off[id] = not off[id] or nil
	M.Reload()
end

--- Volta à ordem sugerida na spec atual.
function M.Default()
	local spec = PlayerUtil.GetCurrentSpecID()
	ns.db.burstOrder[spec], ns.db.burstOff[spec] = nil, nil
	M.Reload()
end

--- Pronta para usar? O jogo deixa ler só "em recarga ou não", nunca o tempo que falta.
local function IsReady(id)
	local info = C_Spell.GetSpellCooldown(id)
	if not info or issecretvalue(info.isActive) or not info.isActive then return true end
	return info.isOnGCD == true and not issecretvalue(info.isOnGCD)
end

local function Size()
	local size, count = ns.db.burstSize, ns.db.burstCount
	return math.max(150, count * (size + GAP) - GAP + PAD * 2), size + 14 + PAD * 2 + 4
end

--- O painel: título e os ícones dos defensivos.
local function Panel(parent)
	local panel = CreateFrame("Frame", nil, parent)
	panel:EnableMouse(false)
	local edge = panel:CreateTexture(nil, "BACKGROUND", nil, -7)
	edge:SetAllPoints()
	edge:SetColorTexture(0.2, 0.2, 0.21) -- opaco: as cópias se sobrepõem
	local back = panel:CreateTexture(nil, "BACKGROUND", nil, -6)
	back:SetPoint("TOPLEFT", 1, -1)
	back:SetPoint("BOTTOMRIGHT", -1, 1)
	back:SetColorTexture(0.11, 0.11, 0.12)
	panel.title = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	panel.title:SetPoint("TOP", 0, -PAD)
	ns.Font(panel.title, 13)
	panel.title:SetTextColor(1, 1, 1)
	panel.icons, panel.labels, panel.bars = {}, {}, {}
	for i = 1, 4 do
		local icon = panel:CreateTexture(nil, "ARTWORK")
		icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		panel.icons[i] = icon
		local label = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		label:SetPoint("BOTTOM", icon, "BOTTOM", 0, 2)
		ns.Font(label, 11)
		local bar = panel:CreateTexture(nil, "ARTWORK", nil, 1)
		bar:SetPoint("BOTTOMLEFT", icon)
		bar:SetPoint("BOTTOMRIGHT", icon)
		bar:SetHeight(14)
		bar:SetColorTexture(0, 0, 0, 0.6)
		panel.bars[i] = bar
		label:SetText(ns.T("aliado"))
		panel.labels[i] = label
	end
	return panel
end

--- Desenha os defensivos numa cópia do painel.
local function Draw(panel, spells)
	local size, count = ns.db.burstSize, math.min(ns.db.burstCount, #spells)
	panel:SetSize(Size())
	panel.title:SetText(#spells > 0 and ns.T("Inimigo com burst: use") or ns.T("Burst: nada pronto"))
	local left = -(count * (size + GAP) - GAP) / 2
	for i, icon in ipairs(panel.icons) do
		local spell = i <= count and spells[i] or nil
		icon:SetShown(spell ~= nil)
		local ally = spell ~= nil and M.ALLY[spell.id] == true
		panel.labels[i]:SetShown(ally)
		panel.bars[i]:SetShown(ally)
		if spell then
			icon:SetSize(size, size)
			icon:ClearAllPoints()
			icon:SetPoint("TOPLEFT", panel, "TOP", left + (i - 1) * (size + GAP), -PAD - 18)
			icon:SetTexture(spell.icon)
		end
	end
end

--- Refaz a lista das prontas e redesenha se algo mudou. force: depois de mudar opção ou spec.
local function Update(force)
	wipe(ready)
	local key = ""
	for _, spell in ipairs(list) do
		if IsReady(spell.id) then
			ready[#ready + 1] = spell
			key = key .. spell.id .. ","
		end
	end
	if key == shown and not force then return end
	shown = key
	for _, panel in ipairs(panels) do
		-- se o jogo recusar mexer no painel durante a luta, fica a última lista desenhada
		if not pcall(Draw, panel, ready) then shown = nil end
	end
end

--- Relê magias, ordem e opções.
function M.Reload()
	wipe(list)
	for _, spell in ipairs(M.List()) do
		if spell.on then list[#list + 1] = spell end
	end
	if root then Update(true) end
end

--- Lugar do ícone do inimigo i, em cima do painel.
local function EnemySpot(frame, i)
	frame:SetSize(ICON, ICON)
	frame:SetPoint("BOTTOM", root, "TOP", (i - (ENEMIES + 1) / 2) * (ICON + GAP), GAP)
end

local function Number(parent, i)
	local text = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	text:SetPoint("TOPLEFT", 2, -2) -- o meio é do tempo
	ns.Font(text, 13)
	text:SetShadowOffset(1, -1)
	text:SetText(i)
end

--- Contêiner do jogo para um inimigo, com o ícone do buff e uma cópia do painel dentro.
local function Watch(i)
	local container = CreateFrame("AuraContainer", nil, root, "CustomAuraContainerTemplate")
	container:Hide() -- o jogo lê as auras ao mostrar, já com tudo declarado
	container:SetAllPoints(root)
	container:SetUnit("arena" .. i)
	container:AddAuraSlot("burst", FILTER, {
		candidateFilters = { maxDuration = LONGEST },
		sortMethod = AuraContainerSortMethod.AuraInstanceIDOnly,
		sortDirection = AuraContainerSortDirection.Normal,
		-- único momento em que o botão da aura pode ser montado
		initializeFrame = function(button)
			EnemySpot(button, i)
			button:EnableMouse(false)
			local icon = button:CreateTexture(nil, "ARTWORK")
			icon:SetAllPoints(button)
			icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			button:SetIcon(icon)
			local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
			cooldown:SetAllPoints(button)
			cooldown:EnableMouse(false)
			button:SetDurationCooldown(cooldown)
			local over = CreateFrame("Frame", nil, button)
			over:SetAllPoints(button)
			over:SetFrameLevel(cooldown:GetFrameLevel() + 1)
			Number(over, i)
			local panel = Panel(button)
			panel:SetPoint("TOP", root, "TOP")
			panels[#panels + 1] = panel
		end,
	})
	container:Show()
end

--- Posição salva, a partir do centro da tela.
function M.Move()
	if not root then return end
	root:ClearAllPoints()
	root:SetPoint("CENTER", UIParent, "CENTER", ns.db.burstX, ns.db.burstY)
end

--- Som por magia: aqui o jogo aceita a lista exata de ofensivos. A voz, se ligada, já avisa.
function M.Sounds()
	for _, handle in ipairs(handles) do C_UnitAuras.RemoveAuraSound(handle) end
	wipe(handles)
	local voice = ns.modules.voice
	if not ns.db.burstSound or voice.HAS and ns.Enabled("voice") and ns.db.voiceOffensive then return end
	for i = 1, ENEMIES do
		for spellID in pairs(voice.OFFENSIVE) do
			local ok, handle = pcall(C_UnitAuras.AddAuraSound, Enum.UnitAuraSoundTrigger.Added,
				{ unitToken = "arena" .. i, spellID = spellID, soundFileID = SOUND, outputChannel = "Master", throttleSeconds = 2 })
			if ok and handle then handles[#handles + 1] = handle end
		end
	end
end

local function CreateRoot()
	if root then return end
	root = CreateFrame("Frame", "MVSMPVPBurst", UIParent)
	root:SetSize(Size())
	root:SetFrameStrata("HIGH")
	root:Hide()
	M.Move()
end

--- Exemplo por 5 segundos, com os seus defensivos prontos agora.
function M.Test()
	CreateRoot()
	M.Reload()
	root:SetSize(Size())
	if not sample then
		sample = CreateFrame("Frame", nil, UIParent)
		sample:SetFrameStrata("DIALOG")
		sample:SetPoint("TOP", root, "TOP")
		sample:SetSize(1, 1)
		sample.panel = Panel(sample)
		sample.panel:SetPoint("TOP", root, "TOP")
		for i, texture in ipairs({ 458972, 135834 }) do -- dois inimigos ao mesmo tempo
			local enemy = CreateFrame("Frame", nil, sample)
			EnemySpot(enemy, i)
			local icon = enemy:CreateTexture(nil, "ARTWORK")
			icon:SetAllPoints()
			icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			icon:SetTexture(texture)
			Number(enemy, i)
		end
	end
	Update(true)
	Draw(sample.panel, ready)
	sample:Show()
	if ns.db.burstSound then PlaySoundFile(SOUND, "Master") end
	if sample.timer then sample.timer:Cancel() end
	sample.timer = C_Timer.NewTimer(5, function() sample:Hide() end)
end

--- Monta no login: depois de entrar no mundo o jogo tranca os botões das auras.
function M.Init()
	table.insert(ns.modules.unlock.ELEMENTS, { "Alerta de burst", 160, 70,
		function() return ns.db.burstX, ns.db.burstY end,
		function(x, y) ns.db.burstX, ns.db.burstY = x, y M.Move() end, { 0, 215 } })
	if not ns.Enabled("burst") then return end
	CreateRoot()
	for i = 1, ENEMIES do Watch(i) end
	local events = CreateFrame("Frame")
	events:RegisterEvent("PLAYER_ENTERING_WORLD")
	events:RegisterEvent("ARENA_PREP_OPPONENT_SPECIALIZATIONS")
	events:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED")
	events:RegisterEvent("TRAIT_CONFIG_UPDATED")
	events:SetScript("OnEvent", function(_, event)
		if event == "SPELL_UPDATE_COOLDOWN" then return Update() end
		local _, instance = IsInInstance()
		local arena = instance == "arena"
		if event == "PLAYER_ENTERING_WORLD" then
			root:SetShown(arena) -- em BG, "arena1" é quem carrega a bandeira
			-- fora da arena não há nada para acompanhar
			if arena then events:RegisterEvent("SPELL_UPDATE_COOLDOWN") else events:UnregisterEvent("SPELL_UPDATE_COOLDOWN") end
		end
		if arena or #handles == 0 and not InCombatLockdown() then M.Sounds() end
		M.Reload()
	end)
end

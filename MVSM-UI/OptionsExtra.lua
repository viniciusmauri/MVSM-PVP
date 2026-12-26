-- Abas dos módulos de dia a dia, grupo, talentos, medidor, chat, farm e perfis. Usam as peças da Options.lua.
local _, ns = ...

local options = ns.modules.options
local kit = options.kit
local Toggle, Section, Note, Button, Text, Choice, Stepper, Module = kit.Toggle, kit.Section, kit.Note, kit.Button,
	kit.Text, kit.Choice, kit.Stepper, kit.Module

local function BuildConv(page)
	local T = ns.T
	Module(page, "conv", T("Conveniências"), T("Shift pula a automação da vez"))
	Section(page, 0, -50, T("No vendedor"))
	Toggle(page, "convJunk", 0, -68, T("Vender o lixo"))
	Toggle(page, "convRepair", 270, -68, T("Reparar tudo"))
	Toggle(page, "convGuild", 0, -108, T("Reparar pela guilda"), T("Se faltar, usa o seu ouro"))
	Section(page, 0, -160, T("No mundo"))
	Toggle(page, "convLoot", 0, -178, T("Saque rápido"), T("Com o saque automático ligado"))
	Toggle(page, "convQuest", 270, -178, T("Aceitar e entregar quests"), T("Não escolhe recompensa por você"))
	Toggle(page, "convDuel", 0, -218, T("Recusar duelos"))
	Toggle(page, "convRelease", 270, -218, T("Soltar o espírito em BG"), T("Nunca na arena"))
end

local function BuildDialogue(page)
	local T, dialogue = ns.T, ns.modules.dialogue
	Module(page, "dialogue", T("Conversa e missões"), T("Janelas de NPC pelo teclado, com letra maior"))
	Toggle(page, "dialogueKeys", 0, -50, T("Usar o teclado"), T("Números respondem, a tecla principal aceita"))
	Text(page, "GameFontHighlight", 270, -56, T("Tecla principal"))
	Choice(page, 380, -52, 150, { { "space", T("Espaço") }, { "enter", "Enter" }, { "interact", T("A de interagir do jogo") } }, "dialogueKey")
	Stepper(page, 0, -100, T("Tamanho da letra das missões"), "dialogueSize", 1, 12, 22, function()
		if ns.Enabled("dialogue") then dialogue.Fonts() end
	end)
	Toggle(page, "dialogueRewards", 270, -96, T("Comparar recompensas"), T("Moeda: melhor venda. Verde: melhor que o seu"))
	Note(page, 0, -150, T("Na entrega, o número marca a recompensa e a tecla principal confirma. Missão que liga o PvP ou cobra ouro só pelo botão."))
	Note(page, 0, -190, T("Ctrl + C copia o texto da missão. Em combate as teclas ficam com o jogo."))
	Note(page, 0, -216, T("Para aceitar e entregar sem ler, há a opção de Conveniências. Segurar Shift abre a missão normalmente."))
end

local function BuildQueue(page)
	local T = ns.T
	Module(page, "queue", T("Fila de PvP"), T("Espera e contagem para aceitar"), nil, function() ns.modules.queue.Test() end)
	Toggle(page, "queueTime", 0, -44, T("Tempo de espera na tela"))
	Toggle(page, "queueSound", 270, -44, T("Som ao abrir e perto do fim"))
	Toggle(page, "arenatime", 0, -110, T("Tempo de arena"), T("Fim da partida e Shadow Sight"))
	Button(page, T("Testar"), 150, function() ns.modules.arenatime.Test() end):SetPoint("TOPRIGHT", 0, -114)
	Toggle(page, "arenaRemaining", 0, -154, T("Tempo até o fim"))
	Toggle(page, "arenaSight", 270, -154, "Shadow Sight", T("Cerca de 90 s após o início"))
	Note(page, 0, -210, T("Posições: Editar UI, no topo da janela."))
end

local function BuildTalents(page)
	local T = ns.T
	local talents = ns.modules.talents
	Module(page, "talents", T("Talentos"), T("Builds do jogo com os talentos de PvP"))
	Toggle(page, "talentRemind", 270, 0, T("Lembrar o build do lugar"))
	local content
	page.Refresh = function()
		if content then content:Hide() end -- a lista muda pouco: é refeita ao abrir a aba
		content = CreateFrame("Frame", nil, page)
		content:SetAllPoints()
		local list, active, y = talents.List(), talents.Active(), -68
		Section(content, 0, -50, T("Seus builds"))
		if #list == 0 then Note(content, 0, y, T("Salve um build na tela de talentos do jogo e ele aparece aqui.")) y = y - 26 end
		for i = 1, math.min(#list, 10) do
			local id, name = list[i][1], list[i][2]
			Text(content, "GameFontHighlight", 0, y - 6, (id == active and "|cff66ff66> |r" or "") .. name)
			Button(content, T("Aplicar"), 90, function() talents.Apply(id) end):SetPoint("TOPLEFT", 210, y)
			local save
			local function Label() save.text:SetText(talents.HasPvp(id) and T("Trocar PvP guardado") or T("Guardar PvP atual")) end
			save = Button(content, "", 190, function() talents.SavePvp(id) Label() end)
			save:SetPoint("TOPLEFT", 308, y)
			Label()
			y = y - 28
		end
		Section(content, 0, y - 10, T("Qual usar em cada lugar"))
		y = y - 30
		local choices = { { 0, T("Não lembrar") } }
		for _, entry in ipairs(list) do choices[#choices + 1] = entry end
		for _, place in ipairs(talents.PLACES) do
			Text(content, "GameFontHighlight", 0, y - 6, T(place[2]))
			kit.Dropdown(content, 210, y, 220, choices, function() return talents.Use(place[1]) end,
				function(id) talents.SetUse(place[1], id) end)
			y = y - 32
		end
	end
end

--- Caixa de texto de uma linha.
local function Input(page, y, width)
	local box = ns.Flat(CreateFrame("EditBox", nil, page, "InputBoxTemplate"), "input")
	box:SetSize(width, 22)
	box:SetPoint("TOPLEFT", 6, y)
	box:SetAutoFocus(false)
	box:SetScript("OnEscapePressed", box.ClearFocus)
	return box
end

--- Aba de exemplos de builds: spec e conteúdo em cima, link, colar código e a lista guardada.
local function BuildExamples(page)
	local T = ns.T
	local codes = ns.modules.talentcodes
	local spec = PlayerUtil.GetCurrentSpecID()
	if not codes.SPECS[spec] then spec = 71 end -- personagem sem spec ainda
	Section(page, 0, 0, T("Spec e conteúdo"))
	local choose = kit.Dropdown(page, 0, -18, 250, codes.Specs(), function() return spec end, function(id) spec = id page.Refresh() end)
	Choice(page, 270, -18, 200, codes.MODES, "talentMode", function() page.Refresh() end)
	Section(page, 0, -60, T("Consultar"))
	local link = Input(page, -78, 460)
	link:SetScript("OnTextChanged", function(self, typed) if typed then self:SetText(codes.Link(spec, ns.db.talentMode)) end end)
	link:SetScript("OnEditFocusGained", link.HighlightText)
	Note(page, 0, -106, T("Clique no link, copie com Ctrl+C e abra no navegador. O addon não baixa nada do site."))
	Section(page, 0, -146, T("Guardar um código"))
	Button(page, T("Copiar o build do alvo"), 200, function()
		codes.FromTarget(ns.db.talentMode, function(found)
			spec = found
			choose:GenerateMenu()
			page.Refresh()
		end)
	end):SetPoint("TOPLEFT", 270, -136)
	local paste = Input(page, -164, 360)
	local function Save()
		local ok, reason = codes.Save(spec, ns.db.talentMode, paste:GetText())
		if not ok then return ns.Print(reason) end
		paste:SetText("")
		paste:ClearFocus()
		page.Refresh()
	end
	paste:SetScript("OnEnterPressed", Save)
	Button(page, T("Guardar"), 90, Save):SetPoint("TOPLEFT", 380, -163)
	Note(page, 0, -192, T("Cole aqui o código da spec e do conteúdo escolhidos acima, ou inspecione um jogador com o build que você quer."))
	Section(page, 0, -226, T("Guardados"))
	local empty = Text(page, "GameFontDisable", 0, -246, T("Nenhum build guardado para este conteúdo."))
	local rows = {}
	for i = 1, codes.LIMIT do
		local row = CreateFrame("Frame", nil, page)
		row:SetSize(530, 26)
		row:SetPoint("TOPLEFT", 0, -244 - (i - 1) * 30)
		row.text = Text(row, "GameFontHighlight", 0, -6, "")
		row.text:SetWidth(292)
		row.text:SetWordWrap(false)
		Button(row, T("Criar build"), 110, function() codes.Create(ns.db.talentMode, codes.List(spec, ns.db.talentMode)[i]) end):SetPoint("TOPLEFT", 300, 0)
		Button(row, T("Apagar"), 90, function()
			codes.Delete(spec, ns.db.talentMode, i)
			page.Refresh()
		end):SetPoint("TOPLEFT", 420, 0)
		rows[i] = row
	end
	page.Refresh = function()
		link:SetText(codes.Link(spec, ns.db.talentMode))
		link:SetCursorPosition(0)
		local list, patch = codes.List(spec, ns.db.talentMode), (GetBuildInfo())
		empty:SetShown(#list == 0)
		for i, row in ipairs(rows) do
			local saved = list[i]
			row:SetShown(saved ~= nil)
			if saved then
				row.text:SetText((saved.who and saved.who .. ", " or "") .. T("%s, patch %s"):format(saved.day, saved.patch) .. (saved.patch ~= patch and " |cffffaa33" .. T("(patch antigo)") .. "|r" or ""))
			end
		end
	end
	page.Refresh()
end

local function BuildParty(page)
	local T = ns.T
	Module(page, "party", T("Ordem do grupo"), T("Nos frames do próprio jogo"))
	Text(page, "GameFontHighlight", 0, -56, T("Você fica"))
	Choice(page, 170, -50, 200, { { "game", T("Como o jogo põe") }, { "top", T("Em cima") }, { "middle", T("No meio") }, { "bottom", T("Embaixo") } },
		"partyPlace", function() ns.modules.party.Refresh() end)
	Note(page, 0, -88, T("Vale para os frames em estilo de raide. A ordem dos outros (grupo, função ou nome) é do Modo de Edição."))
	Note(page, 0, -132, T("Vale também para os Frames de cura."))
	Note(page, 0, -158, T("Teclas para mirar cada posição: Opções do jogo > Teclas de atalho > MVSM UI."))
end

local function BuildHealFrames(page)
	local T, heal = ns.T, ns.modules.healframes
	Module(page, "healframes", T("Frames de cura"), T("Grupo de até 5, na spec de healer"), nil, function() heal.Test() end)
	Toggle(page, "healHideGame", 0, -48, T("Esconder o grupo do jogo"), T("Enquanto estes aparecem"), heal.Refresh)
	Toggle(page, "healAnySpec", 270, -48, T("Usar em qualquer spec"), nil, heal.Refresh)
	Toggle(page, "healHots", 0, -88, T("Meus HoTs"))
	Toggle(page, "healDispel", 270, -88, T("O que eu dissipo"), T("Contorno na cor do tipo"))
	Toggle(page, "healSide", 0, -128, T("Lado a lado"), T("Desligado: um embaixo do outro"), heal.Layout)
	Text(page, "GameFontHighlight", 270, -138, T("Texto da vida"))
	Choice(page, 370, -132, 160, { { "percent", T("Porcentagem") }, { "missing", T("Quanto falta") }, { "none", T("Nada") } }, "healText", heal.Layout)
	Stepper(page, 0, -176, T("Largura"), "healWidth", 10, 80, 300, heal.Layout)
	Stepper(page, 0, -206, T("Altura"), "healHeight", 4, 28, 120, heal.Layout)
	Stepper(page, 0, -236, T("Espaço"), "healGap", 1, 0, 40, heal.Layout)
	Stepper(page, 270, -176, T("Ícones das auras"), "healIcon", 2, 10, 40)
	Stepper(page, 270, -206, T("Fora de alcance (%)"), "healFade", 10, 10, 100, heal.Layout)
	Note(page, 0, -276, T("Ícones, HoTs e dissipar mudam depois de /reload. Posição: Editar UI. Clique para curar: Click Casting do próprio jogo."))
end

local function BuildLfg(page)
	local T = ns.T
	Module(page, "lfg", T("Filtro de grupos"), T("Painel ao lado da busca de grupos"))
	Note(page, 0, -50, T("Os filtros ficam na própria tela de grupos: rating do líder, vaga para você, healer, tank e classe."))
	Toggle(page, "regions", 0, -110, T("Região dos grupos"), T("Na busca e em quem se inscreve no seu grupo"))
	Toggle(page, "regionRealm", 270, -110, T("Mostrar o reino também"), nil, ns.modules.lfg.Refresh)
	Note(page, 0, -160, T("Brasil, América Latina, EUA Central, EUA Oeste e Oceania, pelo reino do líder. Com o filtro ligado, dá para escolher as regiões na própria tela."))
end

local function BuildMeter(page)
	local T = ns.T
	local meter = ns.modules.meter
	Module(page, "meter", T("Medidor de dano"), T("O do jogo, com o seu visual"), T("Mostrar"), function()
		meter.Show()
		page.off:SetShown(not meter.IsOn())
	end)
	Toggle(page, "meterFlat", 0, -50, T("Visual moderno"), T("Desligar vale depois de /reload"), meter.Refresh)
	page.off = Text(page, "GameFontHighlight", 0, -186, T("O medidor do jogo está desligado. Mostrar liga."))
	page.off:SetTextColor(1, 0.6, 0.2)
	page.off:SetShown(not meter.IsOn())
	if meter.Reset() ~= nil then
		local button
		local function Label() button.text:SetText(T("Zerar ao entrar em instância") .. ": " .. (meter.Reset() and T("sim") or T("não"))) end
		button = Button(page, "", 260, function() meter.Reset(not meter.Reset()) Label() end)
		button:SetPoint("TOPLEFT", 0, -98)
		Label()
	end
	Note(page, 0, -138, T("Tamanho, colunas e números: Modo de Edição do jogo. Textura e fonte: Identidade visual."))
end

local function BuildChatBox(page)
	local T = ns.T
	local chat = ns.modules.chatbox
	Module(page, "chatbox", T("Janela de chat"), T("A do jogo, melhorada"))
	Toggle(page, "chatUrl", 0, -50, T("Links clicáveis"), T("Abre pronto para copiar"))
	Toggle(page, "chatCopy", 270, -50, T("Botão de copiar a conversa"))
	Toggle(page, "chatClean", 0, -90, T("Esconder os botões"))
	Toggle(page, "chatNoFade", 270, -90, T("Texto não some"), nil, chat.Refresh)
	Toggle(page, "chatLong", 0, -130, T("Histórico de 1000 linhas"), nil, chat.Refresh)
	Toggle(page, "chatTop", 270, -130, T("Caixa de escrever em cima"), nil, chat.Refresh)
	Stepper(page, 0, -180, T("Letra (0 = do jogo)"), "chatFont", 1, 0, 24, chat.Refresh)
	local button
	local function Label() button.text:SetText(T("Horário nas mensagens") .. ": " .. (chat.Stamp() and T("sim") or T("não"))) end
	button = Button(page, "", 230, function() chat.Stamp(not chat.Stamp()) Label() end)
	button:SetPoint("TOPLEFT", 280, -180)
	Label()
	Toggle(page, "chatShort", 0, -224, T("Nomes curtos de canal"), T("[2] no lugar de [2. Comércio]"), chat.ShortRefresh)
	Note(page, 0, -270, T("Dentro da arena o jogo esconde parte das mensagens dos addons: ali o texto fica como veio."))
end

local function BuildGold(page)
	local T = ns.T
	local gold = ns.modules.gold
	Module(page, "gold", T("Farm de gold"), T("Sessão, pontos de coleta e rota"), T("Abrir a sessão"), function() gold.Toggle() end)
	Toggle(page, "goldMap", 0, -50, T("Gravar plantas e minérios no mapa"), nil, gold.DrawMap)
	Toggle(page, "goldMini", 270, -50, T("Mostrar os pontos no minimapa"), nil, gold.MiniRefresh)
	Button(page, T("Traçar rota desta zona"), 200, gold.MakeRoute):SetPoint("TOPLEFT", 0, -92)
	Button(page, T("Apagar pontos desta zona"), 200, gold.Clear):SetPoint("TOPLEFT", 210, -92)
	local source = Text(page, "GameFontDisable", 0, -130, "")
	Section(page, 0, -160, T("Últimas sessões"))
	local history = Text(page, "GameFontHighlight", 0, -180, "")
	history:SetWidth(520)
	history:SetSpacing(4)
	page.Refresh = function()
		source:SetText(T("Preços de: %s"):format(gold.Source()))
		history:SetText(gold.History())
	end
end

local function BuildPlatesExtra(page)
	local T = ns.T
	local extra, plates = ns.modules.platesextra, ns.modules.plates
	Section(page, 0, 0, T("Sobre a placa"))
	Toggle(page, "plateTotems", 0, -16, T("Ícone dos totens importantes"), nil, plates.Refresh)
	Toggle(page, "plateClassIcon", 270, -16, T("Ícone de classe do inimigo"), nil, plates.Refresh)
	Toggle(page, "platePointer", 0, -52, T("Seta em cima dos aliados"), nil, plates.Refresh)
	Toggle(page, "platePartyIcon", 270, -52, T("Ícone de classe dos aliados"), nil, plates.Refresh)
	Toggle(page, "plateCast", 0, -88, T("Cast com cor e textura"), T("Cinza: não dá para interromper"), plates.Refresh)
	Toggle(page, "plateFocusColor", 270, -88, T("Cor própria no foco"), nil, plates.Refresh)
	kit.ColorButton(page, 0, -130, T("Cor do cast na placa"), "plateCastColor", plates.Refresh)
	kit.ColorButton(page, 270, -130, T("Cor do foco"), "plateFocusTint", plates.Refresh)
	Stepper(page, 0, -164, T("Tamanho dos ícones"), "plateIconSize", 2, 12, 40, plates.Refresh)
	Stepper(page, 270, -164, T("Lacaios (%)"), "plateMinor", 10, 0, 100, plates.Refresh)
	Section(page, 0, -204, T("AJUSTES DO JOGO (valem na hora)"))
	local y = -222
	for _, entry in ipairs(extra.CHOICES) do
		local name = entry[1]
		if C_CVar.GetCVar(name) ~= nil then
			local choices = {}
			for i, choice in ipairs(entry[3]) do choices[i] = { choice[1], T(choice[2]) } end
			Text(page, "GameFontHighlight", 0, y - 6, T(entry[2]))
			kit.Dropdown(page, 170, y, 180, choices, function() return tostring(tonumber(C_CVar.GetCVar(name))) end,
				function(value) plates.SetCVar(name, value) end)
			y = y - 30
		end
	end
	local shown = 0
	for _, entry in ipairs(extra.BITS) do
		local name, index = entry[1], entry[2]
		if C_CVar.GetCVar(name) ~= nil then
			kit.Switcher(page, T(entry[3]), 260, function() return extra.Bit(name, index) end,
				function() extra.Bit(name, index, not extra.Bit(name, index)) end)
				:SetPoint("TOPLEFT", shown % 2 * 270, y - 6 - math.floor(shown / 2) * 27)
			shown = shown + 1
		end
	end
end

--- Listas de magias das placas.
local function BuildPlateAuras(page)
	local T = ns.T
	local auras = ns.modules.plateauras
	local function List(y, key, title)
		Section(page, 0, y, title)
		local box = CreateFrame("EditBox", nil, page)
		box:SetSize(500, 24)
		box:SetPoint("TOPLEFT", 0, y - 18)
		box:SetFontObject("GameFontHighlight")
		box:SetAutoFocus(false)
		box:SetTextInsets(6, 6, 0, 0)
		local back = box:CreateTexture(nil, "BACKGROUND")
		back:SetAllPoints()
		back:SetColorTexture(0, 0, 0, 0.45)
		box:SetText(ns.db[key])
		box:SetScript("OnEnterPressed", function()
			ns.db[key] = strtrim(box:GetText() or "")
			auras.Refresh()
			box:ClearFocus()
		end)
		box:SetScript("OnEscapePressed", function() box:SetText(ns.db[key]) box:ClearFocus() end)
	end
	List(0, "plateAuraWatch", T("DESTACAR: IDs das magias (Enter para salvar)"))
	List(-64, "plateAuraHide", T("ESCONDER: IDs das magias (Enter para salvar)"))
	Note(page, 0, -132, T("Vale para debuffs em inimigos. O jogo não deixa filtrar buffs de inimigo por magia."))
	Note(page, 0, -170, T("Ao esconder, desligue Meus debuffs nos inimigos na aba Ícones, para não aparecer duas vezes."))
end

--- Melhoria de itens: onde avisar, ordem e peso dos atributos e as gemas.
local function BuildUpgrade(page)
	local T, upgrade = ns.T, ns.modules.upgrade
	Module(page, "upgrade", T("Melhoria de itens"), T("Compara a peça com a que você usa, na spec atual"), T("Testar aviso"), upgrade.Test)
	Toggle(page, "upAlert", 0, -44, T("Avisar ao coletar"), T("Fora de combate e de partidas"))
	Toggle(page, "upTooltip", 270, -44, T("Comparar no tooltip"), T("Com a gema, se houver espaço vazio"))
	Toggle(page, "upBags", 0, -84, T("Seta nas bolsas e no banco"), nil, upgrade.Refresh)
	Choice(page, 270, -88, 200, { { "pvp", T("Comparar para PvP") }, { "pve", T("Comparar para PvE") } }, "upMode", function()
		upgrade.Changed()
		page.Refresh()
	end)
	local title = Text(page, "GameFontNormalSmall", 0, -130, "")
	local rows = {}
	for i = 1, 4 do
		local y = -148 - (i - 1) * 28
		local row = { name = Text(page, "GameFontHighlight", 0, y - 6, ""), value = Text(page, "GameFontNormal", 206, y - 6, "") }
		local function Step(by)
			if not row.key then return end
			upgrade.SetWeight(row.key, row.weight + by)
			page.Refresh()
		end
		Button(page, "-", 24, function() Step(-0.05) end):SetPoint("TOPLEFT", 172, y)
		Button(page, "+", 24, function() Step(0.05) end):SetPoint("TOPLEFT", 246, y)
		rows[i] = row
	end
	Section(page, 300, -130, T("Gemas"))
	local gems = Text(page, "GameFontHighlight", 300, -154, "")
	gems:SetWidth(230)
	gems:SetSpacing(4)
	local source = Text(page, "GameFontDisable", 0, -264, "")
	source:SetWidth(530)
	Section(page, 0, -300, T("Colar pesos ou ordem"))
	local paste = Input(page, -318, 300)
	local function Apply()
		if not upgrade.Paste(paste:GetText()) then return ns.Print(T("não entendi. Exemplo: Versatilidade > Aceleração > Maestria > Crítico.")) end
		paste:SetText("")
		paste:ClearFocus()
		page.Refresh()
	end
	paste:SetScript("OnEnterPressed", Apply)
	Button(page, T("Aplicar"), 80, Apply):SetPoint("TOPLEFT", 316, -317)
	Button(page, T("Voltar ao padrão"), 130, function() upgrade.Default() page.Refresh() end):SetPoint("TOPLEFT", 402, -317)
	Note(page, 0, -352, T("Os pesos são estimativa, com o atributo principal valendo 1. Não é simulação: efeito de berloque e bônus de conjunto ficam de fora."))
	page.Refresh = function()
		local spec, name, primary = upgrade.Spec()
		title:SetText(T("Ordem dos atributos: %s"):format(name or T("sem spec")))
		local weights = spec and upgrade.Weights(spec, primary) or {}
		local order = {}
		for i, stat in ipairs(upgrade.STATS) do order[i] = stat[1] end
		table.sort(order, function(a, b)
			if weights[a] ~= weights[b] then return (weights[a] or 0) > (weights[b] or 0) end
			return a < b
		end)
		for i, row in ipairs(rows) do
			row.key, row.weight = spec and order[i], weights[order[i]] or 0
			row.name:SetText(upgrade.Name(order[i]))
			row.value:SetText(("%.2f"):format(row.weight))
		end
		local _, gem, unique = upgrade.Describe()
		local lines = {}
		if unique then lines[1] = T("Uma só: %s"):format(unique) end
		if gem then lines[#lines + 1] = T("Nos outros espaços: %s"):format(gem) end
		gems:SetText(lines[1] and table.concat(lines, "\n") or T("Defina a ordem para ver a gema."))
		source:SetText(upgrade.Source())
	end
	page.Refresh()
end

--- Alerta de burst: aparência e a ordem dos defensivos da spec em uso.
local function BuildBurst(page)
	local T, burst = ns.T, ns.modules.burst
	local function Preview() burst.Test() end
	Module(page, "burst", T("Alerta de burst"), T("Inimigo com ofensivo grande e o que usar"), nil, Preview)
	Toggle(page, "burstSound", 0, -48, T("Som ao começar"), T("Com a voz ligada, fica só a voz"), burst.Sounds)
	Stepper(page, 270, -48, T("Tamanho do ícone"), "burstSize", 4, 24, 72, Preview)
	Stepper(page, 270, -78, T("Quantos mostrar"), "burstCount", 1, 1, 4, Preview)
	Section(page, 0, -116, T("Seus defensivos, na ordem do aviso"))
	local empty = Text(page, "GameFontDisable", 0, -138, T("Nenhum defensivo conhecido nesta spec."))
	local rows = {}
	for i = 1, 6 do
		local row = CreateFrame("Frame", nil, page)
		row:SetSize(530, 28)
		row:SetPoint("TOPLEFT", 0, -134 - (i - 1) * 32)
		row.icon = row:CreateTexture(nil, "ARTWORK")
		row.icon:SetSize(24, 24)
		row.icon:SetPoint("LEFT")
		row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		row.text = Text(row, "GameFontHighlight", 34, -8, "")
		row.up = Button(row, T("Subir"), 80, function() burst.Up(i) page.Refresh() end)
		row.up:SetPoint("TOPLEFT", 300, -2)
		row.use = Button(row, "", 110, function() burst.Switch(row.id) page.Refresh() end)
		row.use:SetPoint("TOPLEFT", 388, -2)
		rows[i] = row
	end
	Button(page, T("Ordem sugerida"), 150, function() burst.Default() page.Refresh() end):SetPoint("TOPLEFT", 0, -332)
	Note(page, 0, -370, T("Aparecem só os que estão prontos. A lista é da spec em uso: troque de spec para mudar a outra."))
	Note(page, 0, -404, T("Quem decide o que é buff importante é o jogo: o addon não lê o nome dele. Se o jogo travar o painel na luta, a lista fica fixa, na sua ordem."))
	page.Refresh = function()
		local list = burst.List()
		empty:SetShown(#list == 0)
		for i, row in ipairs(rows) do
			local spell = list[i]
			row:SetShown(spell ~= nil)
			if spell then
				row.id = spell.id
				row.icon:SetTexture(spell.icon)
				row.icon:SetDesaturated(not spell.on)
				row.text:SetText(spell.name .. (burst.ALLY[spell.id] and " |cffadadad" .. T("(aliado)") .. "|r" or ""))
				row.text:SetAlpha(spell.on and 1 or 0.5)
				row.up:SetShown(i > 1)
				row.use.text:SetText(spell.on and T("Não mostrar") or T("Mostrar"))
			end
		end
	end
	page.Refresh()
end

local function BuildProfiles(page)
	local T = ns.T
	local profiles = ns.modules.profiles
	Note(page, 0, 0, T("Um clique acerta o jogo e o MVSM UI e recarrega a interface. O que você tinha fica guardado."))
	Button(page, T("Aplicar perfil de DPS"), 170, function() profiles.Apply("dps") end):SetPoint("TOPLEFT", 0, -44)
	Button(page, T("Aplicar perfil de healer"), 170, function() profiles.Apply("healer") end):SetPoint("TOPLEFT", 178, -44)
	Button(page, T("Tanque (PvE)"), 170, function() profiles.Apply("tank") end):SetPoint("TOPLEFT", 356, -44)
	Button(page, T("Voltar ao que era"), 170, function() profiles.Restore() end):SetPoint("TOPLEFT", 0, -76)
	local state = Text(page, "GameFontNormal", 210, -82, "")
	Section(page, 0, -118, T("O que muda no jogo"))
	local list = Text(page, "GameFontHighlight", 0, -138, profiles.Describe())
	list:SetWidth(520)
	list:SetSpacing(4)
	page.Refresh = function()
		state:SetText(T("Perfil atual: %s"):format(ns.db.profile and ({ dps = "DPS", healer = "Healer", tank = T("Tanque") })[ns.db.profile] or T("nenhum")))
	end
end

local function BuildGraphics(page)
	local T, graphics = ns.T, ns.modules.graphics
	local state, list
	local function Use(profile)
		if not ns.Enabled("graphics") then return ns.Print(T("ligue o módulo de gráficos primeiro.")) end
		graphics.Apply(profile)
		page.Refresh()
	end
	Module(page, "graphics", T("Gráficos por local"), T("Troca as opções pesadas e devolve as suas"))
	Section(page, 0, -46, T("Trocar agora"))
	for i, entry in ipairs(graphics.PROFILES) do
		Button(page, T(entry[2]), 120, function() Use(entry[1]) end):SetPoint("TOPLEFT", (i - 1) * 128, -64)
	end
	Button(page, T("Voltar aos meus"), 140, function() Use("own") end):SetPoint("TOPLEFT", 384, -64)
	state = Text(page, "GameFontNormal", 0, -96, "")
	Section(page, 0, -122, T("Trocar sozinho ao entrar"))
	local choices = { { "none", T("Não mexer") }, { "own", T("Os meus ajustes") } }
	for _, entry in ipairs(graphics.PROFILES) do choices[#choices + 1] = { entry[1], T(entry[2]) } end
	local drops = {}
	for i, place in ipairs(graphics.PLACES) do
		local x, y = (i - 1) % 2 * 270, -140 - math.floor((i - 1) / 2) * 30
		Text(page, "GameFontHighlight", x, y - 6, T(place[2]))
		drops[i] = kit.Dropdown(page, x + 116, y, 140, choices, function() return ns.db.gfxPlaces[place[1]] or "none" end, function(value)
			graphics.SetPlace(place[1], value)
			page.Refresh()
		end)
	end
	Button(page, T("Usar a sugestão: leve em arena, BG e dungeon, os meus no resto"), 400, function()
		graphics.Suggest()
		for _, drop in ipairs(drops) do drop:GenerateMenu() end
		page.Refresh()
	end):SetPoint("TOPLEFT", 0, -234)
	Section(page, 0, -270, T("O que muda, em níveis"))
	list = Text(page, "GameFontHighlightSmall", 0, -288, "")
	list:SetWidth(530)
	list:SetSpacing(3)
	page.Refresh = function()
		state:SetText(T("Em uso: %s"):format(graphics.Name(ns.db.gfxActive)))
		list:SetText(graphics.Describe())
	end
end

local function BuildWeekly(page)
	local T = ns.T
	Module(page, "weekly", T("Semana dos personagens"), T("Rating, Conquest, Great Vault e chave de todos"), T("Abrir o painel"),
		function() ns.modules.weekly.Toggle() end)
	Note(page, 0, -50, T("Cada personagem precisa logar uma vez. Os outros aparecem como estavam na última vez, e o que é da semana some no reset."))
	Note(page, 0, -90, T("Passe o mouse numa linha para ver todas as modalidades. Também por /mvsm semana. Posição: Editar UI."))
end

local function BuildGoldBank(page)
	local T, bank = ns.T, ns.modules.goldbank
	Module(page, "goldbank", T("Ouro alvo"), T("Guarda ou saca do Banco da Brigada"))
	local mine, all
	--- Caixa de valor: Enter ou o botão grava; vazio desliga.
	local function Value(y, label, save)
		Text(page, "GameFontHighlight", 0, y - 6, label)
		local box
		local function Commit()
			local value = bank.Read(box:GetText())
			if value == nil then return ns.Print(T("digite um valor em ouro, só com números, até %d."):format(bank.MAX)) end
			save(value)
			box:ClearFocus()
			page.Refresh()
		end
		box = kit.Input(page, 200, y, 120, Commit)
		Button(page, T("Guardar"), 90, Commit):SetPoint("TOPLEFT", 330, y)
		return box
	end
	Section(page, 0, -50, T("Quanto ouro deixar na bolsa"))
	mine = Value(-70, T("Este personagem"), bank.SetMine)
	all = Value(-102, T("Os outros, sem valor próprio"), function(value) ns.db.goldTargetAll = value end)
	Text(page, "GameFontHighlight", 0, -140, T("O que fazer"))
	local modes = {}
	for i, mode in ipairs(bank.MODES) do modes[i] = { mode[1], T(mode[2]) } end
	Choice(page, 200, -134, 160, modes, "goldbankMode")
	Note(page, 0, -176, T("Age uma vez a cada vez que você abre o banco. Vazio: não mexe. Segure Shift ao abrir para pular."))
	page.Refresh = function()
		local own = ns.db.goldTargets[ns.modules.stats.Me()]
		mine:SetText(own and tostring(own) or "")
		all:SetText(ns.db.goldTargetAll and tostring(ns.db.goldTargetAll) or "")
	end
end

--- Páginas deste arquivo, por nome; a Options.lua decide em que grupo cada uma entra.
function options.Extra()
	local T = ns.T
	return {
		profiles = { T("DPS, healer e tanque"), BuildProfiles },
		graphics = { T("Gráficos"), BuildGraphics, "graphics" },
		weekly = { T("Semana"), BuildWeekly, "weekly" },
		goldbank = { T("Ouro alvo"), BuildGoldBank, "goldbank" },
		conv = { T("Conveniências"), BuildConv, "conv" },
		dialogue = { T("Conversa e missões"), BuildDialogue, "dialogue" },
		queue = { T("Fila e tempo"), BuildQueue, "queue" },
		talents = { T("Talentos"), BuildTalents, "talents" },
		talentcodes = { T("Exemplos"), BuildExamples },
		party = { T("Ordem do grupo"), BuildParty, "party" },
		healframes = { T("Frames de cura"), BuildHealFrames, "healframes" },
		lfg = { T("Filtro de grupos"), BuildLfg, "lfg" },
		plates = { T("Ícones"), BuildPlatesExtra },
		plateauras = { T("Auras por magia"), BuildPlateAuras, "plates" },
		burst = { T("Burst"), BuildBurst, "burst" },
		upgrade = { T("Melhoria de itens"), BuildUpgrade, "upgrade" },
		meter = { T("Medidor de dano"), BuildMeter, "meter" },
		chatbox = { T("Janela de chat"), BuildChatBox, "chatbox" },
		gold = { T("Farm de gold"), BuildGold, "gold" },
		delves = { T("Delves"), options.BuildDelves, "delves" },
		keytimer = { T("Cronômetro de M+"), options.BuildKeyTimer, "keytimer" },
		guide = { T("Guia"), options.BuildGuide, "guide" },
		barsets = { T("Copiar perfil"), options.BuildBarSets, "barsets" },
		kills = { T("Abates e crítico"), options.BuildKills, "kills" },
		barcolor = { T("Cores"), options.BuildBarColors, "barcolor" },
		resource = { T("Recurso"), options.BuildResource, "resource" },
		ring = { T("Cursor"), options.BuildRing, "ring" },
		travel = { T("Viagem rápida"), options.BuildTravel, "travel" },
		reputation = { T("Reputação"), options.BuildReputation, "reputation" },
		worldquests = { T("Missões mundiais"), options.BuildWorldQuests, "worldquests" },
	}
end

-- Patches do jogo: resumo do que mudou em cada um, com o PvP primeiro. Texto próprio, feito a partir das notas
-- oficiais; o endereço delas vai junto. Addon não acessa a internet: patch novo = uma entrada no topo de
-- M.PATCHES, com os textos em inglês na Locale.lua.
local _, ns = ...

local options = ns.modules.options
local kit = options.kit

local M = {}
ns.modules.gamepatches = M

M.PATCHES = {
	{ version = "12.1.7", name = "Echoes of the Worldcore", date = "01/12/2026", url = "https://worldofwarcraft.blizzard.com/en-us/news/24317868",
		pvp = {
			"As notas não trazem mudança de PvP nem de classe.",
		},
		new = {
			"Campanha nova em Dornogal, atrás de Xal'atath no Worldcore.",
			"Talebound: modo PvE por tempo limitado, no estilo RPG de ação, com moeda e cosméticos próprios.",
			"Lorewalking com as histórias de Jaina, Thrall, Tyr e dos titãs.",
			"Turbulent Timeways por oito semanas, com montaria para quem mantém o bônus em quatro delas.",
			"Omnium Folio: mais dois Motes e duas runas novas.",
		},
		ui = {
			"O Personal Resource Display pode deixar o clique passar, no Modo de Edição.",
		},
	},
	{ version = "12.1.5", date = "13/10/2026", url = "https://worldofwarcraft.blizzard.com/en-us/news/24304162",
		pvp = {
			"Arena, rating e recompensas ficaram como estavam; o que mexe no PvP são as classes.",
			"Marksmanship: sai Unload, entra o talento Blood Fletching.",
			"Restoration Shaman: Nature's Swiftness e Ancestral Swiftness deixam Healing Rain instantânea; Swelling Tides soma tempo ao Riptide.",
			"Discipline: Master the Darkness dura 30 segundos (era 1 minuto).",
			"Restoration Druid: com Nature's Bounty, Regrowth também cura até 3 aliados com Rejuvenation.",
			"Monk: Transcendence: Transfer não sai mais durante silence com Linked Spirits.",
			"Preservation: Merithra's Blessing virou Arcane e sai mesmo com Nature travada.",
			"Subtlety: 14% a mais de dano nas habilidades.",
		},
		new = {
			"Raide de um chefe, Kith'ix, com Mítico flexível de 15 a 25 jogadores.",
			"Labyrinth of Kindo'jan: desafio de nove câmaras com Valeera, por partes ou inteiro.",
			"Aqir Invasions: evento público de hora em hora em Eversong ou Zul'Aman.",
			"Um Nebulous Voidcore a mais por semana e Venomstones para subir o nível dos itens da temporada.",
		},
		ui = {
			"Suas coordenadas embaixo do minimapa, se você ligar.",
			"Borda animada nos frames de raide no que você pode dissipar.",
			"Aviso sonoro de vida baixa.",
		},
	},
	{ version = "12.1", name = "Curse of Ula'tek", date = "11/08/2026", url = "https://worldofwarcraft.blizzard.com/en-us/news/24293281",
		pvp = {
			"Season 2 começou em 18/08.",
			"Diminishing returns zeram depois de 20 segundos (eram 16).",
			"Vida dos jogadores 25% maior no nível máximo.",
			"Gladiator's Distinction: DPS e tanque ganham 15% do atributo principal e 5% de Stamina (eram 12% e 10%); healer, 10% de Stamina (eram 15%).",
			"Quem está em Fear ou Disorient não é mais empurrado por knockback.",
			"Vários slows ficaram mais fracos em PvP: Chains of Ice foi de 70% para 50% e Typhoon, de 50% para 30%.",
			"Campo de batalha: 20% menos cura recebida.",
			"Solo Shuffle e Blitz: perder a fila dá 1 minuto sem entrar, acumula e vale para a conta toda.",
			"Spoils of War: 50% a mais de Conquest depois que o limite cai (eram 30%).",
			"Training Grounds ganhou arena 3v3 contra bots, boa para treinar.",
			"Marksmanship: saem Double Tap e Headshot, entra Unstable Trigger. Havoc: sai Dash of Chaos, entra Never Say Die.",
			"Discipline: Shadow Mend virou melhoria passiva do Flash Heal.",
		},
		new = {
			"Zona nova, Coiled Isle, e a raide Venomous Abyss, com oito chefes.",
			"Dungeon Altar of Fangs e três Delves novas.",
			"Lairs: chefes de mundo em instância, com dificuldade até Mítica.",
			"Housing: copiar e compartilhar casas por código, e casas até o nível 12.",
		},
		ui = {
			"Cooldown Manager acompanha trinkets, poções e raciais.",
			"Healer escolhe ou esconde os buffs dos frames de raide.",
			"Kick em quem não está conjurando mostra que errou, com som próprio.",
			"Ping na barra de ação, no Cooldown Manager e nos frames.",
		},
	},
	{ version = "12.0.7", name = "Revelations", date = "16/06/2026", url = "https://worldofwarcraft.blizzard.com/en-us/news/24244888",
		pvp = {
			"Títulos do topo do Solo Shuffle e do Blitz passaram a ir para os 8 melhores de cada spec.",
			"Itens de PvP da temporada: 9 níveis a mais em combate PvP.",
			"Precognition não dispara mais por engano quando o alvo está com Oppressing Roar.",
		},
		new = {
			"Val e Naigtal, duas zonas pequenas com chefes de mundo.",
			"Raide Sporefall, de um chefe.",
			"Omnium Folio, o sistema de runas.",
		},
		ui = {
			"Medidor de dano do jogo com cores de aliado e inimigo em PvP e janela de detalhes.",
			"Personal Resource Display com tamanho, opacidade e cor de classe.",
		},
	},
	{ version = "12.0.5", date = "21/04/2026", url = "https://news.blizzard.com/en-us/article/24271855/12-0-5-content-update-notes",
		pvp = {
			"Mistweaver em PvP: Mana Tea devolve 50% menos mana e Life Cocoon absorve 25% menos.",
			"Chrysalis tira 30 segundos do cooldown de Life Cocoon em PvP (eram 45).",
			"Arena, rating e recompensas ficaram como estavam.",
		},
		new = {
			"Void Assaults e Ritual Sites, com vagas no Great Vault.",
			"Voidforge: sorteio extra de itens com Nebulous Voidcores.",
			"Decor Duels e Abyss Anglers, atividades fora do combate.",
		},
		ui = {
			"Frames de arena e de raide maiores, com ajuste do ícone de defensivo grande.",
		},
	},
	{ version = "Midnight", name = "Midnight", date = "03/2026", url = "https://worldofwarcraft.blizzard.com/en-us/news/24244646",
		pvp = {
			"Season 1 começou na semana de 17/03.",
			"Slayer's Rise: campo de batalha de 40 contra 40 em Voidstorm.",
		},
		new = {
			"Nível máximo 90 e Apex Talents a partir do 81.",
			"Eversong Woods, Zul'Aman, Harandar e Voidstorm, com Silvermoon de cidade central.",
			"Oito dungeons, dez Delves e três raides ao longo da Season 1.",
			"Prey, caçadas em três dificuldades, e a raça aliada Haranir.",
		},
	},
	{ version = "12.0.1", date = "10/02/2026", url = "https://worldofwarcraft.blizzard.com/en-us/news/24246298",
		pvp = {
			"Devourer refeito em PvP: Consume, Reap e Void Ray mais fortes, e multiplicadores mais fracos.",
			"Pack Leader: dano do javali 50% menor em PvP.",
			"Subtlety: clones de Secret Technique batem 23% menos em PvP.",
		},
		new = {
			"Pit of Saron, Skyreach e Algeth'ar Academy voltaram no Normal.",
		},
		ui = {
			"Tamanho das nameplates simplificadas por comando.",
		},
	},
	{ version = "12.0", date = "20/01/2026", url = "https://worldofwarcraft.blizzard.com/en-us/news/24244455",
		pvp = {
			"Imunidade ao CC da mesma categoria depois de 2 aplicações (eram 3).",
			"Diminishing returns zeram depois de 16 segundos (eram 18). No 12.1 isso mudou para 20.",
			"Silence do Priest dura 4 segundos em PvP (eram 3).",
			"Os kicks ficaram mais longos só fora do PvP.",
			"Training Grounds: campos de batalha contra bots.",
		},
		new = {
			"Devourer, a terceira spec do Demon Hunter.",
			"Transmog por conjuntos salvos.",
		},
		ui = {
			"Medidor de dano, avisos de chefe e alertas no Cooldown Manager do próprio jogo.",
			"O jogo ganhou o acompanhamento de diminishing returns, nas opções de Gameplay Enhancements.",
		},
	},
}

--- "12.1.7" como número, para comparar. Nome sem número (Midnight) não conta.
local function Order(version)
	local major, minor, fix = version:match("^(%d+)%.(%d+)%.?(%d*)$")
	return major and major * 10000 + minor * 100 + (tonumber(fix) or 0) or 0
end

--- Patch do jogo aberto, se for mais novo que o último resumo; nil se o resumo está em dia.
function M.Newer()
	local game = GetBuildInfo()
	return Order(game) > Order(M.PATCHES[1].version) and game or nil
end

--- Texto de um patch, criado na primeira vez em que é aberto.
local function View(page, patch)
	local T = ns.T
	local view = CreateFrame("Frame", nil, page)
	view:SetPoint("TOPLEFT", 0, -62)
	view:SetPoint("BOTTOMRIGHT")
	kit.Text(view, "GameFontHighlight", 0, 0, ("%s, %s"):format(patch.name or "Patch " .. patch.version, patch.date))
	ns.modules.about.Address(view, -22, patch.url)
	local Title, Lines, Fit = ns.modules.about.Stack(kit.Scroll(view, 0, -58, 506, 440))
	for _, group in ipairs({ { "PVP E CLASSES", patch.pvp }, { "CONTEÚDO", patch.new }, { "INTERFACE", patch.ui } }) do
		if group[2] then
			Title(T(group[1]))
			Lines(group[2], true)
		end
	end
	view.Fit = Fit
	return view
end

function options.BuildGamePatches(page)
	local T = ns.T
	local tabs, views, chosen = {}, {}, 1
	local width = math.floor(530 / #M.PATCHES)
	for i, patch in ipairs(M.PATCHES) do
		tabs[i] = kit.Button(page, patch.version, width - 4, function()
			chosen = i
			page.Refresh()
		end)
		tabs[i]:SetPoint("TOPLEFT", (i - 1) * width, 0)
	end
	local note = kit.Text(page, "GameFontDisable", 0, -36, "")
	note:SetWidth(530)

	function page.Refresh()
		local newer = M.Newer()
		note:SetText(newer and T("O jogo já está no %s, e este resumo ainda não o cobre: atualize o addon."):format(newer)
			or T("Resumo das notas oficiais, com o link de cada uma. Hotfixes não entram."))
		views[chosen] = views[chosen] or View(page, M.PATCHES[chosen])
		for i, tab in ipairs(tabs) do
			kit.Choose(tab, i == chosen)
			if views[i] then views[i]:SetShown(i == chosen) end
		end
		views[chosen].Fit()
	end
end

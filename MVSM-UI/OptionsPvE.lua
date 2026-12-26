-- Abas de PvE: guia, Delves, cronômetro de Mítica+ e missões mundiais. Usam as peças da Options.lua.
local _, ns = ...

local options = ns.modules.options
local kit = options.kit

function options.BuildTravel(page)
	local T, travel = ns.T, ns.modules.travel
	kit.Module(page, "travel", T("Viagem rápida"), T("Pedra de regresso, casa, teleportes e portais"), T("Abrir o painel"), function() travel.Toggle() end)
	kit.Note(page, 0, -50, T("Só aparece o que o personagem já tem, com a recarga. Clique para usar, fora de combate. Também por /mvsm viagem."))
	kit.Note(page, 0, -90, T("As masmorras de Mítica+ da temporada ficam no topo. Botão direito na pedra troca por outra das suas."))
end

function options.BuildReputation(page)
	local T, reputation = ns.T, ns.modules.reputation
	kit.Module(page, "reputation", T("Reputação e diárias"), T("Quanto falta em cada facção e o que há para fazer"), T("Abrir o painel"), function() reputation.Toggle() end)
	kit.Toggle(page, "repAll", 0, -50, T("Todas as expansões na lista"), T("Desligado: só a atual"), reputation.Refresh)
	kit.Toggle(page, "repDone", 270, -50, T("Mostrar as completas"), nil, reputation.Refresh)
	kit.Note(page, 0, -104, T("Baú para pegar vem primeiro, depois quem está mais perto do próximo nível. Também por /mvsm rep."))
	kit.Note(page, 0, -148, T("Lê a tela de reputação do jogo: um grupo que estiver fechado lá não aparece aqui. As missões mundiais ficam no painel delas."))
end

function options.BuildDelves(page)
	local T, delves = ns.T, ns.modules.delves
	kit.Module(page, "delves", T("Painel de Delves"), T("Chaves, Great Vault e Bountiful do dia"), T("Abrir o painel"), function() delves.Toggle() end)
	kit.Toggle(page, "delvesKey", 0, -50, T("Avisar das chaves na entrada"), T("Só nas Bountiful"))
	kit.Toggle(page, "delvesMap", 270, -50, T("Abrir junto com o mapa"), T("Com o mapa em janela"))
	kit.Note(page, 0, -104, T("Clique numa Delve da lista para marcar a entrada no mapa. Também por /mvsm delves."))
end

function options.BuildKeyTimer(page)
	local T, timer = ns.T, ns.modules.keytimer
	kit.Module(page, "keytimer", T("Cronômetro de M+"), T("Cortes de +2 e +3, chefes e tropas"), nil, function() timer.Test() end)
	kit.Toggle(page, "keyDock", 0, -50, T("No lugar do bloco do jogo"), T("Desligado: onde o Editar UI mandar"), timer.Refresh)
	kit.Toggle(page, "keySlot", 270, -50, T("Pôr a pedra no pedestal"), T("Começar continua com você"))
	kit.Note(page, 0, -104, T("Guarda o seu melhor tempo por masmorra e nível e compara chefe a chefe na próxima."))
	kit.Button(page, T("Apagar tempos"), 150, function() timer.Forget() end):SetPoint("TOPLEFT", 0, -144)
end

function options.BuildWorldQuests(page)
	local T, quests = ns.T, ns.modules.worldquests
	kit.Module(page, "worldquests", T("Missões mundiais"), T("Lista ao lado do mapa, com filtros"), T("Abrir o painel"), function() quests.Toggle() end)
	kit.Toggle(page, "wqMap", 0, -50, T("Abrir junto com o mapa"), T("Com o mapa em janela"))
	kit.Note(page, 0, -104, T("Mostra as missões da zona ou do continente aberto no mapa, com recompensa e tempo que falta. Filtro e ordem ficam no próprio painel."))
	kit.Note(page, 0, -148, T("Clique para seguir no rastreador do jogo, clique direito para deixar de seguir e Shift+clique para pôr o marcador no mapa. Também por /mvsm wq."))
	kit.Note(page, 0, -192, T("Rota: Ctrl+clique escolhe as missões, ou use a lista inteira. A ordem é a do caminho mais curto em linha reta, e o marcador passa para a próxima quando você termina uma. Pular deixa a parada para o fim."))
end

function options.BuildGuide(page)
	local T, guide = ns.T, ns.modules.guide
	kit.Module(page, "guide", T("Guia"), T("Próximo passo de level, profissão e farm"), T("Abrir o guia"), function() guide.Toggle() end)
	kit.Toggle(page, "guideAuto", 0, -50, T("Ir sozinho para o próximo passo"), T("Ao aceitar, completar e entregar missões"))
	kit.Toggle(page, "guideStory", 270, -50, T("Campanha primeiro"), T("Desligado: sempre o mais perto"), guide.Refresh)
	kit.Toggle(page, "guideOpen", 0, -92, T("Abrir ao aceitar uma missão"), T("Fora de combate e de instância"))
	kit.Note(page, 0, -146, T("Level: a ordem é a do caminho: distância a partir de cada parada, XP, entregas e campanha. Mostra as próximas missões da mesma história e leva a outra zona do seu nível quando esta acaba."))
	kit.Note(page, 0, -190, T("Profissão: o que fabricar para subir gastando menos e onde aprender o resto. Farm: o que falta das receitas marcadas e onde você já coletou."))
	kit.Note(page, 0, -234, T("Os passos saem dos dados do próprio jogo, não de um roteiro escrito à mão como o do Zygor. Também por /mvsm guide."))
	kit.Note(page, 0, -278, T("Para mover, arraste a janela. O cadeado, no topo dela, trava e destrava."))
end

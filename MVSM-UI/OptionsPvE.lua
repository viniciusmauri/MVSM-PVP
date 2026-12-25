-- Abas de PvE: Delves, cronômetro de Mítica+ e missões mundiais. Usam as peças da Options.lua.
local _, ns = ...

local options = ns.modules.options
local kit = options.kit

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
end

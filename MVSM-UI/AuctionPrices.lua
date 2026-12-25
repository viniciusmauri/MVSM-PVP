-- Preços da casa de leilões: guarda o menor preço visto de cada item e faz a busca completa, uma página por vez.
-- Aqui também fica a fila de consultas, para o addon nunca pedir mais do que o jogo libera.
local _, ns = ...

local P = {}
ns.prices = P

local CAP, REALMS, DAY, SCALE = 30000, 3, 86400, 100000
local WAIT, PAUSE = 30, 300 -- segundos sem resposta até desistir; intervalo mínimo entre duas buscas completas
P.CAP = CAP

local queue, scan = {}, nil
local ours -- a consulta que está saindo agora é do addon
local SORTS

local function Today()
	return math.floor(time() / DAY)
end

--- Preços deste reino: itemID -> um número só (pratas * 100000 + dia). Assim cabem dezenas de milhares sem pesar.
local function Realm()
	local realm = GetRealmName()
	ns.db.prices[realm] = ns.db.prices[realm] or {}
	return ns.db.prices[realm]
end

local function Pack(price, day)
	return math.ceil(price / 100) * SCALE + day
end

--- Menor preço guardado de um item, em cobre, e há quantos dias foi visto.
function P.Seen(itemID)
	local value = itemID and Realm()[itemID]
	if not value then return end
	return math.floor(value / SCALE) * 100, math.max(0, Today() - value % SCALE)
end

--- Guarda o preço de um item. Com seen (itens já vistos nesta mesma busca), fica o menor deles.
function P.Put(itemKey, price, seen)
	-- todos os mascotes dividem o mesmo itemID, então ficam fora
	if not (itemKey and price and price > 0) or (itemKey.battlePetSpeciesID or 0) > 0 then return end
	local id = itemKey.itemID
	if seen then
		if seen[id] and seen[id] <= price then return end
		seen[id] = price
	end
	Realm()[id] = Pack(price, Today())
end

--- Uma página de resultados da busca por nome ou da busca completa.
function P.Page(results, seen)
	for _, result in ipairs(results) do
		if result.totalQuantity > 0 then P.Put(result.itemKey, result.minPrice, seen) end
	end
end

--- Passa os preços do formato antigo ({ preço, hora }) para o novo.
function P.Migrate()
	for _, prices in pairs(ns.db.prices) do
		for id, value in pairs(prices) do
			if type(value) == "table" then prices[id] = Pack(value[1], math.floor(value[2] / DAY)) end
		end
	end
end

--- Mantém o arquivo salvo pequeno: até CAP itens por reino (saem os mais velhos e, no mesmo dia, os mais baratos) e 3 reinos.
function P.Trim()
	local ranks = {}
	local function Rank(value)
		return value % SCALE * 1e10 + math.min(math.floor(value / SCALE), 1e10 - 1)
	end
	local prices = Realm()
	for _, value in pairs(prices) do ranks[#ranks + 1] = Rank(value) end
	if #ranks > CAP then
		table.sort(ranks)
		local over, edge = #ranks - CAP, ranks[#ranks - CAP]
		for id, value in pairs(prices) do
			if over > 0 and Rank(value) <= edge then
				prices[id] = nil
				over = over - 1
			end
		end
	end
	local realms = {}
	for name, entries in pairs(ns.db.prices) do
		local last = 0
		for _, value in pairs(entries) do last = math.max(last, value % SCALE) end
		if name ~= GetRealmName() then realms[#realms + 1] = { name, last } end
	end
	table.sort(realms, function(a, b) return a[2] > b[2] end)
	for i = REALMS, #realms do
		ns.db.prices[realms[i][1]] = nil
		ns.db.auctionScan[realms[i][1]] = nil
	end
end

--- Envia o que der da fila; o resto sai quando o jogo avisar que liberou.
function P.Flush()
	while queue[1] and C_AuctionHouse.IsThrottledMessageSystemReady() do
		table.remove(queue, 1).send()
	end
end

--- Põe uma consulta na fila. A mesma chave troca o pedido anterior; a busca completa fica sempre por último.
function P.Query(key, send)
	local place
	for i = #queue, 1, -1 do
		if queue[i].key == key then
			table.remove(queue, i)
			place = i
		end
	end
	if not place then
		place = #queue + 1
		if queue[#queue] and queue[#queue].key == "scan" then place = #queue end
	end
	table.insert(queue, place, { key = key, send = send })
	P.Flush()
end

--- Tira da fila uma consulta que não interessa mais (sem chave: todas).
function P.Drop(key)
	for i = #queue, 1, -1 do
		if not key or queue[i].key == key then table.remove(queue, i) end
	end
end

--- Busca por nome, marcada como nossa.
function P.Browse(query)
	ours = true
	local ok, problem = pcall(C_AuctionHouse.SendBrowseQuery, query)
	ours = nil
	if not ok then geterrorhandler()(problem) end
end

local function Changed()
	if P.onChange then P.onChange() end
end

local function Finish(done)
	if not scan then return end
	scan.watch:Cancel()
	P.last = { count = scan.count, done = done }
	if done then ns.db.auctionScan[GetRealmName()] = time() end
	scan = nil
	P.Drop("scan")
	Changed()
end

--- Quantos resultados a busca completa já leu; nil quando não está rodando.
function P.Scanning()
	return scan and scan.count
end

--- Hora da última busca completa neste reino.
function P.LastScan()
	return ns.db.auctionScan[GetRealmName()]
end

--- Segundos que faltam para poder repetir a busca completa.
function P.Cooldown()
	return math.max(0, (P.LastScan() or 0) + PAUSE - time())
end

--- Começa a busca completa: uma consulta sem nome, lida página por página conforme o jogo libera.
function P.Start()
	if scan or P.Cooldown() > 0 then return end
	scan = { count = 0, seen = {}, last = time() }
	scan.watch = C_Timer.NewTicker(5, function()
		if scan and time() - scan.last > WAIT then Finish(false) end
	end)
	P.Query("scan", function()
		if not scan then return end
		scan.sent, scan.last = true, time()
		P.Browse({ searchString = "", sorts = SORTS, filters = {}, itemClassFilters = {} })
	end)
	Changed()
end

--- Para a busca completa; o que já foi lido fica guardado.
function P.Stop()
	Finish(false)
end

--- Lê uma página da busca completa e pede a próxima. Devolve true se o evento era dela.
function P.OnBrowse(added)
	if not (scan and scan.sent) then return false end
	-- a primeira página vem no evento sem lista; depois só interessam as listas novas
	if not added and scan.first then return true end
	scan.first = true
	local page = added or C_AuctionHouse.GetBrowseResults()
	P.Page(page, scan.seen)
	scan.count, scan.last = scan.count + #page, time()
	if C_AuctionHouse.HasFullBrowseResults() then
		Finish(true)
	else
		P.Query("scan", function() if scan then C_AuctionHouse.RequestMoreBrowseResults() end end)
		Changed()
	end
	return true
end

--- Prepara os preços e vigia as buscas feitas na tela do jogo, que tomam o lugar da nossa.
function P.Init(sorts)
	SORTS = sorts
	local function Foreign()
		if ours then return end
		if scan and scan.sent then Finish(false) end
		if P.onForeign then P.onForeign() end
	end
	hooksecurefunc(C_AuctionHouse, "SendBrowseQuery", Foreign)
	hooksecurefunc(C_AuctionHouse, "SearchForFavorites", Foreign)
	hooksecurefunc(C_AuctionHouse, "SearchForItemKeys", Foreign)
end

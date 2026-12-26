-- Exemplos de builds por spec e conteúdo: o link da página de consulta, os códigos que você colar e os de quem
-- você inspecionar no jogo, com data e patch.
-- Nada vem pronto nem é baixado. Criar põe um build novo na lista do jogo; os seus ficam como estão.
local _, ns = ...

local M = {}
ns.modules.talentcodes = M

M.MODES = { { "solo", "Solo Shuffle" }, { "2v2", "2v2" }, { "3v3", "3v3" }, { "rbg", "Rated Battleground" }, { "m+", "PvE (M+)" } }

M.LIMIT = 8 -- por spec e conteúdo: é o que cabe na página

-- specID -> endereço da spec no site
M.SPECS = {
	[250] = "death-knight/blood", [251] = "death-knight/frost", [252] = "death-knight/unholy",
	[577] = "demon-hunter/havoc", [581] = "demon-hunter/vengeance", [1480] = "demon-hunter/devourer",
	[102] = "druid/balance", [103] = "druid/feral", [104] = "druid/guardian", [105] = "druid/restoration",
	[1467] = "evoker/devastation", [1468] = "evoker/preservation", [1473] = "evoker/augmentation",
	[253] = "hunter/beast-mastery", [254] = "hunter/marksmanship", [255] = "hunter/survival",
	[62] = "mage/arcane", [63] = "mage/fire", [64] = "mage/frost",
	[268] = "monk/brewmaster", [269] = "monk/windwalker", [270] = "monk/mistweaver",
	[65] = "paladin/holy", [66] = "paladin/protection", [70] = "paladin/retribution",
	[256] = "priest/discipline", [257] = "priest/holy", [258] = "priest/shadow",
	[259] = "rogue/assassination", [260] = "rogue/outlaw", [261] = "rogue/subtlety",
	[262] = "shaman/elemental", [263] = "shaman/enhancement", [264] = "shaman/restoration",
	[265] = "warlock/affliction", [266] = "warlock/demonology", [267] = "warlock/destruction",
	[71] = "warrior/arms", [72] = "warrior/fury", [73] = "warrior/protection",
}

function M.Link(spec, mode)
	return ("https://murlok.io/%s/%s"):format(M.SPECS[spec], mode)
end

--- Specs para o seletor, com a classe na cor dela, em ordem alfabética.
function M.Specs()
	local list = {}
	for id in pairs(M.SPECS) do
		local _, name, _, _, _, file, class = GetSpecializationInfoByID(id)
		if name then
			local color = C_ClassColor.GetClassColor(file)
			local label = class .. ", " .. name
			list[#list + 1] = { id, color and color:WrapTextInColorCode(label) or label, label }
		end
	end
	table.sort(list, function(a, b) return a[3] < b[3] end)
	return list
end

-- Código -------------------------------------------------------------------------------------------

local HEADER = 8 + 16 + 128 -- versão, spec e marca da árvore

--- Abre um código e lê o começo. Devolve o leitor, a spec e a marca da árvore; ou nil e o motivo.
local function Open(code)
	if code == "" or #code % 4 == 1 or code:find("[^%w%+/=]") then return nil, ns.T("isso não parece um código de talentos.") end
	local stream = ExportUtil.MakeImportDataStream(code)
	if stream:GetNumberOfBits() < HEADER then return nil, ns.T("isso não parece um código de talentos.") end
	if stream:ExtractValue(8) ~= C_Traits.GetLoadoutSerializationVersion() then return nil, ns.T("o código é de uma versão antiga do jogo.") end
	local spec, hash = stream:ExtractValue(16), {}
	for i = 1, 16 do hash[i] = stream:ExtractValue(8) end
	return stream, spec, hash
end

--- A marca da árvore no código é a de hoje? Sites podem deixá-la zerada, e aí o jogo não confere.
local function SameTree(hash, tree)
	local now, blank = C_Traits.GetTreeHash(tree), true
	for i = 1, 16 do blank = blank and hash[i] == 0 end
	if blank then return true end
	for i = 1, 16 do
		if hash[i] ~= now[i] then return false end
	end
	return true
end

--- Lê a escolha de um nó, na ordem em que o jogo grava. nil se ele não foi pego.
local function ReadNode(stream)
	if stream:ExtractValue(1) ~= 1 then return end
	local pick = {}
	if stream:ExtractValue(1) ~= 1 then
		pick.granted = true
		return pick
	end
	if stream:ExtractValue(1) == 1 then pick.ranks = stream:ExtractValue(6) end
	if stream:ExtractValue(1) == 1 then pick.choice = stream:ExtractValue(2) + 1 end
	return pick
end

--- Transforma os nós do código na lista que o jogo pede para criar o build.
local function Entries(stream, config, tree)
	local list = {}
	local function Add(node, entry, granted, ranks)
		list[#list + 1] = { nodeID = node, selectionEntryID = entry, ranksGranted = granted and 1 or 0, ranksPurchased = ranks }
	end
	for _, id in ipairs(C_Traits.GetTreeNodes(tree)) do
		local pick = ReadNode(stream)
		local node = pick and C_Traits.GetNodeInfo(config, id)
		if node then
			local ranks = pick.granted and 0 or pick.ranks or node.maxRanks
			if node.type == Enum.TraitNodeType.Tiered then
				-- vários talentos em sequência no mesmo nó: os pontos enchem um de cada vez
				for i, entry in ipairs(node.entryIDs) do
					local info = C_Traits.GetEntryInfo(config, entry)
					local here = info and math.min(ranks, info.maxRanks) or 0
					local granted = pick.granted and i == 1
					if here > 0 or granted then Add(id, entry, granted, here) end
					ranks = ranks - here
				end
			else
				local entry = pick.choice and node.entryIDs[pick.choice] or node.activeEntry and node.activeEntry.entryID or node.entryIDs[1]
				if entry then Add(id, entry, pick.granted, ranks) end
			end
		end
	end
	return list
end

-- Guardados -----------------------------------------------------------------------------------------

--- Códigos guardados de uma spec e conteúdo. Nunca mostra os de outro conteúdo no lugar.
function M.List(spec, mode)
	local saved = ns.db.talentCodes[spec]
	return saved and saved[mode] or {}
end

--- Guarda um código. who e pvp vêm de uma inspeção: o nome e os talentos de PvP. Devolve true, ou nil e o motivo.
function M.Save(spec, mode, code, who, pvp)
	code = strtrim(code)
	local stream, found = Open(code)
	if not stream then return nil, found end
	if found ~= spec then return nil, ns.T("o código é de outra spec.") end
	local saved = ns.db.talentCodes[spec] or {}
	ns.db.talentCodes[spec] = saved
	saved[mode] = saved[mode] or {}
	for _, old in ipairs(saved[mode]) do
		if old.code == code then return nil, ns.T("esse código já está guardado aqui.") end
	end
	if #saved[mode] >= M.LIMIT then return nil, ns.T("já há 8 builds guardados aqui; apague um antes.") end
	table.insert(saved[mode], 1, { code = code, day = date("%d/%m/%Y"), patch = (GetBuildInfo()), who = who, pvp = pvp })
	return true
end

function M.Delete(spec, mode, index)
	table.remove(M.List(spec, mode), index)
end

--- Nomes dos talentos de PvP guardados com o build; vazio se não houver.
function M.Pvp(saved)
	local names = {}
	for _, id in ipairs(saved.pvp or {}) do names[#names + 1] = select(2, GetPvpTalentInfoByID(id)) end
	return table.concat(names, ", ")
end

-- Inspeção: o jogo entrega o build de quem você inspeciona, e nada sai do seu computador ------------------

local listener, asked

local function Ready(guid)
	local done = asked
	if not done then return end
	local now = UnitGUID("target")
	local function Secret(value) return issecretvalue and issecretvalue(value) end
	if not now or Secret(now) or Secret(guid) or guid ~= done.guid or now ~= done.guid then return end
	asked = nil
	listener:UnregisterAllEvents()
	local spec = C_SpecializationInfo.GetInspectSpecialization("target")
	local code = C_Traits.HasValidInspectData() and C_Traits.GenerateInspectImportString("target") or ""
	if not M.SPECS[spec] or code == "" then return ns.Print(ns.T("o jogo não entregou os talentos desse jogador.")) end
	local pvp = {}
	for i = 1, 3 do pvp[#pvp + 1] = C_SpecializationInfo.GetInspectSelectedPvpTalent("target", i) end
	local ok, reason = M.Save(spec, done.mode, code, UnitName("target"), pvp)
	if not ok then return ns.Print(reason) end
	ns.Print(ns.T("build de %s guardado."):format(UnitName("target")))
	done.finish(spec)
end

--- Guarda o build do alvo, que precisa estar perto e fora de combate. finish recebe a spec dele.
function M.FromTarget(mode, finish)
	if InCombatLockdown() or not UnitIsPlayer("target") or not CanInspect("target") then
		return ns.Print(ns.T("selecione um jogador da sua facção que esteja perto, fora de combate."))
	end
	if not listener then
		listener = CreateFrame("Frame")
		listener:SetScript("OnEvent", function(_, _, guid) Ready(guid) end)
	end
	local request = { guid = UnitGUID("target"), mode = mode, finish = finish }
	asked = request
	listener:RegisterEvent("INSPECT_READY")
	NotifyInspect("target")
	C_Timer.After(4, function()
		if asked ~= request then return end
		asked = nil
		listener:UnregisterAllEvents()
		ns.Print(ns.T("o jogo não entregou os talentos desse jogador."))
	end)
	return true
end

--- Cria o build no jogo, sem trocar os talentos de agora. Precisa ser chamado por um clique.
function M.Create(mode, saved)
	if not saved then return end
	if InCombatLockdown() then return ns.Print(ns.T("saia do combate para criar o build.")) end
	local stream, spec, hash = Open(saved.code)
	if not stream then return ns.Print(spec) end
	if spec ~= PlayerUtil.GetCurrentSpecID() then return ns.Print(ns.T("troque para a spec do código antes de criar o build.")) end
	if not C_ClassTalents.CanCreateNewConfig() then return ns.Print(ns.T("a lista de builds do jogo está cheia.")) end
	local config, tree = C_ClassTalents.GetActiveConfigID(), C_ClassTalents.GetTraitTreeForSpec(spec)
	if not config or not tree then return ns.Print(ns.T("o jogo recusou o código.")) end
	if not SameTree(hash, tree) then return ns.Print(ns.T("a árvore de talentos mudou depois deste código; pegue um novo.")) end
	local name = ("%s %s"):format(mode == "solo" and "Solo" or mode:upper(), saved.day:sub(1, 5))
	local ok, reason = C_ClassTalents.ImportLoadout(config, Entries(stream, config, tree), name, saved.code)
	if not ok then return ns.Print(reason and reason ~= "" and reason or ns.T("o jogo recusou o código.")) end
	ns.Print(ns.T("build criado: %s. Para usar, clique em Aplicar na aba Talentos."):format(name))
	local pvp = M.Pvp(saved)
	if pvp ~= "" then ns.Print(ns.T("talentos de PvP desse build, para pôr à mão: %s."):format(pvp)) end
	return true
end

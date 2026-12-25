-- Região de quem lidera ou se inscreve nos grupos: Brasil, América Latina, Oceania, EUA Central ou EUA Oeste.
-- O jogo só diz o reino. A lista de reinos das Américas veio da página pública "Americas region realm list by
-- datacenter" do warcraft.wiki.gg, lida em 24/12/2026. Reino fora dela, ou de outra região do mundo, aparece pelo nome.
local _, ns = ...

local M = {}
ns.modules.regions = M

-- chave, nome, sigla e cor
M.LIST = {
	{ "br", "Brasil", "BR", { 0.35, 0.85, 0.40 } },
	{ "la", "América Latina", "LA", { 1.00, 0.72, 0.25 } },
	{ "central", "EUA Central", "US-C", { 0.45, 0.72, 1.00 } },
	{ "west", "EUA Oeste", "US-W", { 0.72, 0.58, 1.00 } },
	{ "oce", "Oceania", "OCE", { 0.30, 0.88, 0.88 } },
}

local REALMS = {
	br = "Azralon, Gallywix, Goldrinn, Nemesis, Tol Barad",
	la = "Drakkari, Quel'Thalas, Ragnaros",
	oce = "Aman'Thul, Barthilas, Caelestrasz, Dath'Remar, Dreadmaul, Frostmourne, Gundrak, Jubei'Thos, Khaz'goroth, Nagrand, Saurfang, Thaurissan",
	west = [[Aegwynn, Akama, Antonidas, Anub'arak, Arathor, Azjol-Nerub, Blackrock, Blackwater Raiders, Bladefist, Bloodscalp, Bonechewer,
		Borean Tundra, Boulderfist, Bronzebeard, Cairne, Cenarion Circle, Cenarius, Chromaggus, Crushridge, Daggerspine, Darkspear, Darrowmere,
		Draenor, Dragonblight, Dragonmaw, Drak'Tharon, Drak'thul, Draka, Drenden, Dunemaul, Echo Isles, Eitrigg, Eldre'Thalas, Farstriders,
		Feathermoon, Fenris, Firetree, Frostmane, Frostwolf, Garithos, Garrosh, Gurubashi, Hakkar, Hydraxis, Hyjal, Khaz Modan, Kil'jaeden,
		Kilrogg, Korgath, Korialstrasz, Kul Tiras, Lightbringer, Maiev, Malorne, Misha, Mok'Nathal, Moon Guard, Mug'thol, Muradin, Nathrezim,
		Nazgrel, Ner'zhul, Nesingwary, Nordrassil, Perenolde, Proudmoore, Quel'dorei, Rexxar, Rivendare, Runetotem, Scarlet Crusade, Sen'jin,
		Shadow Council, Shadowsong, Shandris, Shu'halo, Silver Hand, Silvermoon, Sisters of Elune, Skywall, Smolderthorn, Spirestone, Stonemaul,
		Stormscale, Suramar, Terenas, Thorium Brotherhood, Tichondrius, Tortheldrin, Uldum, Uther, Vashj, Vek'nilash, Windrunner, Winterhoof,
		Wyrmrest Accord]],
	central = [[Aerie Peak, Agamaggan, Aggramar, Alexstrasza, Alleria, Altar of Storms, Alterac Mountains, Andorhal, Anetheron, Anvilmar,
		Archimonde, Area 52, Argent Dawn, Arthas, Arygos, Auchindoun, Azgalor, Azshara, Azuremyst, Baelgun, Balnazzar, Black Dragonflight,
		Blackhand, Blackwing Lair, Blade's Edge, Bleeding Hollow, Blood Furnace, Bloodhoof, Burning Blade, Burning Legion, Cho'gall, Coilfang,
		Dalaran, Dalvengyr, Dark Iron, Dawnbringer, Deathwing, Demon Soul, Dentarg, Destromath, Dethecus, Detheroc, Doomhammer, Durotan,
		Duskwood, Earthen Ring, Elune, Emerald Dream, Eonar, Eredar, Executus, Exodar, Fizzcrank, Galakrond, Garona, Ghostlands, Gilneas,
		Gnomeregan, Gorefiend, Gorgonnash, Greymane, Grizzly Hills, Gul'dan, Haomarush, Hellscream, Icecrown, Illidan, Jaedenar, Kael'thas,
		Kalecgos, Kargath, Kel'Thuzad, Khadgar, Kirin Tor, Laughing Skull, Lethon, Lightning's Blade, Lightninghoof, Llane, Lothar, Madoran,
		Maelstrom, Magtheridon, Mal'Ganis, Malfurion, Malygos, Mannoroth, Medivh, Moonrunner, Nazjatar, Norgannon, Onyxia, Ravencrest,
		Ravenholdt, Sargeras, Scilla, Sentinels, Shadowmoon, Shattered Halls, Shattered Hand, Skullcrusher, Spinebreaker, Staghelm,
		Steamwheedle Cartel, Stormrage, Stormreaver, Tanaris, Terokkar, The Forgotten Coast, The Scryers, The Underbog, The Venture Co, Thrall,
		Thunderhorn, Thunderlord, Trollbane, Turalyon, Twisting Nether, Uldaman, Undermine, Ursin, Velen, Warsong, Whisperwind, Wildhammer,
		Ysera, Ysondre, Zangarmarsh, Zul'jin, Zuluhed]],
}

local AMERICAS = 1 -- GetCurrentRegion()
local byRealm, byKey

--- Nome de reino sem espaço, hífen nem apóstrofo: o jogo escreve "TolBarad" depois do nome do personagem.
local function Plain(realm)
	return (realm:lower():gsub("[%s%-'’]", ""))
end

local function Build()
	byRealm, byKey = {}, {}
	for _, region in ipairs(M.LIST) do byKey[region[1]] = region end
	if GetCurrentRegion() ~= AMERICAS then return end -- na Europa há reinos com os mesmos nomes
	for key, names in pairs(REALMS) do
		for name in names:gmatch("[^,]+") do byRealm[Plain(strtrim(name))] = key end
	end
end

--- Região e reino de "Nome-Reino". Sem reino no nome, é o seu. nil se o jogo esconder o nome.
function M.Of(name)
	if name == nil or issecretvalue(name) or name == "" then return end
	if not byRealm then Build() end
	local realm = name:match("%-(.+)$") or GetRealmName()
	return byRealm[Plain(realm)], realm
end

--- Texto e cor para mostrar; short usa a sigla.
function M.Label(name, short)
	local key, realm = M.Of(name)
	if not realm then return end
	local region = key and byKey[key]
	if not region then return realm, { 0.65, 0.65, 0.65 } end
	local text = short and region[3] or ns.T(region[2])
	if not short and ns.db.regionRealm then text = realm .. ", " .. text end
	return text, region[4]
end

--- Diz se o líder é de uma das regiões marcadas no filtro. Sem marca, ou sem como saber, serve.
function M.Fits(name)
	if not next(ns.db.lfgRegions) or not M.Running() then return true end
	local key = M.Of(name)
	return key == nil or ns.db.lfgRegions[key] == true
end

function M.Running()
	return ns.Enabled("regions")
end

local tags = setmetatable({}, { __mode = "k" }) -- linha do jogo -> nosso texto

local function Tag(row, size)
	local tag = tags[row]
	if not tag then
		tag = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
		tag:SetWordWrap(false)
		ns.Font(tag, size)
		tags[row] = tag
	end
	return tag
end

local function Paint(tag, text, color)
	tag:SetShown(text ~= nil)
	if text then
		tag:SetText(text)
		tag:SetTextColor(color[1], color[2], color[3])
	end
end

--- Linha da busca: região no canto de baixo, sob os ícones de função.
local function Result(row)
	local id = row.resultID
	local info = id and C_LFGList.HasSearchResultInfo(id) and C_LFGList.GetSearchResultInfo(id)
	local tag = tags[row]
	if not tag then
		tag = Tag(row, 10)
		tag:SetPoint("BOTTOMRIGHT", -10, 3)
		tag:SetWidth(150)
		tag:SetJustifyH("RIGHT")
	end
	Paint(tag, M.Label(info and info.leaderName or nil))
end

--- Linha de quem se inscreveu no seu grupo: a sigla logo depois do nome.
local function Applicant(row, application, index)
	local tag = tags[row]
	if not tag then
		tag = Tag(row, 10)
		tag:SetPoint("LEFT", row.Name, "RIGHT", 4, 0)
	end
	Paint(tag, M.Label((C_LFGList.GetApplicantMemberInfo(application, index)), true))
end

--- Uma linha a mais na dica do jogo, que já traz o nome com o reino.
local function AddLine(tooltip, name)
	local key = M.Of(name)
	local region = key and byKey[key]
	if not region then return end
	tooltip:AddLine(ns.T("Região: %s"):format(ns.T(region[2])), region[4][1], region[4][2], region[4][3])
	tooltip:Show()
end

local function ResultTooltip(tooltip, id)
	local info = C_LFGList.HasSearchResultInfo(id) and C_LFGList.GetSearchResultInfo(id)
	if info then AddLine(tooltip, info.leaderName) end
end

local function ApplicantTooltip(row)
	local application = row:GetParent().applicantID
	if application and row.memberIdx and GameTooltip:IsOwned(row) then AddLine(GameTooltip, (C_LFGList.GetApplicantMemberInfo(application, row.memberIdx))) end
end

function M.Init()
	if not M.Running() then return end
	EventUtil.ContinueOnAddOnLoaded("Blizzard_GroupFinder", function()
		hooksecurefunc("LFGListSearchEntry_Update", Result)
		hooksecurefunc("LFGListApplicationViewer_UpdateApplicantMember", Applicant)
		hooksecurefunc("LFGListUtil_SetSearchEntryTooltip", ResultTooltip)
		hooksecurefunc("LFGListApplicantMember_OnEnter", ApplicantTooltip)
	end)
end

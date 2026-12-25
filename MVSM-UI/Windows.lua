-- Visual moderno em todas as janelas do jogo. Em vez de uma receita por tela, reconhece as peças que o jogo
-- repete em todas elas (moldura, botão, aba, caixa de texto, lista, barra de rolagem, caixa de marcar, item) e
-- veste cada uma. Só aparência: transparência, cor e texturas próprias; nada é movido, clicado ou substituído.
-- Leve: uma janela só é vestida quando abre; nada roda com as janelas fechadas nem em combate.
local _, ns = ...

local M = {}
ns.modules.windows = M
local style = ns.modules.style

-- grupo (chave da opção), nome na opção e janelas. O que não está aqui e abre como janela do jogo cai em "other".
M.GROUPS = {
	{ "character", "Personagem e equipamento", { "CharacterFrame", "InspectFrame", "DressUpFrame", "SideDressUpFrame", "GearManagerPopupFrame",
		"TokenFramePopup", "TokenDetailFrame", "CurrencyTransferMenu", "CurrencyTransferLog", "ItemSocketingFrame", "ItemUpgradeFrame",
		"ItemInteractionFrame", "ScrappingMachineFrame", "ObliterumForgeFrame", "AzeriteEssenceUI", "AzeriteRespecFrame", "AzeriteEmpoweredItemUI" } },
	{ "talents", "Talentos e magias", { "PlayerSpellsFrame", "HeroTalentsSelectionDialog", "ClassTalentLoadoutImportDialog",
		"ClassTalentLoadoutEditDialog", "ClassTalentLoadoutCreateDialog", "GenericTraitFrame", "ClassTrainerFrame", "ClickBindingFrame",
		"CooldownViewerSettings", "StableFrame", "DelvesCompanionConfigurationFrame", "DelvesCompanionAbilityListFrame" } },
	{ "professions", "Profissões", { "ProfessionsFrame", "ProfessionsBookFrame", "ProfessionsCustomerOrdersFrame", "InspectRecipeFrame",
		"ArchaeologyFrame", "ScribeFrame" } },
	{ "collections", "Coleções e transmog", { "CollectionsJournal", "TransmogFrame" } },
	{ "map", "Mapa e missões", { "WorldMapFrame", "QuestMapFrame", "QuestLogPopupDetailFrame", "QuestFrame", "FlightMapFrame", "TaxiFrame",
		"AdventureMapQuestChoiceDialog" } },
	{ "npc", "Conversa, vendedor e troca", { "GossipFrame", "MerchantFrame", "TradeFrame", "ItemTextFrame", "PetitionFrame",
		"GuildRegistrarFrame", "TabardFrame", "BlackMarketFrame", "PlayerChoiceFrame", "ChromieTimeFrame", "AlliedRacesFrame" } },
	{ "bank", "Bolsas e bancos", { "ContainerFrameCombinedBags", "BankFrame", "GuildBankFrame", "GuildBankPopupFrame", "StackSplitFrame" } },
	{ "mail", "Correio e leilões", { "MailFrame", "OpenMailFrame", "AuctionHouseFrame" } },
	{ "social", "Amigos e guilda", { "FriendsFrame", "SocialUIFrame", "AddFriendFrame", "FriendsFriendsFrame", "RaidInfoFrame", "CommunitiesFrame",
		"CommunitiesAvatarPickerDialog", "CommunitiesTicketManagerDialog", "CommunitiesSettingsDialog", "CommunitiesGuildNewsFiltersFrame",
		"CommunitiesGuildTextEditFrame", "CommunitiesGuildLogFrame", "GuildControlUI", "GuildInviteFrame", "ChannelFrame", "CreateChannelPopup",
		"RecruitAFriendRewardsFrame", "RecruitAFriendRecruitmentFrame", "ReportFrame", "BattleNetInviteFrame", "BNToastFrame" } },
	{ "group", "Grupo e PvP", { "PVEFrame", "LFGListInviteDialog", "LFGListApplicationDialog", "LFGDungeonReadyDialog", "LFGDungeonReadyStatus",
		"LFDRoleCheckPopup", "LFGInvitePopup", "PVPReadyDialog", "PVPRoleCheckPopup", "ReadyCheckFrame", "RolePollPopup", "PVPMatchScoreboard",
		"PVPMatchResults", "DelvesDifficultyPickerFrame", "ChallengesKeystoneFrame", "QuickJoinRoleSelectionFrame", "QueueStatusFrame" } },
	{ "journal", "Guias, conquistas e calendário", { "EncounterJournal", "AchievementFrame", "WeeklyRewardsFrame", "CalendarFrame",
		"CalendarViewHolidayFrame", "CalendarViewRaidFrame", "CalendarViewEventFrame", "CalendarCreateEventFrame", "CalendarMassInviteFrame",
		"CalendarEventPickerFrame", "CalendarTexturePickerFrame", "LegacySystemFrame", "ExpansionLandingPage", "GuideFrame",
		"HousingDashboardFrame", "HouseFinderFrame", "HousingModelPreviewFrame", "HousingBulletinBoardFrame", "HousingCornerstoneFrame" } },
	{ "settings", "Opções, macros e ajuda", { "SettingsPanel", "AddonList", "AddonDialog", "MacroFrame", "MacroPopupFrame", "HelpFrame",
		"ChatConfigFrame", "ColorPickerFrame", "TimeManagerFrame", "QuickKeybindFrame", "EditModeManagerFrame", "EditModeSystemSettingsDialog",
		"EditModeLayoutDialog", "EditModeImportLayoutDialog", "EditModeUnsavedChangesDialog" } },
	{ "loot", "Saque e recompensas", { "LootFrame", "GroupLootHistoryFrame", "GroupLootFrame1", "GroupLootFrame2", "GroupLootFrame3",
		"GroupLootFrame4", "BonusRollFrame", "DeathRecapFrame" } },
	{ "popup", "Janelas de aviso", { "StaticPopup1", "StaticPopup2", "StaticPopup3", "StaticPopup4", "BasicMessageDialog", "GhostFrame",
		"TicketStatusFrame" } },
	{ "menu", "Menus de opções e clique direito", {} },
	{ "tooltip", "Tooltips", {} },
	{ "bge", "Menu do MVSM BGE", {} },
	{ "other", "Todas as outras janelas", {} },
}

local group = {} -- janela -> grupo
for _, entry in ipairs(M.GROUPS) do
	for _, name in ipairs(entry[3]) do group[name] = entry[1] end
end
for i = 1, 13 do group["ContainerFrame" .. i] = "bank" end
-- arte solta que a Style.lua apaga e não começa pelo nome da janela
for _, name in ipairs({ "HonorFrame", "ConquestFrame", "PVPQueueFrame" }) do group[name] = "group" end

--- Diz se o visual da janela (ou de um grupo de opções) foi desligado. Aceita "Janela.Parte" e "JanelaParte".
function M.Off(name)
	local off = ns.db.windowsOff
	if not next(off) then return false end
	name = name:match("^[^.]+")
	if group[name] then return off[group[name]] or false end
	if name:find("^PVE") then return off.group or false end
	if name:find("^PaperDoll") or name:find("^Character") then return off.character or false end
	return off[name] or false
end

-- Arte ----------------------------------------------------------------------------------------------

-- pedaços de nome de atlas ou arquivo. Só moldura e fundo de enfeite: papel com texto escuro fica, senão não se lê
M.HIDE = { "ui%-frame%-", "ui%-background%-rock", "ui%-background%-marble", "uiframe", "questlog%-main%-background", "questlog%-frame",
	"questlog_line", "auctionhouse%-background", "auctionhouse%-nav%-button%-tertiary", "craftingorders%-categories", "professions%-background",
	"profession%-background", "professions%-qualitypane%-bg", "professions%-minimizedview", "character%-panel%-background", "common%-insideframe",
	"insetshadow", "filigree", "housing%-basic%-panel", "activities%-container", "activities%-background", "activities%-divider",
	"transmog%-tabs%-frame", "transmog%-outfit%-darkbg", "transfer%-panel%-background", "transfer%-log%-background", "groupfinder%-background$",
	"pvpqueue%-sidebar%-background", "pvpscoreboard%-background", "pvpscoreboard%-header", "bluemenu", "whoframe%-columntabs",
	"communities%-widebackground", "guildfinder%-card$", "macropopup", "ui%-stables%-footer", "ui%-stables%-subheader", "pet%-list%-bg",
	"ui%-mailframebg", "mailitemborder", "ui%-classtrainer%-horizontalbar", "ui%-lfg%-separator", "ui%-lfg%-bluebg",
	"ui%-guildbankframe%-slots", "guildvaultbg", "guildbankframe", "ui%-character%-scrollbar", "ui%-questitemnameframe", "questitemborder",
	"ui%-auctionitemnameframe", "ui%-merchant%-labelslots", "ui%-tradeframe", "woodframe", "blackmarketbackground", "options_innerframe",
	"evergreen%-weeklyrewards%-frame%-back", "evergreen%-weeklyrewards%-divider", "ui%-achievement%-borders", "ui%-achievement%-woodborder",
	"ui%-achievement%-metalborder", "ui%-achievement%-header", "ui%-achievement%-rightddlinset", "adventureguide%-pane", "mountequipment%-background",
	"ui%-goldborder", "ui%-dialogbox", "dialogbox%-header", "calendarframe_topandbottom", "calendarframe_sides" }
-- exceções: papel com texto escuro, ícones, realces e cores que informam alguma coisa
M.KEEP = { "choice", "bossportrait", "legionartifact", "jailerstower", "oribos", "dastardlyduos", "delves%-notification", "talebound",
	"progressbar", "enchanticon", "highlight", "newtab", "guildbankframe%-tab", "emblemborder", "dialogbox%-button", "goldbutton", "talents%-",
	"runecarving", "ui%-hud%-", "cyphersetupgrade", "loottoast", "toast%-", "reward%-green", "legacy%-tree", "qualitybar", "world%-quest", "selected" }
-- enfeite que ajuda a ler a tela: fica, mas sem o dourado
M.GRAY = { "redbutton", "minimal%-scrollbar", "common%-dropdown", "collapseexpand", "recipe%-header", "listexpand", "collapsibleheader",
	"questlog%-tab", "sidetab", "ui%-scrollbar", "arrow%-", "%-divider", "questlog%-icon%-shrink", "questlog%-icon%-expand" }
-- fundo de linha de lista: vira uma faixa clara e discreta
M.ROW = { "buttonbackground", "searchrowbg", "_search%-rowbg", "friends%-card", "auctionhouse%-rowstripe", "auctionhouse%-nav%-button$",
	"options_categoryheader", "ui%-achievement%-category%-background", "listitem%-bg", "looting_itemcard_bg", "communitiesfinder%-card",
	"pet%-list%-default", "guildframe", "trainertextures" }

local seen = setmetatable({}, { __mode = "k" }) -- o que já foi vestido; nunca um campo no quadro do jogo
local fonts

--- Nome do atlas ou arquivo de uma textura, em minúsculas e com as barras trocadas.
local function Art(texture)
	local name = texture:GetAtlas()
	if issecretvalue(name) then return end -- segredo não pode ser testado nem comparado
	if not name and texture.GetTextureFilePath then name = texture:GetTextureFilePath() end
	if issecretvalue(name) or type(name) ~= "string" then return end
	return name:lower():match("([^\\/]+)$")
end

local function Match(name, list)
	for _, pattern in ipairs(list) do
		if name:find(pattern) then return true end
	end
	return false
end

local kinds = {} -- cada nome de arte só é comparado com as listas uma vez

--- O que fazer com uma textura: "hide", "row", "gray" ou false.
function M.Kind(name)
	local kind = kinds[name]
	if kind == nil then
		kind = not Match(name, M.KEEP) and (Match(name, M.HIDE) and "hide" or Match(name, M.ROW) and "row" or Match(name, M.GRAY) and "gray") or false
		kinds[name] = kind
	end
	return kind
end

local function Paint(texture)
	if seen[texture] or texture:IsForbidden() then return end
	seen[texture] = true
	local name = Art(texture)
	local kind = name and M.Kind(name)
	if kind == "hide" then
		texture:SetAlpha(0)
	elseif kind == "row" then
		texture:SetColorTexture(1, 1, 1, 0.05)
	elseif kind == "gray" then
		texture:SetDesaturated(true)
	end
end

local function PaintAll(...)
	for i = 1, select("#", ...) do
		local region = select(i, ...)
		if region:GetObjectType() == "Texture" then Paint(region) end
	end
end

local function Hide(part)
	if type(part) == "table" and part.SetAlpha then part:SetAlpha(0) end
end

local function HideKeys(frame, ...)
	for i = 1, select("#", ...) do Hide(frame[(select(i, ...))]) end
end

--- Quadro que calcula o próprio tamanho pelos filhos: uma textura nossa ali entraria na conta e contaminaria o jogo.
local function IsLayout(frame)
	return frame.GetLayoutChildren ~= nil
end

-- Peças ---------------------------------------------------------------------------------------------

local CORNERS = { "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopEdge", "BottomEdge", "LeftEdge", "RightEdge", "Center" }
local THIN = { "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopBorder", "BottomBorder", "LeftBorder", "RightBorder", "Bg" }

--- Moldura de nove pedaços. Acima do conteúdo só desenha o contorno, para não tapar a janela.
local function NineSlice(frame)
	for _, key in ipairs(CORNERS) do Hide(frame[key]) end
	Hide(frame.Bg)
	if IsLayout(frame) then return end
	local parent = frame:GetParent()
	local over = parent and frame:GetFrameLevel() > parent:GetFrameLevel() + 1
	style.Box(frame, 2, -2, -2, 2, 0.06, 0.06, 0.065, over and 0 or ns.db.modernAlpha / 100)
end

local FONTS = { GameFontNormal = "GameFontHighlight", GameFontNormalSmall = "GameFontHighlightSmall", GameFontNormalLarge = "GameFontHighlightLarge" }

--- Botão vermelho ou cinza do jogo, em qualquer tamanho.
local function Button(button)
	HideKeys(button, "Left", "Middle", "Right", "Center")
	Hide(button:GetHighlightTexture())
	style.Box(button, 0, 0, 0, 0)
	style.Hover(button, 1, -1, -1, 1)
	if not fonts then
		fonts = {}
		for from, to in pairs(FONTS) do
			if _G[from] and _G[to] then fonts[_G[from]] = _G[to] end
		end
	end
	local font = button:GetNormalFontObject()
	if font and fonts[font] then button:SetNormalFontObject(fonts[font]) end
end

--- Aba: o próprio jogo mostra e esconde as peças "Active"; a do meio vira o traço da aba escolhida.
local function Tab(tab)
	HideKeys(tab, "Left", "Middle", "Right", "LeftActive", "RightActive", "LeftHighlight", "MiddleHighlight", "RightHighlight")
	style.Box(tab, 2, -2, -2, 2)
	style.Hover(tab, 3, -3, -3, 3)
	local c = style.Accent()
	local mark = tab.MiddleActive
	mark:SetColorTexture(c.r, c.g, c.b, 1)
	mark:ClearAllPoints()
	mark:SetPoint("BOTTOMLEFT", 3, 3)
	mark:SetPoint("BOTTOMRIGHT", -3, 3)
	mark:SetHeight(2)
end

--- Caixa de marcar: quadrado escuro, cheio na cor de destaque quando ligada.
local function Check(box)
	for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture" }) do Hide(box[get](box)) end
	local inset = math.max(1, math.floor(math.min(box:GetSize()) * 0.2))
	style.Box(box, inset, -inset, -inset, inset)
	style.Hover(box, inset, -inset, -inset, inset)
	local c = style.Accent()
	for i, mark in ipairs({ box:GetCheckedTexture() or false, box.GetDisabledCheckedTexture and box:GetDisabledCheckedTexture() or false }) do
		if mark then
			local shade = i == 1 and 1 or 0.4
			mark:SetColorTexture(c.r * shade, c.g * shade, c.b * shade, 1)
			mark:ClearAllPoints()
			mark:SetPoint("TOPLEFT", inset + 2, -inset - 2)
			mark:SetPoint("BOTTOMRIGHT", -inset - 2, inset + 2)
		end
	end
end

--- Barra de rolagem: trilho fino e puxador na cor de destaque.
local function ScrollBar(bar)
	Hide(bar.Backplate)
	Hide(bar.Background)
	HideKeys(bar.Track, "Begin", "Middle", "End")
	local thumb = bar.Track.Thumb or bar.Thumb
	if not thumb then return end
	HideKeys(thumb, "Begin", "Middle", "End")
	local c = style.Accent()
	local fill = thumb:CreateTexture(nil, "ARTWORK")
	fill:SetPoint("TOP")
	fill:SetPoint("BOTTOM")
	fill:SetWidth(5)
	fill:SetColorTexture(c.r, c.g, c.b, 0.8)
end

M.ScrollBar = ScrollBar

local function OldScrollBar(bar)
	Hide(bar.ScrollUpButton)
	Hide(bar.ScrollDownButton)
	local c = style.Accent()
	bar.ThumbTexture:SetColorTexture(c.r, c.g, c.b, 0.8)
	bar.ThumbTexture:SetSize(6, 32)
end

--- Botão de item: ícone sem a borda arredondada; a cor de raridade continua sendo a do jogo.
local function Item(button, icon)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	Hide(button.GetNormalTexture and button:GetNormalTexture())
	style.Box(button, 0, 0, 0, 0) -- o espaço vazio continua visível
end

local INPUT = { "TopLeftTex", "TopRightTex", "TopTex", "BottomLeftTex", "BottomRightTex", "BottomTex", "LeftTex", "RightTex", "MiddleTex" }

local function IsTexture(part)
	return type(part) == "table" and part.GetObjectType and part:GetObjectType() == "Texture"
end

local function IsNineSlice(frame)
	return IsTexture(frame.TopLeftCorner) and IsTexture(frame.TopEdge)
end

local function IsCheck(button)
	local normal = button:GetNormalTexture()
	local name = normal and Art(normal)
	return name and (name:find("checkbox") or name:find("check%-box") or name:find("ticksquare")) and true or false
end

--- Janela com título: some a moldura inteira e entra o fundo liso.
local function IsWindow(frame)
	return type(frame.NineSlice) == "table" and (frame.TitleContainer or frame.TitleText or frame.PortraitContainer or frame.ClosePanelButton) and true or false
end

--- Reconhece um quadro e o veste. Devolve false para o que não se deve percorrer por dentro.
local function Dress(frame, kind)
	if kind == "Button" or kind == "DropdownButton" or kind == "CheckButton" or kind == "ItemButton" then
		local icon = frame.icon or frame.Icon
		if frame.IconBorder and IsTexture(icon) then
			Item(frame, icon)
		elseif IsTexture(frame.LeftActive) and IsTexture(frame.MiddleActive) then
			Tab(frame)
		elseif kind == "CheckButton" then
			if IsCheck(frame) then Check(frame) end
		elseif kind == "DropdownButton" and IsTexture(frame.Background) then
			ns.Flat(frame, "dropdown")
			if IsTexture(frame.Arrow) then frame.Arrow:SetDesaturated(true) end
		elseif IsTexture(frame.Left) and IsTexture(frame.Right) and (IsTexture(frame.Middle) or IsTexture(frame.Center)) then
			Button(frame)
		else
			local normal = frame:GetNormalTexture()
			local name = normal and Art(normal)
			if name and (name:find("redbutton%-exit") or name:find("ui%-panel%-minimizebutton")) then
				ns.Flat(frame, "close")
			elseif name and (name:find("dialogbox%-button%-") or name:find("ui%-panel%-button%-")) then
				for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture" }) do Hide(frame[get](frame)) end
				Button(frame) -- janelas de aviso: uma textura só por estado
			end
		end
	elseif kind == "EditBox" then
		if IsTexture(frame.Left) and IsTexture(frame.Right) then ns.Flat(frame, "input") end
	elseif frame.Track and (frame.Track.Thumb or frame.Thumb) then
		ScrollBar(frame)
	elseif kind == "Slider" and frame.ScrollUpButton and IsTexture(frame.ThumbTexture) then
		OldScrollBar(frame)
	elseif kind == "ScrollFrame" and IsTexture(frame.TopLeftTex) then
		HideKeys(frame, unpack(INPUT))
		style.Box(frame, -4, 4, 4, -4)
	elseif IsWindow(frame) then
		if IsLayout(frame) then return true end -- a NineSlice dela, logo abaixo, recebe o fundo
		-- no mapa a moldura fica por cima do conteúdo: ali só o contorno, e o fundo vai na janela de baixo
		local parent = frame:GetParent()
		local over = parent and parent ~= UIParent and frame:GetFrameStrata() ~= parent:GetFrameStrata() or false
		style.Theme(frame, over)
		if over and not IsLayout(parent) then style.Box(parent, 0, 0, 0, 0, 0.06, 0.06, 0.065, ns.db.modernAlpha / 100) end
		seen[frame.NineSlice] = true
		local c, title = style.Accent(), frame.TitleText or frame.TitleContainer and frame.TitleContainer.TitleText
		if title and title.SetTextColor then title:SetTextColor(c.r, c.g, c.b) end
	elseif IsNineSlice(frame) then
		NineSlice(frame)
	elseif IsTexture(frame.TopLeftCorner) and IsTexture(frame.TopBorder) then
		HideKeys(frame, unpack(THIN))
		if not IsLayout(frame) then style.Box(frame, 0, 0, 0, 0, 0.06, 0.06, 0.065, ns.db.modernAlpha / 100) end
	elseif IsTexture(frame.LeftBG) and IsTexture(frame.CenterBG) then
		HideKeys(frame, "LeftBG", "CenterBG", "RightBG") -- título dos diálogos
	elseif frame.Top and frame.Bottom and kind == "Frame" and IsTexture(frame.Bottom) and (Art(frame.Bottom) or ""):find("ui%-dialogbox") then
		HideKeys(frame, "Top", "Bottom") -- fundo das janelas de aviso
		style.Box(frame, 4, -4, -4, 4, 0.06, 0.06, 0.065, ns.db.modernAlpha / 100)
	end
	return true
end

-- Percurso ------------------------------------------------------------------------------------------

-- por dentro destes não há peça de janela, só cena, mapa ou recarga
local SKIP = { Cooldown = true, ModelScene = true, PlayerModel = true, DressUpModel = true, CinematicModel = true, TabardModel = true,
	GameTooltip = true, Minimap = true, Browser = true, MovieFrame = true, FogOfWarFrame = true, ScrollingMessageFrame = true, SimpleHTML = true }

local Walk

local function WalkAll(...)
	for i = 1, select("#", ...) do Walk((select(i, ...))) end
end

--- Uma lista reaproveita e cria linhas ao rolar: veste só as que ainda não viu.
local function Rows(box)
	if InCombatLockdown() or not box:IsVisible() or not box:GetView() then return end
	box:ForEachFrame(function(row)
		if not seen[row] then Walk(row) end
	end)
end

--- Veste o quadro e tudo que está dentro dele; o que já foi vestido só é percorrido atrás de peça nova.
function Walk(frame)
	if frame:IsForbidden() then return end
	local kind = frame:GetObjectType()
	-- peça de menu dividida entre vários addons (AceGUI): vestida aqui, mudaria o menu dos outros
	if type(frame.obj) == "table" and frame.obj.frame == frame then return end
	if SKIP[kind] or kind == "ScrollFrame" and frame.GetCanvasScale or style.done[frame] then return end -- mapa, cena ou componente do próprio addon
	if not seen[frame] then
		seen[frame] = true
		-- uma peça fora do padrão não pode parar a janela inteira
		if not xpcall(Dress, geterrorhandler(), frame, kind) then return end
		PaintAll(frame:GetRegions())
		if frame.ForEachFrame and frame.GetView and frame.Update then hooksecurefunc(frame, "Update", Rows) end
	end
	WalkAll(frame:GetChildren())
end

local open = {} -- janelas vestidas e abertas
local clicks = CreateFrame("Frame")
local waiting

--- Percorre de novo as janelas abertas: abas criam peças ao serem clicadas.
local function Again()
	waiting = nil
	for frame in pairs(open) do
		if not frame:IsVisible() then
			open[frame] = nil
		elseif not InCombatLockdown() then
			Walk(frame)
		end
	end
	if not next(open) then clicks:UnregisterAllEvents() end
end

local function Later()
	if waiting then return end
	waiting = true
	C_Timer.After(0.1, Again)
end

--- Veste uma janela ao abrir.
function M.Open(frame)
	if frame:IsForbidden() then return end
	if not InCombatLockdown() then Walk(frame) end -- em combate fica para o fim dele
	open[frame] = true
	clicks:RegisterEvent("GLOBAL_MOUSE_UP")
	clicks:RegisterEvent("PLAYER_REGEN_ENABLED")
	Later() -- o conteúdo de algumas chega um instante depois
end

local hooked = {}

local function Hook(name)
	local frame = _G[name]
	if hooked[name] or type(frame) ~= "table" or not frame.HookScript or frame:IsForbidden() then return end
	hooked[name] = true
	if M.Off(name) then return end
	frame:HookScript("OnShow", M.Open)
	if frame:IsVisible() then M.Open(frame) end
end

--- Procura as janelas da lista que já existem; as outras chegam com o addon delas.
local function Find()
	for name in pairs(group) do Hook(name) end
end

-- Tooltips e menus ----------------------------------------------------------------------------------

local tips = setmetatable({}, { __mode = "k" })

--- Fundo liso no tooltip. Embutido em outra janela, o jogo não desenha fundo, e nós também não.
local function Tooltip(tip, _, embedded)
	if type(tip) ~= "table" or tip:IsForbidden() or not tip.NineSlice then return end
	local shown = not (embedded or tip.IsEmbedded)
	if not tips[tip] then
		if not shown then return end
		tips[tip] = style.Box(tip, 0, 0, 0, 0, 0.06, 0.06, 0.065, math.max(0.9, ns.db.modernAlpha / 100))
	end
	tip.NineSlice:SetAlpha(0)
	for _, part in ipairs(tips[tip]) do part:SetShown(shown) end
end

local MENU = { ["common-dropdown-bg"] = true, ["common-dropdown-c-bg"] = true }

--- Fundo dos menus. Só troca a cor da textura que o jogo já pôs: criar algo aqui contaminaria o clique do menu.
local function Menu(menu)
	for _, region in ipairs({ menu:GetRegions() }) do
		if region:GetObjectType() == "Texture" and MENU[region:GetAtlas() or ""] then
			region:SetColorTexture(0.06, 0.06, 0.065, 0.97)
		end
	end
end

--- Texto claro sobre fundo escuro nas missões: é uma opção do próprio jogo. Guarda e devolve a sua escolha.
function M.QuestText()
	local db, on = ns.db, M.Running() and not ns.db.windowsOff.map and ns.db.windowsQuest
	if C_CVar.GetCVar("questTextContrast") == nil then return end
	if on and db.questTextBefore == nil then
		db.questTextBefore = C_CVar.GetCVar("questTextContrast")
		C_CVar.SetCVar("questTextContrast", "4")
	elseif not on and db.questTextBefore ~= nil then
		C_CVar.SetCVar("questTextContrast", db.questTextBefore)
		db.questTextBefore = nil
	end
end

--- Liga ou desliga o visual de um grupo de janelas (vale depois de recarregar).
function M.Set(key, on)
	ns.db.windowsOff[key] = not on or nil
	M.QuestText()
end

-- addons que vestem as mesmas janelas: dois visuais um por cima do outro
M.RIVALS = { "ElvUI", "Aurora", "GW2_UI", "NDui" }

function M.Running()
	if not ns.Enabled("modern") or not ns.db.modernWindows then return false end
	for _, name in ipairs(M.RIVALS) do
		if C_AddOns.IsAddOnLoaded(name) then return false, name end
	end
	return true
end

function M.Init()
	M.QuestText()
	if not M.Running() then return end
	local off = ns.db.windowsOff
	Find()
	local loader = CreateFrame("Frame")
	loader:RegisterEvent("ADDON_LOADED")
	loader:SetScript("OnEvent", Find)
	clicks:SetScript("OnEvent", Later)
	if not off.other then
		hooksecurefunc("ShowUIPanel", function(frame)
			if type(frame) ~= "table" or frame:IsForbidden() or open[frame] or frame == GameMenuFrame or not frame:IsShown() then return end
			local name = frame:GetName()
			if not name or not hooked[name] then M.Open(frame) end
		end)
	end
	if not off.tooltip then
		if SharedTooltip_SetBackdropStyle then hooksecurefunc("SharedTooltip_SetBackdropStyle", Tooltip) end
		for _, name in ipairs({ "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "ItemRefShoppingTooltip1",
			"ItemRefShoppingTooltip2", "EmbeddedItemTooltip", "SettingsTooltip" }) do
			if _G[name] then Tooltip(_G[name]) end
		end
	end
	if not off.menu then
		for _, mixin in ipairs({ MenuStyle1Mixin or false, MenuStyle2Mixin or false }) do
			if mixin then hooksecurefunc(mixin, "Generate", Menu) end
		end
	end
end

local _, ns = ...

ns.modules = {}

--- Dica própria do addon. Escrever no GameTooltip do jogo o deixa contaminado, e a vida do próximo alvo, que é valor
--- secreto em combate, vira erro na barrinha dele.
ns.Tip = CreateFrame("GameTooltip", "MVSMPVPTooltip", UIParent, "GameTooltipTemplate")

local press

--- Clique que abre uma tela do jogo por um botão do próprio jogo. Chamar ToggleCharacter e parecidas direto do addon
--- contamina o retrato do jogador e gera erro em combate. Um botão seguro só fica por cima enquanto o mouse está ali.
function ns.Press(button, target, enter, leave)
	button:HookScript("OnEnter", function()
		if InCombatLockdown() or not _G[target] then return end
		if not press then
			press = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
			press:RegisterForClicks("LeftButtonUp")
			press:SetAttribute("useOnKeyDown", false)
			press:SetAttribute("type", "click")
			press:SetScript("OnEnter", function() if press.enter then press.enter(press.over) end end)
			press:SetScript("OnLeave", function()
				if press.leave then press.leave(press.over) end
				if not InCombatLockdown() then press:Hide() end
			end)
			-- em combate um botão seguro preso ao nosso travaria o nosso também
			press:SetScript("OnEvent", function()
				press:Hide()
				press:ClearAllPoints()
			end)
			press:RegisterEvent("PLAYER_REGEN_DISABLED")
		end
		press.over, press.enter, press.leave = button, enter, leave
		press:SetAttribute("clickbutton", _G[target])
		press:SetFrameStrata(button:GetFrameStrata())
		press:SetFrameLevel(button:GetFrameLevel() + 5)
		press:ClearAllPoints()
		press:SetAllPoints(button)
		press:Show()
	end)
end

local DEFAULTS = { voice = true, voiceOffensive = true, voiceDefensive = true, healer = true, frames = true, tab = true, log = true, chars = {}, seen = {},
	frameStyle = "none", frameWidth = 220, frameHeight = 46, frameGap = 4,
	showIcon = true, showTrinket = true, showCast = true, lifeColor = "game",
	healthColor = { 0.2, 0.7, 0.2 }, castColor = { 1, 0.7, 0 }, backOpacity = 85, fontSize = 12,
	textTopLeft = "name", textBottomLeft = "spec", textRight = "percent", textCenter = "none",
	plates = true, plateText = "percent",
	plateFontSize = 10, plateArenaNumber = true, plateTargetMark = true, plateFocusMark = true, cvarBackup = {},
	way = true, wayArrow = true, wayCoords = false, waypoints = {},
	pulse = true, pulseSize = 64, pulseTime = 8, pulseOpacity = 100, pulseX = 0, pulseY = 60, pulseName = true, pulseIgnore = "",
	chat = true, chats = {}, friends = true, collapsed = {}, friendsOnline = false, friendsSort = "name",
	gameframes = true, gfPortrait = "game", gfCastTimer = false,
	gfScalePlayer = 100, gfScaleTarget = 100, gfScaleFocus = 100, gfHidePvp = false, gfHideLevel = false, gfHideName = false,
	gfHideLeader = false, gfHideGroup = false, gfHideRole = false, gfHideGlow = false, gfHideHits = false, gfHideReputation = false,
	gfTrackerArena = false, gfTooltipCombat = false, gfAbsorb = false, gfCombatIcon = false,
	gfNoPortrait = false, gfHealer = false, gfRacial = false, gfCastIcon = false, gfPartyCast = false, castX = -330, castY = -130, gfBigHealth = false, gfBigHealthPlayer = false, plateHealer = true, plateNoRealm = true, plateAuraWatch = "", plateAuraHide = "",
	mtOn = false, mtWidth = 150, mtHealth = 26, mtPower = 10, mtStyle = "modern", mtColor = "class", mtTint = { 0.1, 0.7, 0.3 }, mtPortrait = true,
	mtText = "both", mtFont = 14, mtName = true, mtPowerText = true, mfShared = false,
	moOn = false, moWidth = 150, moHealth = 26, moPower = 10, moStyle = "modern", moColor = "class", moTint = { 0.1, 0.7, 0.3 }, moPortrait = true,
	moText = "both", moFont = 14, moName = true, moPowerText = true,
	cfPartyWidth = 72, cfPartyHeight = 36, cfPartyStyle = "none", cfRaidWidth = 72, cfRaidHeight = 36, cfRaidStyle = "none",
	myframe = false, mfWidth = 150, mfHealth = 26, mfPower = 10, mfStyle = "modern", mfColor = "class", mfTint = { 0.1, 0.7, 0.3 }, mfPortrait = true,
	mfText = "both", mfPowerText = true, mfName = true, mfCombat = true, mfFont = 14,
	infobar = true, infoBottom = false, infoCenter = false, infoHidden = {}, tokenPrice = {},
	bugs = true, bugLog = {}, bugSound = true, bugChat = true, bugPopup = false, bugSession = 0,
	frameFont = 0, frameEdge = "thin", frameShadow = true, frameShade = 25, frameTextSet = false,
	theme = "mvsm", comicPop = true, style = true, styleFont = 0, styleTexture = 0, styleDark = 0, styleAccent = "class", styleColor = { 0.1, 0.8, 0.6 },
	combattext = true, ctFont = 0, addonlist = true, addonHideDeps = false, dr = true, drPlates = true, drTarget = false, drFocus = false, drSelf = false, drTrinket = true, drSize = 26, drGap = 4,
	drAnchor = "top", drVertical = false, drTimer = true, drStage = true, drTargetX = -240, drTargetY = -60, drFocusX = -240,
	drFocusY = 0, drSelfX = 0, drSelfY = -150,
	modern = true, modernWindows = true, modernMicro = true, modernMenu = true, modernAlpha = 94, windowArt = "bars", windowArtAlpha = 22, windowBorder = "none", portraitBorder = "none", mapBorder = "none", borderColor = "own", hudBorder = "none", borderChat = true, borderBars = true, borderMicro = true, borderBags = true,
	wardrobe = true, wardrobeTab = true, wardrobeFilters = {}, wardrobeKind = "all", wardrobeOwned = "all", wardrobeList = {}, wardrobeSort = "new",
	collections = true, toyFavorites = true,
	character = true, statPanel = false, statHidden = {}, statDecimals = 2, statRating = true, statRelevant = true,
	statClassColor = true, itemGlow = true, slotLevel = true, slotDurability = true, slotBar = true, slotRepair = false,
	debuffs = true, debuffSelf = true, debuffParty = false, debuffArena = true, debuffDefensive = true, debuffSize = 64, debuffY = 60,
	healerX = 0, debuffX = 0,
	kicks = true, allytrinket = true, kicksX = 0, kicksY = -110, trinketsX = -300, trinketsY = -40,
	burst = true, burstSound = true, burstSize = 40, burstCount = 3, burstX = 0, burstY = 215, burstOrder = {}, burstOff = {},
	auction = true, auctionTooltip = true, auctionSkin = true, auctionLists = {}, auctionListIndex = 1, auctionHistory = {}, auctionDuration = 2, auctionCraft = true, auctionAutoScan = false,
	auctionScan = {}, prices = {}, auctionDays = {}, auctionPosts = {}, auctionBatch = {},
	upgrade = true, upAlert = true, upTooltip = true, upBags = true, upMode = "pvp", upWeights = {}, upX = 0, upY = -230,
	bags = true, bagTooltip = true, bagWindow = true, inventory = {}, warband = {},
	era = true, eraTooltip = true, eraProfessions = true, eraTag = false, eraKey = "none", eraUses = {}, eraBuild = {},
	guide = true, guideAuto = true, guideOpen = true, guideStory = true, guideTab = "level", guideX = -420, guideY = -60,
	worldquests = true, wqMap = true, wqKinds = {}, wqSort = "time", wqRoute = {}, wqX = 420, wqY = 120,
	dialogue = true, dialogueKeys = true, dialogueKey = "space", dialogueSize = 16, dialogueRewards = true,
	delves = true, delvesKey = true, delvesMap = false, delvesX = 420, delvesY = -120,
	keytimer = true, keyDock = true, keySlot = true, keyX = 420, keyY = 100, keyBest = {},
	windowsOff = {}, windowsQuest = true,
	travel = true, travelTab = "home", reputation = true, repTab = "factions", repAll = false, repDone = false,
	move = true, moveSave = true, moveShift = false, moveSpots = {}, windowSpots = {}, windowLocks = {},
	bars = true, barSkin = true, barAlpha = 1, barModes = {}, barCombat = true, hideHotkeys = false, hideNames = false,
	minimap = true, minimapAngle = 200, bag = true, bagRow = 6, tabAlways = false, scale = 1,
	conv = true, convJunk = true, convRepair = true, convGuild = false, convLoot = true, convQuest = false, convDuel = false, convRelease = false,
	queue = true, queueTime = true, queueSound = true, queueX = 0, queueY = 330,
	arenatime = true, arenaRemaining = true, arenaSight = true, arenatimeX = 0, arenatimeY = 290,
	talents = true, talentRemind = true, builds = {}, talentCodes = {}, talentMode = "solo",
	meter = true, meterFlat = true,
	chatbox = true, chatUrl = true, chatCopy = true, chatClean = true, chatNoFade = false, chatLong = true, chatTop = false, chatShort = false, chatFont = 0,
	lfg = true, regions = true, regionRealm = false, lfgRegions = {}, lfgRating = 0, lfgScore = 0, lfgAge = 0, lfgRole = false, lfgHealer = false, lfgTank = false, lfgClass = false, lfgHide = false,
	party = true, partyPlace = "game",
	healStyle = "none", healframes = true, healWidth = 150, healHeight = 52, healGap = 4, healSide = false, healIcon = 18, healText = "percent", healFade = 40,
	healHots = true, healDispel = true, healHideGame = true, healAnySpec = false, healX = -330, healFrameY = 80,
	plateTotems = true, plateClassIcon = true, platePointer = false, platePartyIcon = false, plateCast = true, plateCastColor = { 1, 0.6, 0.1 },
	plateFocusColor = false, plateFocusTint = { 0.6, 0.3, 0.9 }, plateIconSize = 22, plateMinor = 60,
	gold = true, goldMap = true, goldMini = true, goldItems = false, goldNodes = {}, goldLog = {}, goldX = -420, goldY = 180,
	graphics = true, gfxPlaces = {},
	weekly = true, weeklyX = 0, weeklyY = 60,
	goldbank = true, goldTargets = {}, goldTargetAll = false, goldbankMode = "both",
	barsets = true, barSets = {}, barUndo = {}, barSetKeys = true, barSetMacros = true, barSetBars = true, barSetUi = true, barSetGame = true, barSetAuto = true,
	kills = true, killPop = true, killSound = true, killFast = false,
	
	cooldownNumbers = {}, barcolor = true, barColorRange = { 0.9, 0.2, 0.15 }, barColorPower = { 0.3, 0.45, 1 },
	resource = true, resStarted = false, resSize = 100, resWidth = 100, resHeight = 15, resHealth = true, resText = true, resCombat = false, resPlayer = true, resClass = true, resAsked = false,
	ring = true, ringWhere = "combat", ringSize = 56, ringBase = true, ringGcd = true, ringCast = true,
	matches = true, matchLog = {}, matchTab = "summary", matchBracket = "shuffle", matchScope = "spec",
	healerCC = true, healerMana = true, healerManaAt = 30, trinketglow = true, trinketGlowCombat = true, healerText = "", healerSize = 24, healerY = 140, healerColor = 1 }
-- Idioma do primeiro uso segue o do cliente.
DEFAULTS.lang = GetLocale() == "ptBR" and "pt" or "en"
DEFAULTS.voiceLang = DEFAULTS.lang
ns.DEFAULTS = DEFAULTS
-- Original que faz a mesma coisa: com ele carregado, o módulo daqui fica desligado.
local ORIGINAL = { auction = "Auctionator", healer = "MiniHealerRange", trinketglow = "MiniTrinketGlow", frames = "sArena_Reloaded", tab = "PVPTabTarget", bars = "Bartender4", bag = "MBB", plates = "BetterBlizzPlates", way = "TomTom", pulse = "Doom_CooldownPulse", chat = "WhisperMessenger", friends = "FriendGroups", debuffs = "BigDebuffs", bags = "Bagnon", character = "DejaCharacterStats", gameframes = "BetterBlizzFrames", infobar = "Titan", bugs = "!BugGrabber", style = "EllesmereUI", combattext = "FontMagic", addonlist = "BetterBlizzAddons", wardrobe = "BetterWardrobe", modern = "W2UI", dr = "ArenaDRNameplates",
	guide = "ZygorGuidesViewer", worldquests = "WorldQuestTracker", dialogue = "DialogueUI", upgrade = "Pawn", delves = "DelveCompanion", keytimer = "WarpDeplete", healframes = "DandersFrames", move = "BlizzMove", collections = "MountJournalEnhanced", era = "ItemEra",
	conv = "Leatrix_Plus", queue = "BetterBlizzQueue", arenatime = "Capping", talents = "TalentLoadoutEx", meter = "BetterDamageMeter",
	chatbox = "Chattynator", lfg = "PremadeGroupsFilter", regions = "PremadeRegions", party = "FrameSort", gold = "MoneyLooter",
	graphics = "PeaversPerformance", weekly = "WarbandNexus", goldbank = "WarbandNexus", travel = "TeleportMenu",
	barcolor = "tullaRange", resource = "SenseiClassResourceBar", ring = "UltimateMouseCursor", matches = "ArenaAnalytics" }

--- Escreve uma linha no chat com o prefixo do addon.
function ns.Print(msg)
	local style = ns.db and ns.modules and ns.modules.style
	local c = style and style.Accent() or { r = 0.9, g = 0.23, b = 0.23 }
	print(("|cff%02x%02x%02xMVSM UI|r: %s"):format(c.r * 255, c.g * 255, c.b * 255, msg))
end

--- Nome do addon original que está segurando o módulo, se houver.
function ns.Blocked(name)
	local original = ORIGINAL[name]
	return original and C_AddOns.IsAddOnLoaded(original) and original or nil
end

--- Nome de uma unidade. O jogo devolve o reino à parte, e ele fica de fora.
function ns.Name(unit)
	return (UnitName(unit))
end

--- Diz se o módulo deve rodar: ligado pelo usuário e sem o addon original carregado.
function ns.Enabled(name)
	local original = ORIGINAL[name]
	return ns.db[name] and not (original and C_AddOns.IsAddOnLoaded(original))
end

--- Liga o combat log dentro da arena e desliga ao sair (só o que o próprio addon ligou).
local startedLog
local function UpdateCombatLog()
	local _, instanceType = IsInInstance()
	if instanceType == "arena" and ns.db.log then
		C_CVar.SetCVar("advancedCombatLogging", "1")
		if not LoggingCombat() then
			LoggingCombat(true)
			startedLog = true
			ns.Print(ns.T("combat log ligado."))
		end
	elseif startedLog then
		LoggingCombat(false)
		startedLog = false
	end
end

--- Diz no chat se o combat log está gravando.
function ns.LogStatus()
	ns.Print(ns.T(LoggingCombat() and "Combat log: gravando agora." or "Combat log: parado agora (liga ao entrar na arena)."))
	ns.Print(ns.T(C_CVar.GetCVar("advancedCombatLogging") == "1" and "Log avançado: ligado." or "Log avançado: desligado."))
end

--- Trata o comando /mvsm.
local function Command(input)
	local cmd = strtrim(input or ""):lower()
	local way = strtrim(input or ""):match("^[Ww][Aa][Yy]%s+(.*)$") -- guarda maiúsculas do nome
	if way then
		ns.modules.way.Command(way)
	elseif cmd == "" then
		ns.modules.install.Main()
	elseif cmd == "unlock" or cmd == "edit" then
		ns.modules.unlock.Open()
	elseif cmd == "bags" or cmd == "bolsas" then
		ns.modules.bagwindow.Toggle()
	elseif cmd == "install" then
		ns.modules.install.Open()
	elseif cmd == "bugs" then
		ns.modules.bugs.Toggle()
	elseif cmd == "test" then
		ns.modules.frames.Test()
	elseif cmd == "lock" then
		ns.modules.frames.Lock()
	elseif cmd == "farm" then
		ns.modules.gold.Toggle()
	elseif cmd == "wq" then
		ns.modules.worldquests.Toggle()
	elseif cmd == "guide" or cmd == "guia" then
		ns.modules.guide.Toggle()
	elseif cmd == "viagem" or cmd == "travel" then
		ns.modules.travel.Toggle()
	elseif cmd == "rep" then
		ns.modules.reputation.Toggle()
	elseif cmd == "partidas" or cmd == "matches" then
		ns.modules.matches.Toggle()
	elseif cmd == "delves" then
		ns.modules.delves.Toggle()
	elseif cmd == "semana" or cmd == "week" or cmd == "weekly" then
		ns.modules.weekly.Toggle()
	elseif cmd == "sobre" or cmd == "about" then
		ns.modules.options.About()
	elseif cmd == "patch" or cmd == "patches" then
		ns.modules.options.Open("gamepatches")
	elseif cmd == "inspect" then
		ns.modules.stats.Inspect()
	elseif cmd == "som" then
		ns.modules.voice.Sample()
	elseif DEFAULTS[cmd] == true then
		ns.db[cmd] = not ns.db[cmd]
		ns.Print(cmd .. (ns.db[cmd] and ns.T(" ligado") or ns.T(" desligado")) .. ns.T(". Use /reload para aplicar."))
	else
		ns.Print(ns.T("/mvsm (janela), /mvsm install, /mvsm unlock, /mvsm test, /mvsm lock, /mvsm inspect, /mvsm som, /mvsm way x y nome, /mvsm voice|healer|healframes|frames|bars|plates|tab|way|pulse|chat|friends|debuffs|burst|upgrade|bags|character|gameframes|infobar|auction|log|conv|queue|arenatime|talents|meter|chatbox|lfg|party|gold|move|collections|era|dialogue|graphics|goldbank|barsets|barcolor|resource|ring, /mvsm farm, /mvsm wq, /mvsm semana, /mvsm guide, /mvsm viagem, /mvsm rep, /mvsm partidas, /mvsm patch, /mvsm sobre"))
	end
end

--- Até a 0.32 cada aba tinha a sua textura, cor e moldura. Passa a escolha antiga para a única.
function ns.Migrate(db)
	local function Set(value) return value and value ~= 0 and value or nil end
	if not Set(db.styleTexture) then
		db.styleTexture = Set(db.gfTexture) or Set(db.plateTexture) or (db.barTexture ~= 1 and Set(db.barTexture)) or db.styleTexture
	end
	if not Set(db.styleDark) then db.styleDark = Set(db.gfDark) or db.styleDark end
	if db.lifeColor == nil then
		if db.plateColorMode == "custom" or db.plateCustomColor then
			db.lifeColor, db.healthColor = "custom", db.plateColor or db.healthColor
		elseif db.plateColorMode == "class" or db.gfColor == "class" then
			db.lifeColor = "class"
		elseif db.classColor == false then
			db.lifeColor = "custom"
		end
	end
	if db.friendsSkin == false then db.friends = false end
	for _, old in ipairs({ "barTexture", "plateTexture", "gfTexture", "gfDark", "gfColor", "classColor",
		"plateColorMode", "plateColor", "plateCustomColor", "friendsSkin" }) do
		db[old] = nil
	end
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:SetScript("OnEvent", function(_, event, arg1)
	if event == "ADDON_LOADED" then
		if arg1 == "MVSM-UI" then
			MVSMPVPDB = MVSMPVPDB or {}
			ns.modules.settings.Load(MVSMPVPDB) -- antes das migrações, que valem para o que está em uso
			ns.Migrate(MVSMPVPDB)
			for key, value in pairs(DEFAULTS) do
				if MVSMPVPDB[key] == nil then MVSMPVPDB[key] = value end
			end
			ns.modules.themes.Migrate(MVSMPVPDB)
			ns.modules.backdrop.Migrate(MVSMPVPDB)
			ns.db = MVSMPVPDB
		end
	elseif event == "PLAYER_LOGIN" then
		SLASH_MVSMPVP1 = "/mvsm"
		SlashCmdList.MVSMPVP = Command
		-- um módulo que falhar não impede os outros de iniciar
		xpcall(ns.modules.frames.Init, geterrorhandler()) -- antes: os debuffs se ancoram neles
		for name, module in pairs(ns.modules) do
			if module.Init and name ~= "frames" and name ~= "bagwindow" then xpcall(module.Init, geterrorhandler()) end
		end
		xpcall(ns.modules.bagwindow.Init, geterrorhandler()) -- depois do inventário
		for name, original in pairs(ORIGINAL) do
			if ns.db[name] and C_AddOns.IsAddOnLoaded(original) then
				ns.Print(ns.T("%s desligado porque %s está ativo."):format(name, original))
			end
		end
	else
		UpdateCombatLog()
	end
end)

local glows = setmetatable({}, { __mode = "k" })

--- Brilho na cor da raridade em volta de um botão de item (de incomum para cima).
function ns.Glow(button, quality)
	local glow = glows[button]
	if not (ns.db.itemGlow and quality and quality >= 2) then
		if glow then glow:Hide() end
		return
	end
	if not glow then
		glow = button:CreateTexture(nil, "OVERLAY")
		glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
		glow:SetBlendMode("ADD")
		glow:SetPoint("CENTER")
		glows[button] = glow
	end
	local size = button:GetWidth() * 1.8 -- a arte do jogo tem uma margem transparente
	glow:SetSize(size, size)
	local r, g, b = C_Item.GetItemQualityColor(quality)
	glow:SetVertexColor(r, g, b, 0.9)
	glow:Show()
end

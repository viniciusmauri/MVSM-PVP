-- Perfis de um clique: ajustes de PvP do jogo e do addon para DPS ou healer, com volta ao que era.
local _, ns = ...

local M = {}
ns.modules.profiles = M

-- ajustes do jogo iguais para os dois perfis: nome, valor e explicação
M.GAME = {
	{ "SpellQueueWindow", function()
		local _, _, _, world = GetNetStats()
		return math.min(400, math.max(100, (world or 0) + 100))
	end, "Fila de magias: sua latência + 100" },
	{ "ActionButtonUseKeyDown", 1, "Magia sai ao apertar a tecla" },
	{ "cameraDistanceMaxZoomFactor", 2.6, "Câmera no mais longe" },
	{ "cameraSmoothStyle", 0, "Câmera não se mexe sozinha" },
	{ "deselectOnClick", 0, "Clicar no chão não perde o alvo" },
	{ "showTargetOfTarget", 1, "Alvo do alvo" },
	{ "lossOfControl", 1, "Aviso de perda de controle" },
	{ "raidOptionDisplayPets", 0, "Sem pets nos frames de raide" },
	{ "autoLootDefault", 1, "Saque automático" },
	{ "instantQuestText", 1, "Texto de quest na hora" },
	{ "scriptErrors", 0, "Sem janela de erro do jogo" },
	{ "nameplateShowEnemies", 1, "Placas inimigas ligadas" },
	{ "nameplateShowEnemyTotems", 1, "Totens inimigos à vista" },
	{ "nameplateShowClassColor", 1, "Cor de classe nos inimigos" },
}
-- ajustes do addon por perfil
M.OWN = {
	dps = { partyPlace = "bottom", drPlates = true, drTarget = true, drSelf = false, plateClassIcon = true,
		plateTotems = true, plateMinor = 50, platePointer = false, healer = true, tabAlways = false },
	healer = { partyPlace = "top", drPlates = true, drTarget = false, drSelf = true, plateClassIcon = true,
		plateTotems = true, plateMinor = 50, platePointer = true, tabAlways = false },
}

--- Aplica um perfil e guarda o estado anterior (só o de antes do primeiro).
function M.Apply(name)
	if InCombatLockdown() then return ns.Print(ns.T("saia do combate para aplicar o perfil.")) end
	local db = ns.db
	local first = not db.profileBackup
	local backup = db.profileBackup or { game = {}, own = {} }
	for _, entry in ipairs(M.GAME) do
		local cvar, value = entry[1], entry[2]
		local old = C_CVar.GetCVar(cvar)
		if old ~= nil then
			if first then backup.game[cvar] = old end
			if type(value) == "function" then value = value() end
			C_CVar.SetCVar(cvar, tostring(value))
		end
	end
	if first then
		for _, own in pairs(M.OWN) do
			for key in pairs(own) do backup.own[key] = db[key] end
		end
	end
	for key, value in pairs(M.OWN[name]) do db[key] = value end
	db.profileBackup, db.profile = backup, name
	C_UI.Reload()
end

--- Volta ao que era antes do primeiro perfil.
function M.Restore()
	local backup = ns.db.profileBackup
	if not backup or InCombatLockdown() then return end
	for cvar, value in pairs(backup.game) do C_CVar.SetCVar(cvar, value) end
	for key, value in pairs(backup.own) do ns.db[key] = value end
	ns.db.profileBackup, ns.db.profile = nil, nil
	C_UI.Reload()
end

--- Lista do que o perfil muda no jogo.
function M.Describe()
	local lines = {}
	for i, entry in ipairs(M.GAME) do lines[i] = "- " .. ns.T(entry[3]) end
	return table.concat(lines, "\n")
end

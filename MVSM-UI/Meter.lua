-- Medidor de dano: veste a janela que o próprio jogo tem com a textura, a fonte e o fundo do MVSM UI.
-- Os números continuam sendo do jogo: em combate são secretos e aqui ninguém os lê.
local _, ns = ...

local M = {}
ns.modules.meter = M

local hooked = setmetatable({}, { __mode = "k" })
local RESET = "damageMeterResetOnNewInstance"

--- Textura e fonte de uma linha.
local function Entry(entry)
	local path = ns.modules.media.Path(ns.db.styleTexture)
	if path then
		entry:GetStatusBar():SetStatusBarTexture(path)
		local color = entry.statusBarColor
		if color and not issecretvalue(color) then entry:GetStatusBarTexture():SetVertexColor(color:GetRGB()) end
	end
	ns.Font(entry:GetName())
	ns.Font(entry:GetValue())
	if ns.db.meterFlat then
		entry:GetBackground():SetColorTexture(0, 0, 0, 0.35)
		entry:GetBackgroundEdge():SetAlpha(0)
	end
end

--- Cabeçalho e fundo de uma janela.
local function Window(window)
	if ns.db.meterFlat then
		window:GetHeader():SetColorTexture(0.06, 0.06, 0.065, 0.95)
		window:GetBackground():SetColorTexture(0.06, 0.06, 0.065, 1)
	end
	if not hooked[window] then
		hooked[window] = true
		hooksecurefunc(window, "SetupEntry", function(_, entry) Entry(entry) end)
	end
	window:ForEachEntryFrame(Entry)
	if window.GetLocalPlayerEntry and window:GetLocalPlayerEntry() then Entry(window:GetLocalPlayerEntry()) end
end

function M.Refresh()
	if not M.running or not DamageMeter or not DamageMeter.windowDataList then return end
	DamageMeter:ForEachSessionWindow(Window)
end

--- Zerar ao entrar em cada instância é uma opção do jogo; aqui é só o botão.
function M.Reset(value)
	if C_CVar.GetCVar(RESET) == nil then return end
	if value ~= nil then ns.modules.plates.SetCVar(RESET, value and 1 or 0) end
	return C_CVar.GetCVarBool(RESET)
end

--- Liga o medidor do jogo, se estiver desligado.
function M.Show()
	if not C_CVar.GetCVarBool("damageMeterEnabled") then ns.modules.plates.SetCVar("damageMeterEnabled", 1) end
	M.Refresh()
end

function M.Init()
	if not ns.Enabled("meter") or not DamageMeter then return end
	M.running = true
	hooksecurefunc(DamageMeter, "SetupSessionWindow", function(_, _, data)
		if data and data.sessionWindow then Window(data.sessionWindow) end
	end)
	M.Refresh()
end

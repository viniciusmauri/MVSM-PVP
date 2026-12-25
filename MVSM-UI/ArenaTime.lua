-- Tempo de arena: quanto falta para a partida acabar e quando o Shadow Sight aparece.
-- Lê o cronômetro do jogo uma vez e conta sozinho; não olha nada dos jogadores.
local _, ns = ...

local M = {}
ns.modules.arenatime = M

M.SIGHT = 90 -- segundos do início do combate até os olhos aparecerem
local frame, ticker, started, finish

--- "m:ss" escrito pelo jogo em segundos; nil se não der para ler.
function M.Parse(text)
	if text == nil or issecretvalue(text) then return end
	local minutes, seconds = tostring(text):match("(%d+):(%d%d)")
	return minutes and tonumber(minutes) * 60 + tonumber(seconds) or nil
end

local function Create()
	if frame then return end
	frame = CreateFrame("Frame", "MVSMPVPArenaTime", UIParent)
	frame:SetSize(180, 36)
	frame.text = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	frame.text:SetPoint("CENTER")
	ns.Font(frame.text, 14)
	frame:Hide()
	M.Move()
end

function M.Move()
	if not frame then return end
	frame:ClearAllPoints()
	frame:SetPoint("CENTER", UIParent, "CENTER", ns.db.arenatimeX, ns.db.arenatimeY)
end

local function Stop()
	if ticker then ticker:Cancel() end
	ticker, started, finish = nil, nil, nil
	if frame then frame:Hide() end
end

local function Draw()
	local now, lines = GetTime(), {}
	if finish and ns.db.arenaRemaining then
		lines[1] = ns.T("Fim em %s"):format(ns.modules.queue.Clock(finish - now))
	end
	if started and ns.db.arenaSight then
		local left = started + M.SIGHT - now
		if left > 0 then
			lines[#lines + 1] = "Shadow Sight " .. ns.modules.queue.Clock(left)
		elseif left > -15 then
			lines[#lines + 1] = "|cff66ff66" .. ns.T("Shadow Sight no ar") .. "|r"
		end
	end
	frame.text:SetText(table.concat(lines, "\n"))
end

--- Começa a contagem. fresh diz se vimos o portão abrir (senão, o Shadow Sight fica de fora).
local function Start(fresh)
	Create()
	if ticker then ticker:Cancel() end
	started = fresh and GetTime() or nil
	finish = nil
	ticker = C_Timer.NewTicker(0.5, Draw)
	frame:Show()
	Draw()
end

--- Tempo restante, do cronômetro que o jogo mostra no topo.
local function Widget(info)
	if finish or not ticker or not info or info.widgetSetID ~= 1 or info.widgetType ~= 0 then return end
	local data = C_UIWidgetManager.GetIconAndTextWidgetVisualizationInfo(info.widgetID)
	if not data or issecretvalue(data.state) or data.state ~= 1 or not data.hasTimer then return end
	local seconds = M.Parse(data.text)
	if seconds and seconds > 0 then finish = GetTime() + seconds end
end

--- Mostra a contagem por alguns segundos.
function M.Test()
	Start(true)
	finish = GetTime() + 754
	Draw()
	C_Timer.After(6, function()
		local _, instance = IsInInstance()
		if instance ~= "arena" then Stop() end
	end)
end

function M.Init()
	if not ns.Enabled("arenatime") then return end
	local events = CreateFrame("Frame")
	events:RegisterEvent("PVP_MATCH_STATE_CHANGED")
	events:RegisterEvent("PLAYER_ENTERING_WORLD")
	events:RegisterEvent("UPDATE_UI_WIDGET")
	events:SetScript("OnEvent", function(_, event, info)
		if event == "UPDATE_UI_WIDGET" then return Widget(info) end
		local _, instance = IsInInstance()
		local engaged = instance == "arena" and C_PvP.GetActiveMatchState() == Enum.PvPMatchState.Engaged
		if not engaged then return Stop() end
		if event == "PVP_MATCH_STATE_CHANGED" then Start(true) elseif not ticker then Start(false) end
	end)
end

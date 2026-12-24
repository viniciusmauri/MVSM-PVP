-- Aba das janelas do jogo: o visual moderno de cada grupo de telas. Usa as peças da Options.lua.
local _, ns = ...

local options = ns.modules.options
local kit = options.kit

function options.BuildWindows(page)
	local T, windows = ns.T, ns.modules.windows
	kit.Toggle(page, "modernWindows", 0, 0, T("Visual moderno nas janelas"), T("Desliga ou liga todas de uma vez"))
	kit.Toggle(page, "windowsQuest", 270, 0, T("Missões com fundo escuro"), T("Usa a opção de contraste do jogo"), windows.QuestText)
	kit.Section(page, 0, -46, T("Por grupo de janelas"))
	for i, entry in ipairs(windows.GROUPS) do
		local key = entry[1]
		local button
		local function Paint()
			local color = ns.db.windowsOff[key] and kit.OFF or kit.ON
			button.bg:SetVertexColor(color[1], color[2], color[3], 0.8)
		end
		button = kit.Button(page, T(entry[2]), 260, function()
			windows.Set(key, ns.db.windowsOff[key])
			Paint()
		end)
		button:SetPoint("TOPLEFT", (i - 1) % 2 * 270, -66 - math.floor((i - 1) / 2) * 27)
		Paint()
	end
	kit.Note(page, 0, -322, T("Verde: visual moderno. Vermelho: como o jogo faz. Use Aplicar (recarregar) depois de mudar."))
	kit.Note(page, 0, -356, T("Fundo e cor de destaque ficam em Interface moderna, no topo da janela."))
end

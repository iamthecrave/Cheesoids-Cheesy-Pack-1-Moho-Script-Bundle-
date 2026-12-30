-- **************************************************
-- Hide & Reveal (AI)  (Scripts > Cheesoid menu entry)
-- Opens the Hide & Reveal floating tools (the same buttons as the Hide & Reveal tool's top bar).
-- Cheesoid (Doug Craven using Anthropic Claude), 2026
-- v2.0 (27 Nov 2026): first version.
-- v2.1 (24 Dec 2026): IsRelevant added (MohoScripting conventions).
-- **************************************************

ScriptName = "CHZ_HideRevealMenu"

CHZ_HideRevealMenu = {}
local T = CHZ_HideRevealMenu
function T:Name()        return "CHZ Hide & Reveal menu (AI)" end
function T:Version()     return "2.1" end
function T:UILabel()     return "Hide & Reveal (AI)" end
function T:Creator()     return "Cheesoid (Doug Craven using Anthropic Claude)" end
function T:Description() return "Open the Hide & Reveal floating tools" end
function T:IsRelevant(moho) return true end
function T:IsEnabled(moho) return moho.document ~= nil end

function T:Run(moho)
	if CHZ_HideReveal and CHZ_HideReveal.OpenPanel then
		CHZ_HideReveal:OpenPanel()
	else
		LM.GUI.Alert(LM.GUI.ALERT_WARNING, "The Hide & Reveal tool isn't installed.",
			"This menu entry opens its floating tools: install the whole Hide & Reveal package.", nil, "OK", nil, nil)
	end
end

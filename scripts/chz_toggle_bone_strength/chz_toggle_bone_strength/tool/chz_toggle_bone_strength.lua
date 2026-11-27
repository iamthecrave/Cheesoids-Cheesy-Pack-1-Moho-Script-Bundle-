-- **************************************************
-- Toggle Bone Strength (AI)  (Moho TOOL button: Tools panel)
-- Selected bones (or every bone if none are selected):
--   if they are all at strength 0  -> set them to 1
--   otherwise                      -> set them to 0
-- Strength only affects art bound by region / flexi binding;
-- point- and layer-bound art ignores it.
-- Cheesoid (Doug Craven using Anthropic Claude), 2026
-- v1.1 (27 Nov 2026): renamed to Cheesoid naming (chz_ / CHZ_).
-- **************************************************

ScriptName = "CHZ_ToggleBoneStrength"

-- Messages: no Lua Console. Problems show as an alert; routine info is silent.
local function CHZ_quiet(...) end
local function CHZ_warn(msg) pcall(function() LM.GUI.Alert(LM.GUI.ALERT_WARNING, tostring(msg), nil, nil, "OK", nil, nil) end) end

CHZ_ToggleBoneStrength = {}
function CHZ_ToggleBoneStrength:Name()        return "CHZ Toggle Bone Strength (AI)" end
function CHZ_ToggleBoneStrength:Version()     return "1.1" end
function CHZ_ToggleBoneStrength:UILabel()     return "Toggle Bone Strength (AI)" end
function CHZ_ToggleBoneStrength:Creator()     return "Cheesoid (Doug Craven using Anthropic Claude)" end
function CHZ_ToggleBoneStrength:Description() return "Sets selected bones (or all) to strength 0; if already 0, back to 1" end
function CHZ_ToggleBoneStrength:ColorizeIcon()   return true end
function CHZ_ToggleBoneStrength:IsRelevant(moho) return true end
function CHZ_ToggleBoneStrength:IsEnabled(moho)  return moho.layer ~= nil end

local DEFAULT = 1.0

function CHZ_ToggleBoneStrength:Run(moho)
	local skel = moho:Skeleton()
	if skel == nil and moho.ParentSkeleton then skel = moho:ParentSkeleton() end
	if skel == nil or skel:CountBones() == 0 then
		CHZ_warn("Toggle Bone Strength: select a bone layer (or a layer inside one) first")
		return
	end

	local bones, anySel = {}, false
	for i = 0, skel:CountBones() - 1 do if skel:Bone(i).fSelected then anySel = true end end
	for i = 0, skel:CountBones() - 1 do
		local b = skel:Bone(i)
		if b.fSelected or not anySel then table.insert(bones, b) end
	end

	local allZero = true
	for _, b in ipairs(bones) do if math.abs(b.fStrength) > 1e-6 then allZero = false end end
	local value = allZero and DEFAULT or 0.0

	pcall(function() moho.document:PrepUndo(moho.layer) end)
	for _, b in ipairs(bones) do b.fStrength = value end
	pcall(function() moho.layer:UpdateCurFrame() end)
	moho.document:SetDirty()
	moho:UpdateUI()

	CHZ_quiet(string.format("Toggle Bone Strength: %d %s bone(s) set to %.1f",
		#bones, anySel and "selected" or "(all)", value))
end

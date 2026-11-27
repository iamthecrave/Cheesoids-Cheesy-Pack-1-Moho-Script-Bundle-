-- **************************************************
-- Add Simple Keyframe (AI)  (Moho Tools-panel button)
-- One click keys the basic layer transform at the current frame, holding the
-- present values: Position, Scale and Rotation (Z).
-- Works on every selected layer (or the current one if none are selected).
-- Cheesoid (Doug Craven using Anthropic Claude), 2026
-- v1.0 (27 Nov 2026): Cheesoid naming (chz_ / CHZ_); adds ScriptName, :Version,
--       :IsRelevant (it had no ScriptName, so Moho could not load it).
-- v1.1 (27 Nov 2026): fixed: used calls Moho doesn't have (moho.Document,
--       layer:Translation() ...). Now uses the layer's own channels (fTranslation,
--       fScale, fRotationZ), keys all selected layers, one Undo.
-- **************************************************

ScriptName = "CHZ_AddSimpleKeyframe"

CHZ_AddSimpleKeyframe = {}
local T = CHZ_AddSimpleKeyframe

function T:Name()        return "CHZ Add Simple Keyframe (AI)" end
function T:Version()     return "1.1" end
function T:UILabel()     return "Add Simple Keyframe (AI) v" .. T:Version() end
function T:Creator()     return "Cheesoid (Doug Craven using Anthropic Claude)" end
function T:Description() return "Key Position, Scale and Rotation of the selected layers at this frame" end
function T:ColorizeIcon() return true end
function T:IsRelevant(moho) return true end
function T:IsEnabled(moho)  return moho.layer ~= nil end

-- the channels it keys
local CHANNELS = { "fTranslation", "fScale", "fRotationZ" }

-- the selected layers, or the current one
local function targets(moho)
	local list = {}
	local doc = moho.document
	local n = 0
	pcall(function() n = doc:CountSelectedLayers() end)
	for i = 0, n - 1 do
		local l = nil
		pcall(function() l = doc:GetSelectedLayer(i) end)
		if l then table.insert(list, l) end
	end
	if #list == 0 then table.insert(list, moho.layer) end
	return list
end

-- the frame in this layer's own time (layers can be shifted in time)
local function layerFrame(moho, layer)
	local f = moho.frame
	pcall(function() f = moho.frame - layer:TotalTimingOffset() end)
	return f
end

function T:Run(moho)
	local doc = moho.document
	pcall(function() doc:PrepUndo(nil) end)   -- whole document: one Undo for all layers
	pcall(function() doc:SetDirty() end)

	for _, layer in ipairs(targets(moho)) do
		local f = layerFrame(moho, layer)
		for _, name in ipairs(CHANNELS) do
			local ch = layer[name]
			if ch then
				-- setting the value it already has adds a key without changing anything
				pcall(function() ch:SetValue(f, ch:GetValue(f)) end)
			end
		end
	end

	pcall(function() moho.layer:UpdateCurFrame() end)
	pcall(function() moho:UpdateUI() end)
	pcall(function() MOHO.Redraw() end)
end

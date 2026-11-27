-- **************************************************
-- Make Bone Layer (AI)  (Moho Tools-panel button)
-- One click = right-click > Group with selection, then turn the group into a
-- bone layer: the selected layer(s) end up inside a NEW BONE LAYER that sits
-- exactly where they were in the stack. The bone layer is named after the
-- (first) layer + " bones" and is selected, ready for Add Bone.
-- Several selected layers in the same group go into one bone layer together.
-- Cheesoid (Doug Craven using Anthropic Claude), 2026
-- v1.1 (27 Nov 2026): renamed to Cheesoid naming (chz_ / CHZ_); warns when
--       selected layers from another group are left out.
-- **************************************************

ScriptName = "CHZ_MakeBoneLayer"
CHZ_MakeBoneLayer = {}
local T = CHZ_MakeBoneLayer
function T:Name()        return "CHZ Make Bone Layer (AI)" end
function T:Version()     return "1.1" end
function T:UILabel()     return "Make Bone Layer (AI)" end
function T:Creator()     return "Cheesoid (Doug Craven using Anthropic Claude)" end
function T:Description() return "Wrap the selected layer(s) in a new bone layer at the same place in the stack" end
function T:ColorizeIcon() return true end
function T:IsRelevant(moho) return true end
function T:IsEnabled(moho) return moho.layer ~= nil end

-- selected layers that share the active layer's parent, in stack order;
-- also returns the names of selected layers in other groups (left out)
local function selectedLayers(moho)
	local doc = moho.document
	local cur = moho.layer
	local list, skipped = {}, {}
	local ok = pcall(function()
		for i = 0, doc:CountSelectedLayers() - 1 do
			local l = doc:GetSelectedLayer(i)
			if l and l:Parent() == cur:Parent() then table.insert(list, l)
			elseif l then table.insert(skipped, l:Name()) end
		end
	end)
	if not ok or #list == 0 then list = { cur } end
	return list, skipped
end

function T:Run(moho)
	local first = moho.layer
	if first == nil then return end
	local layers, skipped = selectedLayers(moho)
	pcall(function() moho.document:PrepMultiUndo(true) end)

	-- new bone layer lands next to the active layer, in the same group
	moho:SetSelLayer(first)
	local bl = moho:CreateNewLayer(MOHO.LT_BONE, true)
	if bl == nil then
		LM.GUI.Alert(LM.GUI.ALERT_WARNING, "Moho didn't create the bone layer.", nil, nil, "OK", nil, nil)
		return
	end
	bl:SetName(first:Name() .. " bones")
	local group = moho:LayerAsGroup(bl)
	for _, l in ipairs(layers) do
		moho:PlaceLayerInGroup(l, group, true, true)
	end
	pcall(function() bl:Expand(true) end)
	moho:SetSelLayer(bl)
	pcall(function() moho:ShowLayerInLayersPalette(bl) end)
	moho.document:SetDirty()
	moho:UpdateUI()
	MOHO.Redraw()
	if #skipped > 0 then
		LM.GUI.Alert(LM.GUI.ALERT_INFO, #skipped .. " selected layer(s) left out:",
			table.concat(skipped, ", "),
			"They are in a different group from the active layer. A bone layer can only hold layers from one group.",
			"OK", nil, nil)
	end
end

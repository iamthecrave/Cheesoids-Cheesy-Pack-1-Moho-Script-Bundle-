-- **************************************************
-- Add Simple Keyframe (AI)  (Moho Tools-panel button)
-- One click adds keys at the current frame, holding the present values:
--   every selected layer   position, scale and rotation (Z)
--   vector layers          also the points, their curvature and handles
--   bone layers            also each bone's angle, position and scale
-- On the current layer it keys the selected points or bones, or all of them if none are
-- selected. Other selected layers get all of theirs: a selection there can't be seen.
-- Bones get their own values only; motion from smart bones or dynamics isn't baked in.
-- Cheesoid (Doug Craven using Anthropic Claude), 2026
-- v1.0 (27 Nov 2026): Cheesoid naming (chz_ / CHZ_); adds ScriptName, :Version,
--       :IsRelevant (it had no ScriptName, so Moho could not load it).
-- v1.1 (27 Nov 2026): fixed: used calls Moho doesn't have (moho.Document,
--       layer:Translation() ...). Now uses the layer's own channels (fTranslation,
--       fScale, fRotationZ), keys all selected layers, one Undo.
-- v1.2 (30 Dec 2026): keys points and bones too (Doug). Fixed: layers shifted in time were
--       keyed at the wrong frame. Problems now show a message.
-- **************************************************

ScriptName = "CHZ_AddSimpleKeyframe"

CHZ_AddSimpleKeyframe = {}
local T = CHZ_AddSimpleKeyframe

function T:Name()        return "CHZ Add Simple Keyframe (AI)" end
function T:Version()     return "1.2" end
function T:UILabel()     return "Add Simple Keyframe (AI)" end
function T:Creator()     return "Cheesoid (Doug Craven using Anthropic Claude)" end
function T:Description() return "Key the selected layers, with their points or bones, at this frame" end
function T:ColorizeIcon() return true end
function T:IsRelevant(moho) return true end
function T:IsEnabled(moho)  return moho.layer ~= nil end

-- the selected layers, or the current one
local function targets(moho)
	local list = {}
	local doc = moho.document
	for i = 0, doc:CountSelectedLayers() - 1 do
		local layer = doc:GetSelectedLayer(i)
		if layer then table.insert(list, layer) end
	end
	if #list == 0 then table.insert(list, moho.layer) end
	return list
end

-- the frame in this layer's own time. A layer that starts later has a negative offset.
local function layerFrame(moho, layer)
	return moho.frame + layer:TotalTimingOffset()
end

-- setting the value it already has adds a key without moving anything on this frame
local function hold(channel, frame)
	if channel then channel:SetValue(frame, channel:GetValue(frame)) end
end

local function keyPoints(mesh, frame, useSelection)
	local some = false
	if useSelection then
		for i = 0, mesh:CountPoints() - 1 do some = some or mesh:Point(i).fSelected end
	end
	for i = 0, mesh:CountPoints() - 1 do
		local point = mesh:Point(i)
		if point.fSelected or not some then hold(point.fAnimPos, frame) end
	end
	-- curvature and handles belong to the curve, so a welded point has one set on each curve
	for c = 0, mesh:CountCurves() - 1 do
		local curve = mesh:Curve(c)
		for i = 0, curve:CountPoints() - 1 do
			if curve:Point(i).fSelected or not some then
				hold(curve:Curvature(i), frame)
				if curve.SetWeight and curve.SetOffset then         -- Moho 12 or later
					for _, before in ipairs({ true, false }) do
						curve:SetWeight(i, curve:GetWeight(i, frame, before), frame, before)
						curve:SetOffset(i, curve:GetOffset(i, frame, before), frame, before)
					end
				end
			end
		end
	end
end

local function keyBones(skel, frame, useSelection)
	local some = false
	if useSelection then
		for i = 0, skel:CountBones() - 1 do some = some or skel:Bone(i).fSelected end
	end
	for i = 0, skel:CountBones() - 1 do
		local bone = skel:Bone(i)
		if bone.fSelected or not some then
			hold(bone.fAnimAngle, frame)
			hold(bone.fAnimPos, frame)
			hold(bone.fAnimScale, frame)
		end
	end
end

local function keyLayer(moho, layer, isCurrent)
	local frame = layerFrame(moho, layer)
	hold(layer.fTranslation, frame)
	hold(layer.fScale, frame)
	hold(layer.fRotationZ, frame)
	if layer:LayerType() == MOHO.LT_VECTOR then
		local mesh = moho:LayerAsVector(layer):Mesh()
		if mesh then keyPoints(mesh, frame, isCurrent) end
	elseif layer:IsBoneType() then
		local skel = moho:LayerAsBone(layer):Skeleton()
		if skel then keyBones(skel, frame, isCurrent) end
	end
	layer:UpdateCurFrame()
end

function T:Run(moho)
	local doc = moho.document
	local list = targets(moho)
	doc:PrepUndo(#list == 1 and list[1] or nil)     -- nil = the whole document: one Undo for all
	doc:SetDirty()

	-- read the layers again after PrepUndo, never use ones from before it
	local problem = nil
	for _, layer in ipairs(targets(moho)) do
		local isCurrent = layer:Name() == moho.layer:Name() and layer:UUID() == moho.layer:UUID()
		local ok, err = pcall(keyLayer, moho, layer, isCurrent)
		if not ok then problem = problem or ("'" .. layer:Name() .. "': " .. tostring(err)) end
	end
	pcall(function() moho:UpdateSelectedChannels() end)
	moho:UpdateUI()
	if problem then
		LM.GUI.Alert(LM.GUI.ALERT_WARNING, "Some keys may be missing. Ctrl+Z undoes it.", problem, nil, "OK", nil, nil)
	end
end

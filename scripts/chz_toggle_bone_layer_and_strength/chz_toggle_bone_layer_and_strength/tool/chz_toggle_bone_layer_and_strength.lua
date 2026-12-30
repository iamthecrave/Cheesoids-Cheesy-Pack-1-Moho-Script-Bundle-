-- **************************************************
-- Toggle Bone Layer and Strength (AI)  (Moho Tools-panel button, Moho 14+)
-- Opens a small floating window with two buttons. It can sit anywhere, outside Moho too.
--   LAYER     on a layer inside a rig: jump to its bone layer. On the bone layer: jump back.
--   STRENGTH  selected bones (or every bone if none are selected): to 0; if all are 0, to 1.
--             Strength only affects art bound by region / flexi binding.
-- Merges Bone Layer Toggle 1.0 and Toggle Bone Strength 1.1. It doesn't need either of them.
-- Cheesoid (Doug Craven using Anthropic Claude), 2026
-- v1.0 (30 Dec 2026): first release.
-- **************************************************

ScriptName = "CHZ_ToggleBoneLayerAndStrength"

CHZ_ToggleBoneLayerAndStrength = {}
local T = CHZ_ToggleBoneLayerAndStrength
function T:Name()        return "CHZ Toggle Bone Layer and Strength (AI)" end
function T:Version()     return "1.0" end
function T:UILabel()     return "Toggle Bone Layer and Strength (AI)" end
function T:Creator()     return "Cheesoid (Doug Craven using Anthropic Claude)" end
function T:Description() return "Floating bone layer and bone strength buttons" end
function T:ColorizeIcon() return false end      -- keep the icon's own colours
function T:IsRelevant(moho) return true end
function T:IsEnabled(moho) return true end

local function say(line, detail)
	LM.GUI.Alert(LM.GUI.ALERT_INFO, line, detail, nil, "OK", nil, nil)
end

-- a floating panel has to ask Moho to redraw the canvas; a Tools-panel button doesn't
local function refresh(moho)
	moho:UpdateUI()
	MOHO.Redraw()
end

-- --------------------------------------------------------------- bone layer and back
local back = {}         -- the layer to return to: uuid, ref, name (this session only)

local function uuidOf(layer)
	local ok, uuid = pcall(function() return layer:UUID() end)
	return ok and uuid or nil
end

-- the bone layer that controls this layer (nearest one above it)
local function boneLayerAbove(layer)
	local ok, found = pcall(function() return layer:ControllingBoneLayer() end)
	if ok and found then return found end
	local parent = layer:Parent()
	while parent do
		if parent:IsBoneType() then return parent end
		parent = parent:Parent()
	end
	return nil
end

-- find the remembered layer again (by UUID if Moho provides it)
local function findBack(moho)
	if back.uuid then
		local i = 0
		while true do
			local layer = moho.document:LayerByAbsoluteID(i)
			if layer == nil then return nil end         -- it was deleted
			if uuidOf(layer) == back.uuid then return layer end
			i = i + 1
		end
	end
	local ok = back.ref and pcall(function() return back.ref:Name() end)
	return ok and back.ref or nil
end

local function goTo(moho, layer)
	moho:SetSelLayer(layer)
	pcall(function() moho:ShowLayerInLayersPalette(layer) end)
	refresh(moho)
end

local function toggleLayer(moho)
	local current = moho.layer
	if not current:IsBoneType() then
		local boneLayer = boneLayerAbove(current)
		if boneLayer == nil then
			say("'" .. current:Name() .. "' is not inside a bone layer.")
			return
		end
		back = { uuid = uuidOf(current), ref = current, name = current:Name() }
		goTo(moho, boneLayer)
		return
	end
	local target = findBack(moho)
	if target == nil then
		say("No layer to go back to.", back.name and ("'" .. back.name .. "' no longer exists.")
			or "Click LAYER from a layer inside the rig first.")
		return
	end
	goTo(moho, target)
end

-- --------------------------------------------------------------- bone strength
local DEFAULT_STRENGTH = 1.0

local function skeletonOf(moho)
	local skel = moho:Skeleton()
	if skel == nil and moho.ParentSkeleton then skel = moho:ParentSkeleton() end
	return skel
end

local function toggleStrength(moho)
	local skel = skeletonOf(moho)
	if skel == nil or skel:CountBones() == 0 then
		say("Select a bone layer, or a layer inside one, first.")
		return
	end

	-- the undo step covers the layer that holds the bones, which may not be the current one
	local boneLayer = moho.layer:IsBoneType() and moho.layer or boneLayerAbove(moho.layer) or moho.layer
	moho.document:PrepUndo(boneLayer)

	-- read the bones after PrepUndo, never before: ones read earlier may no longer be the live ones
	skel = skeletonOf(moho)
	local anySelected = false
	for i = 0, skel:CountBones() - 1 do
		if skel:Bone(i).fSelected then anySelected = true end
	end
	local bones, allZero = {}, true
	for i = 0, skel:CountBones() - 1 do
		local bone = skel:Bone(i)
		if bone.fSelected or not anySelected then
			table.insert(bones, bone)
			if math.abs(bone.fStrength) > 1e-6 then allZero = false end
		end
	end

	local strength = allZero and DEFAULT_STRENGTH or 0
	for _, bone in ipairs(bones) do bone.fStrength = strength end
	boneLayer:UpdateCurFrame()
	moho.document:SetDirty()
	refresh(moho)

	-- ask Moho again, so a change that didn't take is never silent
	skel = skeletonOf(moho)
	local kept = 0
	for i = 0, skel:CountBones() - 1 do
		local bone = skel:Bone(i)
		if (bone.fSelected or not anySelected) and math.abs(bone.fStrength - strength) < 1e-6 then kept = kept + 1 end
	end
	if kept < #bones then
		say("Moho didn't keep the new bone strength.", string.format("%d of %d bones changed.", kept, #bones))
	end
end

-- --------------------------------------------------------------- the floating panel
local MSG_LAYER    = MOHO.MSG_BASE + 1
local MSG_STRENGTH = MOHO.MSG_BASE + 2
local ART = "ScriptResources/chz_toggle_bone_layer_and_strength/"

local Panel = {}
local serial = 0
local openSerial = nil      -- which panel is open, if any

function Panel:new()
	local d = LM.GUI.SimpleDialog("Bone Toggles (AI)", Panel)
	serial = serial + 1
	d.serial = serial
	local l = d:GetLayout()
	l:PushH(LM.GUI.ALIGN_LEFT, 2)
		l:AddChild(LM.GUI.ImageButton(ART .. "layer", "Bone layer and back", false, MSG_LAYER, false), LM.GUI.ALIGN_CENTER)
		l:AddChild(LM.GUI.ImageButton(ART .. "strength", "Bone strength 0 / 1", false, MSG_STRENGTH, false), LM.GUI.ALIGN_CENTER)
	l:Pop()
	return d
end

function Panel:Closed()
	if openSerial == self.serial then openSerial = nil end
end
function Panel:OnOK() self:Closed() end
function Panel:OnCancel() self:Closed() end

-- a floating panel isn't handed a document by Moho, so it asks for one each time
function Panel:HandleMessage(msg)
	local job = (msg == MSG_LAYER and toggleLayer) or (msg == MSG_STRENGTH and toggleStrength)
	if not job then return end
	local helper = MOHO.ScriptInterfaceHelper:new_local()
	local moho = helper:MohoObject()
	local ok, problem = true, nil
	if moho and moho.document and moho.layer then
		ok, problem = pcall(job, moho)
	else
		say("Open a document first.")
	end
	helper:delete()
	if not ok then
		LM.GUI.Alert(LM.GUI.ALERT_WARNING, "Bone Toggles hit a problem.", tostring(problem), nil, "OK", nil, nil)
	end
end

function T:Run(moho)
	if MOHO.ScriptInterfaceHelper == nil then
		LM.GUI.Alert(LM.GUI.ALERT_WARNING, "Toggle Bone Layer and Strength needs Moho 14 or later.", nil, nil, "OK", nil, nil)
		return
	end
	-- ask rather than refuse, in case Moho didn't report the last panel closing
	if openSerial ~= nil then
		local answer = LM.GUI.Alert(LM.GUI.ALERT_QUESTION, "Bone Toggles looks open already.",
			"It may be behind another window.", nil, "Leave It", "Open a New One", nil)
		if answer == 0 then return end
	end
	local panel = Panel:new()
	openSerial = panel.serial
	panel:DoModeless()
end

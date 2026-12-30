-- **************************************************
-- Bone Toggles (AI)  (Moho Tools-panel button, Moho 14+)
-- Opens a small floating window with five buttons. It can sit anywhere, outside Moho too.
--   LAYER     on a layer inside a rig: jump to its bone layer. On the bone layer: jump back.
--   STRENGTH  selected bones (or every bone if none are selected): to 0; if all are 0, to 1.
--             Strength only affects art bound by region / flexi binding.
--   MAKE SHY  marks the selected bones as shy; if they all are already, unmarks them.
--   SHOW SHY  hides the rig's shy bones, or shows them again.
--   ISOLATE   hides every bone but the selected ones; again brings back the ones it hid.
-- Shy and hidden bones still work and render as before: only the display changes.
-- Merges Bone Layer Toggle 1.0 and Toggle Bone Strength 1.1. It doesn't need either of them.
-- Cheesoid (Doug Craven using Anthropic Claude), 2026
-- v1.0 (30 Dec 2026): LAYER and STRENGTH (as Toggle Bone Layer and Strength, never released).
-- v1.1 (30 Dec 2026): renamed Bone Toggles; MAKE SHY, SHOW SHY and ISOLATE added (Doug).
-- **************************************************

ScriptName = "CHZ_BoneToggles"

CHZ_BoneToggles = {}
local T = CHZ_BoneToggles
function T:Name()        return "CHZ Bone Toggles (AI)" end
function T:Version()     return "1.1" end
function T:UILabel()     return "Bone Toggles (AI)" end
function T:Creator()     return "Cheesoid (Doug Craven using Anthropic Claude)" end
function T:Description() return "Floating bone layer, strength, shy and isolate buttons" end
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

-- the rig to work on: its bone layer and skeleton, or nil after telling the artist
local function rigOf(moho)
	local skel = skeletonOf(moho)
	if skel == nil or skel:CountBones() == 0 then
		say("Select a bone layer, or a layer inside one, first.")
		return nil
	end
	return moho.layer:IsBoneType() and moho.layer or boneLayerAbove(moho.layer) or moho.layer, skel
end

-- Starts an undo step on the layer that holds the bones, which may not be the current one.
-- Use the skeleton it returns, never one read earlier: that may no longer be the live one.
local function startChange(moho, boneLayer)
	moho.document:PrepUndo(boneLayer)
	return skeletonOf(moho)
end

local function finishChange(moho, boneLayer)
	boneLayer:UpdateCurFrame()
	moho.document:SetDirty()
	refresh(moho)
end

local function toggleStrength(moho)
	local boneLayer, skel = rigOf(moho)
	if boneLayer == nil then return end
	skel = startChange(moho, boneLayer)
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
	finishChange(moho, boneLayer)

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

-- --------------------------------------------------------------- shy bones
local function makeShy(moho)
	local boneLayer, skel = rigOf(moho)
	if boneLayer == nil then return end
	local selected, allShy = 0, true
	for i = 0, skel:CountBones() - 1 do
		local bone = skel:Bone(i)
		if bone.fSelected then
			selected = selected + 1
			if not bone.fShy then allShy = false end
		end
	end
	if selected == 0 then return say("Select the bones to make shy first.") end

	skel = startChange(moho, boneLayer)
	for i = 0, skel:CountBones() - 1 do
		local bone = skel:Bone(i)
		if bone.fSelected then bone.fShy = not allShy end       -- they stay visible until SHOW SHY
	end
	finishChange(moho, boneLayer)
end

local function showShy(moho)
	local boneLayer, skel = rigOf(moho)
	if boneLayer == nil then return end
	local any, anyHidden = false, false
	for i = 0, skel:CountBones() - 1 do
		local bone = skel:Bone(i)
		if bone.fShy then
			any = true
			if bone.fHidden then anyHidden = true end
		end
	end
	if not any then return say("This rig has no shy bones.", "Select some bones and click MAKE SHY.") end

	skel = startChange(moho, boneLayer)
	for i = 0, skel:CountBones() - 1 do
		local bone = skel:Bone(i)
		if bone.fShy then
			bone.fHidden = not anyHidden
			if bone.fHidden then bone.fSelected = false end     -- never leave an unseen bone selected
		end
	end
	finishChange(moho, boneLayer)
end

-- --------------------------------------------------------------- isolate
local isolated = {}     -- bone layer -> the bones ISOLATE hid there: id and name (this session only)

local function toggleIsolate(moho)
	local boneLayer, skel = rigOf(moho)
	if boneLayer == nil then return end
	local key = uuidOf(boneLayer) or boneLayer:Name()

	-- bones it hid here that are still hidden (undo may have brought them back). The name must
	-- match too, in case bones were added or deleted since.
	local bringBack = {}
	for _, was in ipairs(isolated[key] or {}) do
		local bone = was.id < skel:CountBones() and skel:Bone(was.id) or nil
		if bone and bone:Name() == was.name and bone.fHidden then table.insert(bringBack, was.id) end
	end

	local hide, otherHidden, selected = {}, {}, 0
	for i = 0, skel:CountBones() - 1 do
		local bone = skel:Bone(i)
		if bone.fSelected then
			selected = selected + 1
		elseif not bone.fHidden then
			table.insert(hide, i)
		elseif not bone.fShy then
			table.insert(otherHidden, i)
		end
	end
	-- isolated before Moho was restarted: nothing remembered, so show all but the shy bones
	if #bringBack == 0 and (#hide == 0 or selected == 0) then bringBack = otherHidden end

	if #bringBack > 0 then
		skel = startChange(moho, boneLayer)
		for _, id in ipairs(bringBack) do skel:Bone(id).fHidden = false end
		isolated[key] = nil
	else
		if selected == 0 then return say("Select the bones to keep first.") end     -- never hide everything
		if #hide == 0 then return say("There are no other bones to hide.") end
		skel = startChange(moho, boneLayer)
		isolated[key] = {}
		for _, id in ipairs(hide) do
			local bone = skel:Bone(id)
			bone.fHidden = true
			table.insert(isolated[key], { id = id, name = bone:Name() })
		end
	end
	finishChange(moho, boneLayer)
end

-- --------------------------------------------------------------- the floating panel
local ART = "ScriptResources/chz_bone_toggles/"
local BUTTONS = {       -- picture, tooltip, job
	{ "layer",     "Bone layer and back",         toggleLayer },
	{ "strength",  "Bone strength 0 / 1",         toggleStrength },
	{ "make_shy",  "Selected bones shy / not shy", makeShy },
	{ "show_shy",  "Shy bones hide / show",       showShy },
	{ "isolate",   "Selected bones only / all back", toggleIsolate },
}

local Panel = {}
local serial = 0
local openSerial = nil      -- which panel is open, if any

function Panel:new()
	local d = LM.GUI.SimpleDialog("Bone Toggles (AI)", Panel)
	serial = serial + 1
	d.serial = serial
	local l = d:GetLayout()
	l:PushH(LM.GUI.ALIGN_LEFT, 2)
		for i, b in ipairs(BUTTONS) do
			l:AddChild(LM.GUI.ImageButton(ART .. b[1], b[2], false, MOHO.MSG_BASE + i, false), LM.GUI.ALIGN_CENTER)
		end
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
	local button = BUTTONS[math.floor(msg - MOHO.MSG_BASE + 0.5)]       -- Moho's numbers are decimals
	if button == nil then return end
	local job = button[3]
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
		LM.GUI.Alert(LM.GUI.ALERT_WARNING, "Bone Toggles needs Moho 14 or later.", nil, nil, "OK", nil, nil)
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

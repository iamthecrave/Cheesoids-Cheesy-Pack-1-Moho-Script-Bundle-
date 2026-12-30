-- **************************************************
-- Delete All Animation (AI)  (Moho Tools-panel button)
-- Same as Animation > Delete Animation > All Animation > From Document:
-- calls Moho's own MohoDoc:ClearAnimation(0, false) - every keyframe after
-- frame 0, whole document. If this Moho doesn't offer that call to scripts,
-- falls back to deleting the keys itself (every layer, bone, point, effect,
-- switch, camera; frame 0 kept; actions not touched).
-- Asks first: type YARP to confirm (v1.4; was WIPE). Save before using.
-- Cheesoid (Doug Craven using Anthropic Claude), 2026
-- v1.3 (27 Nov 2026): renamed to Cheesoid naming (chz_ / CHZ_).
-- v1.4 (3 Dec 2026): confirm word is now YARP (Doug).
-- **************************************************

ScriptName = "CHZ_DeleteAllAnimation"
CHZ_DeleteAllAnimation = {}
local T = CHZ_DeleteAllAnimation
function T:Name()        return "CHZ Delete All Animation (AI)" end
function T:Version()     return "1.4" end
function T:UILabel()     return "Delete All Animation (AI)" end
function T:Creator()     return "Cheesoid (Doug Craven using Anthropic Claude)" end
function T:Description() return "Delete every keyframe after frame 0 in every layer and the camera (main timeline only)" end
function T:ColorizeIcon() return true end
function T:IsRelevant(moho) return true end
function T:IsEnabled(moho) return moho.document ~= nil end

-- confirmation dialog: type the word to go ahead
local CONFIRM_WORD = "YARP"
local ConfirmDialog = {}
function ConfirmDialog:new()
	local d = LM.GUI.SimpleDialog("Delete All Animation", ConfirmDialog)
	local l = d:GetLayout()
	l:PushV()
		l:AddChild(LM.GUI.StaticText("Delete ALL animation in this file?"), LM.GUI.ALIGN_LEFT)
		l:AddChild(LM.GUI.StaticText("Every keyframe after frame 0, in every layer and the camera, goes. Actions are kept."), LM.GUI.ALIGN_LEFT)
		l:AddChild(LM.GUI.StaticText("Save first - Undo may not bring everything back."), LM.GUI.ALIGN_LEFT)
		l:PushH()
			l:AddChild(LM.GUI.StaticText("Type " .. CONFIRM_WORD .. " to confirm:"), LM.GUI.ALIGN_LEFT)
			d.word = LM.GUI.TextControl(0, "WWWWWWWW", 0, LM.GUI.FIELD_TEXT)
			l:AddChild(d.word, LM.GUI.ALIGN_LEFT)
		l:Pop()
	l:Pop()
	return d
end
function ConfirmDialog:UpdateWidgets() self.word:SetValue("") end
function ConfirmDialog:OnOK() self.typed = self.word:Value() end

-- delete all keys after frame 0 in one channel; returns how many
local function wipe(ch)
	local n = 0
	if ch == nil then return 0 end
	pcall(function()
		local frames = {}
		for k = 0, ch:CountKeys() - 1 do
			local f = ch:GetKeyWhen(k)
			if f > 0 then table.insert(frames, f) end
		end
		for _, f in ipairs(frames) do ch:DeleteKey(f); n = n + 1 end
	end)
	return n
end

function T:Run(moho)
	local doc = moho.document
	-- leave any open action so only the main timeline is changed
	local inAction = false
	pcall(function() local a = moho.layer:CurrentAction(); inAction = (a ~= nil and a ~= "") end)
	if inAction then
		LM.GUI.Alert(LM.GUI.ALERT_INFO, "Close the open action first.", "This button only clears the main timeline.", nil, "OK", nil, nil)
		return
	end
	-- confirm by typing a word, so it can't be done by reflex
	local dlog = ConfirmDialog:new()
	if dlog:DoModal() == LM.GUI.MSG_CANCEL then return end
	if string.upper((dlog.typed or ""):match("^%s*(.-)%s*$")) ~= CONFIRM_WORD then
		LM.GUI.Alert(LM.GUI.ALERT_INFO, "Nothing deleted.", "To delete, type " .. CONFIRM_WORD .. " in the box.", nil, "OK", nil, nil)
		return
	end
	pcall(function() doc:PrepMultiUndo(true) end)

	-- Moho's own command first
	local has = false
	pcall(function() has = (doc.ClearAnimation ~= nil) end)
	if has then
		local ok = pcall(function() doc:ClearAnimation(0, false) end)
		if ok then
			doc:SetDirty()
			pcall(function() moho:SetCurFrame(0) end)
			moho:UpdateUI()
			MOHO.Redraw()
			return
		end
	end

	local keys, layers = 0, 0
	local info = MOHO.MohoLayerChannel:new_local()
	local i = 0
	while true do
		local layer = doc:LayerByAbsoluteID(i)
		if layer == nil then break end
		layers = layers + 1
		-- every channel the layer reports (transform, effects, points, switch...)
		pcall(function()
			for c = 0, layer:CountChannels() - 1 do
				layer:GetChannelInfo(c, info)
				local subs = math.max(1, info.subChannelCount or 1)
				for s = 0, subs - 1 do
					local ch = nil
					pcall(function() ch = layer:Channel(c, s, doc) end)
					keys = keys + wipe(ch)
				end
			end
		end)
		-- bones explicitly, in case they're not listed as channels
		pcall(function()
			if layer:IsBoneType() then
				local skel = moho:LayerAsBone(layer):Skeleton()
				for b = 0, skel:CountBones() - 1 do
					local bone = skel:Bone(b)
					for _, ch in ipairs({ bone.fAnimAngle, bone.fAnimPos, bone.fAnimScale }) do keys = keys + wipe(ch) end
				end
			end
		end)
		i = i + 1
	end
	-- camera
	for _, name in ipairs({ "fCameraTrack", "fCameraZoom", "fCameraRoll", "fCameraPanTilt" }) do
		pcall(function() keys = keys + wipe(doc[name]) end)
	end

	doc:SetDirty()
	pcall(function() moho:SetCurFrame(0) end)
	moho:UpdateUI()
	MOHO.Redraw()
	LM.GUI.Alert(LM.GUI.ALERT_INFO, "Animation deleted (script method).", keys .. " keyframe(s) removed from " .. layers .. " layer(s) and the camera. Frame 0 kept.", nil, "OK", nil, nil)
end

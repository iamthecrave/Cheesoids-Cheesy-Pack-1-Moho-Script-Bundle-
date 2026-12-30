-- **************************************************
-- Hide & Reveal (AI)  (Moho Tools-panel tool + Scripts > Cheesoid menu)
-- Pick the eye tool: the bar at the top shows picture buttons (hover for a tooltip):
--   Shapes / Points / Bones:  plain picture = reveal all,  red slash = hide selected
--   Shy bones (dashed bone):  hides your shy bones, or shows them again
--   Isolate bones:  hides every bone except the selected ones ("Reveal all bones" undoes it)
-- and a "Show floating tools" box. Ticked, the same buttons also open in a small
-- floating panel that stays on screen when you switch to another tool (the top bar
-- changes with every tool; the panel doesn't). Close the panel with its X.
-- While the eye tool is picked, clicking the canvas selects points (vector layer)
-- or bones (bone layer), so you can select and hide without switching tools.
-- Scripts > Cheesoid > Hide & Reveal opens the floating panel directly.
-- Cheesoid (Doug Craven using Anthropic Claude), 2026
-- v1.1 (27 Nov 2026): seven separate buttons, Cheesoid naming.
-- v2.0 (27 Nov 2026): one tool instead of seven buttons (Doug): picture buttons with
--       tooltips in the tool's bar, and a floating panel with the same buttons.
-- v2.1 (24 Dec 2026): Isolate bones button (replaces the separate Isolate Bone script).
-- **************************************************

ScriptName = "CHZ_HideReveal"

CHZ_HideReveal = {}
local T = CHZ_HideReveal
function T:Name()        return "CHZ Hide & Reveal (AI)" end
function T:Version()     return "2.1" end
function T:UILabel()     return "Hide & Reveal (AI) v" .. T:Version() end
function T:Creator()     return "Cheesoid (Doug Craven using Anthropic Claude)" end
function T:Description() return "Hide or reveal shapes, points and bones (buttons in the top bar)" end
function T:ColorizeIcon() return false end      -- keep the red slash red
function T:IsRelevant(moho) return true end
function T:IsEnabled(moho) return moho.document ~= nil end

T.floating = false     -- "Show floating tools" (remembered)
T.panelShown = false   -- opened once this session already
function T:LoadPrefs(prefs) pcall(function() self.floating = prefs:GetBool("CHZ_HideReveal.floating", false) end) end
function T:SavePrefs(prefs) pcall(function() prefs:SetBool("CHZ_HideReveal.floating", self.floating and true or false) end) end

-- --------------------------------------------------------------- the eight jobs
-- each returns a short line for the panel's status

local function skelAndLayer(moho)
	local sk, bl = nil, nil
	pcall(function() sk = moho:Skeleton(); bl = moho.layer end)
	if sk == nil then
		pcall(function()
			sk = moho:ParentSkeleton()
			local p = moho.layer:Parent()
			while p and p:LayerType() ~= MOHO.LT_BONE do p = p:Parent() end
			bl = p
		end)
	end
	return sk, bl
end

local function done(moho)
	pcall(function() moho.document:SetDirty() end)
	pcall(function() moho.layer:UpdateCurFrame() end)
	pcall(function() moho:UpdateUI() end)
	pcall(function() MOHO.Redraw() end)
end

local function plural(n, word) return n .. " " .. word .. (n == 1 and "" or "s") end

local JOBS = {}

JOBS.hideShapes = function(moho)
	local mesh = moho:Mesh()
	if mesh == nil then return "Pick a vector layer first." end
	pcall(function() moho.document:PrepUndo(moho.drawingLayer or moho.layer) end)
	local n = 0
	for i = 0, mesh:CountShapes() - 1 do
		local s = mesh:Shape(i)
		if s.fSelected then pcall(function() s.fHidden = true end); s.fSelected = false; n = n + 1 end
	end
	done(moho)
	return n == 0 and "No shapes selected." or ("Hid " .. plural(n, "shape") .. ".")
end

JOBS.showShapes = function(moho)
	local mesh = moho:Mesh()
	if mesh == nil then return "Pick a vector layer first." end
	pcall(function() moho.document:PrepUndo(moho.drawingLayer or moho.layer) end)
	for i = 0, mesh:CountShapes() - 1 do pcall(function() mesh:Shape(i).fHidden = false end) end
	done(moho)
	return "All shapes shown."
end

JOBS.hidePoints = function(moho)
	local mesh = moho:Mesh()
	if mesh == nil then return "Pick a vector layer first." end
	pcall(function() moho.document:PrepUndo(moho.drawingLayer or moho.layer) end)
	local n = 0
	for i = 0, mesh:CountPoints() - 1 do
		local p = mesh:Point(i)
		if p.fSelected then p.fHidden = true; p.fSelected = false; n = n + 1 end
	end
	done(moho)
	return n == 0 and "No points selected." or ("Hid " .. plural(n, "point") .. ".")
end

JOBS.showPoints = function(moho)
	local mesh = moho:Mesh()
	if mesh == nil then return "Pick a vector layer first." end
	pcall(function() moho.document:PrepUndo(moho.drawingLayer or moho.layer) end)
	for i = 0, mesh:CountPoints() - 1 do mesh:Point(i).fHidden = false end
	done(moho)
	return "All points shown."
end

JOBS.hideBones = function(moho)
	local sk, bl = skelAndLayer(moho)
	if sk == nil then return "Pick a bone layer (or a layer inside one)." end
	pcall(function() moho.document:PrepUndo(bl) end)
	local n = 0
	for i = 0, sk:CountBones() - 1 do
		local b = sk:Bone(i)
		if b.fSelected then b.fHidden = true; b.fSelected = false; n = n + 1 end
	end
	done(moho)
	return n == 0 and "No bones selected." or ("Hid " .. plural(n, "bone") .. ".")
end

JOBS.showBones = function(moho)
	local sk, bl = skelAndLayer(moho)
	if sk == nil then return "Pick a bone layer (or a layer inside one)." end
	pcall(function() moho.document:PrepUndo(bl) end)
	for i = 0, sk:CountBones() - 1 do
		local b = sk:Bone(i)
		if not b.fShy then b.fHidden = false end      -- shy bones stay as they are
	end
	done(moho)
	return "All bones shown (shy bones unchanged)."
end

-- Shy bones are left as they are, so "Reveal all bones" always undoes this exactly.
JOBS.isolateBones = function(moho)
	local sk, bl = skelAndLayer(moho)
	if sk == nil then return "Pick a bone layer (or a layer inside one)." end
	local selected = 0
	for i = 0, sk:CountBones() - 1 do if sk:Bone(i).fSelected then selected = selected + 1 end end
	if selected == 0 then return "Select the bones to keep first." end   -- never hide everything
	pcall(function() moho.document:PrepUndo(bl) end)
	for i = 0, sk:CountBones() - 1 do
		local b = sk:Bone(i)
		if not b.fSelected and not b.fShy then b.fHidden = true end
	end
	done(moho)
	return "Showing " .. plural(selected, "bone") .. " only."
end

JOBS.shy = function(moho)
	local sk, bl = skelAndLayer(moho)
	if sk == nil then return "Pick a bone layer (or a layer inside one)." end
	local anyHidden, any = false, false
	for i = 0, sk:CountBones() - 1 do
		local b = sk:Bone(i)
		if b.fShy then any = true; if b.fHidden then anyHidden = true end end
	end
	if not any then return "This rig has no shy bones." end
	pcall(function() moho.document:PrepUndo(bl) end)
	for i = 0, sk:CountBones() - 1 do
		local b = sk:Bone(i)
		if b.fShy then b.fHidden = not anyHidden; if not anyHidden then b.fSelected = false end end
	end
	done(moho)
	return anyHidden and "Shy bones shown." or "Shy bones hidden."
end

-- --------------------------------------------------------------- buttons
local MSG = MOHO.MSG_BASE
local ORDER = { "showShapes", "hideShapes", "showPoints", "hidePoints", "showBones", "hideBones", "shy", "isolateBones" }
local MSG_FLOAT = MSG + 20
local RES = "ScriptResources/chz_hide_reveal/"
local BUTTONS = {   -- picture, tooltip, message
	{ "show_shapes", "Reveal all shapes",       MSG + 1 },
	{ "hide_shapes", "Hide selected shapes",    MSG + 2 },
	{ "show_points", "Reveal all points",       MSG + 3 },
	{ "hide_points", "Hide selected points",    MSG + 4 },
	{ "show_bones",  "Reveal all bones",        MSG + 5 },
	{ "hide_bones",  "Hide selected bones",     MSG + 6 },
	{ "show_shy",    "Shy bones: hide / show",  MSG + 7 },
	{ "isolate_bones", "Isolate selected bones", MSG + 8 },
}

local function pictureButton(l, i)
	local b = nil
	local ok = pcall(function() b = LM.GUI.ImageButton(RES .. BUTTONS[i][1], BUTTONS[i][2], false, BUTTONS[i][3], false) end)
	if not ok or b == nil then b = LM.GUI.Button(BUTTONS[i][2], BUTTONS[i][3]) end   -- no picture: a text button
	l:AddChild(b, LM.GUI.ALIGN_CENTER)
end

local function runJob(moho, msg)
	local job = ORDER[msg - MSG]
	if job and moho then pcall(JOBS[job], moho) end
end

-- --------------------------------------------------------------- the floating panel
-- pictures only, two per row (reveal, hide), then shy bones and isolate
local Panel = {}
function Panel:new()
	local d = LM.GUI.SimpleDialog("H & R", Panel)   -- short title keeps the window narrow
	local l = d:GetLayout()
	-- the button block is centred, so the margins left and right match
	l:PushH(LM.GUI.ALIGN_CENTER)
	l:PushV(LM.GUI.ALIGN_LEFT)
		for row = 0, 2 do
			l:PushH(LM.GUI.ALIGN_LEFT)
				pictureButton(l, row * 2 + 1)
				pictureButton(l, row * 2 + 2)
			l:Pop()
		end
		l:PushH(LM.GUI.ALIGN_LEFT)
			pictureButton(l, 7)
			pictureButton(l, 8)
		l:Pop()
	l:Pop()
	l:Pop()
	return d
end

-- A floating panel isn't handed a document by Moho, so each click asks Moho for one.
function Panel:HandleMessage(msg)
	local helper, moho = nil, nil
	pcall(function() helper = MOHO.ScriptInterfaceHelper:new_local(); moho = helper:MohoObject() end)
	if moho and moho.document then runJob(moho, msg) end
	pcall(function() if helper then helper:delete() end end)
end

function T:CanFloat()
	return pcall(function() local h = MOHO.ScriptInterfaceHelper:new_local(); h:delete() end)
end

function T:OpenPanel()
	if not self:CanFloat() then
		pcall(function() LM.GUI.Alert(LM.GUI.ALERT_INFO, "This version of Moho can't show floating tools.",
			"Use the buttons in the top bar instead.", nil, "OK", nil, nil) end)
		return
	end
	self.panelShown = true
	self.panel = Panel:new()
	self.panel:DoModeless()
end

-- --------------------------------------------------------------- the tool's top bar
function T:DoLayout(moho, layout)
	for i = 1, 6 do
		pictureButton(layout, i)
		if i % 2 == 0 then layout:AddPadding(10) end
	end
	pictureButton(layout, 7)
	pictureButton(layout, 8)
	layout:AddPadding(16)
	self.floatBox = LM.GUI.CheckBox("Show floating tools", MSG_FLOAT)
	layout:AddChild(self.floatBox, LM.GUI.ALIGN_CENTER)
end

function T:UpdateWidgets(moho)
	pcall(function() self.floatBox:SetValue(self.floating) end)
	-- ticked: the panel comes up the first time you pick the tool this session
	if self.floating and not self.panelShown then self:OpenPanel() end
end

function T:HandleMessage(moho, view, msg)
	if msg == MSG_FLOAT then
		pcall(function() self.floating = self.floatBox:Value() end)
		if self.floating then self:OpenPanel() end   -- unticking leaves an open panel; close it with its X
		return
	end
	runJob(moho, msg)
end

-- --------------------------------------------------------------- clicks on the canvas
-- select points on a vector layer, bones on a bone layer (Moho's own select tools)
local function selector(moho)
	local ok, isBone = pcall(function() return moho.layer:LayerType() == MOHO.LT_BONE end)
	if ok and isBone then return LM_SelectBone end
	if moho:Mesh() ~= nil then return LM_SelectPoints end
	return nil
end
function T:OnMouseDown(moho, mouseEvent) local s = selector(moho); if s and s.OnMouseDown then pcall(function() s:OnMouseDown(moho, mouseEvent) end) end end
function T:OnMouseMoved(moho, mouseEvent) local s = selector(moho); if s and s.OnMouseMoved then pcall(function() s:OnMouseMoved(moho, mouseEvent) end) end end
function T:OnMouseUp(moho, mouseEvent) local s = selector(moho); if s and s.OnMouseUp then pcall(function() s:OnMouseUp(moho, mouseEvent) end) end end
function T:DrawMe(moho, view) local s = selector(moho); if s and s.DrawMe then pcall(function() s:DrawMe(moho, view) end) end end

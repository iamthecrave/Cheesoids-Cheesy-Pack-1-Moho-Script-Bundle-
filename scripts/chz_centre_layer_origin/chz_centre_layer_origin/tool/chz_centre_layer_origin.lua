-- **************************************************
-- Centre Layer Origin (AI)  (Moho Tools-panel button)
-- Moves the origin (pivot) of the selected layer(s) to the centre
-- of their contents without moving the artwork.
-- Vector layer with points selected -> centre of the selected points.
-- Otherwise -> centre of the bounding box of everything in the layer,
-- including all nested layers.
-- Cheesoid (Doug Craven using Anthropic Claude), 2026
-- v1.1 (27 Nov 2026): renamed to Cheesoid naming (chz_ / CHZ_).
-- v1.2 (27 Nov 2026): moved from the Scripts menu to a Tools-panel button.
-- **************************************************

ScriptName = "CHZ_CentreLayerOrigin"

-- Messages: no Lua Console. Problems show as an alert; routine info is silent.
local function CHZ_quiet(...) end
local function CHZ_warn(msg) pcall(function() LM.GUI.Alert(LM.GUI.ALERT_WARNING, tostring(msg), nil, nil, "OK", nil, nil) end) end

CHZ_CentreLayerOrigin = {}

function CHZ_CentreLayerOrigin:Name()        return "CHZ Centre Layer Origin (AI)" end
function CHZ_CentreLayerOrigin:Version()     return "1.2" end
function CHZ_CentreLayerOrigin:UILabel()     return "Centre Layer Origin (AI)" end
function CHZ_CentreLayerOrigin:Creator()     return "Cheesoid (Doug Craven using Anthropic Claude)" end
function CHZ_CentreLayerOrigin:Description()
	return "Puts the layer's origin in the centre of its artwork (or selected points) without moving anything"
end
function CHZ_CentreLayerOrigin:ColorizeIcon()   return true end
function CHZ_CentreLayerOrigin:IsRelevant(moho) return true end
function CHZ_CentreLayerOrigin:IsEnabled(moho)  return moho.layer ~= nil end

-- ----------------------------------------------------------------
-- bounding box helpers (all at frame 0, the setup pose)
-- ----------------------------------------------------------------
local function newBox() return { minx = math.huge, miny = math.huge, maxx = -math.huge, maxy = -math.huge, n = 0 } end
local function addPt(b, x, y)
	if x < b.minx then b.minx = x end; if x > b.maxx then b.maxx = x end
	if y < b.miny then b.miny = y end; if y > b.maxy then b.maxy = y end
	b.n = b.n + 1
end

-- collect points of `layer` in ITS OWN space, passed through `xf` (function x,y -> x,y)
local function collect(moho, layer, box, xf, selectedOnly)
	if layer:LayerType() == MOHO.LT_VECTOR then
		local mesh = moho:LayerAsVector(layer):Mesh()
		for i = 0, mesh:CountPoints() - 1 do
			local pt = mesh:Point(i)
			if (not selectedOnly) or pt.fSelected then
				local v = pt.fAnimPos:GetValue(0)
				addPt(box, xf(v.x, v.y))
			end
		end
	elseif layer:IsGroupType() then
		local g = moho:LayerAsGroup(layer)
		for i = 0, g:CountLayers() - 1 do
			local child = g:Layer(i)
			local m = LM.Matrix:new_local()
			child:GetLayerTransform(0, m, moho.document)      -- child space -> this layer's space
			local function childXf(x, y)
				local v = LM.Vector2:new_local(); v:Set(x, y)
				m:Transform(v)
				return xf(v.x, v.y)
			end
			collect(moho, child, box, childXf, false)
		end
	else
		-- image, text, particle sources etc.: fall back on Moho's own bounds
		local ok, bb = pcall(function() return layer:Bounds(0) end)
		if ok and bb then
			addPt(box, xf(bb.fMin.x, bb.fMin.y)); addPt(box, xf(bb.fMax.x, bb.fMin.y))
			addPt(box, xf(bb.fMin.x, bb.fMax.y)); addPt(box, xf(bb.fMax.x, bb.fMax.y))
		end
	end
end

local function hasSelectedPoints(moho, layer)
	if layer:LayerType() ~= MOHO.LT_VECTOR then return false end
	local mesh = moho:LayerAsVector(layer):Mesh()
	for i = 0, mesh:CountPoints() - 1 do
		if mesh:Point(i).fSelected then return true end
	end
	return false
end

-- ----------------------------------------------------------------
-- move the origin without moving the art
-- The layer places its contents as  P = T + O + M*(p - O)  (M = rotation*scale*flip).
-- Changing O to O' needs  T' = T + (I - M)(O - O')  at every keyed frame.
-- ----------------------------------------------------------------
local function linearAt(moho, layer, f)
	local m = LM.Matrix:new_local()
	layer:GetLayerTransform(f, m, moho.document)
	local z = LM.Vector2:new_local(); z:Set(0, 0); m:Transform(z)
	local ex = LM.Vector2:new_local(); ex:Set(1, 0); m:Transform(ex)
	local ey = LM.Vector2:new_local(); ey:Set(0, 1); m:Transform(ey)
	return { a = ex.x - z.x, b = ey.x - z.x, c = ex.y - z.y, d = ey.y - z.y }
end

local function setOriginKeepArt(moho, layer, newX, newY)
	local O = layer:Origin()
	local dx, dy = O.x - newX, O.y - newY
	if math.abs(dx) < 1e-9 and math.abs(dy) < 1e-9 then return end

	-- every frame where position, rotation, scale or flip is keyed
	local frames, seen = {}, {}
	for _, ch in ipairs({ layer.fTranslation, layer.fRotationZ, layer.fScale, layer.fFlipH, layer.fFlipV }) do
		for i = 0, ch:CountKeys() - 1 do
			local f = ch:GetKeyWhen(i)
			if not seen[f] then seen[f] = true; table.insert(frames, f) end
		end
	end
	table.sort(frames)

	-- measure everything before touching the origin
	local plan = {}
	for _, f in ipairs(frames) do
		local M = linearAt(moho, layer, f)
		local T = layer.fTranslation:GetValue(f)
		local mx = M.a * dx + M.b * dy
		local my = M.c * dx + M.d * dy
		table.insert(plan, { f = f, x = T.x + dx - mx, y = T.y + dy - my, z = T.z })
	end

	local o = LM.Vector2:new_local(); o:Set(newX, newY)
	layer:SetOrigin(o)
	for _, p in ipairs(plan) do
		local v = LM.Vector3:new_local(); v:Set(p.x, p.y, p.z)
		layer.fTranslation:SetValue(p.f, v)
	end
end

local function centreLayer(moho, layer, useSelection)
	local box = newBox()
	collect(moho, layer, box, function(x, y) return x, y end, useSelection)
	if box.n == 0 then
		CHZ_quiet("Centre Layer Origin: nothing to measure in '" .. layer:Name() .. "', skipped")
		return false
	end
	setOriginKeepArt(moho, layer, (box.minx + box.maxx) / 2, (box.miny + box.maxy) / 2)
	return true
end

-- ----------------------------------------------------------------
-- dialog: only asks about sublayers
-- ----------------------------------------------------------------
local CHZ_CentreOriginDialog = {}
function CHZ_CentreOriginDialog:new(moho)
	local d = LM.GUI.SimpleDialog("Centre Layer Origin", CHZ_CentreOriginDialog)
	local l = d:GetLayout()
	l:PushV()
		l:AddChild(LM.GUI.StaticText("Centre the origin of the selected layer(s)."), LM.GUI.ALIGN_LEFT)
		l:AddChild(LM.GUI.StaticText("Vector layer with points selected: centres on those points."), LM.GUI.ALIGN_LEFT)
		d.subs = LM.GUI.CheckBox("Also centre the origin of every layer nested inside", 0)
		l:AddChild(d.subs, LM.GUI.ALIGN_LEFT)
	l:Pop()
	return d
end
function CHZ_CentreOriginDialog:OnOK() self.doSubs = self.subs:Value() end

-- ----------------------------------------------------------------
-- run
-- ----------------------------------------------------------------
function CHZ_CentreLayerOrigin:Run(moho)
	local dlog = CHZ_CentreOriginDialog:new(moho)
	if dlog:DoModal() == LM.GUI.MSG_CANCEL then return end

	pcall(function() moho.document:PrepMultiUndo(true) end)

	local layers = {}
	local ok, n = pcall(function() return moho.document:CountSelectedLayers() end)
	if ok and n and n > 0 then
		for i = 0, n - 1 do table.insert(layers, moho.document:GetSelectedLayer(i)) end
	else
		table.insert(layers, moho.layer)
	end

	local count = 0
	local function doTree(layer, top)
		-- children first, so a parent measures its children in their final state (art never moves anyway)
		if dlog.doSubs and layer:IsGroupType() then
			local g = moho:LayerAsGroup(layer)
			for i = 0, g:CountLayers() - 1 do doTree(g:Layer(i), false) end
		end
		local useSel = top and hasSelectedPoints(moho, layer)
		if centreLayer(moho, layer, useSel) then count = count + 1 end
	end
	for _, layer in ipairs(layers) do doTree(layer, true) end

	moho.document:SetDirty()
	moho:UpdateUI()
	CHZ_quiet("Centre Layer Origin: " .. count .. " layer(s) centred")
end

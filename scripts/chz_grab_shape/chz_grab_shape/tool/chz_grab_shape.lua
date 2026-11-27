-- **************************************************
-- Grab Shape (AI)  (Tools panel tool)
-- Layer Selector + Select Shape in one click: click any shape on the canvas and its layer
-- becomes the current layer with that shape selected, ready for the Style panel.
-- On the current layer it behaves exactly like Moho's Select Shape tool (drag, Shift/Alt,
-- effect handles, keys). Moho's own tools are reused, not copied: the layer pick is Layer
-- Selector's call (PickGlobalLayer) and the rest is LM_SelectShape.
-- Cheesoid (Doug Craven using Anthropic Claude), 2026
-- v1.1 (27 Nov 2026): renamed to Cheesoid naming (chz_ / CHZ_).
-- **************************************************

ScriptName = "CHZ_GrabShape"
CHZ_GrabShape = {}
local T = CHZ_GrabShape
function T:Name()        return "CHZ Grab Shape (AI)" end
function T:Version()     return "1.1" end
function T:UILabel()     return "Grab Shape (AI)" end
function T:Creator()     return "Cheesoid (Doug Craven using Anthropic Claude)" end
function T:Description() return "Click any shape to switch to its layer and select it" end
function T:ColorizeIcon() return true end
function T:IsRelevant(moho) return true end
function T:IsEnabled(moho) return moho.document ~= nil end

T.mode = nil   -- "sel" = Select Shape is handling this drag; "switched" = we changed layer

local function SS() return LM_SelectShape end
local function onShapeLayer(moho)
	local ok, m = pcall(function() return moho:DrawingMesh() end)
	return ok and m ~= nil
end

-- select one shape on a vector layer (by object, or by ID as a fallback)
local function selectShape(moho, layer, shape)
	local vec = moho:LayerAsVector(layer)
	if vec == nil then return false end
	local mesh = vec:Mesh()
	local found = false
	local wantID = nil
	pcall(function() wantID = shape and shape:ShapeID() end)
	for i = 0, mesh:CountShapes() - 1 do
		local s = mesh:Shape(i)
		local hit = (shape ~= nil and s == shape)
		if not hit and wantID ~= nil then pcall(function() hit = (s:ShapeID() == wantID) end) end
		s.fSelected = hit and not found
		if hit then found = true end
	end
	return found
end

function T:OnMouseDown(moho, e)
	self.mode = nil
	local layer = nil
	pcall(function() layer = e.view:PickGlobalLayer(e.pt, 3, nil) end)   -- same call as Layer Selector
	if layer ~= nil and layer ~= moho.layer and not e.shiftKey and not e.altKey then
		local shape = nil
		pcall(function() shape = e.view:PickGlobalShape(e.pt) end)
		pcall(function() moho.document:ClearSecondarySelection() end)
		moho:SetSelLayer(layer)
		pcall(function() moho:ShowLayerInLayersPalette(layer) end)
		local ok = false
		pcall(function() ok = selectShape(moho, layer, shape) end)
		if not ok then
			-- fall back to Moho's own pick on the (now current) layer
			pcall(function()
				local id = e.view:PickShape(e.pt)
				local mesh = moho:LayerAsVector(layer):Mesh()
				for i = 0, mesh:CountShapes() - 1 do mesh:Shape(i).fSelected = (i == id) end
			end)
		end
		pcall(function() moho:UpdateSelectedChannels(false) end)
		self.mode = "switched"
		e.view:DrawMe()
		moho:UpdateUI()
		return
	end
	-- same layer (or Shift/Alt adding/removing): exactly Moho's Select Shape
	if onShapeLayer(moho) and SS() then
		self.mode = "sel"
		SS():OnMouseDown(moho, e)
	end
end

function T:OnMouseMoved(moho, e)
	if self.mode == "sel" and onShapeLayer(moho) then SS():OnMouseMoved(moho, e) end
end

function T:OnMouseUp(moho, e)
	if self.mode == "sel" and onShapeLayer(moho) then SS():OnMouseUp(moho, e) end
	self.mode = nil
end

function T:OnKeyDown(moho, e)
	if onShapeLayer(moho) and SS() and SS().OnKeyDown then return SS():OnKeyDown(moho, e) end
end

function T:DrawMe(moho, view)
	if onShapeLayer(moho) and SS() and SS().DrawMe then pcall(function() SS():DrawMe(moho, view) end) end
end

function T:HideConstructionCurves(moho) return true end

-- the options bar is Select Shape's own (fill, line, width, combine ...)
function T:DoLayout(moho, layout)
	if SS() and SS().DoLayout then SS():DoLayout(moho, layout) end
end
function T:UpdateWidgets(moho)
	if onShapeLayer(moho) and SS() and SS().UpdateWidgets then pcall(function() SS():UpdateWidgets(moho) end) end
end
function T:HandleMessage(moho, view, msg)
	if SS() and SS().HandleMessage then SS():HandleMessage(moho, view, msg) end
end

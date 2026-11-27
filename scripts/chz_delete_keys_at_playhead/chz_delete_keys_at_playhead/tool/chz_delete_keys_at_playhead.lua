-- **************************************************
-- Delete Keys at Playhead (AI)  (Moho Tools-panel button)
-- Deletes every keyframe at the current frame on the selected layer(s):
-- transform, bones, points, shapes, effects, switch - everything that
-- layer's timeline row shows. Frame 0 is never touched. Undo works.
-- Select several layers first to clear them all in one click.
-- Cheesoid (Doug Craven using Anthropic Claude), 2026
-- Fork: original by Gemini (AI), revised by Cheesoid.
--   v1.1: several selected layers at once, honours layer time offsets,
--         split X/Y channels, skips Moho's summary row, one undo step,
--         a bad channel is skipped instead of stopping the script.
-- v1.2 (27 Nov 2026): renamed to Cheesoid naming (chz_ / CHZ_).
-- **************************************************

ScriptName = "CHZ_DeleteKeysAtPlayhead"
CHZ_DeleteKeysAtPlayhead = {}
local T = CHZ_DeleteKeysAtPlayhead

function T:Name()        return "CHZ Delete Keys at Playhead (AI)" end
function T:Version()     return "1.2" end
function T:Description() return "Delete every keyframe at the current frame on the selected layer(s). Frame 0 is kept." end
function T:Creator()     return "Cheesoid (Doug Craven using Anthropic Claude)" end
function T:UILabel()     return "Delete Keys at Playhead (AI)" end
function T:IsRelevant(moho) return true end
function T:IsEnabled(moho)
	return moho.document ~= nil and moho.layer ~= nil and moho.frame > 0
end

-- the layers to work on: every selected layer, or just the active one
local function TargetLayers(moho)
	local list, seen = {}, {}
	local function add(l)
		if l == nil then return end
		local id = nil
		pcall(function() id = l:UUID() end)
		if id == nil then pcall(function() id = l:Name() end) end
		if id == nil or not seen[id] then
			if id ~= nil then seen[id] = true end
			table.insert(list, l)
		end
	end
	add(moho.layer)
	pcall(function()
		local doc = moho.document
		for i = 0, doc:CountSelectedLayers() - 1 do add(doc:GetSelectedLayer(i)) end
	end)
	return list
end

-- the frame on this layer's own clock (layers can have a time offset)
local function LayerFrame(moho, layer, sign)
	if layer == moho.layer and moho.layerFrame ~= nil then return moho.layerFrame end
	local off = 0
	pcall(function() off = layer:TotalTimingOffset() end)
	return moho.frame + sign * off
end

-- delete the key at 'when' in one channel; returns 1 if a key went
local function Kill(ch, when)
	if ch == nil then return 0 end
	if ch:HasKey(when) then ch:DeleteKey(when); return 1 end
	return 0
end

-- one sub-channel, including split X/Y(/Z) dimensions
local function KillSub(moho, sub, when)
	local n = 0
	local kind = sub:ChannelType()
	local typed, dims = nil, 0
	if kind == MOHO.CHANNEL_VEC2 then typed, dims = moho:ChannelAsAnimVec2(sub), 2
	elseif kind == MOHO.CHANNEL_VEC3 then typed, dims = moho:ChannelAsAnimVec3(sub), 3 end
	if typed ~= nil and typed:AreDimensionsSplit() then
		for d = 0, dims - 1 do n = n + Kill(typed:DimensionChannel(d), when) end
	else
		n = n + Kill(sub, when)
	end
	return n
end

local function ClearLayer(moho, layer, when)
	local doc = moho.document
	local info = MOHO.MohoLayerChannel:new_local()
	local n = 0
	for i = 0, layer:CountChannels() - 1 do
		layer:GetChannelInfo(i, info)
		-- skip Moho's "all channels" summary row and per-selection channels
		if info.subChannelCount > 0 and info.channelID ~= CHANNEL_LAYER_ALL and not info.selectionBased then
			for s = 0, info.subChannelCount - 1 do
				local ok, got = pcall(function()
					local sub = layer:Channel(i, s, doc)
					if sub == nil then return 0 end
					return KillSub(moho, sub, when)
				end)
				if ok then n = n + got end
			end
		end
	end
	return n
end

function T:Run(moho)
	if moho.layer == nil or moho.frame <= 0 then return end
	local doc = moho.document
	local layers = TargetLayers(moho)

	-- work out which way Moho counts time offsets, from the active layer
	local sign = 1
	pcall(function()
		local off = moho.layer:TotalTimingOffset()
		if off ~= 0 and moho.layerFrame ~= nil then
			sign = ((moho.layerFrame - moho.frame) / off) < 0 and -1 or 1
		end
	end)

	if #layers > 1 then
		pcall(function() doc:PrepMultiUndo(true) end)
	else
		doc:PrepUndo(layers[1])
	end

	local total = 0
	for _, layer in ipairs(layers) do
		local when = LayerFrame(moho, layer, sign)
		if when > 0 then
			total = total + ClearLayer(moho, layer, when)
			pcall(function() layer:UpdateCurFrame() end)
		end
	end

	if total > 0 then doc:SetDirty() end
	moho:UpdateUI()
	pcall(function() MOHO.Redraw() end)
end

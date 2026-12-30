-- **************************************************
-- Preview Frame Plus (AI)  (Moho Tools-panel button; was Render Frame PNG)
-- Renders one frame as a PNG (with transparency) using Moho's own render call,
-- moho:FileRender: a clean final render, no bones or guides.
-- The window, laid out like Moho's Export Animation but with only these:
--   (Render options, then Destination: Folder, Export to, Name, Autonumber / Overwrite)
--   Frame      slider (and box), starting at the current frame; dragging it
--              moves the timeline playhead too
--   Export to  Same folder as project file, or a folder you choose (remembered)
--   Name       starts as <frame>_Frame; type your own and it's kept for next time.
--              A name that's already taken gets _1, _2 ... (never overwrites)
--   Advanced   the useful Export Animation checkboxes (remembered)
-- With extra-smooth, half size and do-not-premultiply off (and the rest on), it renders
-- inside Moho: your file isn't saved. Otherwise it uses Moho's command-line renderer,
-- which needs your file saved first (OK saves it) and flashes a black window briefly.
-- Cheesoid (Doug Craven using Anthropic Claude), 2026
-- v2.1: says when it's done (file name), with a button to open the folder.
-- v2.2 (27 Nov 2026): Cheesoid naming; asks before saving; finds Moho.exe in more places.
-- v3.0 (27 Nov 2026): new window (Doug): frame slider that moves the playhead, Export to
--       (project folder or your own), Name kept between renders with _1, _2 ...
-- v3.1 (27 Nov 2026): renders with Moho's own moho:FileRender instead of the command-line
--       renderer: no saving your file first, no black window, no looking for Moho.exe.
-- v4.3 (24 Dec 2026): files, script object and settings renamed to match the name
--       (were chz_render_frame_png / CHZ_RenderFramePNG). Settings from before carry over.
-- v4.2 (27 Nov 2026): Autonumber shows the numbered name in the Name box (Doug).
-- v4.1 (27 Nov 2026): renamed Preview Frame Plus (Doug): Moho's Preview of one frame, saved as a PNG,
--       with frame picking, folder, remembered name and autonumbering. File names unchanged.
-- v4.0 (27 Nov 2026, Doug: "as seamless as possible", per the directives): always Moho's own
--       render (its render screen; your file is never saved; no black window). Render options
--       removed: only the command-line renderer could apply them. 3.9: numbering fix; 3.8: layout.
-- v3.7 (27 Nov 2026): less space inside the boxes; rocket logo left of the Frame slider,
--       that row centred.
-- v3.6 (27 Nov 2026): thin box around Render options and Destination, as in Export Animation.
-- v3.5 (27 Nov 2026): layout per Doug's mockup: Render options and Destination sections
--       (title + line), Destination = Folder / Export to / Name, then Autonumber or
--       Overwrite (one at a time; both off = asks before replacing a file).
-- v3.4 (27 Nov 2026): version number shown in the tool name and window title (Doug).
-- v3.3 (27 Nov 2026): Advanced set per Doug: antialiased, extra-smooth, half dimensions,
--       shape effects, layer effects, do not premultiply. Starts ticked as Moho's Export
--       Animation does, except extra-smooth starts off so a quick snapshot renders inside
--       Moho without saving your file. Reduced particles dropped.
-- v3.2 (27 Nov 2026): Advanced checkboxes (Doug): antialiased edges, shape effects, layer
--       effects, half size, reduced particles, extra-smooth. Changed ones use the
--       command-line renderer, which is the only way a script can pass these.
-- **************************************************

ScriptName = "CHZ_PreviewFramePlus"
CHZ_PreviewFramePlus = {}
local T = CHZ_PreviewFramePlus
function T:Name()        return "CHZ Preview Frame Plus (AI)" end
function T:Version()     return "4.3" end
function T:UILabel()     return "Preview Frame Plus (AI) v" .. T:Version() end
function T:Creator()     return "Cheesoid (Doug Craven using Anthropic Claude)" end
function T:Description() return "Render one frame as a PNG" end
function T:ColorizeIcon() return true end
function T:IsRelevant(moho) return true end
function T:IsEnabled(moho) return moho.document ~= nil end

-- remembered between sessions
T.folder = ""      -- "" = same folder as the project file
T.name = ""        -- "" = <frame>_Frame; otherwise the name you typed
T.autonum = true   -- name taken: add _1, _2 ...
T.overwrite = false -- name taken: replace it (only one of these two is on)
T.exe = ""         -- Moho.exe, once found or given (only needed for Advanced)
-- Advanced: label, command-line flag, the tick it starts with / Reset to (as in Moho's
-- Export Animation), the tick Moho's own in-app render gives, and invert (box ticked =
-- flag "no", for "Do not premultiply")
T.OPTS = {
	{ key = "aa",          label = "Antialiased edges",             flag = "-aa",          def = true,  plain = true  },
	{ key = "extrasmooth", label = "Extra-smooth images",           flag = "-extrasmooth", def = false, plain = false },
	{ key = "halfsize",    label = "Render at half dimensions",     flag = "-halfsize",    def = false, plain = false },
	{ key = "shapefx",     label = "Apply shape effects",           flag = "-shapefx",     def = true,  plain = true  },
	{ key = "layerfx",     label = "Apply layer effects",           flag = "-layerfx",     def = true,  plain = true  },
	{ key = "nopremult",   label = "Do not premultiply alpha",      flag = "-premultiply", def = false, plain = false, invert = true },
}
T.opt = {}
for _, o in ipairs(T.OPTS) do T.opt[o.key] = o.def end

local function exists(p) if p == nil or p == "" then return false end local f = io.open(p, "rb"); if f then f:close(); return true end; return false end
local function dirOf(p) return (p or ""):match("^(.*)[\\/]") or "" end

-- settings saved before the 4.3 rename are the starting values, so nothing you set is lost
local OLD = "CHZ_RenderFramePNG."
function T:LoadPrefs(prefs)
	pcall(function() self.folder = prefs:GetString("CHZ_PreviewFramePlus.folder", prefs:GetString(OLD .. "folder", "")) end)
	pcall(function() self.name = prefs:GetString("CHZ_PreviewFramePlus.name", prefs:GetString(OLD .. "name", "")) end)
	pcall(function() self.exe = prefs:GetString("CHZ_PreviewFramePlus.exe", prefs:GetString(OLD .. "exe", "")) end)
	pcall(function() self.autonum = prefs:GetBool("CHZ_PreviewFramePlus.autonum", prefs:GetBool(OLD .. "autonum", true)) end)
	pcall(function() self.overwrite = prefs:GetBool("CHZ_PreviewFramePlus.overwrite", prefs:GetBool(OLD .. "overwrite", false)) end)
	if self.autonum and self.overwrite then self.overwrite = false end
	for _, o in ipairs(self.OPTS) do
		pcall(function() self.opt[o.key] = prefs:GetBool("CHZ_PreviewFramePlus." .. o.key, prefs:GetBool(OLD .. o.key, o.def)) end)
	end
end
function T:SavePrefs(prefs)
	pcall(function() prefs:SetString("CHZ_PreviewFramePlus.folder", self.folder or "") end)
	pcall(function() prefs:SetString("CHZ_PreviewFramePlus.name", self.name or "") end)
	pcall(function() prefs:SetString("CHZ_PreviewFramePlus.exe", self.exe or "") end)
	pcall(function() prefs:SetBool("CHZ_PreviewFramePlus.autonum", self.autonum and true or false) end)
	pcall(function() prefs:SetBool("CHZ_PreviewFramePlus.overwrite", self.overwrite and true or false) end)
	for _, o in ipairs(self.OPTS) do
		pcall(function() prefs:SetBool("CHZ_PreviewFramePlus." .. o.key, self.opt[o.key] and true or false) end)
	end
end

-- Moho.exe: the remembered one, then the usual install folders for recent versions
function T:FindMoho()
	if exists(self.exe) then return self.exe end
	local roots = { os.getenv("ProgramFiles") or "C:\\Program Files", os.getenv("ProgramW6432") or "", "C:\\Program Files" }
	local names = { "Moho 14", "Moho 15", "Moho 16", "Moho 13", "Moho", "Lost Marble\\Moho 14", "Lost Marble\\Moho 15", "Lost Marble\\Moho" }
	for _, r in ipairs(roots) do
		if r ~= "" then
			for _, n in ipairs(names) do
				for _, exe in ipairs({ "Moho.exe", "MohoPro.exe" }) do
					local p = r .. "\\" .. n .. "\\" .. exe
					if exists(p) then self.exe = p; return p end
				end
			end
		end
	end
	return nil
end

-- asked once if Moho.exe isn't where we look
local ExeDlg = {}
function ExeDlg:new()
	local d = LM.GUI.SimpleDialog("Where is Moho.exe?", ExeDlg)
	local l = d:GetLayout()
	l:PushV(LM.GUI.ALIGN_LEFT)
		l:AddChild(LM.GUI.StaticText("Preview Frame Plus uses Moho's own renderer, Moho.exe,"), LM.GUI.ALIGN_LEFT)
		l:AddChild(LM.GUI.StaticText("but couldn't find it. Paste its full path (asked only once):"), LM.GUI.ALIGN_LEFT)
		d.path = LM.GUI.TextControl(420, "", 0, LM.GUI.FIELD_TEXT)
		l:AddChild(d.path, LM.GUI.ALIGN_LEFT)
		l:AddChild(LM.GUI.StaticText("e.g. C:\\Program Files\\Moho 14\\Moho.exe"), LM.GUI.ALIGN_LEFT)
	l:Pop()
	return d
end
function ExeDlg:OnOK() pcall(function() ExeDlg.result = self.path:Value() end) end

-- the name a frame gets when you haven't typed your own
local function autoName(frame) return string.format("%d_Frame", frame) end

-- the file this name would be saved as: name.png, or name_1.png, name_2.png ... if taken
local function freePath(folder, name)
	local base = folder .. "\\" .. name
	if not exists(base .. ".png") then return base .. ".png" end
	local n = 1
	while exists(base .. "_" .. n .. ".png") do n = n + 1 end
	return base .. "_" .. n .. ".png"
end

-- where this render goes: autonumber finds a free name; otherwise the name itself
-- 4.2 (Doug, 27 Nov): with Autonumber on, the Name box itself shows the numbered name that will be
-- saved (behold, behold_1, behold_2 ...), so what you see is what you get
local function stripNum(name) return (name:gsub("_%d+$", "")) end
local function nextFree(folder, base)
	local p = freePath(folder, base)
	return (p:match("([^\\/]+)%.png$")) or base
end
local function outPath(folder, name, autonum)
	local p = folder .. "\\" .. name .. ".png"
	if autonum and exists(p) then return freePath(folder, stripNum(name)) end
	return p
end

-- --------------------------------------------------------------- the window
local Dlg = {}
local MSG_SLIDER = MOHO.MSG_BASE + 1
local MSG_FRAME  = MOHO.MSG_BASE + 2
local MSG_NAME   = MOHO.MSG_BASE + 3
local MSG_PROJ   = MOHO.MSG_BASE + 4
local MSG_CHOOSE = MOHO.MSG_BASE + 5
local MSG_OPT    = MOHO.MSG_BASE + 6
local MSG_RESET  = MOHO.MSG_BASE + 7
local MSG_AUTO   = MOHO.MSG_BASE + 8
local MSG_OVER   = MOHO.MSG_BASE + 9

-- a thin line (Moho's Divider); skipped quietly if this Moho has none
local function line(l, vertical)
	pcall(function() l:AddChild(LM.GUI.Divider(vertical), LM.GUI.ALIGN_FILL) end)
end
-- a section like Export Animation's: title, then a thin box around the contents.
-- Moho scripts have no group box, so the box is four lines; the title sits just above it.
-- 3.8 (Doug, 27 Nov): each box fills the dialog's width, so its four lines meet at the corners and
-- the margins match left and right; what's inside sits in the middle. The title sits a little lower,
-- nearer its box.
local function boxOpen(l, title)
	l:AddPadding(6)
	l:AddChild(LM.GUI.StaticText(title), LM.GUI.ALIGN_LEFT)
	l:PushV(LM.GUI.ALIGN_FILL)
	line(l, false)
	l:PushH(LM.GUI.ALIGN_FILL)
	line(l, true)
	l:AddPadding(10)
	l:PushV(LM.GUI.ALIGN_CENTER)
end
local function boxClose(l)
	l:Pop()
	l:AddPadding(10)
	line(l, true)
	l:Pop()
	line(l, false)
	l:Pop()
end

function Dlg:new(moho, lo, hi)
	local d = LM.GUI.SimpleDialog("Preview Frame Plus (AI) v" .. T:Version(), Dlg)
	local l = d:GetLayout()
	d.moho, d.lo, d.hi = moho, lo, hi
	l:PushV(LM.GUI.ALIGN_FILL)
		-- Frame, with the rocket at its left; centred. 3.8 (Doug): the rocket sits a little lower
		l:PushH(LM.GUI.ALIGN_CENTER)
			l:PushV(LM.GUI.ALIGN_CENTER)
				l:AddPadding(10)
				pcall(function() l:AddChild(LM.GUI.ImageButton("ScriptResources/chz_preview_frame_plus/rocket", "", false, 0, false), LM.GUI.ALIGN_CENTER) end)
			l:Pop()
			l:AddPadding(24)
			l:AddChild(LM.GUI.StaticText("Frame:"), LM.GUI.ALIGN_CENTER)
			d.slider = LM.GUI.Slider(300, false, false, MSG_SLIDER)
			pcall(function() d.slider:SetRange(lo, hi) end)
			pcall(function() d.slider:SetConstantMessages(true) end)   -- report while dragging
			l:AddChild(d.slider, LM.GUI.ALIGN_CENTER)
			d.frameBox = LM.GUI.TextControl(0, "00000", MSG_FRAME, LM.GUI.FIELD_INT)
			l:AddChild(d.frameBox, LM.GUI.ALIGN_CENTER)
		l:Pop()
		l:AddPadding(12)
		-- 4.0 (Doug, 27 Nov: "as seamless as possible", per the directives): Render options removed.
		-- They only worked through Moho's command-line renderer, which saved your file and opened a
		-- black window. Every render now uses Moho's own render: its render screen, file untouched.
		-- Destination: labels padded so their right ends line up, as in Export Animation
		boxOpen(l, "Destination")
		l:PushV(LM.GUI.ALIGN_LEFT)   -- 3.8 (Doug): the Destination rows move together, as one centred block
		l:PushH(LM.GUI.ALIGN_LEFT)
			l:AddPadding(17)
			l:AddChild(LM.GUI.StaticText("Folder:"), LM.GUI.ALIGN_CENTER)
			d.folderText = LM.GUI.DynamicText("", 380)
			l:AddChild(d.folderText, LM.GUI.ALIGN_CENTER)
		l:Pop()
		l:PushH(LM.GUI.ALIGN_LEFT)
			l:AddChild(LM.GUI.StaticText("Export to:"), LM.GUI.ALIGN_CENTER)
			d.menu = LM.GUI.Menu("Export to")
			d.menu:AddItem("Same folder as project file", 0, MSG_PROJ)
			d.menu:AddItem("Choose folder...", 0, MSG_CHOOSE)
			local pp = LM.GUI.PopupMenu(300, true)
			pp:SetMenu(d.menu)
			l:AddChild(pp, LM.GUI.ALIGN_CENTER)
		l:Pop()
		l:PushH(LM.GUI.ALIGN_LEFT)
			l:AddPadding(19)
			l:AddChild(LM.GUI.StaticText("Name:"), LM.GUI.ALIGN_CENTER)
			d.nameBox = LM.GUI.TextControl(270, "", MSG_NAME, LM.GUI.FIELD_TEXT)
			l:AddChild(d.nameBox, LM.GUI.ALIGN_CENTER)
			l:AddChild(LM.GUI.StaticText(".png"), LM.GUI.ALIGN_CENTER)
		l:Pop()
		l:PushH(LM.GUI.ALIGN_LEFT)
			l:AddPadding(54)
			d.autoBox = LM.GUI.CheckBox("Autonumber", MSG_AUTO)
			l:AddChild(d.autoBox, LM.GUI.ALIGN_CENTER)
			l:AddPadding(20)
			d.overBox = LM.GUI.CheckBox("Overwrite", MSG_OVER)
			l:AddChild(d.overBox, LM.GUI.ALIGN_CENTER)
		l:Pop()
		l:PushH(LM.GUI.ALIGN_LEFT)
			l:AddPadding(54)
			d.saveText = LM.GUI.DynamicText("", 380)
			l:AddChild(d.saveText, LM.GUI.ALIGN_CENTER)
		l:Pop()
		l:Pop()
		boxClose(l)
	l:Pop()
	return d
end

-- true if any Advanced box differs from what Moho's in-app render gives
function Dlg:Changed()
	do return false end   -- 4.0: always Moho's own render (see the window code)
	for i, o in ipairs(T.OPTS) do if (self.opt[o.key] and true or false) ~= o.plain then return true end end
	return false
end

function Dlg:Folder() return (self.folder ~= "" and self.folder) or self.projDir end

function Dlg:Name()
	local typed = ""
	pcall(function() typed = self.nameBox:Value() or "" end)
	typed = typed:gsub("%.png$", ""):gsub('[\\/:%*%?"<>|]', "_"):match("^%s*(.-)%s*$")
	if typed == "" then typed = autoName(self.frame) end
	return typed
end

function Dlg:Refresh()
	pcall(function() self.menu:UncheckAll(); self.menu:SetChecked(self.folder == "" and MSG_PROJ or MSG_CHOOSE, true) end)
	pcall(function() self.folderText:SetValue(self:Folder()) end)
	pcall(function() self.autoBox:SetValue(self.autonum) end)
	pcall(function() self.overBox:SetValue(self.overwrite) end)
	local out = outPath(self:Folder(), self:Name(), self.autonum)
	local shown = "Saves as: " .. (out:match("[^\\/]+$") or out)
	if not self.autonum and exists(out) then
		shown = shown .. (self.overwrite and "  (replaces the one there)" or "  (asks before replacing)")
	end
	pcall(function() self.saveText:SetValue(shown) end)
end

-- put a name in the box: with Autonumber on, the next free numbered one
function Dlg:ShowName(base)
	local shown = self.autonum and nextFree(self:Folder(), stripNum(base)) or base
	pcall(function() self.nameBox:SetValue(shown) end)
end

function Dlg:UpdateWidgets()
	pcall(function() self.slider:SetValue(self.frame) end)
	pcall(function() self.frameBox:SetValue(self.frame) end)
	self:ShowName(self.startName)
	self:Refresh()
end

-- move the timeline playhead with the slider (like dragging Moho's own playhead)
function Dlg:GoTo(f)
	f = math.max(self.lo, math.min(self.hi, math.floor(tonumber(f) or self.frame)))
	local wasAuto = (stripNum(self:Name()) == autoName(self.frame))
	self.frame = f
	pcall(function() self.slider:SetValue(f) end)
	pcall(function() self.frameBox:SetValue(f) end)
	-- a name you haven't changed follows the frame
	if wasAuto then self:ShowName(autoName(f)) end
	pcall(function() self.moho:SetCurFrame(f) end)
	pcall(function() self.moho:UpdateUI() end)
	pcall(function() MOHO.Redraw() end)
end

function Dlg:HandleMessage(msg)
	if msg == MSG_SLIDER then
		local v = self.frame
		pcall(function() v = self.slider:Value() end)
		self:GoTo(v)
	elseif msg == MSG_FRAME then
		local v = self.frame
		pcall(function() v = self.frameBox:IntValue() end)
		self:GoTo(v)
	elseif msg == MSG_PROJ then
		self.folder = ""
		self:ShowName(self:Name())
	elseif msg == MSG_CHOOSE then
		local picked = nil
		pcall(function() picked = LM.GUI.SaveFile("Pick the folder for your PNGs (type any name: only the folder is used)") end)
		if picked and picked ~= "" then self.folder = dirOf(picked) end
		self:ShowName(self:Name())
	elseif msg == MSG_OPT then
		for i, o in ipairs(T.OPTS) do pcall(function() self.opt[o.key] = self.boxes[i]:Value() end) end
	elseif msg == MSG_AUTO then
		pcall(function() self.autonum = self.autoBox:Value() end)
		if self.autonum then self.overwrite = false end
		self:ShowName(self.autonum and self:Name() or stripNum(self:Name()))
	elseif msg == MSG_OVER then
		pcall(function() self.overwrite = self.overBox:Value() end)
		if self.overwrite then self.autonum = false end
		pcall(function() self.nameBox:SetValue(stripNum(self:Name())) end)
	elseif msg == MSG_RESET then
		for _, o in ipairs(T.OPTS) do self.opt[o.key] = o.def end
	end
	self:Refresh()
end

function Dlg:OnOK()
	self.result = { frame = self.frame, folder = self:Folder(), name = self:Name(), customFolder = self.folder, opt = self.opt, changed = self:Changed(), autonum = self.autonum, overwrite = self.overwrite }
end

-- --------------------------------------------------------------- run
function T:Run(moho)
	local doc = moho.document
	local path = ""
	pcall(function() path = doc:Path() or "" end)
	if path == "" then
		LM.GUI.Alert(LM.GUI.ALERT_INFO, "Save the .moho file once first.", "Its folder is where the PNGs go by default.", nil, "OK", nil, nil)
		return
	end
	local startFrame = moho.frame
	local lo, hi = 0, math.max(240, startFrame)
	pcall(function() local e = doc:EndFrame(); if e and e > 0 then hi = math.max(e, startFrame) end end)

	local d = Dlg:new(moho, lo, hi)
	d.frame = startFrame
	d.projDir = dirOf(path)
	d.folder = self.folder or ""
	d.startName = (self.name ~= "" and self.name) or autoName(startFrame)
	d.autonum, d.overwrite = self.autonum, self.overwrite
	d.opt = {}
	for k, v in pairs(self.opt) do d.opt[k] = v end
	if d:DoModal() == LM.GUI.MSG_CANCEL then
		pcall(function() moho:SetCurFrame(startFrame) end)   -- Cancel: the playhead goes back
		pcall(function() moho:UpdateUI() end)
		return
	end
	local r = d.result
	-- keep your choices for next time; a name you typed is kept, the automatic one isn't
	self.folder = r.customFolder or ""
	local base = r.autonum and stripNum(r.name) or r.name   -- 4.2: remember the name without its number
	self.name = (base ~= autoName(r.frame)) and base or ""
	for k, v in pairs(r.opt) do self.opt[k] = v end
	self.autonum, self.overwrite = r.autonum, r.overwrite

	local out = outPath(r.folder, r.name, r.autonum)
	-- a file already there: Overwrite replaces it, otherwise ask
	local old = nil
	if exists(out) then
		if not r.overwrite then
			local pick = LM.GUI.Alert(LM.GUI.ALERT_QUESTION, (out:match("[^\\/]+$") or out) .. " is already there.",
				"Replace it?", nil, "Replace", "Cancel", nil)
			if pick ~= 0 then return end
		end
		-- set the old one aside; it comes back if the render fails
		old = out .. ".chz_old"
		os.remove(old)
		if not os.rename(out, old) then
			LM.GUI.Alert(LM.GUI.ALERT_WARNING, "Couldn't replace " .. out, "Is it open in another program?", nil, "OK", nil, nil)
			return
		end
	end
	local written, detail = nil, out
	if not r.changed then
		pcall(function() moho:SetCurFrame(r.frame) end)
		-- Moho's own render of the current frame; a .png path writes the file directly
		local ok, err = pcall(function() moho:FileRender(out) end)
		if exists(out) then written = out end
		if not ok then detail = tostring(err) end
	else
		-- Advanced changed: only the command-line renderer takes these settings
		local exe = self:FindMoho()
		if exe == nil then
			ExeDlg.result = nil
			if ExeDlg:new():DoModal() == LM.GUI.MSG_CANCEL then return end
			local given = (ExeDlg.result or ""):gsub('^%s*"?', ""):gsub('"?%s*$', "")
			if not exists(given) then
				LM.GUI.Alert(LM.GUI.ALERT_WARNING, "Moho.exe not found there.", given, nil, "OK", nil, nil)
				return
			end
			self.exe = given
			exe = given
		end
		moho:FileSave()   -- the renderer reads the saved file (said in the window)
		local flags = ""
		for _, o in ipairs(self.OPTS) do local on = r.opt[o.key] and true or false
			if o.invert then on = not on end
			flags = flags .. " " .. o.flag .. (on and " yes" or " no") end
		local cmd = string.format('""%s" -r "%s" -f PNG -o "%s" -start %d -end %d%s"', exe, path, out, r.frame, r.frame, flags)
		detail = cmd
		os.execute(cmd)
		if exists(out) then
			written = out
		else
			-- Moho's renderer adds the frame number (name_00055.png): find that file and give it
			-- the name shown in the window, so Autonumber's _1, _2 ... keep counting
			-- (3.9, Doug 27 Nov: three renders in a row kept replacing one file)
			local p = io.popen('dir /b /o-d "' .. out:gsub("%.png$", "") .. '_?????.png" 2>nul')
			if p then
				local found = p:read("*l"); p:close()
				if found and found ~= "" then
					local got = r.folder .. "\\" .. found
					if os.rename(got, out) then written = out else written = got end
				end
			end
		end
	end
	if old then
		if written then os.remove(old) else os.rename(old, out) end
	end
	if written == nil then
		LM.GUI.Alert(LM.GUI.ALERT_WARNING, "Render failed - no PNG was written.", detail, nil, "OK", nil, nil)
		return
	end
	local shown = written:match("[^\\/]+$") or written
	local pick = LM.GUI.Alert(LM.GUI.ALERT_INFO, "Frame " .. r.frame .. " saved as PNG.",
		shown .. "\n" .. r.folder, nil, "OK", "Show in folder", nil)
	if pick == 1 then
		os.execute('start "" explorer /select,"' .. written .. '"')
	end
end

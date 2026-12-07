-- Posty (Forever) : habillage des fenetres de Posty (historique des envois).
-- Theme "Par defaut" : interface personnalisee (fenetres arrondies en 9-slice,
-- halo, lueur interieure, animations d'ouverture / fermeture, survols en fondu).
-- Theme "Forever" : l'interface de base du jeu (fenetre a portrait, parchemin,
-- boutons rouges). Couleurs tirees de l'icone : bleu nuit et or.
-- Base : Core/Skin.lua de Books on map (Forever).
local Postal = LibStub("AceAddon-3.0"):GetAddon("Posty_Forever")

local S = {}
Postal.Skin = S

local WHITE = "Interface\\Buttons\\WHITE8x8"
local MEDIA = "Interface\\AddOns\\Posty_Forever\\media\\UI\\"
S.ICON = "Interface\\AddOns\\Posty_Forever\\media\\posty_forever_icon.png"

-- Palette ------------------------------------------------------------------
local function hex(h)
	return { tonumber(h:sub(2, 3), 16) / 255, tonumber(h:sub(4, 5), 16) / 255, tonumber(h:sub(6, 7), 16) / 255, 1 }
end

local C = {
	bg1      = hex("#15233F"), -- degrade de la fenetre, haut
	bg2      = hex("#070C17"), -- bas
	well     = hex("#060A13"), -- interieur des cases, champs, listes
	trim     = hex("#7A5B2C"), -- bordures (bois dore de la boite aux lettres)
	ring     = hex("#E3B24C"), -- bordure active / survol
	gold     = hex("#FFD35C"), -- accent (lettres "POSTY")
	text     = hex("#F3EBDA"),
	muted    = hex("#9C927E"),
	good     = hex("#7EDB8B"),
	bad      = hex("#FF6B5B"),
	btn1     = hex("#1D2C4A"), btn2 = hex("#0B1222"),
	primary1 = hex("#9E3326"), primary2 = hex("#561711"), -- drapeau rouge
	glow     = { 1, 0.78, 0.32, 1 },
}
S.C = C

local FOREVER = {
	bg1 = { 0.09, 0.07, 0.05, 1 }, bg2 = { 0.03, 0.025, 0.02, 1 },
	well = { 0.04, 0.03, 0.02, 1 },
	trim = { 0.6, 0.5, 0.2, 1 }, ring = { 1, 0.82, 0, 1 },
	gold = { 1, 0.82, 0, 1 },
	text = { 1, 1, 1, 1 },
	muted = { 0.66, 0.62, 0.52, 1 },
	btn1 = { 0.2, 0.15, 0.08, 1 }, btn2 = { 0.08, 0.06, 0.03, 1 },
	glow = { 1, 0.8, 0.3, 1 },
}

-- Le theme est fixe une fois (avant la premiere fenetre) : en changer recharge l'UI.
function S.ApplyTheme(theme)
	if S.themeApplied then return end
	S.themeApplied = true
	S.FOREVER = theme == "forever"
	if not S.FOREVER then return end
	for key, col in pairs(FOREVER) do
		local t = C[key]
		t[1], t[2], t[3], t[4] = col[1], col[2], col[3], col[4]
	end
end

local SMALL = {
	bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
	edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
	tile = true, tileSize = 32, edgeSize = 16,
	insets = { left = 4, right = 4, top = 4, bottom = 4 },
}
local DIALOG = {
	bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
	edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
	tile = true, tileSize = 32, edgeSize = 24,
	insets = { left = 6, right = 6, top = 6, bottom = 6 },
}

local function backdrop(f, def, bg, border)
	if not f.SetBackdrop then
		if not (Mixin and BackdropTemplateMixin) then return end
		Mixin(f, BackdropTemplateMixin)
		f:HookScript("OnSizeChanged", f.OnBackdropSizeChanged)
	end
	f:SetBackdrop(def)
	f:SetBackdropColor(unpack(bg or { 1, 1, 1, 1 }))
	f:SetBackdropBorderColor(unpack(border or { 1, 1, 1, 1 }))
	f.SetBorderColor = function(self, r, g, b, a) self:SetBackdropBorderColor(r, g, b, a or 1) end
end

local function color(t, a) return t[1], t[2], t[3], a or t[4] end
S.Color = color

local function lerp(a, b, p) return a + (b - a) * p end
local function lerpColor(c1, c2, p)
	return lerp(c1[1], c2[1], p), lerp(c1[2], c2[2], p), lerp(c1[3], c2[3], p), lerp(c1[4] or 1, c2[4] or 1, p)
end

-- degrade c1 -> c2, de haut en bas (ou de gauche a droite)
local function gradient(tex, c1, c2, horizontal, keepTexture)
	if not keepTexture then tex:SetTexture(WHITE) end
	tex:SetVertexColor(1, 1, 1, 1)
	local o = horizontal and "HORIZONTAL" or "VERTICAL"
	local a, b = c1, c2
	if not horizontal then a, b = c2, c1 end
	if tex.SetGradient then
		local function col(c) return { r = c[1], g = c[2], b = c[3], a = c[4] or 1 } end
		if pcall(tex.SetGradient, tex, o, col(a), col(b)) then return end
	end
	if tex.SetGradientAlpha and pcall(tex.SetGradientAlpha, tex, o,
		a[1], a[2], a[3], a[4] or 1, b[1], b[2], b[3], b[4] or 1) then return end
	tex:SetVertexColor(color(c1))
end
S.Gradient = gradient

-- Animations ---------------------------------------------------------------
local ease = {
	linear = function(p) return p end,
	outCubic = function(p) return 1 - (1 - p) ^ 3 end,
	inOutCubic = function(p) return p < 0.5 and 4 * p ^ 3 or 1 - (-2 * p + 2) ^ 3 / 2 end,
	outBack = function(p) local c = 1.70158; return 1 + (c + 1) * (p - 1) ^ 3 + c * (p - 1) ^ 2 end,
}

local tweens, running = {}, {}
local driver = CreateFrame("Frame")
driver:Hide()
driver:SetScript("OnUpdate", function(self, elapsed)
	wipe(running)
	for key, t in pairs(tweens) do running[key] = t end
	for key, t in pairs(running) do
		if tweens[key] == t then
			t.t = t.t + elapsed
			local p = math.min(1, t.t / t.dur)
			t.set(lerp(t.from, t.to, t.ease(p)), p)
			if p >= 1 and tweens[key] == t then
				tweens[key] = nil
				if t.done then t.done() end
			end
		end
	end
	if not next(tweens) then self:Hide() end
end)

function S.Tween(key, a)
	a.t, a.dur = 0, a.dur or 0.25
	a.ease = type(a.ease) == "function" and a.ease or ease[a.ease or "outCubic"]
	tweens[key] = a
	driver:Show()
end

function S.StopTween(key) tweens[key] = nil end
function S.IsTweening(key) return tweens[key] ~= nil end

function S.FadeTo(region, alpha, dur, done)
	S.Tween(region, { dur = dur or 0.15, from = region:GetAlpha(), to = alpha,
		set = function(v) region:SetAlpha(v) end, done = done })
end

-- Textes (police du jeu, ombre douce) ---------------------------------------
local fonts = {}
local function font(size)
	if not fonts[size] then
		local f = CreateFont("PostyForeverFont" .. size)
		f:SetFont(STANDARD_TEXT_FONT, size, "")
		f:SetShadowColor(0, 0, 0, 0.9)
		f:SetShadowOffset(1, -1)
		fonts[size] = f
	end
	return fonts[size]
end
S.Font = font

function S.Text(parent, size, col, layer)
	local fs = parent:CreateFontString(nil, layer or "OVERLAY")
	fs:SetFontObject(font(size or 13))
	fs:SetTextColor(color(C[col or "text"]))
	fs:SetJustifyH("LEFT")
	return fs
end

-- une ligne qui doit tenir dans une largeur : police plus petite, puis "..."
function S.FitText(fs, maxWidth, size)
	local r, g, b, a = fs:GetTextColor()
	fs:SetWidth(0)
	for s = size, 9, -1 do
		fs:SetFontObject(font(s))
		if fs:GetStringWidth() <= maxWidth then
			fs:SetTextColor(r, g, b, a)
			return
		end
	end
	fs:SetTextColor(r, g, b, a)
	fs:SetWordWrap(false)
	fs:SetWidth(maxWidth)
end

-- Cadres -------------------------------------------------------------------
local function setBorderColor(f, r, g, b, a)
	for _, t in ipairs(f.borders) do
		if t.isCorner then t:SetVertexColor(r, g, b, a or 1) else t:SetColorTexture(r, g, b, a or 1) end
	end
end

local function frameLines(f, layer, sub)
	local t, b, l, r = f:CreateTexture(nil, layer, nil, sub), f:CreateTexture(nil, layer, nil, sub),
		f:CreateTexture(nil, layer, nil, sub), f:CreateTexture(nil, layer, nil, sub)
	t:SetPoint("TOPLEFT"); t:SetPoint("TOPRIGHT"); t:SetHeight(1)
	b:SetPoint("BOTTOMLEFT"); b:SetPoint("BOTTOMRIGHT"); b:SetHeight(1)
	l:SetPoint("TOPLEFT"); l:SetPoint("BOTTOMLEFT"); l:SetWidth(1)
	r:SetPoint("TOPRIGHT"); r:SetPoint("BOTTOMRIGHT"); r:SetWidth(1)
	return { t, b, l, r }
end

function S.Box(f, bg, border)
	f.bg = f:CreateTexture(nil, "BACKGROUND", nil, -8)
	f.bg:SetAllPoints()
	if bg and type(bg[1]) == "table" then gradient(f.bg, bg[1], bg[2])
	else f.bg:SetColorTexture(color(bg or C.well)) end
	if border ~= false then
		f.borders = frameLines(f, "BORDER", 0)
		f.SetBorderColor = setBorderColor
		f:SetBorderColor(color(border or C.trim))
	end
	return f
end

local POINTS = {
	{ "TOPLEFT", "TOP" }, { "TOP", "TOP" }, { "TOPRIGHT", "TOP" },
	{ "LEFT", "MID" }, { "CENTER", "MID" }, { "RIGHT", "MID" },
	{ "BOTTOMLEFT", "BOTTOM" }, { "BOTTOM", "BOTTOM" }, { "BOTTOMRIGHT", "BOTTOM" },
}
local function slice9(f, file, size, margin, cs, layer, sub, rel)
	local m = margin / size
	local u = { 0, m, 1 - m, 1 }
	local tex = {}
	for i, p in ipairs(POINTS) do
		local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
		local t = f:CreateTexture(nil, layer, nil, sub)
		t:SetTexture(file)
		t:SetTexCoord(u[col + 1], u[col + 2], u[row + 1], u[row + 2])
		t.row = p[2]
		tex[p[1]] = t
	end
	for _, k in ipairs({ "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
		tex[k]:SetSize(cs, cs); tex[k]:SetPoint(k, rel or f, k)
	end
	tex.TOP:SetPoint("TOPLEFT", tex.TOPLEFT, "TOPRIGHT"); tex.TOP:SetPoint("BOTTOMRIGHT", tex.TOPRIGHT, "BOTTOMLEFT")
	tex.BOTTOM:SetPoint("TOPLEFT", tex.BOTTOMLEFT, "TOPRIGHT"); tex.BOTTOM:SetPoint("BOTTOMRIGHT", tex.BOTTOMRIGHT, "BOTTOMLEFT")
	tex.LEFT:SetPoint("TOPLEFT", tex.TOPLEFT, "BOTTOMLEFT"); tex.LEFT:SetPoint("BOTTOMRIGHT", tex.BOTTOMLEFT, "TOPRIGHT")
	tex.RIGHT:SetPoint("TOPLEFT", tex.TOPRIGHT, "BOTTOMLEFT"); tex.RIGHT:SetPoint("BOTTOMRIGHT", tex.BOTTOMRIGHT, "TOPRIGHT")
	tex.CENTER:SetPoint("TOPLEFT", tex.TOPLEFT, "BOTTOMRIGHT"); tex.CENTER:SetPoint("BOTTOMRIGHT", tex.BOTTOMRIGHT, "TOPLEFT")
	return tex
end

function S.Shadow(f, size, alpha, col)
	size = size or 14
	local holder = CreateFrame("Frame", nil, f)
	f.shadow = holder
	if S.FOREVER then return holder end
	holder:SetPoint("TOPLEFT", -size, size)
	holder:SetPoint("BOTTOMRIGHT", size, -size)
	holder:SetFrameLevel(math.max(0, f:GetFrameLevel() - 1))
	col = col or { 0, 0, 0 }
	for _, t in pairs(slice9(holder, MEDIA .. "Shadow", 64, 16, size * 1.6, "BACKGROUND", -8)) do
		t:SetVertexColor(col[1], col[2], col[3], alpha or 0.7)
	end
	return holder
end

function S.Rounded(f, r, top, bottom, border)
	r, top, bottom = r or 12, top or C.bg1, bottom or C.bg2
	if S.FOREVER then
		backdrop(f, SMALL, { 1, 1, 1, 1 }, border or { 1, 1, 1, 1 })
		return f
	end
	local cs = r * 16 / 12
	for _, t in pairs(slice9(f, MEDIA .. "RoundFill", 64, 16, cs, "BACKGROUND", -7)) do
		if t.row == "TOP" then t:SetVertexColor(color(top))
		elseif t.row == "BOTTOM" then t:SetVertexColor(color(bottom))
		else gradient(t, top, bottom, false, true) end
	end
	f.borders = {}
	for _, t in pairs(slice9(f, MEDIA .. "RoundEdge", 64, 16, cs, "BORDER", 1)) do
		t.isCorner = true
		f.borders[#f.borders + 1] = t
	end
	f.SetBorderColor = setBorderColor
	f:SetBorderColor(color(border or C.trim))
	return f
end

-- ligne qui s'estompe des deux cotes
function S.Rule(parent, col, alpha)
	local holder = CreateFrame("Frame", nil, parent)
	holder:SetHeight(1)
	local c1, c2 = { col[1], col[2], col[3], 0 }, { col[1], col[2], col[3], alpha or 1 }
	local l = holder:CreateTexture(nil, "ARTWORK")
	l:SetPoint("TOPLEFT"); l:SetPoint("BOTTOMRIGHT", holder, "BOTTOM")
	gradient(l, c1, c2, true)
	local r = holder:CreateTexture(nil, "ARTWORK")
	r:SetPoint("TOPLEFT", holder, "TOP"); r:SetPoint("BOTTOMRIGHT")
	gradient(r, c2, c1, true)
	return holder
end

-- icone avec un fin cadre, bords rognes
function S.Icon(parent, size)
	local holder = CreateFrame("Button", nil, parent)
	holder:SetSize(size, size)
	S.Box(holder, { 0, 0, 0, 1 }, C.trim)
	local tex = holder:CreateTexture(nil, "ARTWORK")
	tex:SetPoint("TOPLEFT", 1, -1)
	tex:SetPoint("BOTTOMRIGHT", -1, 1)
	tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	holder.tex = tex
	if not S.FOREVER then
		local gloss = holder:CreateTexture(nil, "OVERLAY")
		gloss:SetAllPoints(tex)
		gloss:SetTexture(MEDIA .. "Gloss")
	end
	holder:HookScript("OnEnter", function(self) self:SetBorderColor(color(C.gold)) end)
	holder:HookScript("OnLeave", function(self) self:SetBorderColor(color(C.trim)) end)
	return holder
end

function S.HoverFade(frame, region, alpha)
	region:SetAlpha(0)
	frame:HookScript("OnEnter", function() S.FadeTo(region, alpha or 1, 0.12) end)
	frame:HookScript("OnLeave", function() S.FadeTo(region, 0, 0.25) end)
end

-- surbrillance de ligne : voile dore vers la droite + barre doree a gauche
function S.RowHighlight(row)
	local hl = CreateFrame("Frame", nil, row)
	hl:SetAllPoints()
	local wash = hl:CreateTexture(nil, "BACKGROUND", nil, 1)
	wash:SetAllPoints()
	gradient(wash, { C.glow[1], C.glow[2], C.glow[3], 0.13 }, { C.glow[1], C.glow[2], C.glow[3], 0 }, true)
	local bar = hl:CreateTexture(nil, "ARTWORK")
	bar:SetPoint("TOPLEFT"); bar:SetPoint("BOTTOMLEFT"); bar:SetWidth(2)
	bar:SetColorTexture(color(C.gold))
	S.HoverFade(row, hl)
	return hl
end

-- Fenetres -----------------------------------------------------------------
function S.AnimateOpen(f, dx, dy)
	local p, rel, rp, x, y = f:GetPoint(1)
	if not p then return end
	f.home = f.home or { p, rel, rp, x, y }
	local h = f.home
	dx, dy = dx or 0, dy or -12
	f:SetAlpha(0)
	S.Tween(f, { dur = 0.32, from = 0, to = 1, ease = "outBack", set = function(v, pr)
		f:SetAlpha(math.min(1, pr * 2.5))
		f:ClearAllPoints()
		f:SetPoint(h[1], h[2], h[3], h[4] + dx * (1 - v), h[5] + dy * (1 - v))
	end })
end

function S.Close(f)
	if not f:IsShown() then return end
	S.Tween(f, { dur = 0.14, from = f:GetAlpha(), to = 0, set = function(v) f:SetAlpha(v) end,
		done = function() f:Hide(); f:SetAlpha(1) end })
end

function S.CloseButton(parent, onClick)
	if S.FOREVER then
		local b = CreateFrame("Button", nil, parent, "UIPanelCloseButton")
		b:SetSize(28, 28)
		b:SetScript("OnClick", onClick or function() S.Close(parent) end)
		return b
	end
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(22, 22)
	local glow = b:CreateTexture(nil, "BACKGROUND")
	glow:SetTexture(MEDIA .. "Glow")
	glow:SetPoint("CENTER")
	glow:SetSize(30, 30)
	glow:SetBlendMode("ADD")
	glow:SetVertexColor(1, 0.35, 0.3, 0.5)
	S.HoverFade(b, glow)
	b.x = S.Text(b, 15, "muted")
	b.x:SetPoint("CENTER", 0, 1)
	b.x:SetText("x")
	b:HookScript("OnEnter", function(self) self.x:SetTextColor(color(C.gold)) end)
	b:HookScript("OnLeave", function(self) self.x:SetTextColor(color(C.muted)) end)
	b:SetScript("OnClick", onClick or function() S.Close(parent) end)
	return b
end

-- lueur doree discrete le long des bords interieurs, qui respire lentement
function S.EdgeGlow(f, depth, alpha)
	if S.FOREVER then return end
	depth, alpha = depth or 48, alpha or 0.2
	local pieces = slice9(f, MEDIA .. "RoundGlow", 128, 48, depth, "BACKGROUND", -5)
	for _, t in pairs(pieces) do t:SetVertexColor(1, 0.72, 0.3, alpha) end
	local d = CreateFrame("Frame", nil, f)
	local clock = math.random() * 6
	d:SetScript("OnUpdate", function(_, elapsed)
		clock = clock + elapsed
		local a = 0.9 + 0.1 * math.sin(clock * 1.6)
		for _, t in pairs(pieces) do t:SetAlpha(a) end
	end)
end

-- Theme Forever : fenetre a portrait du jeu, icone de l'addon dans le rond, titre
-- dans la bande du haut, croix rouge, parchemin et zone sombre bordee d'or.
local FOREVER_SHIFT, FOREVER_HEADER = 22, 60

local function atlasExists(name)
	return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name) ~= nil
end

local function parchment(f, top)
	local page = f:CreateTexture(nil, "BACKGROUND", nil, 2)
	page:SetPoint("TOPLEFT", 6, -top)
	page:SetPoint("BOTTOMRIGHT", -6, 6)
	if atlasExists("spellbook-background-evergreen-left") then
		page:SetAtlas("spellbook-background-evergreen-left")
	else
		page:SetTexture("Interface\\Spellbook\\Spellbook-Page-1")
		page:SetTexCoord(0, 0.86, 0, 0.9)
	end
	return page
end

local function gameWindow(name, parent, width, height, title)
	local ok, f = pcall(CreateFrame, "Frame", name, parent or UIParent, "PortraitFrameTemplate")
	if not ok or not f then
		f = CreateFrame("Frame", name, parent or UIParent)
		backdrop(f, DIALOG)
		f.CloseButton = CreateFrame("Button", nil, f, "UIPanelCloseButton")
		f.CloseButton:SetPoint("TOPRIGHT", -4, -4)
	end
	f:SetSize(width, height + FOREVER_SHIFT)
	f.shift = FOREVER_SHIFT
	f:EnableMouse(true)
	f:SetClampedToScreen(true)

	local tex = (f.PortraitContainer and f.PortraitContainer.portrait) or f.portrait
	if not tex then
		tex = f:CreateTexture(nil, "OVERLAY")
		tex:SetSize(58, 58)
		tex:SetPoint("TOPLEFT", -5, 7)
	end
	tex:SetTexture(S.ICON)
	if tex.SetMask then pcall(tex.SetMask, tex, "Interface\\CharacterFrame\\TempPortraitAlphaMask") end

	f.title = f.TitleText or (f.TitleContainer and f.TitleContainer.TitleText)
	if not f.title then
		f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		f.title:SetPoint("TOP", 0, -5)
	end
	f.title:SetText(title or "")

	f.dragStrip = CreateFrame("Frame", nil, f)
	f.dragStrip:SetPoint("TOPLEFT", 58, 0)
	f.dragStrip:SetPoint("TOPRIGHT", -28, 0)
	f.dragStrip:SetHeight(22)

	f.parchment = parchment(f, FOREVER_HEADER)
	f.inset = CreateFrame("Frame", nil, f)
	f.inset:SetPoint("TOPLEFT", 8, -(FOREVER_HEADER + 2))
	f.inset:SetPoint("BOTTOMRIGHT", -8, 8)
	for _, t in pairs(slice9(f, MEDIA .. "RoundFill", 64, 16, 8, "BACKGROUND", 3, f.inset)) do
		t:SetVertexColor(0.03, 0.025, 0.02, 0.88)
	end
	for _, t in pairs(slice9(f, MEDIA .. "RoundEdge", 64, 16, 8, "BACKGROUND", 4, f.inset)) do
		t:SetVertexColor(0.6, 0.5, 0.2, 0.9)
	end

	local bar = CreateFrame("Frame", nil, f)
	bar:SetPoint("TOPLEFT", 58, -22)
	bar:SetPoint("TOPRIGHT", -6, -22)
	bar:SetHeight(FOREVER_HEADER - 24)
	f.titleBar = bar
	f.corner = CreateFrame("Frame", nil, bar)
	f.corner:SetSize(1, 1)
	f.corner:SetPoint("RIGHT", bar, "RIGHT", 0, 0)

	f.close = f.CloseButton
	f.close:SetScript("OnClick", function() S.Close(f) end)
	f:HookScript("OnShow", function(self) S.AnimateOpen(self) end)
	return f
end

function S.Window(name, parent, width, height, title)
	if S.FOREVER then return gameWindow(name, parent, width, height, title) end
	local f = CreateFrame("Frame", name, parent or UIParent)
	f:SetSize(width, height)
	f:EnableMouse(true)
	f:SetClampedToScreen(true)
	S.Shadow(f, 16, 0.55, { 0.02, 0.05, 0.14 })
	S.Rounded(f, 12)
	S.EdgeGlow(f, 48, 0.16)
	f.shift = 0

	local bar = CreateFrame("Frame", nil, f)
	bar:SetPoint("TOPLEFT", 1, -1)
	bar:SetPoint("TOPRIGHT", -1, -1)
	bar:SetHeight(38)
	f.titleBar = bar
	local rule = S.Rule(bar, C.ring, 0.9)
	rule:SetPoint("BOTTOMLEFT", 10, 0)
	rule:SetPoint("BOTTOMRIGHT", -10, 0)

	local icon = bar:CreateTexture(nil, "ARTWORK")
	icon:SetSize(24, 24)
	icon:SetPoint("LEFT", 10, 0)
	icon:SetTexture(S.ICON)
	f.title = S.Text(bar, 15, "gold")
	f.title:SetPoint("LEFT", icon, "RIGHT", 8, 0)
	f.title:SetText(title or "")

	f.close = S.CloseButton(f)
	f.close:SetPoint("RIGHT", bar, "RIGHT", -8, 0)
	f.corner = f.close
	f.close:SetFrameLevel(bar:GetFrameLevel() + 5)
	f:HookScript("OnShow", function(self) S.AnimateOpen(self) end)
	return f
end

function S.Draggable(f, handle, onStop)
	f:SetMovable(true)
	handle = handle or f
	local function start() S.StopTween(f); f:SetAlpha(1); f:StartMoving() end
	local function stop()
		f:StopMovingOrSizing()
		local p, rel, rp, x, y = f:GetPoint(1)
		f.home = { p, rel, rp, x, y }
		if onStop then onStop(f) end
	end
	local handles = { handle }
	if handle == f.titleBar and f.dragStrip then handles[2] = f.dragStrip end
	for _, h in ipairs(handles) do
		h:EnableMouse(true)
		h:RegisterForDrag("LeftButton")
		h:SetScript("OnDragStart", start)
		h:SetScript("OnDragStop", stop)
	end
end

-- Boutons ------------------------------------------------------------------
local function gameButton(parent, text, width, height, onClick)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetSize(width or 120, height or 26)
	b.fitWidth = (width or 120) - 8
	local setText = b.SetText
	local function fit(self)
		local small = self.text and self.text:GetStringWidth() > self.fitWidth
		self:SetNormalFontObject(small and GameFontNormalSmall or GameFontNormal)
		self:SetHighlightFontObject(small and GameFontHighlightSmall or GameFontHighlight)
		self:SetDisabledFontObject(small and GameFontDisableSmall or GameFontDisable)
	end
	function b:SetText(t)
		self:SetNormalFontObject(GameFontNormal)
		setText(self, t or "")
		self.text = self:GetFontString()
		fit(self)
	end
	b:SetText(text)
	b:SetScript("OnClick", onClick)
	return b
end

function S.Button(parent, text, width, height, onClick, primary)
	if S.FOREVER then return gameButton(parent, text, width, height, onClick) end
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(width or 120, height or 26)
	local border = primary and C.ring or C.trim
	S.Box(b, primary and { C.primary1, C.primary2 } or { C.btn1, C.btn2 }, border)
	local gloss = b:CreateTexture(nil, "ARTWORK", nil, 1)
	gloss:SetPoint("TOPLEFT", 1, -1); gloss:SetPoint("BOTTOMRIGHT", -1, 1)
	gloss:SetTexture(MEDIA .. "Gloss")
	local glow = b:CreateTexture(nil, "ARTWORK", nil, 2)
	glow:SetPoint("TOPLEFT", 1, -1); glow:SetPoint("BOTTOMRIGHT", -1, 1)
	gradient(glow, { 1, 0.8, 0.35, 0 }, { 1, 0.8, 0.35, primary and 0.3 or 0.18 })
	glow:SetBlendMode("ADD")
	S.HoverFade(b, glow)

	b.text = S.Text(b, 12, primary and "gold" or "text")
	b.text:SetPoint("CENTER")
	b.text:SetJustifyH("CENTER")
	b.fitWidth = (width or 120) - 8
	b.text:SetText(text)
	S.FitText(b.text, b.fitWidth, 12)
	local function tint(to)
		local from = b.borderNow or border
		S.Tween(b.borders, { dur = 0.18, from = 0, to = 1, set = function(v)
			local r, g, bl, a = lerpColor(from, to, v)
			b.borderNow = { r, g, bl, a }
			b:SetBorderColor(r, g, bl, a)
		end })
	end
	b:HookScript("OnEnter", function() tint(C.gold) end)
	b:HookScript("OnLeave", function() tint(border) end)
	b:SetScript("OnMouseDown", function(self) self.text:SetPoint("CENTER", 0, -1) end)
	b:SetScript("OnMouseUp", function(self) self.text:SetPoint("CENTER") end)
	b:SetScript("OnClick", onClick)
	function b:SetText(t)
		self.text:SetText(t)
		S.FitText(self.text, self.fitWidth, 12)
	end
	return b
end

-- Menu deroulant -----------------------------------------------------------
-- options = { {valeur, texte du bouton, texte du menu}, ... }
local MENU_ROW, MENU_PAD = 22, 5
function S.Dropdown(parent, options, width, menuWidth, getValue, onSelect, tooltip)
	local b = S.Button(parent, "", width, 22)
	b.fitWidth = width - 22
	b.text:ClearAllPoints()
	b.text:SetPoint("CENTER", -6, 0)
	if not S.FOREVER then
		b:SetScript("OnMouseDown", nil)
		b:SetScript("OnMouseUp", nil)
	end

	local function chevronBar(x)
		local t = b:CreateTexture(nil, "OVERLAY")
		t:SetTexture(WHITE)
		t:SetSize(6, 1.6)
		t:SetPoint("CENTER", b, "RIGHT", x, 0)
		t:SetVertexColor(color(C.gold))
		return t
	end
	local barL, barR = chevronBar(-13), chevronBar(-8.6)
	local angle = 40
	local function setChevron(a)
		angle = a
		barL:SetRotation(math.rad(-a))
		barR:SetRotation(math.rad(a))
	end
	local function flipChevron(to)
		S.Tween(barL, { dur = 0.2, from = angle, to = to, set = setChevron })
	end
	setChevron(angle)

	local menu, catcher, rows

	local function close(instant)
		if not menu or not menu:IsShown() then return end
		catcher:Hide()
		flipChevron(40)
		if instant then
			S.StopTween(menu)
			menu:Hide()
			menu:SetAlpha(1)
		else
			S.Close(menu)
		end
	end

	local function refreshLabel()
		local v = getValue()
		for _, o in ipairs(options) do
			if o[1] == v then b:SetText(o[2]) end
		end
	end

	local function refreshRows()
		local v = getValue()
		for _, row in ipairs(rows) do
			local on = row.value == v
			row.dot:SetShown(on)
			row.text:SetTextColor(color(on and C.gold or C.text))
		end
	end

	local function build()
		catcher = CreateFrame("Button", nil, UIParent)
		catcher:SetAllPoints(UIParent)
		catcher:SetFrameStrata("TOOLTIP")
		catcher:SetFrameLevel(10)
		catcher:RegisterForClicks("AnyUp")
		catcher:SetScript("OnClick", function() close() end)
		catcher:Hide()

		menu = CreateFrame("Frame", nil, UIParent)
		menu:SetFrameStrata("TOOLTIP")
		menu:SetFrameLevel(20)
		menu:SetSize(menuWidth, #options * MENU_ROW + 2 * MENU_PAD)
		menu:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, -4)
		menu:SetClampedToScreen(true)
		menu:EnableMouse(true)
		S.Shadow(menu, 10, 0.6)
		S.Rounded(menu, 6)
		menu:Hide()

		rows = {}
		for i, o in ipairs(options) do
			local row = CreateFrame("Button", nil, menu)
			row:SetPoint("TOPLEFT", MENU_PAD, -MENU_PAD - (i - 1) * MENU_ROW)
			row:SetPoint("TOPRIGHT", -MENU_PAD, -MENU_PAD - (i - 1) * MENU_ROW)
			row:SetHeight(MENU_ROW)
			row.value = o[1]
			S.RowHighlight(row)
			row.dot = row:CreateTexture(nil, "OVERLAY")
			row.dot:SetTexture(MEDIA .. "Dot")
			row.dot:SetSize(7, 7)
			row.dot:SetPoint("LEFT", 7, 0)
			row.dot:SetVertexColor(color(C.gold))
			row.text = S.Text(row, 12)
			row.text:SetPoint("LEFT", 20, 0)
			row.text:SetText(o[3])
			S.FitText(row.text, menuWidth - 2 * MENU_PAD - 26, 12)
			row:SetScript("OnEnter", function(self) self.text:SetTextColor(1, 1, 1) end)
			row:SetScript("OnLeave", refreshRows)
			row:SetScript("OnClick", function()
				close()
				onSelect(o[1])
				refreshLabel()
			end)
			rows[i] = row
		end
	end

	b:SetScript("OnClick", function()
		if not menu then build() end
		if menu:IsShown() and catcher:IsShown() then
			close()
			return
		end
		GameTooltip:Hide()
		refreshRows()
		catcher:Show()
		menu:Show()
		flipChevron(-40)
		S.AnimateOpen(menu, 0, 8)
	end)
	if tooltip then
		b:HookScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
			GameTooltip:AddLine(tooltip, 1, 1, 1, true)
			GameTooltip:Show()
		end)
		b:HookScript("OnLeave", function() GameTooltip:Hide() end)
	end
	b:HookScript("OnHide", function() close(true) end)
	b.Refresh = refreshLabel
	refreshLabel()
	return b
end

-- Champ de saisie ----------------------------------------------------------
-- puits sombre, bordure qui passe a l'or au focus, texte d'invite en gris
function S.EditBox(parent, width, height, placeholder)
	if S.FOREVER then
		local e = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
		e:SetSize(width, height or 20)
		e:SetAutoFocus(false)
		e.hint = e:CreateFontString(nil, "OVERLAY", "GameFontDisable")
		e.hint:SetPoint("LEFT", 2, 0)
		e.hint:SetText(placeholder or "")
		e:HookScript("OnTextChanged", function(self) self.hint:SetShown(self:GetText() == "") end)
		e:SetScript("OnEscapePressed", e.ClearFocus)
		e:SetScript("OnEnterPressed", e.ClearFocus)
		return e
	end
	local e = CreateFrame("EditBox", nil, parent)
	e:SetSize(width, height or 22)
	e:SetAutoFocus(false)
	e:SetFontObject(font(12))
	e:SetTextColor(color(C.text))
	e:SetTextInsets(8, 8, 0, 0)
	S.Box(e, C.well, C.trim)
	local glow = e:CreateTexture(nil, "BORDER", nil, 1)
	glow:SetPoint("TOPLEFT", 1, -1); glow:SetPoint("BOTTOMRIGHT", -1, 1)
	gradient(glow, { 1, 0.8, 0.35, 0 }, { 1, 0.8, 0.35, 0.12 })
	glow:SetBlendMode("ADD")
	glow:SetAlpha(0)
	e.hint = S.Text(e, 12, "muted")
	e.hint:SetPoint("LEFT", 8, 0)
	e.hint:SetText(placeholder or "")
	e:SetScript("OnEditFocusGained", function(self)
		self:SetBorderColor(color(C.ring)); S.FadeTo(glow, 1, 0.15)
	end)
	e:SetScript("OnEditFocusLost", function(self)
		self:SetBorderColor(color(C.trim)); S.FadeTo(glow, 0, 0.25)
	end)
	e:HookScript("OnTextChanged", function(self) self.hint:SetShown(self:GetText() == "") end)
	e:SetScript("OnEscapePressed", e.ClearFocus)
	e:SetScript("OnEnterPressed", e.ClearFocus)
	return e
end

-- Defilement avec une barre fine et une molette douce ----------------------
function S.Scroll(parent)
	local sf = CreateFrame("ScrollFrame", nil, parent)
	local content = CreateFrame("Frame", nil, sf)
	content:SetSize(1, 1)
	sf:SetScrollChild(content)

	local bar = CreateFrame("Slider", nil, parent)
	bar:SetOrientation("VERTICAL")
	bar:SetWidth(4)
	bar:SetPoint("TOPLEFT", sf, "TOPRIGHT", 4, -2)
	bar:SetPoint("BOTTOMLEFT", sf, "BOTTOMRIGHT", 4, 2)
	local track = bar:CreateTexture(nil, "BACKGROUND")
	track:SetAllPoints()
	track:SetColorTexture(0, 0, 0, 0.5)
	local thumb = bar:CreateTexture(nil, "OVERLAY")
	thumb:SetTexture(WHITE)
	thumb:SetSize(4, 30)
	thumb:SetVertexColor(color(C.trim))
	bar:SetThumbTexture(thumb)
	bar:SetMinMaxValues(0, 0)
	bar:SetValue(0)
	bar:SetScript("OnValueChanged", function(_, v) sf:SetVerticalScroll(v) end)
	bar:SetScript("OnEnter", function() thumb:SetVertexColor(color(C.gold)) end)
	bar:SetScript("OnLeave", function() thumb:SetVertexColor(color(C.trim)) end)

	sf:SetScript("OnScrollRangeChanged", function(self)
		local range = self:GetVerticalScrollRange()
		local h = self:GetHeight()
		bar:SetMinMaxValues(0, range)
		bar:SetShown(range > 0)
		if h > 0 then thumb:SetHeight(math.max(20, h * h / (h + range))) end
		if bar:GetValue() > range then bar:SetValue(range) end
	end)
	sf:EnableMouseWheel(true)
	local target = 0
	sf:SetScript("OnMouseWheel", function(_, d)
		local _, hi = bar:GetMinMaxValues()
		target = math.max(0, math.min(hi, (S.IsTweening(bar) and target or bar:GetValue()) - d * 60))
		S.Tween(bar, { dur = 0.25, from = bar:GetValue(), to = target, set = function(v) bar:SetValue(v) end })
	end)
	bar:Hide()
	sf.bar = bar
	return sf, content
end

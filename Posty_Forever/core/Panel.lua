-- Posty (Forever) : panneau d'envoi, colle a droite de la fenetre du courrier
-- (onglet Envoyer), comme si la fenetre etait plus large. Uniquement les cadres
-- du jeu : DefaultPanelTemplate (meme bordure et meme barre de titre que le
-- courrier) et InsetFrameTemplate (memes zones encastrees).
-- Il reunit les sections des modules QuickAttach et QuickRecipients : chaque
-- module remplit la sienne ; une section dont le module est desactive disparait.
-- Case "Minimaliste" : l'affichage d'avant le panneau, sans fenetre. Les memes
-- sections sont alors posees directement a cote du courrier (cadre "bare").
local Postal = LibStub("AceAddon-3.0"):GetAddon("Posty_Forever")
local L = LibStub("AceLocale-3.0"):GetLocale("Posty_Forever")

local P = {}
Postal.Panel = P

local LEFT, RIGHT, BOTTOM = 9, 6, 6 -- marges jusqu'a la bordure du cadre
local TOP = 40     -- barre de titre + titres des sections
local INSET = 4    -- marge dans une zone encastree
local GAP = 4      -- ecart entre deux zones
local OVERLAP = -11 -- les deux bordures se superposent : une seule entre les fenetres
local MIN_WIDTH = 100

local frame, bare, check
local sections = {} -- dans l'ordre d'affichage

-- Case "Minimaliste" activee ? (reglage commun a tous les personnages)
function P:IsMinimal()
	return Postal.db.global.MinimalPanel and true or false
end

local function onShow()
	for _, s in ipairs(sections) do
		if s.active and s.refresh then s.refresh() end
	end
	P:Layout()
end

local function createCheck()
	check = CreateFrame("CheckButton", "PostyForeverMinimalCheck", frame, "UICheckButtonTemplate")
	check:SetSize(20, 20)
	check.label = check:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
	check.label:SetPoint("LEFT", check, "RIGHT", 0, 1)
	check.label:SetText(L["Minimalist"])
	check:SetHitRectInsets(0, -check.label:GetStringWidth(), 0, 0)
	check:SetScript("OnClick", function(self)
		Postal.db.global.MinimalPanel = self:GetChecked() and true or nil
		GameTooltip:Hide()
		P:Update()
	end)
	check:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(L["Minimalist"])
		GameTooltip:AddLine(L["Shows only the buttons next to the mail window, without the panel."], 1, 1, 1, true)
		GameTooltip:Show()
	end)
	check:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function build()
	frame = CreateFrame("Frame", "PostyForeverSendPanel", SendMailFrame, "DefaultPanelTemplate")
	frame:SetPoint("TOPLEFT", MailFrame, "TOPRIGHT", OVERLAP, 0)
	frame:SetPoint("BOTTOMLEFT", MailFrame, "BOTTOMRIGHT", OVERLAP, 0)
	frame:SetWidth(MIN_WIDTH)
	frame:EnableMouse(true)
	-- La bande superposee au courrier ne prend pas ses clics (Annuler, croix)
	frame:SetHitRectInsets(-OVERLAP, 0, 0, 0)
	frame:Hide()
	frame.TitleContainer:SetPoint("TOPLEFT", 8, -1)
	frame.TitleContainer:SetPoint("TOPRIGHT", -4, -1)
	frame.TitleContainer.TitleText:SetText("Posty")

	frame:SetScript("OnShow", onShow)

	bare = CreateFrame("Frame", nil, SendMailFrame)
	bare:SetPoint("TOPLEFT", MailFrame, "TOPRIGHT")
	bare:SetSize(1, 1)
	bare:Hide()
	bare:SetScript("OnShow", onShow)

	createCheck()
end

-- Ajoute une section. order : position de gauche a droite ; layout(hauteur)
-- place le contenu et renvoie sa largeur et sa hauteur ; refresh est appele a
-- chaque ouverture. Les deux tiennent compte de P:IsMinimal().
function P:AddSection(order, title, layout, refresh)
	if not frame then build() end
	local s = { order = order, layout = layout, refresh = refresh }
	s.inset = CreateFrame("Frame", nil, frame, "InsetFrameTemplate")
	s.inset:Hide()
	s.title = s.inset:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
	s.title:SetPoint("BOTTOMLEFT", s.inset, "TOPLEFT", 3, 2)
	s.title:SetPoint("RIGHT", s.inset, "RIGHT")
	s.title:SetJustifyH("LEFT")
	s.title:SetWordWrap(false)
	s.title:SetText(title)
	s.frame = CreateFrame("Frame", nil, s.inset)
	sections[#sections + 1] = s
	table.sort(sections, function(a, b) return a.order < b.order end)
	return s
end

function P:SetSectionShown(section, shown)
	if not section then return end
	section.active = shown and true or false
	self:Update()
end

-- Affiche le bon support (panneau ou boutons seuls) et y range les sections
function P:Update()
	if not frame then return end
	local minimal, any = self:IsMinimal(), false
	for _, s in ipairs(sections) do
		any = any or s.active
		s.inset:SetShown(s.active)
		s.frame:SetShown(s.active)
		s.frame:SetParent(minimal and bare or s.inset)
	end
	check:SetChecked(minimal)
	check:SetParent(minimal and bare or frame.TitleContainer)
	local host, other = minimal and bare or frame, minimal and frame or bare
	other:Hide()
	if not any then
		host:Hide()
	elseif not host:IsShown() then
		host:Show()
	elseif host:IsVisible() then
		onShow()
	end
end

-- Boutons seuls, comme avant le panneau ; la case se met dessous
local function layoutMinimal(full)
	local x, bottom = 0, 0
	for _, s in ipairs(sections) do
		if s.active then
			local w, h = s.layout(full)
			s.frame:ClearAllPoints()
			-- Destinataires seuls : 2 pixels d'ecart avec le courrier, comme avant
			if x == 0 and s.order > 1 then x = 2 end
			s.frame:SetPoint("TOPLEFT", bare, "TOPLEFT", x, 0)
			s.frame:SetSize(w, h)
			x, bottom = x + w + 4, math.max(bottom, h)
		end
	end
	check:ClearAllPoints()
	check:SetPoint("TOPLEFT", bare, "TOPLEFT", 1, -bottom - 1)
	check.label:Show()
end

local function layoutPanel(full)
	local available = full - TOP - BOTTOM - 2 * INSET
	local x, last = LEFT, nil
	for _, s in ipairs(sections) do
		if s.active then
			if last then x = x + GAP end
			local w = s.layout(available) + 2 * INSET
			s.frame:ClearAllPoints()
			s.frame:SetPoint("TOPLEFT", INSET, -INSET)
			s.frame:SetPoint("BOTTOMRIGHT", -INSET, INSET)
			s.inset:ClearAllPoints()
			s.inset:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -TOP)
			s.inset:SetPoint("BOTTOM", frame, "BOTTOM", 0, BOTTOM)
			s.inset:SetWidth(w)
			x, last = x + w, s
		end
	end
	local width = math.max(x + RIGHT, MIN_WIDTH)
	frame:SetWidth(width)
	-- La derniere zone va toujours jusqu'au bord droit
	if last then
		last.inset:ClearAllPoints()
		last.inset:SetPoint("TOPLEFT", frame, "TOPLEFT", x - last.inset:GetWidth(), -TOP)
		last.inset:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -RIGHT, BOTTOM)
	end
	-- Case dans la barre de titre ; panneau etroit : elle prend la place du titre
	check:ClearAllPoints()
	check:SetPoint("LEFT", frame.TitleContainer, "LEFT", 1, -1)
	local label = check.label:GetStringWidth()
	frame.TitleContainer.TitleText:SetShown(width / 2 > label + 50)
	check.label:SetShown(width > label + 40)
end

function P:Layout()
	if not frame then return end
	local full = MailFrame:GetHeight() or 0
	if full < 300 then full = 424 end
	if self:IsMinimal() then layoutMinimal(full) else layoutPanel(full) end
end

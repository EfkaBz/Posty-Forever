-- Posty (Forever) - Destinataires rapides : section de droite du panneau d'envoi
-- (core/Panel.lua), avec vos rerolls et les personnes que vous epinglez (amis,
-- guilde, contacts, recents). Un clic remplit le champ "A :".
local Postal = LibStub("AceAddon-3.0"):GetAddon("Posty_Forever")
local QR = Postal:NewModule("QuickRecipients", "AceEvent-3.0")
local L = LibStub("AceLocale-3.0"):GetLocale("Posty_Forever")
QR.description = L["Adds one-click recipient buttons (your alts and chosen people) next to the quick attach buttons."]
QR.description2 = L[ [[|cFFFFCC00*|r Left-click a name to put it in the To: field.
|cFFFFCC00*|r Right-click a name to remove it from the list.
|cFFFFCC00*|r Shift-click a name to write a note about it.
|cFFFFCC00*|r Use the + button to add friends, guild mates, contacts or recent recipients.]] ]

local ROW_W, ROW_H, GAP = 174, 22, 1
local PAGE = 25
local MAX_W, MARGINS = 280, 30 -- colonne elargie par une note ; icone et marges d'une ligne

local section -- section du panneau
local views = {} -- "list" : liste du panneau ; "classic" : mode minimaliste

-- Mode minimaliste : l'affichage d'origine, petit panneau sombre a fine bordure
-- doree et boutons rouges du jeu (UIPanelButtonTemplate).
local CLASSIC_W, CLASSIC_PAD = 120, 6
local BACKDROP = {
	bgFile = "Interface/DialogFrame/UI-DialogBox-Background-Dark",
	edgeFile = "Interface/DialogFrame/UI-DialogBox-Gold-Border",
	tile = true, tileSize = 32, edgeSize = 16,
	insets = { left = 4, right = 4, top = 4, bottom = 4 },
}

---------------------------------------------------------------------------
-- Donnees
---------------------------------------------------------------------------
local function DB()
	local g = Postal.db.global
	g.QuickRecipients = g.QuickRecipients or {}
	local db = g.QuickRecipients
	db.pinned = db.pinned or {}          -- "Nom|CLASSE"
	db.hiddenAlts = db.hiddenAlts or {}  -- [nom] = true
	if db.ShowAlts == nil then db.ShowAlts = true end
	return db
end

local function SameName(a, b)
	return a and b and strlower(strtrim(a)) == strlower(strtrim(b))
end

-- Fichier de classe (WARRIOR...) a partir d'un nom de classe localise
local function ClassFile(localized)
	if not localized or localized == "" then return nil end
	if RAID_CLASS_COLORS and RAID_CLASS_COLORS[localized] then return localized end
	for file, name in pairs(LOCALIZED_CLASS_NAMES_MALE or {}) do
		if name == localized then return file end
	end
	for file, name in pairs(LOCALIZED_CLASS_NAMES_FEMALE or {}) do
		if name == localized then return file end
	end
	return nil
end

local function IsPinned(name)
	for _, entry in ipairs(DB().pinned) do
		if SameName((strsplit("|", entry)), name) then return true end
	end
	return false
end

local function Pin(name, class)
	if not name or strtrim(name) == "" or IsPinned(name) then return end
	tinsert(DB().pinned, strtrim(name).."|"..(class or ""))
end

local function Unpin(name)
	local db = DB().pinned
	for i = #db, 1, -1 do
		if SameName((strsplit("|", db[i])), name) then tremove(db, i) end
	end
end

-- Rerolls du meme royaume et de la meme faction (personnage actuel exclu)
local function GetAlts(includeHidden)
	local list = {}
	local realm, faction, player = GetRealmName(), UnitFactionGroup("player"), Postal:PlayerName()
	local hidden = DB().hiddenAlts
	for _, entry in ipairs(Postal.db.global.BlackBook.alts) do
		local p, r, f, l, c = strsplit("|", entry)
		if r == realm and f == faction and p ~= player and (includeHidden or not hidden[p]) then
			list[#list + 1] = { name = p, class = c, level = l, alt = true }
		end
	end
	return list
end

-- Tout ce qui est affiche : rerolls d'abord, puis les personnes epinglees
local function GetEntries()
	local list, seen = {}, {}
	local player = Postal:PlayerName()
	seen[strlower(player)] = true
	if DB().ShowAlts then
		for _, a in ipairs(GetAlts()) do
			if not seen[strlower(a.name)] then
				seen[strlower(a.name)] = true
				list[#list + 1] = a
			end
		end
	end
	for _, entry in ipairs(DB().pinned) do
		local n, c = strsplit("|", entry)
		if n and n ~= "" and not seen[strlower(n)] then
			seen[strlower(n)] = true
			list[#list + 1] = { name = n, class = (c ~= "" and c) or nil }
		end
	end
	return list
end

local function ClassColor(class)
	local c = class and (CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[class] or RAID_CLASS_COLORS[class])
	return c or { r = 1, g = 0.82, b = 0 }
end

---------------------------------------------------------------------------
-- Interface
---------------------------------------------------------------------------
-- Ligne de liste du jeu : icone de classe, nom, surbrillance des listes d'amis
local function CreateRow(parent)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(ROW_W, ROW_H)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")

	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetSize(16, 16)
	b.icon:SetPoint("LEFT", 4, 0)
	b.text = b:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	b.text:SetPoint("LEFT", b.icon, "RIGHT", 6, 0)
	b.text:SetPoint("RIGHT", -4, 0)
	b.text:SetJustifyH("LEFT")
	b.text:SetWordWrap(false)
	b:SetFontString(b.text)
	return b
end

local function CreateClassicButton(parent)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetSize(CLASSIC_W, ROW_H)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:SetNormalFontObject(GameFontNormalSmall)
	b:SetHighlightFontObject(GameFontHighlightSmall)
	b:SetText(" ")

	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetSize(ROW_H - 8, ROW_H - 8)
	b.icon:SetPoint("LEFT", 6, 0)

	b.text = b:GetFontString()
	b.text:ClearAllPoints()
	b.text:SetPoint("LEFT", b.icon, "RIGHT", 4, 0)
	b.text:SetPoint("RIGHT", -6, 0)
	b.text:SetJustifyH("LEFT")
	b.text:SetWordWrap(false)
	return b
end

local function SetIcon(b, class)
	if class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class] then
		b.icon:SetTexture("Interface\\WorldStateFrame\\Icons-Classes")
		b.icon:SetTexCoord(unpack(CLASS_ICON_TCOORDS[class]))
	else
		b.icon:SetTexture("Interface\\Icons\\INV_Letter_15")
		b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	end
end

local function Recipient_OnClick(self, button)
	local entry = self.entry
	if not entry then return end
	if button == "LeftButton" and IsShiftKeyDown() then
		GameTooltip:Hide()
		Postal.Notes:Edit(entry.name)
		return
	end
	if button == "RightButton" then
		if entry.alt then DB().hiddenAlts[entry.name] = true else Unpin(entry.name) end
		QR:Refresh()
		GameTooltip:Hide()
		return
	end
	SendMailNameEditBox:SetText(entry.name)
	SendMailNameEditBox:SetCursorPosition(0)
	QR:UpdateSelected()
	if SendMailSubjectEditBox then SendMailSubjectEditBox:SetFocus() end
	if SendMailFrame_CanSend then pcall(SendMailFrame_CanSend) end
end

local function Recipient_OnEnter(self)
	local e = self.entry
	if not e then return end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	local c = ClassColor(e.class)
	GameTooltip:SetText(e.name, c.r, c.g, c.b)
	if e.alt then
		GameTooltip:AddLine(L["Alt"]..(e.level and tonumber(e.level) and tonumber(e.level) > 0 and (" - "..(LEVEL or "Level").." "..e.level) or ""), 0.8, 0.8, 0.8)
	end
	local note = Postal.Notes:Get(e.name)
	if note then GameTooltip:AddLine(note, 1, 0.82, 0, true) end
	GameTooltip:AddLine(L["|cffeda55fLeft-Click|r to set as recipient."], 1, 1, 1)
	GameTooltip:AddLine(L["|cffeda55fRight-Click|r to remove from the list."], 1, 1, 1)
	GameTooltip:AddLine(L["|cffeda55fShift-Click|r to write a note."], 1, 1, 1)
	GameTooltip:Show()
end

local function Recipient_OnLeave(self)
	GameTooltip:Hide()
end

local function CurrentView()
	return Postal.Panel:IsMinimal() and views.classic or views.list
end

-- Rerolls, personnes epinglees, puis le bouton Ajouter ; une nouvelle colonne
-- commence quand la hauteur du courrier est atteinte.
local function LayoutRows(height)
	local view = CurrentView()
	local classic = view == views.classic
	local pad, width, space = 0, ROW_W, 6
	if classic then
		pad, width, space = CLASSIC_PAD, CLASSIC_W, GAP
		height = height - 20 - 2 * pad - GAP
	end
	local maxRows = math.max(4, math.floor((height + GAP) / (ROW_H + GAP)))
	local shown = {}
	for _, b in ipairs(view.buttons) do if b:IsShown() then shown[#shown + 1] = b end end
	-- La colonne s'elargit juste assez pour les notes ; sans note, rien ne change
	for _, b in ipairs(shown) do
		if Postal.Notes:Get(b.entry.name) then
			width = math.max(width, math.min(MAX_W, math.ceil(b.text:GetUnboundedStringWidth()) + MARGINS))
		end
	end
	shown[#shown + 1] = view.add
	for i, b in ipairs(shown) do
		local col, row = math.floor((i - 1) / maxRows), (i - 1) % maxRows
		b:SetWidth(width)
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", view.frame, "TOPLEFT", pad + col * (width + space), -pad - row * (ROW_H + GAP))
	end
	local cols, rows = math.ceil(#shown / maxRows), math.min(#shown, maxRows)
	return 2 * pad + cols * (width + space) - space, 2 * pad + rows * (ROW_H + GAP) - GAP
end

-- Met en valeur (liste du panneau) la personne deja inscrite dans le champ "A :"
function QR:UpdateSelected()
	local current = SendMailNameEditBox:GetText() or ""
	for _, b in ipairs(views.list.buttons) do
		local on = b.entry ~= nil and SameName(b.entry.name, current)
		if b.on ~= on then
			b.on = on
			if on then b:LockHighlight() else b:UnlockHighlight() end
		end
	end
end

local function FillRows()
	local view = CurrentView()
	views.list.frame:SetShown(view == views.list)
	views.classic.frame:SetShown(view == views.classic)
	local buttons, entries = view.buttons, GetEntries()
	for i, e in ipairs(entries) do
		local b = buttons[i]
		if not b then
			b = view.create(view.frame)
			b:SetScript("OnClick", Recipient_OnClick)
			b:SetScript("OnEnter", Recipient_OnEnter)
			b:SetScript("OnLeave", Recipient_OnLeave)
			buttons[i] = b
		end
		b.entry = e
		SetIcon(b, e.class)
		-- Nom a la couleur de sa classe (lisible d'un coup d'oeil), puis sa note
		local c = ClassColor(e.class)
		b:SetText(format("|cff%.2x%.2x%.2x%s|r", c.r * 255, c.g * 255, c.b * 255, e.name)..Postal.Notes:Suffix(e.name))
		b:Show()
	end
	for i = #entries + 1, #buttons do
		buttons[i].entry = nil
		buttons[i]:Hide()
	end
	QR:UpdateSelected()
end

function QR:Refresh()
	if not section then return end
	FillRows()
	Postal.Panel:Layout()
end

---------------------------------------------------------------------------
-- Menu "+" : choisir des personnes a ajouter (cocher / decocher)
---------------------------------------------------------------------------
local function TogglePin(dropdownbutton, name, class, checked)
	if checked then Pin(name, class) else Unpin(name) end
	QR:Refresh()
end

local function ToggleAlt(dropdownbutton, name, _, checked)
	DB().hiddenAlts[name] = (not checked) or nil
	QR:Refresh()
end

local function AddFromToField()
	local name = strtrim(SendMailNameEditBox:GetText() or "")
	if name ~= "" then Pin(name) QR:Refresh() end
end

-- Listes de personnes : { name, class, label }
local function FriendsList()
	local list, seen = {}, {}
	local myFaction = UnitFactionGroup("player")
	local function add(name, class, label)
		if not name or name == "" or seen[strlower(name)] then return end
		seen[strlower(name)] = true
		list[#list + 1] = { name = name, class = class, label = label }
	end
	if C_FriendList and C_FriendList.GetNumFriends then
		for i = 1, (C_FriendList.GetNumFriends() or 0) do
			local fi = C_FriendList.GetFriendInfoByIndex(i)
			if fi and fi.name then add(fi.name, ClassFile(fi.className)) end
		end
	end
	if BNGetNumFriends and C_BattleNet and C_BattleNet.GetFriendAccountInfo then
		for i = 1, (BNGetNumFriends() or 0) do
			local acc = C_BattleNet.GetFriendAccountInfo(i)
			local g = acc and acc.gameAccountInfo
			if g and g.isOnline and g.characterName and g.clientProgram == BNET_CLIENT_WOW
				and (not WOW_PROJECT_ID or not g.wowProjectID or g.wowProjectID == WOW_PROJECT_ID)
				and (not g.factionName or g.factionName == myFaction) then
				local tag = acc.accountName or (acc.battleTag and strsplit("#", acc.battleTag)) or ""
				add(g.characterName, ClassFile(g.className), format("%s |cff82c5ff(%s)|r", g.characterName, tag))
			elseif acc and Postal.LastFriendChar then
				-- Ami deconnecte : son dernier personnage connu
				local name, class = Postal:LastFriendChar(acc.battleTag)
				local tag = acc.accountName or (acc.battleTag and (strsplit("#", acc.battleTag))) or ""
				if name then add(name, class ~= "" and class or nil, format("|cff808080%s (%s)|r", name, tag)) end
			end
		end
	end
	table.sort(list, function(a, b) return a.name < b.name end)
	return list
end

local function GuildList()
	local list = {}
	if not IsInGuild() then return list end
	for i = 1, (GetNumGuildMembers() or 0) do
		local name, _, _, _, _, _, _, _, _, _, classFile = GetGuildRosterInfo(i)
		if name then
			if Ambiguate then name = Ambiguate(name, "mail") end
			list[#list + 1] = { name = name, class = classFile }
		end
	end
	table.sort(list, function(a, b) return a.name < b.name end)
	return list
end

local function ContactsList()
	local list = {}
	for _, n in ipairs(Postal.db.profile.BlackBook.contacts or {}) do list[#list + 1] = { name = n } end
	return list
end

local function RecentList()
	local list = {}
	local realm, faction = GetRealmName(), UnitFactionGroup("player")
	for _, entry in ipairs(Postal.db.profile.BlackBook.recent or {}) do
		local p, r, f = strsplit("|", entry)
		if r == realm and f == faction then list[#list + 1] = { name = p } end
	end
	return list
end

local sources = {
	qr_friends = FriendsList,
	qr_guild = GuildList,
	qr_contacts = ContactsList,
	qr_recent = RecentList,
}

local function AddPeople(list, first, last, level, info)
	local me = Postal:PlayerName()
	for i = first, last do
		local p = list[i]
		if p and not SameName(p.name, me) then
			local c = ClassColor(p.class)
			info.text = p.label or (p.class and format("|cff%.2x%.2x%.2x%s|r", c.r * 255, c.g * 255, c.b * 255, p.name) or p.name)
			info.func = TogglePin
			info.arg1 = p.name
			info.arg2 = p.class
			info.checked = IsPinned(p.name)
			info.isNotRadio = 1
			info.keepShownOnClick = 1
			info.notCheckable = nil
			info.hasArrow = nil
			PostyDDM_AddButton(info, level)
		end
	end
end

local function AddSubmenu(info, level, text, value, disabled)
	info.text = text
	info.value = value
	info.hasArrow = 1
	info.keepShownOnClick = 1
	info.notCheckable = 1
	info.func = Postal_DropDownMenu.UncheckHack
	info.disabled = disabled
	info.checked = nil
	PostyDDM_AddButton(info, level)
	info.disabled = nil
end

function QR.AddMenu(self, level)
	if not level then return end
	local info = self.info
	wipe(info)
	if level == 1 then
		info.isTitle = 1
		info.notCheckable = 1
		info.text = L["Add a recipient"]
		PostyDDM_AddButton(info, level)
		info.isTitle = nil

		info.text = L["Name in the To: field"]
		info.func = AddFromToField
		info.disabled = strtrim(SendMailNameEditBox:GetText() or "") == ""
		PostyDDM_AddButton(info, level)
		info.disabled = nil

		AddSubmenu(info, level, L["Alts"], "qr_alts", #GetAlts(true) == 0)
		AddSubmenu(info, level, L["Friends"], "qr_friends", #FriendsList() == 0)
		AddSubmenu(info, level, L["Guild"], "qr_guild", not IsInGuild())
		AddSubmenu(info, level, L["Contacts"], "qr_contacts", #ContactsList() == 0)
		AddSubmenu(info, level, L["Recently Mailed"], "qr_recent", #RecentList() == 0)

		wipe(info)
		info.disabled = 1
		info.notCheckable = 1
		PostyDDM_AddButton(info, level)
		info.disabled = nil
		info.text = CLOSE
		info.func = self.HideMenu
		PostyDDM_AddButton(info, level)
		return
	end

	local value = PostyDDM_MENU_VALUE
	if type(value) ~= "string" then return end
	if PostyDDList2 then PostyDDList2:SetClampedToScreen(true) end
	if PostyDDList3 then PostyDDList3:SetClampedToScreen(true) end

	if value == "qr_alts" then
		local hidden = DB().hiddenAlts
		for _, a in ipairs(GetAlts(true)) do
			local c = ClassColor(a.class)
			info.text = format("|cff%.2x%.2x%.2x%s|r", c.r * 255, c.g * 255, c.b * 255, a.name)
			info.func = ToggleAlt
			info.arg1 = a.name
			info.checked = not hidden[a.name]
			info.isNotRadio = 1
			info.keepShownOnClick = 1
			PostyDDM_AddButton(info, level)
		end
		return
	end

	local base, part = strmatch(value, "^(qr_%a+)_p(%d+)$")
	base = base or value
	local source = sources[base]
	if not source then return end
	local list = source()
	if part then
		local first = (tonumber(part) - 1) * PAGE + 1
		AddPeople(list, first, math.min(first + PAGE - 1, #list), level, info)
	elseif #list <= PAGE then
		AddPeople(list, 1, #list, level, info)
	else
		for p = 1, math.ceil(#list / PAGE) do
			local a, b = list[(p - 1) * PAGE + 1], list[math.min(p * PAGE, #list)]
			AddSubmenu(info, level, format("%s - %s", a.name, b.name), base.."_p"..p)
		end
	end
end

---------------------------------------------------------------------------
-- Module
---------------------------------------------------------------------------
local function SetupAddButton(b)
	b:SetScript("OnClick", function(self)
		if Postal_DropDownMenu.initialize ~= QR.AddMenu then
			PostyDDM_Close()
			Postal_DropDownMenu.initialize = QR.AddMenu
		end
		PostyDDM_Toggle(1, nil, Postal_DropDownMenu, self, 0, 0)
	end)
	b:HookScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(L["Add a recipient"])
		GameTooltip:AddLine(L["Pick friends, guild mates, contacts or recent recipients to show here."], 1, 1, 1, true)
		GameTooltip:Show()
	end)
	b:HookScript("OnLeave", Recipient_OnLeave)
	b:HookScript("OnHide", Postal_DropDownMenu.HideMenu)
end

local function CreateUI()
	section = Postal.Panel:AddSection(2, L["Recipients"], LayoutRows, FillRows)
	local PLUS = "Interface\\PaperDollInfoFrame\\Character-Plus"

	local list = { buttons = {}, create = CreateRow }
	list.frame = CreateFrame("Frame", nil, section.frame)
	list.frame:SetAllPoints()
	list.add = CreateFrame("Button", nil, list.frame, "UIPanelButtonTemplate")
	list.add:SetSize(ROW_W, ROW_H)
	list.add:SetText(L["Add"])
	local plus = list.add:CreateTexture(nil, "OVERLAY")
	plus:SetTexture(PLUS)
	plus:SetSize(14, 14)
	plus:SetPoint("LEFT", 7, 0)
	SetupAddButton(list.add)

	local classic = { buttons = {}, create = CreateClassicButton }
	classic.frame = CreateFrame("Frame", nil, section.frame, "BackdropTemplate")
	classic.frame:SetAllPoints()
	classic.frame:SetBackdrop(BACKDROP)
	classic.add = CreateClassicButton(classic.frame)
	classic.add.icon:SetTexture(PLUS)
	classic.add:SetText(L["Add"])
	SetupAddButton(classic.add)

	views.list, views.classic = list, classic

	-- Le champ "A :" change de plusieurs facons (saisie, carnet d'adresses,
	-- autres addons) : on le relit de temps en temps plutot que de s'y accrocher.
	local elapsed = 0
	section.frame:SetScript("OnUpdate", function(_, e)
		elapsed = elapsed + e
		if elapsed < 0.15 then return end
		elapsed = 0
		QR:UpdateSelected()
	end)
end

function QR:OnEnable()
	if not section then CreateUI() end
	Postal.Panel:SetSectionShown(section, true)
end

function QR:OnDisable()
	Postal.Panel:SetSectionShown(section, false)
end

function QR.ModuleMenu(self, level)
	if not level then return end
	local info = self.info
	wipe(info)
	info.isNotRadio = 1
	if level == 1 + self.levelAdjust then
		info.keepShownOnClick = 1
		info.text = L["Show my alts"]
		info.func = function(_, _, _, checked) DB().ShowAlts = checked QR:Refresh() end
		info.checked = DB().ShowAlts
		PostyDDM_AddButton(info, level)

		info.keepShownOnClick = nil
		info.text = L["Show hidden alts again"]
		info.func = function() wipe(DB().hiddenAlts) QR:Refresh() end
		info.checked = nil
		info.notCheckable = 1
		PostyDDM_AddButton(info, level)

		info.text = L["Clear chosen recipients"]
		info.func = function() wipe(DB().pinned) QR:Refresh() end
		PostyDDM_AddButton(info, level)
	end
end

local Postal = LibStub("AceAddon-3.0"):GetAddon("Posty_Forever")
local Postal_BlackBook = Postal:NewModule("BlackBook", "AceEvent-3.0", "AceHook-3.0")
local L = LibStub("AceLocale-3.0"):GetLocale("Posty_Forever")
Postal_BlackBook.description = L["Adds a contact list next to the To: field."]
Postal_BlackBook.description2 = L[ [[|cFFFFCC00*|r This module will list your contacts, friends, guild mates, alts and track the last 10 people you mailed.
|cFFFFCC00*|r It will also autocomplete all names in your BlackBook.]] ]

-- luacheck: globals AUTOCOMPLETE_FLAG_ALL AUTOCOMPLETE_FLAG_BNET AUTOCOMPLETE_FLAG_NONE AUTOCOMPLETE_FLAG_FRIEND AUTOCOMPLETE_FLAG_IN_GUILD

local Postal_BlackBookButton
local sorttable = {}
local ignoresortlocale = {
	["koKR"] = true,
	["zhCN"] = true,
	["zhTW"] = true,
}
local enableAltsMenu = true
local MailNameFor -- defini plus bas, utilise aussi par l'auto-completion
local enableAllAltsMenu = true
-- Le client 1.60.1 n'a plus ces constantes globales : elles sont dans Enum.AutoCompleteEntryFlag
local EntryFlag = Enum and Enum.AutoCompleteEntryFlag or {}
local AUTOCOMPLETE_FLAG_IN_GUILD = AUTOCOMPLETE_FLAG_IN_GUILD or EntryFlag.InGuild or 2
local AUTOCOMPLETE_FLAG_FRIEND = AUTOCOMPLETE_FLAG_FRIEND or EntryFlag.Friend or 4
local AUTOCOMPLETE_FLAG_BNET = AUTOCOMPLETE_FLAG_BNET or EntryFlag.Bnet or 8
local Postal_BlackBook_Autocomplete_Flags = {
	include = AUTOCOMPLETE_FLAG_ALL,
	exclude = AUTOCOMPLETE_FLAG_BNET,
}

-- WoW 10.0 Release Show/Hide Frame Handlers
function Postal_BlackBook:PLAYER_INTERACTION_MANAGER_FRAME_SHOW(eventName, ...)
	local paneType = ...
	if paneType ==  Enum.PlayerInteractionType.MailInfo then Postal_BlackBook:MAIL_SHOW() end
end

function Postal_BlackBook:PLAYER_INTERACTION_MANAGER_FRAME_HIDE(eventName, ...)
	local paneType = ...
	if paneType ==  Enum.PlayerInteractionType.MailInfo then Postal_BlackBook:MAIL_CLOSED() end
end

function Postal_BlackBook:OnEnable()
	if not Postal_BlackBookButton then
		-- Create the Menu Button
		Postal_BlackBookButton = CreateFrame("Button", "Postal_BlackBookButton", SendMailFrame)
		Postal_BlackBookButton:SetWidth(25)
		Postal_BlackBookButton:SetHeight(25)
		Postal_BlackBookButton:SetPoint("LEFT", SendMailNameEditBox, "RIGHT", -2, 2)
		Postal_BlackBookButton:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
		Postal_BlackBookButton:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Round")
		Postal_BlackBookButton:SetDisabledTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Disabled")
		Postal_BlackBookButton:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Down")
		Postal_BlackBookButton:SetScript("OnClick", function(self, button, down)
			if Postal_DropDownMenu.initialize ~= Postal_BlackBook.BlackBookMenu then
				PostyDDM_Close()
				Postal_DropDownMenu.initialize = Postal_BlackBook.BlackBookMenu
			end
			PostyDDM_Toggle(1, nil, Postal_DropDownMenu, self:GetName(), 0, 0)
		end)
		Postal_BlackBookButton:SetScript("OnHide", Postal_DropDownMenu.HideMenu)
	end

	local db = Postal.db.profile.BlackBook

	if SendMailNameEditBox.SetHistoryLines then SendMailNameEditBox:SetHistoryLines(15) end
	-- Post-hooks securises : remplacer SendMailFrame_Reset et
	-- MailFrameTab_OnClick (RawHook) contaminait les onglets du courrier, et la
	-- barre d'action manette de Blizzard levait ADDON_ACTION_FORBIDDEN
	-- (SetPreferredGamepadInteractTarget). Le destinataire est maintenant
	-- note a l'envoi (SendMail), puis remis apres la remise a zero.
	if SendMail then self:SecureHook("SendMail", "OnSendMail") end
	if SendMailFrame_Reset then self:SecureHook("SendMailFrame_Reset") end
	if MailFrameTab_OnClick then self:SecureHook("MailFrameTab_OnClick") end
	if db.UseAutoComplete then
		self:RawHookScript(SendMailNameEditBox, "OnChar")
	end
	self:HookScript(SendMailNameEditBox, "OnEditFocusGained")
	if SendMailCostMoneyFrame then
		if SendMailFrame_Update then self:SecureHook("SendMailFrame_Update", "FitPostage") end
		self:HookScript(SendMailFrame, "OnShow", "FitPostage")
	end
	if AutoComplete_Update then self:SecureHook("AutoComplete_Update") end
	if Postal.WOWBCClassic then
		self:RegisterEvent("MAIL_SHOW")
	else
		Postal_BlackBook:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
	end
	self:RegisterEvent("PLAYER_ENTERING_WORLD", "AddAlt")

	if AUTOCOMPLETE_FLAG_ALL and AutoCompleteEditBox_SetAutoCompleteSource then
	local exclude = bit.bor(db.AutoCompleteFriends and AUTOCOMPLETE_FLAG_NONE or AUTOCOMPLETE_FLAG_FRIEND,
		db.AutoCompleteGuild and AUTOCOMPLETE_FLAG_NONE or AUTOCOMPLETE_FLAG_IN_GUILD)
	Postal_BlackBook_Autocomplete_Flags.include = bit.bxor(
		db.ExcludeRandoms and (bit.bor(AUTOCOMPLETE_FLAG_FRIEND, AUTOCOMPLETE_FLAG_IN_GUILD)) or AUTOCOMPLETE_FLAG_ALL, exclude)

	-- apply new flag filter to the editbox
	AutoCompleteEditBox_SetAutoCompleteSource(SendMailNameEditBox, GetAutoCompleteResults, Postal_BlackBook_Autocomplete_Flags.include, Postal_BlackBook_Autocomplete_Flags.exclude)
	end

	-- Delete Real ID database. Patch 4.0.1 onwards no longer allows addons to obtain Real ID information.
	Postal.db.global.BlackBook.realID = nil
	db.AutoCompleteRealIDFriends = nil

	-- Delete old recent data without faction and realm data
	for i = #Postal.db.profile.BlackBook.recent, 1, -1 do
		local p, r, f = strsplit("|", Postal.db.profile.BlackBook.recent[i])
		if (not r) or (not f) then
			tremove(Postal.db.profile.BlackBook.recent, i)
		end
	end

	-- For enabling after a disable
	Postal_BlackBookButton:Show()
	self:FitPostage()
end

-- "Frais de port :" et son montant sont alignes a droite, sur la meme ligne que
-- la fleche du carnet : trop larges (texte traduit, prix avec pieces jointes),
-- ils passaient dessous. On les reduit juste assez pour tenir a cote.
function Postal_BlackBook:FitPostage()
	local cost = SendMailCostMoneyFrame
	if not cost then return end
	local scale = 1
	if Postal_BlackBookButton:IsShown() then
		local label
		for _, region in ipairs({ cost:GetRegions() }) do
			if region:GetObjectType() == "FontString" and region:GetText() == SEND_MAIL_COST then label = region end
		end
		local right, left = SendMailFrame:GetRight(), Postal_BlackBookButton:GetRight()
		if not label or not right or not left then return end
		-- 4 : marge droite d'origine ; 3 : ecart entre le texte et le montant
		local needed = label:GetStringWidth() + 3 + cost:GetWidth()
		if needed <= 0 then return end
		scale = max(0.6, min(1, (right - 4 - left) / needed))
	end
	-- Centre vertical d'origine (y = -34, hauteur 13), quelle que soit l'echelle
	cost:SetScale(scale)
	cost:ClearAllPoints()
	cost:SetPoint("RIGHT", SendMailFrame, "TOPRIGHT", -4 / scale, -40.5 / scale)
end

function Postal_BlackBook:OnDisable()
	-- Disabling modules unregisters all events/hook automatically
	if SendMailNameEditBox.SetHistoryLines then SendMailNameEditBox:SetHistoryLines(1) end
	Postal_BlackBookButton:Hide()
	self:FitPostage()
	SendMailNameEditBox.autoCompleteParams = AUTOCOMPLETE_LIST.MAIL
end

function Postal_BlackBook:MAIL_SHOW()
	if Postal.WOWBCClassic then
		self:RegisterEvent("MAIL_CLOSED", "Reset")
	else
		Postal_BlackBook:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", "Reset")
	end
	self:RegisterEvent("PLAYER_LEAVING_WORLD", "Reset")
	if self.AddAlt then self:AddAlt() end
	-- Ask the server for a fresh in-game friend list
	if C_FriendList and C_FriendList.ShowFriends then pcall(C_FriendList.ShowFriends)
	elseif ShowFriends then pcall(ShowFriends) end
end

function Postal_BlackBook:MAIL_CLOSED()
end

function Postal_BlackBook:Reset(event)
	if Postal.WOWBCClassic then
		self:UnregisterEvent("MAIL_CLOSED")
	else
		self:UnregisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE")
	end
	self:UnregisterEvent("PLAYER_LEAVING_WORLD")
end

-- We do this once on MAIL_SHOW because UnitFactionGroup() is only valid after
-- PLAYER_ENTERING_WORLD and because Postal might be LoD due to AddOnLoader
-- and PLAYER_ENTERING_WORLD won't fire in that scenerio.
function Postal_BlackBook:AddAlt()
	local realm = GetRealmName()
	local faction = UnitFactionGroup("player")
	local player = Postal:PlayerName()
	local level = UnitLevel("player")
	local _, class = UnitClass("player")
	if not realm or not faction or not player or not level or not class then return end
	local namestring = ("%s|%s|%s|%s|%s"):format(player, realm, faction, level, class)
	local db = Postal.db.global.BlackBook.alts
	Postal_BlackBook:CleanOldAlts(realm)
	enableAltsMenu = false
	enableAllAltsMenu = false
	for i = #db, 1, -1 do
		local p, r, f, l, c = strsplit("|", db[i])
		if p == player and r == realm and f == faction then
			tremove(db, i)
		end
		if p ~= player and r == realm and f == faction then
			enableAltsMenu = true
		end
		if p ~= player or r ~= realm or f ~= faction then
			enableAllAltsMenu = true
		end
	end
	tinsert(db, namestring)
	table.sort(db)
	self:UnregisterEvent("PLAYER_ENTERING_WORLD")
	self.AddAlt = nil -- Kill ourselves so we only run it once
end

-- Nettoie les rerolls enregistres avec le prenom seul par les versions
-- precedentes de Posty.
function Postal_BlackBook:CleanOldAlts(realm)
	local db = Postal.db.global.BlackBook.alts
	local sep = Constants and Constants.CharacterNameSeparatorConsts
		and Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR or " "
	if RegionalUniqueNamesEnabled and RegionalUniqueNamesEnabled() then
		for i = #db, 1, -1 do
			local p, r = strsplit("|", db[i])
			if r == realm and not p:find(sep, 1, true) then tremove(db, i) end
		end
	end
end

-- Texte "(niveau classe)", sans le niveau s'il est inconnu.
function Postal_BlackBook.LevelClass(l, c)
	local className = LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[c] or c
	if not tonumber(l) or tonumber(l) == 0 then return className end
	return l.." "..className
end

-- Forever est sans royaume : le nom complet suffit comme destinataire.
function Postal_BlackBook.AltName(p, r)
	if RegionalUniqueNamesEnabled and RegionalUniqueNamesEnabled() then return p end
	return p.."-"..r
end

-- Texte d'un reroll dans les menus : nom et faction, plus le royaume ailleurs.
function Postal_BlackBook.AltLabel(p, r, f)
	return Postal_BlackBook.AltName(p, r).."-"..f
end

function Postal_BlackBook.DeleteAlt(dropdownbutton, arg1, arg2, checked)
	local realm = GetRealmName()
	local faction = UnitFactionGroup("player")
	local player = Postal:PlayerName()
	local db = Postal.db.global.BlackBook.alts
	enableAltsMenu = false
	enableAllAltsMenu  = false
	for i = #db, 1, -1 do
		if arg1 == db[i] then
			tremove(db, i)
		else
			local p, r, f = strsplit("|", db[i])
			if r == realm and f == faction and p ~= player then
				enableAltsMenu = true
			end
			if r ~= realm or f ~= faction or p ~= player then
			enableAllAltsMenu = true
			end
		end
	end
	PostyDDM_Close()
end

-- Only called on a mail that is sent successfully
function Postal_BlackBook:OnSendMail(recipient)
	local name = strtrim(recipient or "")
	if name == "" then return end
	if SendMailNameEditBox.AddHistoryLine then SendMailNameEditBox:AddHistoryLine(name) end
	self.pendingRefill = name

	local realm = GetRealmName()
	local faction = UnitFactionGroup("player")
	if not realm or not faction then return end

	local namestring = ("%s|%s|%s"):format(name, realm, faction)
	local db = Postal.db.profile.BlackBook.recent
	for k = 1, #db do
		if namestring == db[k] then tremove(db, k) break end
	end
	tinsert(db, 1, namestring)
	for k = #db, 21, -1 do
		tremove(db, k)
	end
end

function Postal_BlackBook:SendMailFrame_Reset()
	local name = self.pendingRefill
	self.pendingRefill = nil
	if name and Postal.db.profile.BlackBook.AutoFill then
		SendMailNameEditBox:SetText(name)
		SendMailNameEditBox:HighlightText()
	end
end

function Postal_BlackBook.ClearRecent(dropdownbutton, arg1, arg2, checked)
	wipe(Postal.db.profile.BlackBook.recent)
	PostyDDM_Close()
end

function Postal_BlackBook:MailFrameTab_OnClick(button, tab)
	if not tab and button and button.GetID then tab = button:GetID() end
	if Postal.db.profile.BlackBook.AutoFill and tab == 2 then
		local realm = GetRealmName()
		local faction = UnitFactionGroup("player")
		local player = Postal:PlayerName()

		-- Find the first eligible recently mailed
		for i = 1, #Postal.db.profile.BlackBook.recent do
			local p, r, f = strsplit("|", Postal.db.profile.BlackBook.recent[i])
			if r == realm and f == faction and p ~= player then
				if p and SendMailNameEditBox:GetText() == "" then
					SendMailNameEditBox:SetText(p)
					SendMailNameEditBox:HighlightText()
					break
				end
			end
		end
	end
end

function Postal_BlackBook:OnEditFocusGained(editbox, ...)
	-- Most other addons aren't hooking properly and do not pass in editbox at all.
	SendMailNameEditBox:HighlightText()
end

function Postal_BlackBook:AutoComplete_Update(parent, text, cursorPosition)
	if parent == SendMailNameEditBox and Postal.db.profile.BlackBook.DisableBlizzardAutoComplete then
		AutoComplete_HideIfAttachedTo(parent)
	end
end

-- OnChar fires before OnTextChanged
-- OnChar does not fire for Backspace, Delete keys that shorten the text
-- Hook player name autocomplete to look in our dbs first
function Postal_BlackBook:OnChar(editbox, ...)
	if editbox:GetUTF8CursorPosition() ~= strlenutf8(editbox:GetText()) then return end

	local db = Postal.db.profile.BlackBook
	local text = strupper(editbox:GetText())
	local textlen = strlen(text)
	local realm = GetRealmName()
	local faction = UnitFactionGroup("player")
	local player = Postal:PlayerName()
	local newname

	-- Check all alt list
	if db.AutoCompleteAllAlts then
		local nosptext = text:gsub("%s*","") -- ignore spaces in matching fully-qualified names
		local db = Postal.db.global.BlackBook.alts
		for i = 1, #db do
			local p, r, f = strsplit("|", db[i])
			if p ~= player and r ~= realm then
				if strfind(strupper(Postal_BlackBook.AltName(p, r)):gsub("%s*",""), nosptext, 1, 1) == 1 then
					newname = Postal_BlackBook.AltName(p, r)
					break
				end
			end
		end
	end

	-- Check alt list
	if db.AutoCompleteAlts then
		local db = Postal.db.global.BlackBook.alts
		for i = 1, #db do
			local p, r, f = strsplit("|", db[i])
			if r == realm and f == faction and p ~= player then
				if strfind(strupper(p), text, 1, 1) == 1 then
					newname = p
					break
				end
			end
		end
	end


	-- Check recent list
	if not newname and db.AutoCompleteRecent then
		local db2 = db.recent
		for j = 1, #db2 do
			local p, r, f = strsplit("|", db2[j])
			if r == realm and f == faction and p ~= player then
				if strfind(strupper(p), text, 1, 1) == 1 then
					newname = p
					break
				end
			end
		end
	end

	-- Check contacts list
	if not newname and db.AutoCompleteContacts then
		local db2 = db.contacts
		for j = 1, #db2 do
			local name = db2[j]
			if strfind(strupper(name), text, 1, 1) == 1 then
				newname = name
				break
			end
		end
	end

	-- Check Battle.net friends' remembered characters
	if not newname and db.AutoCompleteFriendAlts and db.TrackFriendAlts ~= false then
		local me = strupper(player)
		for _, friend in pairs(Postal.db.global.BNetFriendAlts) do
			for key, data in pairs(friend.chars or {}) do
				local charName, realmName = strsplit("|", key)
				local f = strsplit("|", data)
				if (not f or f == "" or f == faction) and strupper(charName) ~= me
					and strfind(strupper(charName), text, 1, 1) == 1 then
					newname = MailNameFor(charName, realmName)
					break
				end
			end
			if newname then break end
		end
	end

	-- Check RealID friends that are online :: rewrite  due to API changes - Jonny
	if not newname and db.AutoCompleteFriends then
		local numBNetTotal, numBNetOnline = BNGetNumFriends()
		for i = 1, numBNetOnline do
			if Postal.WOWRetail then
				local accountInfo = C_BattleNet.GetFriendAccountInfo(i)
				if (accountInfo.gameAccountInfo.characterName and accountInfo.gameAccountInfo.clientProgram == BNET_CLIENT_WOW and CanCooperateWithGameAccount(accountInfo) and accountInfo.gameAccountInfo.wowProjectID == 1 ) then
					if strfind(strupper(accountInfo.gameAccountInfo.characterName), text, 1, 1) == 1 then
						newname = accountInfo.gameAccountInfo.characterName
						break
					end
				end
			end
			if Postal.WOWClassic or Postal.WOWBCClassic or Postal.WOWWotLKClassic or Postal.WOWCataClassic or Postal.WOWMists then
				local presenceID, presenceName, battleTag, isBattleTagPresence, toonName, toonID, client, isOnline, lastOnline, isAFK, isDND, messageText, noteText, isRIDFriend, messageTime, canSoR = BNGetFriendInfo(i)
				if (toonName and client == BNET_CLIENT_WOW and CanCooperateWithGameAccount(toonID)) then
					if strfind(strupper(toonName), text, 1, 1) == 1 then
						newname = toonName
						break
					end
				end
			end
		end
	end

	-- The Blizzard autocomplete is borked for guild. So we implement our own for guild autocomplete
	if not newname and db.AutoCompleteGuild and IsInGuild() then
		local numMembers, numOnline = GetNumGuildMembers(true)
		for i = 1, numMembers do
			local name, rank, rankIndex, level, class, zone, note, officernote, online, status, classFileName, achievementPoints, achievementRank, isMobile, canSoR = GetGuildRosterInfo(i)
			if strfind(strupper(name), text, 1, 1) == 1 then
				newname = name
				break
			end
		end
	end

	-- Call the original Blizzard function to autocomplete and for its popup
	self.hooks[SendMailNameEditBox].OnChar(editbox, ...)

	-- Set our match if we found one (overriding Blizzard's match if there's one)
	if newname then
		editbox:SetText(newname)
		editbox:HighlightText(textlen, -1)
		editbox:SetCursorPosition(textlen)
	end
end

function Postal_BlackBook.SetSendMailName(dropdownbutton, arg1, arg2, checked)
	SendMailNameEditBox:SetText(arg1)
	if SendMailNameEditBox:HasFocus() then SendMailSubjectEditBox:SetFocus() end
	PostyDDM_Close()
end

-- Dans tout ce fichier, une ligne de menu qui choisit un destinataire affiche
-- aussi la note de ce personnage.
local AddMenuButton = PostyDDM_AddButton
local function PostyDDM_AddButton(info, level)
	local text = info.text
	if text and info.arg1 and info.func == Postal_BlackBook.SetSendMailName then
		info.text = text..Postal.Notes:Suffix(info.arg1)
	end
	AddMenuButton(info, level)
	info.text = text
end

function Postal_BlackBook.EditNote()
	Postal.Notes:Edit(SendMailNameEditBox:GetText())
end

function Postal_BlackBook.AddContact(dropdownbutton, arg1, arg2, checked)
	local name = strtrim(SendMailNameEditBox:GetText())
	if name == "" then return end
	local db = Postal.db.profile.BlackBook.contacts
	for k = 1, #db do
		if name == db[k] then return end
	end
	tinsert(db, name)
	table.sort(db)
end

function Postal_BlackBook.RemoveContact(dropdownbutton, arg1, arg2, checked)
	local name = strtrim(SendMailNameEditBox:GetText())
	if name == "" then return end
	local db = Postal.db.profile.BlackBook.contacts
	for k = 1, #db do
		if name == db[k] then tremove(db, k) return end
	end
end

-- Amis affiches dans le menu : amis du jeu et tous les amis Battle.net, meme
-- deconnectes. Entrees : { name, label, order, sortKey } ; name est nil quand
-- aucun personnage de l'ami n'est connu (ligne grisee).
local friendEntries = {}

local function AddFriendEntry(seen, name, label, order, sortKey)
	if name then
		if name == "" or seen[name] then return end
		seen[name] = true
	end
	friendEntries[#friendEntries + 1] = { name = name, label = label, order = order, sortKey = strlower(sortKey or name or "") }
end

-- Builds "Name" or "Name-Realm" depending on whether the character is on our realm
function MailNameFor(charName, realmName)
	if not charName or charName == "" then return nil end
	if strfind(charName, "-", 1, true) then return charName end
	if realmName and realmName ~= "" then
		realmName = gsub(realmName, "[%s%-']", "")
		local myRealm = GetNormalizedRealmName and GetNormalizedRealmName() or gsub(GetRealmName(), "[%s%-']", "")
		if realmName ~= myRealm then return charName.."-"..realmName end
	end
	return charName
end

-- Server type tag (PvP / RPG / PvE / HC) deduced from a realm name
local function RealmTypeTag(realmName)
	if not realmName or realmName == "" then return nil end
	local r = strlower(gsub(realmName, "[%s%-']", ""))
	if strfind(r, "hardcore", 1, true) or strfind(r, "hc$") then return "HC" end
	if strfind(r, "rpg", 1, true) or strfind(r, "rp$") or strfind(r, "rppv[pe]$") then return "RPG" end
	if strfind(r, "pvp", 1, true) then return "PvP" end
	if strfind(r, "pve", 1, true) then return "PvE" end
	return nil
end

-- Menu label: character name without realm, followed by the server type tag
local function FriendDisplayName(mailName)
	local charName, realmName = strmatch(mailName, "^([^%-]+)%-(.+)$")
	if not charName then
		charName = mailName
		realmName = GetRealmName()
	end
	local tag = RealmTypeTag(realmName)
	if tag then return format("%s |cffffd200%s|r", charName, tag) end
	return charName
end

local function IsMailableGameAccount(g)
	if not g or not g.isOnline or not g.characterName or g.characterName == "" then return false end
	if g.clientProgram ~= BNET_CLIENT_WOW then return false end
	if WOW_PROJECT_ID and g.wowProjectID and g.wowProjectID ~= WOW_PROJECT_ID then return false end
	local myFaction = UnitFactionGroup("player")
	if g.factionName and myFaction and g.factionName ~= myFaction then return false end
	return true
end

-- Dernier personnage postable vu pour un ami Battle.net (meme faction, meme
-- version du jeu) : le jeu ne donne aucun personnage pour un ami deconnecte.
-- Renvoie le nom d'expedition et la classe, ou nil.
function Postal:LastFriendChar(battleTag)
	local friend = battleTag and self.db.global.BNetFriendAlts[battleTag]
	if not friend then return nil end
	local myFaction = UnitFactionGroup("player")
	local me = self:PlayerName()
	local bestName, bestClass, bestTime
	for key, data in pairs(friend.chars or {}) do
		local charName, realmName = strsplit("|", key)
		local f, _, c, proj, seenAt = strsplit("|", data)
		local projOK = not WOW_PROJECT_ID or not proj or proj == "" or tonumber(proj) == WOW_PROJECT_ID
		local factionOK = not f or f == "" or not myFaction or f == myFaction
		local mail = MailNameFor(charName, realmName)
		local t = tonumber(seenAt) or 0
		if projOK and factionOK and mail and mail ~= me and (not bestTime or t > bestTime) then
			bestName, bestClass, bestTime = mail, c, t
		end
	end
	return bestName, bestClass
end

function Postal_BlackBook:SortAndCountNumFriends()
	wipe(friendEntries)
	local seen = {}

	-- In-game (character) friends
	if C_FriendList and C_FriendList.GetNumFriends then
		for i = 1, (C_FriendList.GetNumFriends() or 0) do
			local fi = C_FriendList.GetFriendInfoByIndex(i)
			if fi and fi.name then
				local label = fi.connected and FriendDisplayName(fi.name) or ("|cff808080"..FriendDisplayName(fi.name).."|r")
				AddFriendEntry(seen, fi.name, label, fi.connected and 1 or 2)
			end
		end
	elseif GetNumFriends then
		for i = 1, (GetNumFriends() or 0) do
			local name, _, _, _, connected = GetFriendInfo(i)
			if name then
				AddFriendEntry(seen, name, connected and FriendDisplayName(name) or ("|cff808080"..FriendDisplayName(name).."|r"), connected and 1 or 2)
			end
		end
	end

	local function AddOnline(charName, realmName, tag)
		local name = MailNameFor(charName, realmName)
		AddFriendEntry(seen, name, format("%s |cff82c5ff(%s)|r", FriendDisplayName(name), tag), 1)
	end
	-- Ami sans personnage joignable en jeu : son dernier personnage connu
	local function AddOffline(battleTag, tag)
		local name = Postal:LastFriendChar(battleTag)
		if name then
			AddFriendEntry(seen, name, format("|cff808080%s (%s)|r", (strmatch(name, "^([^%-]+)") or name), tag), 2)
		else
			AddFriendEntry(seen, nil, format("%s - %s", tag, L["no known character"]), 3, battleTag or tag)
		end
	end

	-- Battle.net friends, online or not
	local numBNet = BNGetNumFriends and BNGetNumFriends() or 0
	for i = 1, numBNet do
		if C_BattleNet and C_BattleNet.GetFriendAccountInfo then
			local acc = C_BattleNet.GetFriendAccountInfo(i)
			if acc then
				local tag = acc.accountName or (acc.battleTag and (strsplit("#", acc.battleTag))) or ""
				local numGame = C_BattleNet.GetFriendNumGameAccounts and C_BattleNet.GetFriendNumGameAccounts(i) or 0
				local found = false
				for j = 1, numGame do
					local g = C_BattleNet.GetFriendGameAccountInfo(i, j)
					if IsMailableGameAccount(g) then
						found = true
						AddOnline(g.characterName, g.realmName, tag)
					end
				end
				local g = acc.gameAccountInfo
				if not found and IsMailableGameAccount(g) then
					found = true
					AddOnline(g.characterName, g.realmName, tag)
				end
				if not found then AddOffline(acc.battleTag, tag) end
			end
		elseif BNGetFriendInfo then
			local _, presenceName, battleTag, _, toonName, toonID, client, isOnline = BNGetFriendInfo(i)
			local tag = presenceName or (battleTag and (strsplit("#", battleTag))) or ""
			if isOnline and toonName and client == BNET_CLIENT_WOW then
				local realmName
				if BNGetGameAccountInfo and toonID then
					realmName = select(4, BNGetGameAccountInfo(toonID))
				end
				AddOnline(toonName, realmName, tag)
			else
				AddOffline(battleTag, tag)
			end
		end
	end
	-- Battle.net indisponible : les amis deja memorises restent proposes
	if numBNet == 0 then
		for battleTag, friend in pairs(Postal.db.global.BNetFriendAlts) do
			if Postal:LastFriendChar(battleTag) then
				AddOffline(battleTag, friend.name or (strsplit("#", battleTag)))
			end
		end
	end

	-- Connectes d'abord, puis deconnectes, puis amis sans personnage connu
	table.sort(friendEntries, function(a, b)
		if a.order ~= b.order then return a.order < b.order end
		return a.sortKey < b.sortKey
	end)
	return #friendEntries
end

-- Ajoute au menu les amis first..last de friendEntries
local function AddFriendButtons(info, level, first, last)
	for i = first, math.min(last, #friendEntries) do
		local e = friendEntries[i]
		info.text = e.label
		info.disabled = not e.name or nil
		info.func = e.name and Postal_BlackBook.SetSendMailName or nil
		info.arg1 = e.name
		PostyDDM_AddButton(info, level)
	end
	info.disabled = nil
end

-- Rerolls d'amis Battle.net ---------------------------------------------------
-- Le jeu ne donne que le personnage joue en ce moment par un ami Battle.net.
-- Core (ScanBNetFriends) note chaque personnage vu sous le BattleTag de l'ami ;
-- ce menu les liste, meme quand l'ami est deconnecte ou sur un autre perso.
local friendAltList = {}

local function FriendAltCharLabel(entry)
	local text = FriendDisplayName(entry.mail)
	if entry.class and entry.class ~= "" then
		local clr = CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[entry.class] or RAID_CLASS_COLORS[entry.class]
		if clr then
			local lvl = entry.level ~= "" and (entry.level.." ") or ""
			text = format("%s |cff%.2x%.2x%.2x(%s%s)|r", text, clr.r*255, clr.g*255, clr.b*255, lvl,
				(LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[entry.class]) or entry.class)
		end
	end
	if entry.online then
		return "|cff19ff19\226\128\162|r "..text
	end
	return text
end

-- Construit la liste triee des amis et de leurs personnages postables
-- (meme faction, meme version du jeu). Renvoie le nombre d'amis.
function Postal_BlackBook:BuildFriendAltList()
	wipe(friendAltList)
	if Postal.db.profile.BlackBook.TrackFriendAlts == false then return 0 end
	if Postal.ScanBNetFriends then Postal:ScanBNetFriends() end

	-- Personnages connectes en ce moment
	local online = {}
	if BNGetNumFriends and C_BattleNet and C_BattleNet.GetFriendAccountInfo then
		for i = 1, (BNGetNumFriends() or 0) do
			local acc = C_BattleNet.GetFriendAccountInfo(i)
			if acc then
				local numGame = C_BattleNet.GetFriendNumGameAccounts and C_BattleNet.GetFriendNumGameAccounts(i) or 0
				for j = 1, numGame do
					local g = C_BattleNet.GetFriendGameAccountInfo(i, j)
					if IsMailableGameAccount(g) then online[MailNameFor(g.characterName, g.realmName)] = true end
				end
				if IsMailableGameAccount(acc.gameAccountInfo) then
					local g = acc.gameAccountInfo
					online[MailNameFor(g.characterName, g.realmName)] = true
				end
			end
		end
	end

	local myFaction = UnitFactionGroup("player")
	local me = Postal:PlayerName()
	for tag, friend in pairs(Postal.db.global.BNetFriendAlts) do
		local chars = {}
		for key, data in pairs(friend.chars or {}) do
			local charName, realmName = strsplit("|", key)
			local f, l, c, proj = strsplit("|", data)
			local projOK = not WOW_PROJECT_ID or not proj or proj == "" or tonumber(proj) == WOW_PROJECT_ID
			local factionOK = not f or f == "" or not myFaction or f == myFaction
			local mail = MailNameFor(charName, realmName)
			if projOK and factionOK and mail and mail ~= me then
				chars[#chars + 1] = { key = key, mail = mail, level = l or "", class = c, online = online[mail] }
			end
		end
		if #chars > 0 then
			table.sort(chars, function(a, b)
				if a.online ~= b.online then return a.online and true or false end
				return a.mail < b.mail
			end)
			local anyOnline = false
			for _, e in ipairs(chars) do if e.online then anyOnline = true break end end
			friendAltList[#friendAltList + 1] = { tag = tag, name = friend.name or (strsplit("#", tag)), chars = chars, online = anyOnline }
		end
	end
	table.sort(friendAltList, function(a, b) return strlower(a.name) < strlower(b.name) end)
	return #friendAltList
end

function Postal_BlackBook.DeleteFriendAlt(dropdownbutton, arg1, arg2, checked)
	local db = Postal.db.global.BNetFriendAlts
	local friend = arg1 and db[arg1]
	if friend then
		if arg2 then friend.chars[arg2] = nil end
		if not arg2 or not next(friend.chars) then db[arg1] = nil end
	end
	PostyDDM_Close()
end

function Postal_BlackBook.BlackBookMenu(self, level)
	if not level then return end
	local altstable = {}
	local info = self.info
	local numAltsOnList = 0
	wipe(info)
	wipe(altstable)
	if enableAltsMenu then
		local db = Postal.db.global.BlackBook.alts
		local realm = GetRealmName()
		local faction = UnitFactionGroup("player")
		local player = Postal:PlayerName()
		for k in pairs(db) do
			local p, r, f, l, c = strsplit("|", db[k])
			if r == realm and f == faction and p ~= player then
				numAltsOnList = numAltsOnList + 1
				table.insert(altstable,db[k])
			end
		end
	end

	if level == 1 then
		info.isTitle = 1
		info.text = L["Contacts"]
		info.notCheckable = 1
		PostyDDM_AddButton(info, level)

		info.disabled = nil
		info.isTitle = nil

		local db = Postal.db.profile.BlackBook.contacts
		for i = 1, #db do
			info.text = db[i]
			info.func = Postal_BlackBook.SetSendMailName
			info.arg1 = db[i]
			PostyDDM_AddButton(info, level)
		end

		info.arg1 = nil
		if #db > 0 then
			info.disabled = 1
			info.text = nil
			info.func = nil
			PostyDDM_AddButton(info, level)
			info.disabled = nil
		end

		info.text = L["Add Contact"]
		info.func = Postal_BlackBook.AddContact
		PostyDDM_AddButton(info, level)

		info.text = L["Remove Contact"]
		info.func = Postal_BlackBook.RemoveContact
		PostyDDM_AddButton(info, level)

		info.text = L["Add or Edit Note"]
		info.func = Postal_BlackBook.EditNote
		info.disabled = strtrim(SendMailNameEditBox:GetText()) == "" or nil
		PostyDDM_AddButton(info, level)

		info.disabled = 1
		info.text = nil
		info.func = nil
		PostyDDM_AddButton(info, level)

		info.hasArrow = 1
		info.keepShownOnClick = 1
		info.func = self.UncheckHack

		info.disabled = #Postal.db.profile.BlackBook.recent == 0
		info.text = L["Recently Mailed"]
		info.value = "recent"
		PostyDDM_AddButton(info, level)

		info.disabled = not enableAltsMenu
		info.text = L["Alts"]
		info.value = "alt"
		PostyDDM_AddButton(info, level)

		info.disabled = not enableAllAltsMenu
		info.text = L["All Alts"]
		info.value = "allalt"
		PostyDDM_AddButton(info, level)

		info.disabled = Postal_BlackBook:SortAndCountNumFriends() == 0
		info.text = L["Friends"]
		info.value = "friend"
		PostyDDM_AddButton(info, level)

		if Postal.db.profile.BlackBook.TrackFriendAlts ~= false then
			info.disabled = Postal_BlackBook:BuildFriendAltList() == 0
			info.text = L["Friends' Alts"]
			info.value = "friendalt"
			PostyDDM_AddButton(info, level)
		end

		info.disabled = not IsInGuild()
		info.text = L["Guild"]
		info.value = "guild"
		PostyDDM_AddButton(info, level)

		wipe(info)
		info.disabled = 1
		info.notCheckable = 1
		PostyDDM_AddButton(info, level)
		info.disabled = nil

		info.text = CLOSE
		info.func = self.HideMenu
		PostyDDM_AddButton(info, level)

	elseif level == 2 then
		info.notCheckable = 1
		if PostyDDM_MENU_VALUE == "recent" then
			local realm = GetRealmName()
			local faction = UnitFactionGroup("player")
			local player = Postal:PlayerName()
			local db = Postal.db.profile.BlackBook.recent
			if #db == 0 then return end
			for i = 1, #db do
				local p, r, f = strsplit("|", db[i])
				if r == realm and f == faction and p ~= player then
					info.text = p
					info.func = Postal_BlackBook.SetSendMailName
					info.arg1 = p
					PostyDDM_AddButton(info, level)
				end
			end

			info.disabled = 1
			info.text = nil
			info.func = nil
			info.arg1 = nil
			PostyDDM_AddButton(info, level)
			info.disabled = nil

			info.text = L["Clear list"]
			info.func = Postal_BlackBook.ClearRecent
			info.arg1 = nil
			PostyDDM_AddButton(info, level)

		elseif PostyDDM_MENU_VALUE == "alt" then
			if not enableAltsMenu then return end
			local db = altstable
			info.notCheckable = 1
			-- 25 or less, don't need multi level menus
			if numAltsOnList > 0 and numAltsOnList <= 25 then
				for i = 1, numAltsOnList do
					local p, r, f, l, c = strsplit("|", db[i])
					if l and c then
						local clr = CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[c] or RAID_CLASS_COLORS[c] or HIGHLIGHT_FONT_COLOR
						info.text = format("|cff%.2x%.2x%.2x%s (%s)|r", clr.r*255, clr.g*255, clr.b*255, p, Postal_BlackBook.LevelClass(l, c))
					else
						info.text = p
					end
					info.func = Postal_BlackBook.SetSendMailName
					info.arg1 = p
					PostyDDM_AddButton(info, level)
				end

				info.disabled = 1
				info.text = nil
				info.func = nil
				info.arg1 = nil
				PostyDDM_AddButton(info, level)
				info.disabled = nil

				info.text = L["Delete"]
				info.hasArrow = 1
				info.keepShownOnClick = 1
				info.func = self.UncheckHack
				info.value = "deletealt"
				PostyDDM_AddButton(info, level)
			-- More than 25 people, split the list into multiple sublists of 25
			elseif numAltsOnList > 25 then
				info.hasArrow = 1
				info.keepShownOnClick = 1
				info.func = self.UncheckHack
				for i = 1, math.ceil(numAltsOnList/25) do
					info.text  = L["Part %d"]:format(i)
					info.value = "sapart"..i
					PostyDDM_AddButton(info, level)
				end
			end
			-- ensure long lists stay on screen
			if PostyDDList2 then PostyDDList2:SetClampedToScreen(true) end
			if PostyDDList3 then PostyDDList3:SetClampedToScreen(true) end
			if PostyDDList4 then PostyDDList4:SetClampedToScreen(true) end

elseif PostyDDM_MENU_VALUE == "allalt" then
			if not enableAllAltsMenu then return end
			local db = Postal.db.global.BlackBook.alts
			local realm = GetRealmName()
			local faction = UnitFactionGroup("player")
			local player = Postal:PlayerName()
			local plre = player.."-"..realm
			info.notCheckable = 1
			-- 25 or less, don't need multi level menus
			if #db > 0 and #db <= 25 then
				for i = 1, #db do
					local p, r, f, l, c = strsplit("|", db[i])
					local pr = p.."-"..r
					if (pr ~= plre ) then
						if l and c then
							local clr = CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[c] or RAID_CLASS_COLORS[c] or HIGHLIGHT_FONT_COLOR
							info.text = format("|cff%.2x%.2x%.2x%s (%s)|r", clr.r*255, clr.g*255, clr.b*255, Postal_BlackBook.AltLabel(p, r, f), Postal_BlackBook.LevelClass(l, c))
						else
							info.text = Postal_BlackBook.AltLabel(p, r, f)
						end
						info.func = Postal_BlackBook.SetSendMailName
						info.arg1 = Postal_BlackBook.AltName(p, r)
						PostyDDM_AddButton(info, level)
					end
				end
				info.disabled = 1
				info.text = nil
				info.func = nil
				info.arg1 = nil
				PostyDDM_AddButton(info, level)
				info.disabled = nil

				info.text = L["Delete"]
				info.hasArrow = 1
				info.keepShownOnClick = 1
				info.func = self.UncheckHack
				info.value = "deleteallalt"
				PostyDDM_AddButton(info, level)
			-- More than 25 people, split the list into multiple sublists of 25
			elseif #db > 25 then
				info.hasArrow = 1
				info.keepShownOnClick = 1
				info.func = self.UncheckHack
				for i = 1, math.ceil(#db/25) do
					info.text  = L["Part %d"]:format(i)
					info.value = "aapart"..i
					PostyDDM_AddButton(info, level)
				end
			end
			-- ensure long lists stay on screen
			if PostyDDList2 then PostyDDList2:SetClampedToScreen(true) end
			if PostyDDList3 then PostyDDList3:SetClampedToScreen(true) end
			if PostyDDList4 then PostyDDList4:SetClampedToScreen(true) end

		elseif PostyDDM_MENU_VALUE == "friend" then
			-- Friends list
			local numFriends = Postal_BlackBook:SortAndCountNumFriends()

			-- 25 or less, don't need multi level menus
			if numFriends > 0 and numFriends <= 25 then
				AddFriendButtons(info, level, 1, numFriends)
			elseif numFriends > 25 then
				-- More than 25 people, split the list into multiple sublists of 25
				info.hasArrow = 1
				info.keepShownOnClick = 1
				info.func = self.UncheckHack
				for i = 1, math.ceil(numFriends/25) do
					info.text  = L["Part %d"]:format(i)
					info.value = "fpart"..i
					PostyDDM_AddButton(info, level)
				end
			end

		elseif PostyDDM_MENU_VALUE == "friendalt" then
			Postal_BlackBook:BuildFriendAltList()
			info.hasArrow = 1
			info.keepShownOnClick = 1
			info.func = self.UncheckHack
			for i, friend in ipairs(friendAltList) do
				local name = friend.online and ("|cff82c5ff"..friend.name.."|r") or friend.name
				info.text = format("%s |cff808080(%d)|r", name, #friend.chars)
				info.value = "bnfa"..i
				PostyDDM_AddButton(info, level)
			end
			if PostyDDList2 then PostyDDList2:SetClampedToScreen(true) end

		elseif PostyDDM_MENU_VALUE == "guild" then
			if not IsInGuild() then return end
			local numFriends = GetNumGuildMembers(true)
			for i = 1, numFriends do
				local name, rank, rankIndex, level, class, zone, note, officernote, online, status, classFileName, achievementPoints, achievementRank, isMobile, canSoR = GetGuildRosterInfo(i)
				local c = CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[classFileName] or RAID_CLASS_COLORS[classFileName] or HIGHLIGHT_FONT_COLOR
				sorttable[i] = format("%s |cffffd200(%s)|r |cff%.2x%.2x%.2x(%d %s)|r", name, rank, c.r*255, c.g*255, c.b*255, level, class)
			end
			for i = #sorttable, numFriends+1, -1 do
				sorttable[i] = nil
			end
			if not ignoresortlocale[GetLocale()] then table.sort(sorttable) end
			-- 25 or less, don't need multi level menus
			if numFriends > 0 and numFriends <= 25 then
				for i = 1, numFriends do
					info.text = sorttable[i]
					info.func = Postal_BlackBook.SetSendMailName
					info.arg1 = strmatch(sorttable[i], "(.*) |cffffd200")
					PostyDDM_AddButton(info, level)
				end
			-- More than 25 people, split the list into multiple sublists of 25
			elseif numFriends > 25 then
				info.hasArrow = 1
				info.keepShownOnClick = 1
				info.func = self.UncheckHack
				for i = 1, math.ceil(numFriends/25) do
					info.text  = L["Part %d"]:format(i)
					info.value = "gpart"..i
					PostyDDM_AddButton(info, level)
				end
			end
		end

	elseif level >= 3 then
		info.notCheckable = 1
		local bnIndex = strmatch(PostyDDM_MENU_VALUE or "", "^bnf[ad](%d+)$")
		local bnFriend = bnIndex and friendAltList[tonumber(bnIndex)]
		if strfind(PostyDDM_MENU_VALUE or "", "^bnfa%d+$") then
			if not bnFriend then return end
			for _, e in ipairs(bnFriend.chars) do
				info.text = FriendAltCharLabel(e)
				info.func = Postal_BlackBook.SetSendMailName
				info.arg1 = e.mail
				PostyDDM_AddButton(info, level)
			end
			info.disabled = 1
			info.text = nil
			info.func = nil
			info.arg1 = nil
			PostyDDM_AddButton(info, level)
			info.disabled = nil

			info.text = L["Delete"]
			info.hasArrow = 1
			info.keepShownOnClick = 1
			info.func = self.UncheckHack
			info.value = "bnfd"..bnIndex
			PostyDDM_AddButton(info, level)
			if PostyDDList3 then PostyDDList3:SetClampedToScreen(true) end

		elseif strfind(PostyDDM_MENU_VALUE or "", "^bnfd%d+$") then
			if not bnFriend then return end
			for _, e in ipairs(bnFriend.chars) do
				info.text = FriendAltCharLabel(e)
				info.func = Postal_BlackBook.DeleteFriendAlt
				info.arg1 = bnFriend.tag
				info.arg2 = e.key
				PostyDDM_AddButton(info, level)
			end
			info.disabled = 1
			info.text = nil
			info.func = nil
			info.arg1 = nil
			info.arg2 = nil
			PostyDDM_AddButton(info, level)
			info.disabled = nil

			info.text = L["Forget this friend"]
			info.func = Postal_BlackBook.DeleteFriendAlt
			info.arg1 = bnFriend.tag
			info.arg2 = nil
			PostyDDM_AddButton(info, level)
			if PostyDDList4 then PostyDDList4:SetClampedToScreen(true) end

		elseif PostyDDM_MENU_VALUE == "deletealt" or PostyDDM_MENU_VALUE == "deleteallalt" then
			local all = ( PostyDDM_MENU_VALUE == "deleteallalt" )
			local db = Postal.db.global.BlackBook.alts
			local realm = GetRealmName()
			local faction = UnitFactionGroup("player")
			local player = Postal:PlayerName()
			if all then db = Postal.db.global.BlackBook.alts else db = altstable end
			for i = 1, #db do
				local p, r, f, l, c = strsplit("|", db[i])
				if (p ~= player or r ~= realm or f ~= faction) or all then
					if all then
						p = Postal_BlackBook.AltLabel(p, r, f)
					else
						p = all and p.."-"..r or p
					end
					if l and c then
						local clr = CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[c] or RAID_CLASS_COLORS[c] or HIGHLIGHT_FONT_COLOR
						info.text = format("|cff%.2x%.2x%.2x%s (%s)|r", clr.r*255, clr.g*255, clr.b*255, p, Postal_BlackBook.LevelClass(l, c))
					else
						info.text = p
					end
					info.func = Postal_BlackBook.DeleteAlt
					info.arg1 = db[i]
					PostyDDM_AddButton(info, level)
				end
			end

		elseif strfind(PostyDDM_MENU_VALUE, "delsapart") then
			local db = altstable
			local startIndex = tonumber(strmatch(PostyDDM_MENU_VALUE, "delsapart(%d+)")) * 25 - 24
			local endIndex = math.min(startIndex+24, numAltsOnList)
			for i = startIndex, endIndex do
				local name = sorttable[i]
				local p, r, f, l, c = strsplit("|", db[i])
					p = all and p.."-"..r or p
					if l and c then
						local clr = CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[c] or RAID_CLASS_COLORS[c] or HIGHLIGHT_FONT_COLOR
						info.text = format("|cff%.2x%.2x%.2x%s (%s)|r", clr.r*255, clr.g*255, clr.b*255, p, Postal_BlackBook.LevelClass(l, c))
					else
						info.text = p
					end
					info.func = Postal_BlackBook.DeleteAlt
					info.arg1 = db[i]
					PostyDDM_AddButton(info, level)
			end

		elseif strfind(PostyDDM_MENU_VALUE, "delaapart") then
			local all = strfind(PostyDDM_MENU_VALUE, "delaapart")
			local db = Postal.db.global.BlackBook.alts
			local startIndex = tonumber(strmatch(PostyDDM_MENU_VALUE, "delaapart(%d+)")) * 25 - 24
			local endIndex = math.min(startIndex+24, #db)
			local realm = GetRealmName()
			local faction = UnitFactionGroup("player")
			local player = Postal:PlayerName()
			for i = startIndex, endIndex do
				local p, r, f, l, c = strsplit("|", db[i])
				if (p ~= player or r ~= realm or f ~= faction) or all then
					p = all and Postal_BlackBook.AltLabel(p, r, f) or p
					if l and c then
						local clr = CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[c] or RAID_CLASS_COLORS[c] or HIGHLIGHT_FONT_COLOR
						info.text = format("|cff%.2x%.2x%.2x%s (%s)|r", clr.r*255, clr.g*255, clr.b*255, p, Postal_BlackBook.LevelClass(l, c))
					else
						info.text = p
					end
					info.func = Postal_BlackBook.DeleteAlt
					info.arg1 = db[i]
					PostyDDM_AddButton(info, level)
				end
			end

		elseif strfind(PostyDDM_MENU_VALUE, "sapart") then
			local db = altstable
			local plre = Postal:PlayerName().."-"..GetRealmName()
			local startIndex = tonumber(strmatch(PostyDDM_MENU_VALUE, "sapart(%d+)")) * 25 - 24
			local endIndex = math.min(startIndex+24, numAltsOnList)
			for i = startIndex, endIndex do
				local name = sorttable[i]
				local p, r, f, l, c = strsplit("|", db[i])
				local pr = p.."-"..r
				if (pr ~= plre ) then
					if l and c then
						local clr = CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[c] or RAID_CLASS_COLORS[c] or HIGHLIGHT_FONT_COLOR
						info.text = format("|cff%.2x%.2x%.2x%s (%s)|r", clr.r*255, clr.g*255, clr.b*255, p, Postal_BlackBook.LevelClass(l, c))
					else
						info.text = p
					end
					info.func = Postal_BlackBook.SetSendMailName
					info.arg1 = p
					PostyDDM_AddButton(info, level)
				end
			end
			info.disabled = 1
			info.text = nil
			info.func = nil
			info.arg1 = nil
			PostyDDM_AddButton(info, level)
			info.disabled = nil

			info.text = L["Delete"]
			info.hasArrow = 1
			info.keepShownOnClick = 1
			info.func = self.UncheckHack
			info.value = "delsapart"..tonumber(strmatch(PostyDDM_MENU_VALUE, "sapart(%d+)"))
			PostyDDM_AddButton(info, level)

		elseif strfind(PostyDDM_MENU_VALUE, "aapart") then
			local db = Postal.db.global.BlackBook.alts
			local plre = Postal:PlayerName().."-"..GetRealmName()
			local startIndex = tonumber(strmatch(PostyDDM_MENU_VALUE, "aapart(%d+)")) * 25 - 24
			local endIndex = math.min(startIndex+24, #db)
			for i = startIndex, endIndex do
				local name = sorttable[i]
				local p, r, f, l, c = strsplit("|", db[i])
				local pr = p.."-"..r
				if (pr ~= plre ) then
					if l and c then
						local clr = CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[c] or RAID_CLASS_COLORS[c] or HIGHLIGHT_FONT_COLOR
						info.text = format("|cff%.2x%.2x%.2x%s (%s)|r", clr.r*255, clr.g*255, clr.b*255, Postal_BlackBook.AltLabel(p, r, f), Postal_BlackBook.LevelClass(l, c))
					else
						info.text = Postal_BlackBook.AltLabel(p, r, f)
					end
					info.func = Postal_BlackBook.SetSendMailName
					info.arg1 = Postal_BlackBook.AltName(p, r)
					PostyDDM_AddButton(info, level)
				end
			end
			info.disabled = 1
			info.text = nil
			info.func = nil
			info.arg1 = nil
			PostyDDM_AddButton(info, level)
			info.disabled = nil

			info.text = L["Delete"]
			info.hasArrow = 1
			info.keepShownOnClick = 1
			info.func = self.UncheckHack
			info.value = "delaapart"..tonumber(strmatch(PostyDDM_MENU_VALUE, "aapart(%d+)"))
			PostyDDM_AddButton(info, level)

		elseif strfind(PostyDDM_MENU_VALUE, "fpart") then
			local startIndex = tonumber(strmatch(PostyDDM_MENU_VALUE, "fpart(%d+)")) * 25 - 24
			Postal_BlackBook:SortAndCountNumFriends()
			AddFriendButtons(info, level, startIndex, startIndex + 24)

		elseif strfind(PostyDDM_MENU_VALUE, "gpart") then
			local startIndex = tonumber(strmatch(PostyDDM_MENU_VALUE, "gpart(%d+)")) * 25 - 24
			local endIndex = math.min(startIndex+24, (GetNumGuildMembers(true)))
			for i = startIndex, endIndex do
				local name = sorttable[i]
				info.text = sorttable[i]
				info.func = Postal_BlackBook.SetSendMailName
				info.arg1 = strmatch(sorttable[i], "(.*) |cffffd200")
				PostyDDM_AddButton(info, level)
			end
		end

	end
end

function Postal_BlackBook.SaveFriendGuildOption(dropdownbutton, arg1, arg2, checked)
	Postal.SaveOption(dropdownbutton, arg1, arg2, checked)
	local db = Postal.db.profile.BlackBook
	if AUTOCOMPLETE_FLAG_ALL and AutoCompleteEditBox_SetAutoCompleteSource then
	local exclude = bit.bor(db.AutoCompleteFriends and AUTOCOMPLETE_FLAG_NONE or AUTOCOMPLETE_FLAG_FRIEND,
		db.AutoCompleteGuild and AUTOCOMPLETE_FLAG_NONE or AUTOCOMPLETE_FLAG_IN_GUILD)
	Postal_BlackBook_Autocomplete_Flags.include = bit.bxor(
		db.ExcludeRandoms and (bit.bor(AUTOCOMPLETE_FLAG_FRIEND, AUTOCOMPLETE_FLAG_IN_GUILD)) or AUTOCOMPLETE_FLAG_ALL, exclude)
	end
end

function Postal_BlackBook.SetAutoComplete(dropdownbutton, arg1, arg2, checked)
	local self = Postal_BlackBook
	Postal.db.profile.BlackBook.UseAutoComplete = not checked
	if checked then
		if self:IsHooked(SendMailNameEditBox, "OnChar") then
			self:Unhook(SendMailNameEditBox, "OnChar")
		end
	else
		if not self:IsHooked(SendMailNameEditBox, "OnChar") then
			self:RawHookScript(SendMailNameEditBox, "OnChar")
		end
	end
end

function Postal_BlackBook.ModuleMenu(self, level)
	if not level then return end
	local info = self.info
	wipe(info)
	info.isNotRadio = 1
	if level == 1 + self.levelAdjust then
		info.keepShownOnClick = 1
		info.text = L["Autofill last person mailed"]
		info.func = Postal.SaveOption
		info.arg1 = "BlackBook"
		info.arg2 = "AutoFill"
		info.checked = Postal.db.profile.BlackBook.AutoFill
		PostyDDM_AddButton(info, level)

		info.text = L["Remember Battle.net friends' characters"]
		info.arg2 = "TrackFriendAlts"
		info.checked = Postal.db.profile.BlackBook.TrackFriendAlts
		PostyDDM_AddButton(info, level)

		info.hasArrow = 1
		info.keepShownOnClick = 1
		info.func = self.UncheckHack
		info.checked = nil
		info.arg1 = nil
		info.arg2 = nil
		info.text = L["Name auto-completion options"]
		info.value = "AutoComplete"
		PostyDDM_AddButton(info, level)
		local listFrame = _G["PostyDDList"..level]
		self.UncheckHack(_G[listFrame:GetName().."Button"..listFrame.numButtons])

	elseif level == 2 + self.levelAdjust then
		local db = Postal.db.profile.BlackBook
		info.arg1 = "BlackBook"

		if PostyDDM_MENU_VALUE == "AutoComplete" then
			info.text = L["Use Postal's auto-complete"]
			info.arg2 = "UseAutoComplete"
			info.checked = db.UseAutoComplete
			info.func = Postal_BlackBook.SetAutoComplete
			PostyDDM_AddButton(info, level)

			info.func = Postal.SaveOption
			info.disabled = not db.UseAutoComplete
			info.keepShownOnClick = 1

			info.text = L["Alts"]
			info.arg2 = "AutoCompleteAlts"
			info.checked = db.AutoCompleteAlts
			PostyDDM_AddButton(info, level)

			info.text = L["All Alts"]
			info.arg2 = "AutoCompleteAllAlts"
			info.checked = db.AutoCompleteAllAlts
			PostyDDM_AddButton(info, level)

			info.text = L["Recently Mailed"]
			info.arg2 = "AutoCompleteRecent"
			info.checked = db.AutoCompleteRecent
			PostyDDM_AddButton(info, level)

			info.text = L["Contacts"]
			info.arg2 = "AutoCompleteContacts"
			info.checked = db.AutoCompleteContacts
			PostyDDM_AddButton(info, level)

			info.text = L["Friends' Alts"]
			info.arg2 = "AutoCompleteFriendAlts"
			info.checked = db.AutoCompleteFriendAlts
			PostyDDM_AddButton(info, level)

			info.disabled = nil

			info.text = L["Friends"]
			info.arg2 = "AutoCompleteFriends"
			info.checked = db.AutoCompleteFriends
			info.func = Postal_BlackBook.SaveFriendGuildOption
			PostyDDM_AddButton(info, level)

			info.text = L["Guild"]
			info.arg2 = "AutoCompleteGuild"
			info.checked = db.AutoCompleteGuild
			PostyDDM_AddButton(info, level)

			info.text = L["Exclude randoms you interacted with"]
			info.arg2 = "ExcludeRandoms"
			info.checked = db.ExcludeRandoms
			PostyDDM_AddButton(info, level)

			info.text = L["Disable Blizzard's auto-completion popup menu"]
			info.arg2 = "DisableBlizzardAutoComplete"
			info.checked = db.DisableBlizzardAutoComplete
			info.func = Postal.SaveOption
			PostyDDM_AddButton(info, level)
		end
	end
end

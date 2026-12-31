-- Posty (Forever) - portage de Postal pour World of Warcraft: Forever.
-- Postal v4.3.4 : Xinhuan, Ammo, Rabbit, Grennon, Mikk, oscarucb,
-- Jonny aka The_Original_Manbot - https://www.curseforge.com/wow/addons/postal
-- Code de Postal : All Rights Reserved (voir LICENSE.txt). Adaptation
-- Forever (menus, noms avec nom de famille, fonctions absentes) : Daeler.

local Postal = LibStub("AceAddon-3.0"):NewAddon("Posty_Forever", "AceEvent-3.0", "AceHook-3.0")
local L = LibStub("AceLocale-3.0"):GetLocale("Posty_Forever")
_G["PostyForever"] = Postal

-- defaults for storage
local defaults = {
	profile = {
		ModuleEnabledState = {
			["*"] = true
		},
		OpenSpeed = 0.50,
		ChatOutput = 1,
		ConfirmStrangers = true,
		Select = {
			SpamChat = true,
			KeepFreeSpace = 1,
		},
		OpenAll = {
			AHCancelled = true,
			AHExpired = true,
			AHOutbid = true,
			AHSuccess = true,
			AHWon = true,
			NeutralAHCancelled = true,
			NeutralAHExpired = true,
			NeutralAHOutbid = true,
			NeutralAHSuccess = true,
			NeutralAHWon = true,
			Postmaster = true,
			Attachments = true,
			GoldOnly = false,
			SpamChat = true,
			KeepFreeSpace = 1,
		},
		Express = {
			EnableAltClick = true,
			AutoSend = true,
			BulkSend = true,
			MouseWheel = true,
			MultiItemTooltip = true,
		},
		BlackBook = {
			AutoFill = true,
			contacts = {},
			recent = {},
			AutoCompleteAlts = true,
			AutoCompleteAllAlts = true,
			AutoCompleteRecent = true,
			AutoCompleteContacts = true,
			AutoCompleteFriends = true,
			AutoCompleteGuild = true,
			ExcludeRandoms = true,
			DisableBlizzardAutoComplete = false,
			UseAutoComplete = true,
			TrackFriendAlts = true,
			AutoCompleteFriendAlts = true,
		},
		QuickAttach = {
			EnableBag0 = true,
			EnableBag1 = true,
			EnableBag2 = true,
			EnableBag3 = true,
			EnableBag4 = true,
			EnableBag5 = true,
		},
	},
	global = {
		-- Destinataires confirmes ("Envoyer quand meme") et personnages vus
		-- des amis Battle.net : on ne redemande plus pour eux.
		TrustedRecipients = {},
		BNetChars = {},
		-- Personnages vus de chaque ami Battle.net, ranges par BattleTag :
		-- [tag] = { name = "Pseudo", chars = { ["Perso|Royaume"] = "faction|niveau|classe|projet|vu" } }
		BNetFriendAlts = {},
		-- Notes sur les personnages (core/Notes.lua) : [nom en minuscules] = texte
		Notes = {},
		BlackBook = {
			alts = {},
		EnableDefault = false,
		},
	},
}
local _G = getfenv(0)
local t = {}
PostyForeverDB = {}
Postal.keepFreeOptions = {0, 1, 2, 3, 5, 10, 15, 20, 25, 30}

Postal.WOWClassic = false
Postal.WOWBCClassic = false
Postal.WOWWotLKClassic = false
Postal.WOWCataClassic = false
Postal.WOWMists = false
Postal.WOWRetail = false

-- Use a common frame and setup some common functions for the Postal dropdown menus
local Postal_DropDownMenu = CreateFrame("Frame", "Postal_DropDownMenu")
Postal_DropDownMenu.displayMode = "MENU"
Postal_DropDownMenu.info = {}
Postal_DropDownMenu.levelAdjust = 0
Postal_DropDownMenu.UncheckHack = function(dropdownbutton)
	_G[dropdownbutton:GetName().."Check"]:Hide()
	_G[dropdownbutton:GetName().."UnCheck"]:Hide()
end
Postal_DropDownMenu.HideMenu = function()
	if PostyDDM_OPEN_MENU == Postal_DropDownMenu then
		PostyDDM_Close()
	end
end

-- Functions for long subject mouseover
local function subjectHoverIn(self)
	local s = _G["MailItem"..self:GetID().."Subject"]
	if s:GetStringWidth() + 25 > s:GetWidth() then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(s:GetText())
		GameTooltip:Show()
	end
end
local function subjectHoverOut(self)
	GameTooltip:Hide()
end

function Postal:PLAYER_INTERACTION_MANAGER_FRAME_HIDE(eventName, ...)
	local paneType = ...
	if paneType ==  Enum.PlayerInteractionType.MailInfo then Postal:MAIL_CLOSED() end
end

---------------------------
-- Postal Core Functions --
---------------------------

function Postal:OnInitialize()

	--print("Postal is Active and Running");

	-- Detect which release of WOW is running and set appropriate flags
	if _G.WOW_PROJECT_ID == _G.WOW_PROJECT_CLASSIC then Postal.WOWClassic = true end
	if _G.WOW_PROJECT_ID == _G.WOW_PROJECT_BURNING_CRUSADE_CLASSIC then Postal.WOWBCClassic = true end
	if _G.WOW_PROJECT_ID == _G.WOW_PROJECT_WRATH_CLASSIC then Postal.WOWWotLKClassic = true end
	if _G.WOW_PROJECT_ID == _G.WOW_PROJECT_CATACLYSM_CLASSIC then Postal.WOWCataClassic = true end
	if _G.WOW_PROJECT_ID == _G.WOW_PROJECT_MISTS_CLASSIC then Postal.WOWMists = true end
	if _G.WOW_PROJECT_ID == _G.WOW_PROJECT_MAINLINE then Postal.WOWRetail = true end
	if _G.WOW_PROJECT_ID == _G.LE_EXPANSION_11_0 then Postal.WOWRetail = true end
	-- Posty (Forever) : le client se declare "Classic" mais tourne sur le
	-- moteur Retail (API 12.x). On prend donc les chemins de code Retail.
	local build = select(4, GetBuildInfo())
	if build >= 16000 and build < 20000 then
		Postal.WOWForever = true
		Postal.WOWClassic, Postal.WOWBCClassic, Postal.WOWWotLKClassic = false, false, false
		Postal.WOWCataClassic, Postal.WOWMists = false, false
		Postal.WOWRetail = true
	end
--	if Postal.WOWClassic then DEFAULT_CHAT_FRAME:AddMessage("Postal WOW Classic", 0.0, 0.69, 0.94) end
--	if Postal.WOWBCClassic then DEFAULT_CHAT_FRAME:AddMessage("Postal WOW BC Classic", 0.0, 0.69, 0.94) end
--	if Postal.WOWWotLKClassic then DEFAULT_CHAT_FRAME:AddMessage("Postal WOW WotLK Classic", 0.0, 0.69, 0.94) end
--	if Postal.WOWCataClassic then DEFAULT_CHAT_FRAME:AddMessage("Postal WOW Cataclysm Classic", 0.0, 0.69, 0.94) end
--	if Postal.WOWMists then DEFAULT_CHAT_FRAME:AddMessage("Postal WOW Mists Classic", 0.0, 0.69, 0.94) end
--	if Postal.WOWRetail then DEFAULT_CHAT_FRAME:AddMessage("Postal WOW Retail", 0.0, 0.69, 0.94) end
--	if Postal.WOWRetail then DEFAULT_CHAT_FRAME:AddMessage("LE_EXPANSION_11_0", 0.0, 0.69, 0.94) end
	-- Version number
	if not self.version then self.version = C_AddOns.GetAddOnMetadata("Posty_Forever", "Version") end

	-- Anciennes versions de Posty (avant le portage de Postal) : format
	-- incompatible avec AceDB, on repart de zero.
	if type(PostyForeverDB) == "table" and (PostyForeverDB.take or PostyForeverDB.alts) then
		wipe(PostyForeverDB)
	end

	-- Initialize database
	local EnableDefault = false
	if PostyForeverDB and PostyForeverDB.global then
		EnableDefault = PostyForeverDB.global.EnableDefault and true or false
	end
--	if type(next(PostyForeverDB)) ~= "nil" then EnableDefault = PostyForeverDB.global.EnableDefault end
	if EnableDefault == true then
		self.db = LibStub("AceDB-3.0"):New("PostyForeverDB", defaults, true)
	else
		self.db = LibStub("AceDB-3.0"):New("PostyForeverDB", defaults)
	end
--	self.db = LibStub("AceDB-3.0"):New("PostyForeverDB", defaults)
	self:ApplyLanguage()
	-- Forever : AceDB nomme le profil d'un personnage avec UnitName, qui ne
	-- donne que le prenom. "Daeler Backbi" et "Daeler Backbï" partageaient donc
	-- le meme profil (et le meme dernier destinataire). On force un profil
	-- par personnage, avec son nom complet.
	-- Le profil choisi est memorise par personnage (nom complet) : avant, on
	-- revenait de force au profil du personnage a chaque connexion, ce qui
	-- annulait le choix d'un profil partage.
	local charKey = self:PlayerName() .. " - " .. (GetRealmName() or "")
	self.db.global.CharProfiles = self.db.global.CharProfiles or {}
	local wanted = self.db.global.CharProfiles[charKey]
	if wanted then
		local exists = false
		for _, p in ipairs(self.db:GetProfiles({})) do
			if p == wanted then exists = true break end
		end
		if not exists then wanted = nil end
	end
	wanted = wanted or (EnableDefault and "Default" or charKey)
	if self.db:GetCurrentProfile() ~= wanted then
		self.db:SetProfile(wanted)
	end
	self.charProfileKey = charKey
	self.db.global.CharProfiles[charKey] = wanted
	self.db.RegisterCallback(self, "OnProfileChanged", function(event, database, newProfileKey)
		if newProfileKey then Postal.db.global.CharProfiles[charKey] = newProfileKey end
		Postal:OnProfileChanged(event, database, newProfileKey)
	end)
	self.db.RegisterCallback(self, "OnProfileCopied", "OnProfileChanged")
	self.db.RegisterCallback(self, "OnProfileReset", "OnProfileChanged")

	-- Forever : InboxFrame_Update n'existe pas, on installe le remplacant
	-- avant que les modules ne s'y accrochent.
	self:EnsureInboxUpdate()

	-- Enable/disable modules based on saved settings
	for name, module in self:IterateModules() do
		module:SetEnabledState(self.db.profile.ModuleEnabledState[name] or false)
		if module.OnEnable then
			hooksecurefunc(module, "OnEnable", self.OnModuleEnable_Common) -- Posthook
		end
	end

	-- Personnages des amis Battle.net, memorises pour la confirmation d'envoi
	pcall(self.RegisterEvent, self, "BN_FRIEND_INFO_CHANGED")
	pcall(self.RegisterEvent, self, "BN_CONNECTED", "BN_FRIEND_INFO_CHANGED")
	pcall(self.RegisterEvent, self, "PLAYER_ENTERING_WORLD", "BN_FRIEND_INFO_CHANGED")

	-- Register events
	if Postal.WOWBCClassic then
		self:RegisterEvent("MAIL_CLOSED")
	else
		self:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE")
	end

	-- Create the Menu Button
	local Postal_ModuleMenuButton = CreateFrame("Button", "Postal_ModuleMenuButton", MailFrame)
	Postal_ModuleMenuButton:SetWidth(25)
	Postal_ModuleMenuButton:SetHeight(25)
	Postal_ModuleMenuButton:SetPoint("TOPRIGHT", -22, 2)
	if Postal.WOWRetail then Postal_ModuleMenuButton:SetFrameLevel(501) end -- Seems like a Blizzard bug to need this to make Postal menu visible.
	-- Forever : la barre de titre de la fenetre du courrier (et certains
	-- addons) passait par-dessus le bouton, qui ne repondait que sur un coin.
	-- On le place au-dessus et on elargit un peu sa zone de clic.
	Postal_ModuleMenuButton:SetFrameStrata("HIGH")
	Postal_ModuleMenuButton:SetToplevel(true)
	Postal_ModuleMenuButton:SetHitRectInsets(-3, -3, -3, -3)
	Postal_ModuleMenuButton:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
	Postal_ModuleMenuButton:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Round", "ADD")
	local hl = Postal_ModuleMenuButton:GetHighlightTexture()
	if hl then hl:ClearAllPoints() hl:SetAllPoints(Postal_ModuleMenuButton) end
	Postal_ModuleMenuButton:SetDisabledTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Disabled")
	Postal_ModuleMenuButton:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Down")
	Postal_ModuleMenuButton:SetScript("OnClick", function(self, button, down)
		if Postal_DropDownMenu.initialize ~= Postal.Menu then
			PostyDDM_Close()
			Postal_DropDownMenu.initialize = Postal.Menu
		end
		PostyDDM_Toggle(1, nil, Postal_DropDownMenu, self:GetName(), 0, 0)
	end)
	Postal_ModuleMenuButton:SetScript("OnHide", Postal_DropDownMenu.HideMenu)

	-- Le client ne remplit plus le sujet quand on joint un objet : on le fait nous-memes.
	self:EnsureSendSubject()

	-- Confirmation avant d'envoyer a quelqu'un d'inconnu (ni ami, ni guilde, ni reroll).
	self:InstallSendConfirmation()

	-- Create 7 buttons for mouseover on long subject lines
	for i = 1, 7 do
		local b = CreateFrame("Button", "PostalSubjectHover"..i, _G["MailItem"..i])
		b:SetID(i)
		b:SetAllPoints(_G["MailItem"..i.."Subject"])
		b:SetScript("OnEnter", subjectHoverIn)
		b:SetScript("OnLeave", subjectHoverOut)
	end
	self.OnInitialize = nil
end

-- Langue forcee (menu > Langue) : on remplace les textes par ceux de la langue choisie.
function Postal:ApplyLanguage()
	local lang = self.db.global.Language
	local T = PostyForever_Translations
	if not lang or lang == GetLocale() or not T or not T[lang] then return end
	for k, v in pairs(T.enUS) do rawset(L, k, v) end
	if lang ~= "enUS" then
		for k, v in pairs(T[lang]) do rawset(L, k, v) end
	end
	-- Les textes lus au chargement des fichiers sont encore dans la langue du
	-- client : on retrouve leur cle et on les retraduit.
	local rev = {}
	for k, v in pairs(T[GetLocale()] or T.enUS) do rev[v] = k end
	local function retranslate(s)
		local k = s and rev[s]
		return k and rawget(L, k) or s
	end
	for _, module in self:IterateModules() do
		module.description = retranslate(module.description)
		module.description2 = retranslate(module.description2)
	end
	for _, name in ipairs({ "POSTAL_RELOAD_LANGUAGE", "POSTAL_NEW_PROFILE", "POSTAL_QUICKATTACH_CHARACTER_NAME" }) do
		local dialog = StaticPopupDialogs[name]
		if dialog then dialog.text = retranslate(dialog.text) end
	end
end

Postal.Languages = {
	{ "enUS", "English" }, { "frFR", "Français" }, { "deDE", "Deutsch" },
	{ "esES", "Español" }, { "itIT", "Italiano" }, { "ptBR", "Português" },
	{ "ruRU", "Русский" }, { "koKR", "한국어" }, { "zhCN", "简体中文" }, { "zhTW", "繁體中文" },
}

function Postal.SetLanguage(dropdownbutton, arg1)
	Postal.db.global.Language = arg1
	PostyDDM_Close()
	StaticPopup_Show("POSTAL_RELOAD_LANGUAGE")
end

StaticPopupDialogs["POSTAL_RELOAD_LANGUAGE"] = {
	text = L["Reload the UI to apply the language?"],
	button1 = ACCEPT,
	button2 = CANCEL,
	OnAccept = function() ReloadUI() end,
	timeout = 0,
	whileDead = 1,
	hideOnEscape = 1
}

-- Sujet automatique du courrier sortant ----------------------------------------
-- Depuis un correctif du client, joindre un objet (clic droit, glisser-deposer,
-- Alt-clic) ne remplit plus le champ Sujet, qui est obligatoire pour envoyer.
-- On reproduit le comportement d'origine : sujet = nom du premier objet joint
-- (avec la quantite), seulement si le sujet est vide ou s'il vient de nous.
local lastAutoSubject

local function GetAttachmentTitle()
	if not GetSendMailItem then return nil end
	for i = 1, (ATTACHMENTS_MAX_SEND or 12) do
		local itemName, itemID, _, stackCount = GetSendMailItem(i)
		if not itemName and GetSendMailItemLink then
			local link = GetSendMailItemLink(i)
			itemName = link and link:match("%[(.-)%]")
		end
		if not itemName and itemID and C_Item and C_Item.GetItemInfo then
			itemName = C_Item.GetItemInfo(itemID)
		end
		if itemName and itemName ~= "" then
			if stackCount and stackCount > 1 then
				return itemName.." ("..stackCount..")"
			end
			return itemName
		end
	end
	return nil
end

function Postal:UpdateSendSubject()
	local box = SendMailSubjectEditBox
	if not box then return end
	local current = box:GetText() or ""
	if current ~= "" and current ~= lastAutoSubject then return end
	local title = GetAttachmentTitle()
	if title then
		if current ~= title then box:SetText(title) end
		lastAutoSubject = title
	elseif current ~= "" and current == lastAutoSubject then
		-- Plus aucun objet joint : on retire le sujet qu'on avait mis.
		box:SetText("")
		lastAutoSubject = nil
	end
end

function Postal:EnsureSendSubject()
	if self.sendSubjectDriver then return end
	local driver = CreateFrame("Frame")
	self.sendSubjectDriver = driver
	pcall(driver.RegisterEvent, driver, "MAIL_SEND_INFO_UPDATE")
	pcall(driver.RegisterEvent, driver, "MAIL_SEND_SUCCESS")
	driver:SetScript("OnEvent", function(_, event)
		if event == "MAIL_SEND_SUCCESS" then
			lastAutoSubject = nil
			return
		end
		Postal:UpdateSendSubject()
		-- Les infos de l'objet peuvent arriver une image plus tard.
		if C_Timer and C_Timer.After then
			C_Timer.After(0, function() Postal:UpdateSendSubject() end)
		end
	end)
	if type(SendMailFrame_Update) == "function" then
		hooksecurefunc("SendMailFrame_Update", function() Postal:UpdateSendSubject() end)
	end
end

function Postal:OnProfileChanged(event, database, newProfileKey)
	for name, module in self:IterateModules() do
		if self.db.profile.ModuleEnabledState[name] then
			module:Enable()
		else
			module:Disable()
		end
	end
end

function Postal:OnModuleEnable_Common()
	-- If the module is enabled with the MailFrame open (at mailbox)
	-- run the MAIL_SHOW() event function
	if self.MAIL_SHOW and MailFrame:IsVisible() then
		self:MAIL_SHOW()
	end
end

-- Hides the minimap unread mail button if there are no unread mail on closing the mailbox.
-- Does not scan past the first 100 items since only the first 100 are viewable.
function Postal:MAIL_CLOSED()
	for i = 1, GetInboxNumItems() do
		if not select(9, GetInboxHeaderInfo(i)) then return end
	end
	-- Forever tourne sur le moteur Retail : l'ancien code n'appelait que
	-- MiniMapMailFrameMixin.OnLeave (qui ne cache que l'infobulle), et l'icone
	-- "Courrier non lu de :" restait affichee jusqu'au /reload. On cache le
	-- cadre lui-meme, quel que soit son nom selon la version du client.
	local frames = {
		_G.MiniMapMailFrame,
		MinimapCluster and MinimapCluster.MailFrame,
		MinimapCluster and MinimapCluster.IndicatorFrame and MinimapCluster.IndicatorFrame.MailFrame,
	}
	for _, f in ipairs(frames) do
		if f and f.Hide then f:Hide() end
	end
	if GameTooltip:IsShown() then
		local owner = GameTooltip:GetOwner()
		for _, f in ipairs(frames) do
			if owner == f then GameTooltip:Hide() end
		end
	end
end

function Postal:Print(...)
	local text = "|cff33ff99Posty|r:"
	for i = 1, select("#", ...) do
		text = text.." "..tostring(select(i, ...))
	end

	if not self:IsChatFrameActive(self.db.profile.ChatOutput) then
		self.db.profile.ChatOutput = 1
	end
	local chatFrame = _G["ChatFrame"..self.db.profile.ChatOutput]
	if chatFrame then
		chatFrame:AddMessage(text)
	end
end

function Postal:IsChatFrameActive(i)
	local _, _, _, _, _, _, shown = FCF_GetChatWindowInfo(i);
	local chatFrame = _G["ChatFrame"..i]
	if chatFrame then
		if shown or chatFrame.isDocked then
			return true
		end
	end
	return false
end

function Postal.SaveOption(dropdownbutton, arg1, arg2, checked)
	Postal.db.profile[arg1][arg2] = checked
end

function Postal.ToggleModule(dropdownbutton, arg1, arg2, checked)
	Postal.db.profile.ModuleEnabledState[arg1] = checked
	if checked then arg2:Enable() else arg2:Disable() end
end

function Postal.SetOpenSpeed(dropdownbutton, arg1, arg2, checked)
	Postal.db.profile.OpenSpeed = arg1
end

function Postal.SetChatOutput(dropdownbutton, arg1, arg2, checked)
	Postal.db.profile.ChatOutput = arg1
end

function Postal.EnableDefault(dropdownbutton, arg1, arg2, checked)
	Postal.db.global.EnableDefault = checked
end

function Postal.ProfileFunc(dropdownbutton, arg1, arg2, checked)
	if arg1 == "NewProfile" then
		StaticPopup_Show("POSTAL_NEW_PROFILE")
	else
		Postal.db[arg1](Postal.db, arg2)
	end
	PostyDDM_Close()
end

StaticPopupDialogs["POSTAL_NEW_PROFILE"] = {
	text = L["New Profile Name:"],
	button1 = ACCEPT,
	button2 = CANCEL,
	hasEditBox = 1,
	maxLetters = 128,
	editBoxWidth = 350,  -- Needed in Cata
	OnAccept = function(self)
		Postal.db:SetProfile(strtrim(StaticPopup1EditBox:GetText()))
	end,
	OnShow = function(self)
		StaticPopup1EditBox:SetText(Postal.db:GetCurrentProfile())
		StaticPopup1EditBox:SetFocus()
	end,
	OnHide = StaticPopupDialogs["SET_GUILDPLAYERNOTE"].OnHide,
	EditBoxOnEnterPressed = function(self)
		local parent = self:GetParent()
		Postal.db:SetProfile(strtrim(StaticPopup1EditBox:GetText()))
		parent:Hide()
	end,
	EditBoxOnEscapePressed = StaticPopupDialogs["SET_GUILDPLAYERNOTE"].EditBoxOnEscapePressed,
	timeout = 0,
	exclusive = 1,
	whileDead = 1,
	hideOnEscape = 1
}

function Postal.Menu(self, level)
	if not level then return end
	local info = self.info
	wipe(info)
	if level == 1 then
		info.isTitle = 1
		info.text = "Posty (Forever)"
		info.notCheckable = 1
		PostyDDM_AddButton(info, level)

		info.disabled = nil
		info.isTitle = nil
		info.notCheckable = nil

		info.keepShownOnClick = 1
		info.isNotRadio = 1
		for name, module in Postal:IterateModules() do
			info.text = L[name]
			info.func = Postal.ToggleModule
			info.arg1 = name
			info.arg2 = module
			info.checked = module:IsEnabled()
			info.hasArrow = module.ModuleMenu ~= nil
			info.value = module
			PostyDDM_AddButton(info, level)
		end

		wipe(info)
		info.disabled = 1
		PostyDDM_AddButton(info, level)
		info.disabled = nil

		info.text = L["Opening Speed"]
		info.func = self.UncheckHack
		info.notCheckable = 1
		info.keepShownOnClick = 1
		info.hasArrow = 1
		info.value = "OpenSpeed"
		PostyDDM_AddButton(info, level)

		info.text = L["Chat Output"]
		info.func = self.UncheckHack
		info.notCheckable = 1
		info.keepShownOnClick = 1
		info.hasArrow = 1
		info.value = "ChatOutput"
		PostyDDM_AddButton(info, level)

		info.text = L["Profile"]
		info.func = self.UncheckHack
		info.value = "Profile"
		PostyDDM_AddButton(info, level)

		info.text = L["Language"]
		info.func = self.UncheckHack
		info.value = "Language"
		PostyDDM_AddButton(info, level)

		wipe(info)
		info.isNotRadio = 1
		info.keepShownOnClick = 1
		info.text = L["Confirm mail to unknown recipients"]
		info.func = Postal.ToggleConfirmStrangers
		info.checked = Postal.db.profile.ConfirmStrangers ~= false
		PostyDDM_AddButton(info, level)

		wipe(info)
		info.notCheckable = 1
		info.text = L["Sent mail history"]
		info.func = function() PostyDDM_Close() Postal:OpenHistory() end
		PostyDDM_AddButton(info, level)

		info.text = L["Help"]
		info.func = Postal.About
		PostyDDM_AddButton(info, level)

		info.text = Postal.BugText("report")
		info.func = function() PostyDDM_Close() Postal.ReportBug() end
		PostyDDM_AddButton(info, level)

		info.disabled = 1
		info.text = nil
		info.func = nil
		PostyDDM_AddButton(info, level)

		info.disabled = nil
		info.text = CLOSE
		info.func = self.HideMenu
		info.tooltipTitle = CLOSE
		PostyDDM_AddButton(info, level)

	elseif level == 2 then
		if PostyDDM_MENU_VALUE == "OpenSpeed" then
			local speed = Postal.db.profile.OpenSpeed
			for i = 0, 0 do
				local s = 0
				info.text = format("%0.2f", s)
				info.func = Postal.SetOpenSpeed
				info.checked = s == speed
				info.arg1 = s
				PostyDDM_AddButton(info, level)
			end
			for i = 0, 13 do
				local s = 0.3 + i*0.05
				info.text = format("%0.2f", s)
				info.func = Postal.SetOpenSpeed
				info.checked = s == speed
				info.arg1 = s
				PostyDDM_AddButton(info, level)
			end
			for i = 0, 8 do
				local s = 1 + i*0.5
				info.text = format("%0.2f", s)
				info.func = Postal.SetOpenSpeed
				info.checked = s == speed
				info.arg1 = s
				PostyDDM_AddButton(info, level)
			end

		elseif PostyDDM_MENU_VALUE == "ChatOutput" then
			local selectedFrame = Postal.db.profile.ChatOutput
			for i = 1, NUM_CHAT_WINDOWS do
				if Postal:IsChatFrameActive(i) then
					info.text = format("%d. %s", i, _G["ChatFrame"..i.."Tab"]:GetText())
					info.func = Postal.SetChatOutput
					info.checked = i == selectedFrame
					info.arg1 = i
					PostyDDM_AddButton(info, level)
				end
			end

		elseif PostyDDM_MENU_VALUE == "Language" then
			local current = Postal.db.global.Language
			info.text = L["Client language"]
			info.func = Postal.SetLanguage
			info.arg1 = nil
			info.checked = current == nil
			PostyDDM_AddButton(info, level)
			for _, lang in ipairs(Postal.Languages) do
				info.text = lang[2]
				info.arg1 = lang[1]
				info.checked = current == lang[1]
				PostyDDM_AddButton(info, level)
			end

		elseif PostyDDM_MENU_VALUE == "Profile" then
			-- Profile stuff
			info.hasArrow = 1
			info.keepShownOnClick = 1
			info.func = self.UncheckHack
			info.notCheckable = 1

			info.text = L["Choose"]
			info.value = "SetProfile"
			PostyDDM_AddButton(info, level)

			info.text = L["Copy From"]
			info.value = "CopyProfile"
			PostyDDM_AddButton(info, level)

			info.text = L["Delete"]
			info.value = "DeleteProfile"
			PostyDDM_AddButton(info, level)

			info.hasArrow = nil
			info.keepShownOnClick = nil
			info.func = Postal.ProfileFunc
			info.arg1 = "NewProfile"
			info.text = L["New Profile"]
			PostyDDM_AddButton(info, level)

			info.text = L["Reset Profile"]
			info.func = Postal.ProfileFunc
			info.arg1 = "ResetProfile"
			info.arg2 = nil
			PostyDDM_AddButton(info, level)

			info.keepShownOnClick = 1
			info.isNotRadio = 1
			info.notCheckable = nil
			info.text = L["Default"]
			info.func = Postal.EnableDefault
			info.checked = Postal.db.global.EnableDefault
			PostyDDM_AddButton(info, level)

		elseif type(PostyDDM_MENU_VALUE) == "table" and PostyDDM_MENU_VALUE.ModuleMenu then
			-- Submenus for modules
			self.levelAdjust = 1
			PostyDDM_MENU_VALUE.ModuleMenu(self, level)
			self.levelAdjust = 0
			self.module = PostyDDM_MENU_VALUE
		end

	elseif level == 3 then
		if PostyDDM_MENU_VALUE == "SetProfile" then
			local cur = Postal.db:GetCurrentProfile()
			Postal.db:GetProfiles(t)
			table.sort(t)
			info.func = Postal.ProfileFunc
			info.arg1 = "SetProfile"
			for i = 1, #t do
				local s = t[i]
				info.text = s
				info.arg2 = s
				info.checked = cur == s
				PostyDDM_AddButton(info, level)
			end

		elseif PostyDDM_MENU_VALUE == "CopyProfile" or PostyDDM_MENU_VALUE == "DeleteProfile" then
			local cur = Postal.db:GetCurrentProfile()
			Postal.db:GetProfiles(t)
			table.sort(t)
			info.func = Postal.ProfileFunc
			info.arg1 = PostyDDM_MENU_VALUE
			info.notCheckable = 1
			for i = 1, #t do
				local s = t[i]
				if s ~= cur then
					info.text = s
					info.arg2 = s
					PostyDDM_AddButton(info, level)
				end
			end

		elseif self.module and self.module.ModuleMenu then
			self.levelAdjust = 1
			self.module.ModuleMenu(self, level)
			self.levelAdjust = 0
		end

	elseif level > 3 then
		if self.module and self.module.ModuleMenu then
			self.levelAdjust = 1
			self.module.ModuleMenu(self, level)
			self.levelAdjust = 0
		end

	end
end

function Postal:CreateAboutFrame()
	local aboutFrame = Postal.aboutFrame
	if not aboutFrame and Chatter and ChatterCopyFrame then
		aboutFrame = ChatterCopyFrame
		aboutFrame.editBox = Chatter:GetModule("Chat Copy").editBox
	end
	if not aboutFrame or not aboutFrame.editBox then
		aboutFrame = CreateFrame("Frame", "PostalAboutFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate")
		tinsert(UISpecialFrames, "PostalAboutFrame")
		aboutFrame:SetBackdrop({
			bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]],
			edgeFile = [[Interface\DialogFrame\UI-DialogBox-Border]],
			tile = true, tileSize = 16, edgeSize = 16,
			insets = { left = 3, right = 3, top = 5, bottom = 3 }
		})
		aboutFrame:SetBackdropColor(0,0,0,1)
		aboutFrame:SetWidth(500)
		aboutFrame:SetHeight(400)
		aboutFrame:SetPoint("CENTER", UIParent, "CENTER")
		aboutFrame:Hide()
		aboutFrame:SetFrameStrata("DIALOG")
		aboutFrame:SetToplevel(true)

		local scrollArea = CreateFrame("ScrollFrame", "PostalAboutScroll", aboutFrame, "UIPanelScrollFrameTemplate")
		scrollArea:SetPoint("TOPLEFT", aboutFrame, "TOPLEFT", 8, -30)
		scrollArea:SetPoint("BOTTOMRIGHT", aboutFrame, "BOTTOMRIGHT", -30, 8)

		local editBox = CreateFrame("EditBox", nil, aboutFrame)
		editBox:SetMultiLine(true)
		editBox:SetMaxLetters(99999)
		editBox:EnableMouse(true)
		editBox:SetAutoFocus(false)
		editBox:SetFontObject(ChatFontNormal)
		editBox:SetWidth(400)
		editBox:SetHeight(270)
		editBox:SetScript("OnEscapePressed", function() aboutFrame:Hide() end)
		aboutFrame.editBox = editBox

		scrollArea:SetScrollChild(editBox)

		local close = CreateFrame("Button", nil, aboutFrame, "UIPanelCloseButton")
		close:SetPoint("TOPRIGHT", aboutFrame, "TOPRIGHT")
	end
	local bug = Postal.BugButton(aboutFrame)
	bug:SetPoint("TOPRIGHT", aboutFrame, "TOPRIGHT", -34, -5)
	Postal.aboutFrame = aboutFrame
	Postal.CreateAboutFrame = nil -- Kill ourselves
end

function Postal.About()
	if Postal.CreateAboutFrame then Postal:CreateAboutFrame() end
	local version = C_AddOns.GetAddOnMetadata("Posty_Forever", "Version")
	wipe(t)
	tinsert(t, "|cFFFFCC00"..C_AddOns.GetAddOnMetadata("Posty_Forever", "Title").." v"..version.."|r")
	tinsert(t, "-----")
	tinsert(t, "")
	for name, module in Postal:IterateModules() do
		tinsert(t, "|cffffcc00"..L[name].."|r")
		if module.description then
			tinsert(t, module.description)
		end
		if module.description2 then
			tinsert(t, "")
			tinsert(t, module.description2)
		end
		tinsert(t, "")
	end
	tinsert(t, "-----")
	tinsert(t, L["Please post bugs or suggestions at the CurseForge forums thread at |cFF00FFFFhttp://www.curseforge.com/wow/addons/postal/issues|r. When posting bugs, indicate your locale and Postal's version number v%s."]:format(version))
	tinsert(t, "")
	tinsert(t, "- Xinhuan (Blackrock/Barthilas US Alliance)")
	tinsert(t, "")
	Postal.aboutFrame.editBox:SetText(table.concat(t, "\n"))
	Postal.aboutFrame:Show()
	wipe(t) -- For garbage collection
end

---------------------------
-- Common Mail Functions --
---------------------------

-- Sur Forever, les personnages ont un prenom ET un nom ("Daeler Backbi").
-- UnitName ne renvoie que le prenom : deux personnages au meme prenom se
-- confondaient. UnitFullName renvoie le nom complet.
-- Sur Forever, la fonction globale InboxFrame_Update de Blizzard peut
-- manquer : les hooks de Select et DoNotWant plantaient ("Attempting to hook
-- a non existing target"). On la remplace alors par une fonction vide, que
-- Posty appelle lui-meme quand la boite de reception change.
function Postal:EnsureInboxUpdate()
	if type(_G.InboxFrame_Update) == "function" then return end
	_G.InboxFrame_Update = function() end
	if Postal.inboxUpdateDriver then return end
	local function run()
		if InboxFrame and InboxFrame:IsVisible() then _G.InboxFrame_Update() end
	end
	local function later() C_Timer.After(0, run) end
	local driver = CreateFrame("Frame")
	pcall(driver.RegisterEvent, driver, "MAIL_INBOX_UPDATE")
	driver:SetScript("OnEvent", later)
	if InboxFrame then InboxFrame:HookScript("OnShow", later) end
	if InboxPrevPageButton then InboxPrevPageButton:HookScript("OnClick", later) end
	if InboxNextPageButton then InboxNextPageButton:HookScript("OnClick", later) end
	-- Changement de page par la molette ou autre : on surveille pageNum
	-- pour que les numeros des cases suivent la page affichee.
	if InboxFrame then
		local lastPage
		InboxFrame:HookScript("OnUpdate", function(self)
			if self.pageNum ~= lastPage then
				lastPage = self.pageNum
				_G.InboxFrame_Update()
			end
		end)
		InboxFrame:HookScript("OnHide", function() lastPage = nil end)
	end
	Postal.inboxUpdateDriver = driver
end

-- UnitName("player") renvoie alors le prenom et le nom de famille en deux
-- valeurs .
function Postal:PlayerName()
	local name, surname = UnitName("player")
	if surname and surname ~= "" and RegionalUniqueNamesEnabled and RegionalUniqueNamesEnabled() then
		local sep = Constants and Constants.CharacterNameSeparatorConsts
			and Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR or " "
		return name .. sep .. surname
	end
	return name
end

-- "Royaume" regional sur Forever : le jeu de regles
-- (PvP, RP, HC, PvE), et non le nom du serveur.
function Postal:RegionalRealm()
	if RegionalUniqueNamesEnabled and RegionalUniqueNamesEnabled() and C_GameRules and Enum.GameRule then
		local rules = C_GameRules.IsGameRuleActive
		if Enum.GameRule.PvPRuleset and rules(Enum.GameRule.PvPRuleset) then return "PvP" end
		if Enum.GameRule.RPRuleset and rules(Enum.GameRule.RPRuleset) then return "RP" end
		if Enum.GameRule.HardcoreRuleset and rules(Enum.GameRule.HardcoreRuleset) then return "HC" end
		return "PvE"
	end
	local _, realm = UnitFullName("player")
	if (not realm or realm == "") and GetNormalizedRealmName then realm = GetNormalizedRealmName() end
	return realm
end

-- Disable Inbox Clicks
-- Remplacer InboxFrame_OnClick (RawHook) contaminait tout clic sur un
-- courrier : l'ouverture du courrier tournait en code d'addon, et la barre
-- d'action manette de Blizzard levait ADDON_ACTION_FORBIDDEN
-- (SetPreferredGamepadInteractTarget). On pose donc un cache transparent,
-- a nous, par-dessus les courriers : il avale les clics, sans toucher au code
-- de Blizzard.
local inboxBlocker
function Postal:DisableInbox(disable)
	if not inboxBlocker and InboxFrame and MailItem1 and MailItem7 then
		inboxBlocker = CreateFrame("Frame", nil, InboxFrame)
		inboxBlocker:SetPoint("TOPLEFT", MailItem1, "TOPLEFT")
		inboxBlocker:SetPoint("BOTTOMRIGHT", MailItem7, "BOTTOMRIGHT")
		inboxBlocker:SetFrameLevel(MailItem1:GetFrameLevel() + 20)
		inboxBlocker:EnableMouse(true)
		if inboxBlocker.SetMouseMotionEnabled then inboxBlocker:SetMouseMotionEnabled(false) end
		inboxBlocker:Hide()
	end
	if disable then
		if not self.inboxDisabled then
			self.inboxDisabled = true
			if inboxBlocker then inboxBlocker:Show() end
			for i = 1, 7 do
				_G["MailItem" .. i .. "ButtonIcon"]:SetDesaturated(true)
			end
		end
	else
		if self.inboxDisabled then
			self.inboxDisabled = nil
			if inboxBlocker then inboxBlocker:Hide() end
			for i = 1, 7 do
				_G["MailItem" .. i .. "ButtonIcon"]:SetDesaturated(false)
			end
		end
	end
end

-- Return the type of mail a message subject is
local SubjectPatterns = {
	AHCancelled = gsub(AUCTION_REMOVED_MAIL_SUBJECT, "%%s", ".*"),
	AHExpired = gsub(AUCTION_EXPIRED_MAIL_SUBJECT, "%%s", ".*"),
	AHOutbid = gsub(AUCTION_OUTBID_MAIL_SUBJECT, "%%s", ".*"),
	AHSuccess = gsub(AUCTION_SOLD_MAIL_SUBJECT, "%%s", ".*"),
	AHWon = gsub(AUCTION_WON_MAIL_SUBJECT, "%%s", ".*"),
}
function Postal:GetMailType(msgSubject)
	if msgSubject then
		for k, v in pairs(SubjectPatterns) do
			if msgSubject:find(v) then return k end
		end
	end
	return "NonAHMail"
end

function Postal:GetMoneyString(money)
	local gold = floor(money / 10000)
	local silver = floor((money - gold * 10000) / 100)
	local copper = mod(money, 100)
	if gold > 0 then
		return format(GOLD_AMOUNT_TEXTURE.." "..SILVER_AMOUNT_TEXTURE.." "..COPPER_AMOUNT_TEXTURE, gold, 0, 0, silver, 0, 0, copper, 0, 0)
	elseif silver > 0 then
		return format(SILVER_AMOUNT_TEXTURE.." "..COPPER_AMOUNT_TEXTURE, silver, 0, 0, copper, 0, 0)
	else
		return format(COPPER_AMOUNT_TEXTURE, copper, 0, 0)
	end
end

function Postal:GetMoneyStringPlain(money)
	local gold = floor(money / 10000)
	local silver = floor((money - gold * 10000) / 100)
	local copper = mod(money, 100)
	if gold > 0 then
		return gold..GOLD_AMOUNT_SYMBOL.." "..silver..SILVER_AMOUNT_SYMBOL.." "..copper..COPPER_AMOUNT_SYMBOL
	elseif silver > 0 then
		return silver..SILVER_AMOUNT_SYMBOL.." "..copper..COPPER_AMOUNT_SYMBOL
	else
		return copper..COPPER_AMOUNT_SYMBOL
	end
end

function Postal:CountItemsAndMoney()
	local numAttach = 0
	local numGold = 0
	for i = 1, GetInboxNumItems() do
		local msgMoney, _, _, msgItem = select(5, GetInboxHeaderInfo(i))
		numAttach = numAttach + (msgItem or 0)
		numGold = numGold + msgMoney
	end
	return numAttach, numGold
end

-- Erreurs pendant la prise d'objets du courrier. Sur Forever (moteur 12.x),
-- UI_ERROR_MESSAGE passe (errorType, message) et non plus le seul message.
-- Renvoie "full" (sacs pleins), "unique" (objet unique deja possede) ou nil.
function Postal:ClassifyLootError(errorType, errorMessage)
	local msg = errorMessage
	if type(msg) ~= "string" and type(errorType) == "string" then msg = errorType end
	local typ = type(errorType) == "number" and errorType or nil
	local function is(const) return typ and const and typ == const end
	if (msg and msg == ERR_INV_FULL) or is(LE_GAME_ERR_INV_FULL) then
		return "full"
	end
	if (msg and msg == ERR_ITEM_MAX_COUNT)
		or is(LE_GAME_ERR_ITEM_MAX_COUNT)
		or is(LE_GAME_ERR_ITEM_MAX_LIMIT_CATEGORY_COUNT_EXCEEDED_IS) then
		return "unique"
	end
	return nil
end

-- Confirmation d'envoi a un inconnu ---------------------------------------------
-- Une faute de frappe dans le nom envoie le courrier (et ses objets) a un
-- inconnu. Si le destinataire n'est ni un ami, ni un membre de la guilde, ni
-- un de nos rerolls, on demande confirmation avant l'envoi. On intercepte
-- SendMail lui-meme : bouton Envoyer, Alt-clic express, envoi avec or...

-- Nom compare sans royaume, sans espaces autour, en minuscules.
local function NormalizeMailName(name)
	if type(name) ~= "string" then return nil end
	name = strtrim(name)
	if name == "" then return nil end
	name = strsplit("-", name)
	return strlower(strtrim(name))
end

local function AddKnown(set, name)
	local n = NormalizeMailName(name)
	if n then set[n] = true end
end

-- Liste des destinataires de confiance : soi-meme, rerolls, amis (jeu et
-- Battle.net), guilde.
function Postal:GetTrustedRecipients()
	local set = {}
	AddKnown(set, self:PlayerName())
	AddKnown(set, UnitName("player"))

	-- Rerolls (enregistres par le carnet d'adresses, meme desactive)
	local BlackBook = self:GetModule("BlackBook", true)
	if BlackBook and BlackBook.AddAlt then BlackBook:AddAlt() end
	for _, entry in ipairs(self.db.global.BlackBook.alts) do
		AddKnown(set, (strsplit("|", entry)))
	end

	-- Amis en jeu (connectes ou non)
	if C_FriendList and C_FriendList.GetNumFriends then
		for i = 1, (C_FriendList.GetNumFriends() or 0) do
			local fi = C_FriendList.GetFriendInfoByIndex(i)
			if fi then AddKnown(set, fi.name) end
		end
	elseif GetNumFriends then
		for i = 1, (GetNumFriends() or 0) do AddKnown(set, (GetFriendInfo(i))) end
	end

	self:ScanBNetFriends()
	for n in pairs(self.db.global.BNetChars) do set[n] = true end

	-- Destinataires deja confirmes avec "Envoyer quand meme"
	for n in pairs(self.db.global.TrustedRecipients) do set[n] = true end

	-- Guilde (hors ligne compris)
	if IsInGuild() and GetNumGuildMembers then
		for i = 1, (GetNumGuildMembers() or 0) do
			AddKnown(set, (GetGuildRosterInfo(i)))
		end
	end
	return set
end

-- Classe localisee -> jeton (WARRIOR...) pour la couleur de classe.
local classTokens
local function ClassToken(className)
	if not className or className == "" then return nil end
	if not classTokens then
		classTokens = {}
		for _, t in ipairs({ LOCALIZED_CLASS_NAMES_MALE, LOCALIZED_CLASS_NAMES_FEMALE }) do
			if type(t) == "table" then
				for token, loc in pairs(t) do classTokens[loc] = token end
			end
		end
	end
	return classTokens[className] or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[strupper(className)] and strupper(className)) or nil
end

-- Note le personnage joue par un ami Battle.net, range sous son BattleTag,
-- pour le carnet d'adresses (menu "Rerolls d'amis").
function Postal:RecordFriendAlt(battleTag, charName, realmName, factionName, level, className, projectID)
	if not battleTag or battleTag == "" or not charName or charName == "" then return end
	local bb = self.db.profile.BlackBook
	if bb and bb.TrackFriendAlts == false then return end
	local db = self.db.global.BNetFriendAlts
	local friend = db[battleTag]
	if not friend then
		friend = { chars = {} }
		db[battleTag] = friend
	end
	friend.name = (strsplit("#", battleTag))
	local key = charName.."|"..(realmName or "")
	local old = friend.chars[key]
	local oldF, oldL, oldC = "", "", ""
	if old then oldF, oldL, oldC = strsplit("|", old) end
	local lvl = tonumber(level)
	if not lvl or lvl <= 0 then lvl = tonumber(oldL) end
	friend.chars[key] = format("%s|%s|%s|%s|%d",
		(factionName and factionName ~= "") and factionName or (oldF or ""),
		lvl and tostring(lvl) or "",
		ClassToken(className) or (oldC or ""),
		projectID and tostring(projectID) or "",
		time())
end

-- Amis Battle.net : l'API ne donne que le personnage joue en ce moment. On
-- garde en memoire chaque personnage vu (connexion, changement d'etat d'un
-- ami), pour le reconnaitre aussi quand l'ami est deconnecte ou sur un autre.
function Postal:ScanBNetFriends()
	local bnetChars = self.db.global.BNetChars
	local function AddBNet(name)
		local n = NormalizeMailName(name)
		if n then bnetChars[n] = true end
	end
	local function AddFriendAlt(tag, g)
		if not g or not g.characterName or g.characterName == "" then return end
		if g.clientProgram and g.clientProgram ~= BNET_CLIENT_WOW then return end
		self:RecordFriendAlt(tag, g.characterName, g.realmName or g.realmDisplayName,
			g.factionName, g.characterLevel, g.className, g.wowProjectID)
	end
	if BNGetNumFriends and C_BattleNet and C_BattleNet.GetFriendAccountInfo then
		for i = 1, (BNGetNumFriends() or 0) do
			local acc = C_BattleNet.GetFriendAccountInfo(i)
			if acc then
				local numGame = C_BattleNet.GetFriendNumGameAccounts and C_BattleNet.GetFriendNumGameAccounts(i) or 0
				for j = 1, numGame do
					local g = C_BattleNet.GetFriendGameAccountInfo(i, j)
					if g and (not g.clientProgram or g.clientProgram == BNET_CLIENT_WOW) then AddBNet(g.characterName) end
					AddFriendAlt(acc.battleTag, g)
				end
				local g = acc.gameAccountInfo
				if g and (not g.clientProgram or g.clientProgram == BNET_CLIENT_WOW) then AddBNet(g.characterName) end
				AddFriendAlt(acc.battleTag, g)
			end
		end
	elseif BNGetNumFriends and BNGetFriendInfo then
		for i = 1, (BNGetNumFriends() or 0) do
			local _, _, battleTag, _, toonName, toonID, client = BNGetFriendInfo(i)
			if client == BNET_CLIENT_WOW then
				AddBNet(toonName)
				local realmName, faction, level, className
				if BNGetGameAccountInfo and toonID then
					local _, _, _, r, _, f, _, c, _, _, l = BNGetGameAccountInfo(toonID)
					realmName, faction, className, level = r, f, c, l
				end
				self:RecordFriendAlt(battleTag, toonName, realmName, faction, level, className, nil)
			end
		end
	end
end

function Postal:BN_FRIEND_INFO_CHANGED()
	if self.bnetScanPending then return end
	self.bnetScanPending = true
	C_Timer.After(2, function()
		Postal.bnetScanPending = nil
		Postal:ScanBNetFriends()
	end)
end

function Postal:IsTrustedRecipient(name)
	local n = NormalizeMailName(name)
	if not n then return true end
	local set = self:GetTrustedRecipients()
	if set[n] then return true end
	-- Forever : "Prenom Nom". Battle.net peut ne donner que le prenom du
	-- personnage : on accepte alors le prenom seul d'un ami Battle.net.
	local first = strmatch(n, "^(%S+)%s")
	if first and self.db.global.BNetChars[first] then return true end
	return false
end

function Postal:RememberTrustedRecipient(name)
	local n = NormalizeMailName(name)
	if n then self.db.global.TrustedRecipients[n] = true end
end

-- Demande au serveur des listes d'amis et de guilde a jour a l'ouverture du
-- courrier, pour que la verification ne parte pas de donnees vides.
function Postal:RefreshTrustedLists()
	if C_FriendList and C_FriendList.ShowFriends then pcall(C_FriendList.ShowFriends) end
	if IsInGuild() then
		if C_GuildInfo and C_GuildInfo.GuildRoster then pcall(C_GuildInfo.GuildRoster)
		elseif GuildRoster then pcall(GuildRoster) end
	end
end

local pendingSend

StaticPopupDialogs["POSTAL_CONFIRM_STRANGER"] = {
	text = "%s",
	button1 = L["Send anyway"],
	button2 = CANCEL,
	OnAccept = function()
		local args = pendingSend
		pendingSend = nil
		if args and Postal.OriginalSendMail then
			-- Confirme une fois : on ne redemandera plus pour ce destinataire.
			Postal:RememberTrustedRecipient(args[1])
			if Postal.HistorySnapshot then pcall(Postal.HistorySnapshot, unpack(args, 1, args.n)) end
			Postal.OriginalSendMail(unpack(args, 1, args.n))
		end
	end,
	OnCancel = function()
		pendingSend = nil
		-- Le jeu desactive le bouton Envoyer avant d'envoyer : on le reactive.
		if SendMailMailButton then SendMailMailButton:Enable() end
		if SendMailFrame_CanSend then pcall(SendMailFrame_CanSend) end
	end,
	timeout = 0,
	whileDead = 1,
	hideOnEscape = 1,
	showAlert = 1,
}

function Postal:InstallSendConfirmation()
	if self.OriginalSendMail or type(SendMail) ~= "function" then return end
	self.OriginalSendMail = SendMail
	SendMail = function(recipient, ...)
		if Postal.db.profile.ConfirmStrangers == false or Postal:IsTrustedRecipient(recipient) then
			-- Historique des envois : instantane avant l'envoi (pieces jointes encore la).
			if Postal.HistorySnapshot then pcall(Postal.HistorySnapshot, recipient, ...) end
			return Postal.OriginalSendMail(recipient, ...)
		end
		pendingSend = { n = select("#", ...) + 1, recipient, ... }
		local text = format(L["%s is not your friend, a member of your guild or one of your alts.\n\nSend this mail anyway?"],
			"|cffffd200"..strtrim(recipient).."|r")
		StaticPopupDialogs["POSTAL_CONFIRM_STRANGER"].button1 = L["Send anyway"]
		StaticPopup_Show("POSTAL_CONFIRM_STRANGER", text)
	end
	MailFrame:HookScript("OnShow", function() Postal:RefreshTrustedLists() end)
	MailFrame:HookScript("OnHide", function()
		pendingSend = nil
		StaticPopup_Hide("POSTAL_CONFIRM_STRANGER")
	end)
end

function Postal.ToggleConfirmStrangers(dropdownbutton, arg1, arg2, checked)
	Postal.db.profile.ConfirmStrangers = checked
end

-- Posty (Forever) : commande /posty, entree dans le menu des addons du jeu
-- (bouton en haut a droite de la minicarte) et page dans Echap > Options >
-- AddOns. Les reglages de Posty restent dans le bouton de menu de la fenetre
-- du courrier ; hors d'une boite aux lettres, on ouvre l'aide.
local Postal = LibStub("AceAddon-3.0"):GetAddon("Posty_Forever")
local L = LibStub("AceLocale-3.0"):GetLocale("Posty_Forever")

local ICON = "Interface\\AddOns\\Posty_Forever\\media\\posty_forever_icon.png"
local TITLE = "Posty (Forever)"
local getMeta = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
local VERSION = getMeta("Posty_Forever", "Version") or "?"

-- Menu de Posty a la boite aux lettres, l'aide ailleurs
function Postal:OpenMain()
	if MailFrame and MailFrame:IsShown() and Postal_ModuleMenuButton and Postal_ModuleMenuButton:IsVisible() then
		Postal_ModuleMenuButton:Click()
	else
		Postal.About()
	end
end

local function closeGameSettings()
	if SettingsPanel and SettingsPanel:IsShown() then
		if HideUIPanel then HideUIPanel(SettingsPanel) else SettingsPanel:Hide() end
	end
	if InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() then InterfaceOptionsFrame:Hide() end
end

-- Page des options du jeu ------------------------------------------------------
local function buildSettingsPanel(panel)
	local icon = panel:CreateTexture(nil, "ARTWORK")
	icon:SetSize(40, 40)
	icon:SetPoint("TOPLEFT", 16, -16)
	icon:SetTexture(ICON)

	local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title:SetPoint("LEFT", icon, "RIGHT", 12, 6)
	title:SetText(TITLE)

	local version = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	version:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
	version:SetText("v" .. VERSION)

	local hint = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	hint:SetPoint("TOPLEFT", icon, "BOTTOMLEFT", 0, -18)
	hint:SetPoint("RIGHT", panel, "RIGHT", -16, 0)
	hint:SetJustifyH("LEFT")
	hint:SetText(L["All settings are in the menu button at the top right of the mail window. Commands: /posty, /posty history, /posty version [on|off]."])

	local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	open:SetSize(200, 26)
	open:SetPoint("TOPLEFT", hint, "BOTTOMLEFT", 0, -14)
	open:SetText(L["Sent mail history"])
	open:SetScript("OnClick", function()
		closeGameSettings()
		Postal:OpenHistory()
	end)

	local help = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	help:SetSize(200, 26)
	help:SetPoint("LEFT", open, "RIGHT", 10, 0)
	help:SetText(L["Open the help"])
	help:SetScript("OnClick", function()
		closeGameSettings()
		Postal:OpenMain()
	end)

	Postal.BugButton(panel):SetPoint("LEFT", help, "RIGHT", 10, 0)
end

local function registerSettings()
	local panel = CreateFrame("Frame")
	panel.name = TITLE
	panel:SetScript("OnShow", function(self)
		-- Construite au premier affichage : la langue choisie est chargee.
		if not self.built then self.built = true; buildSettingsPanel(self) end
	end)
	if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
		local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
		Settings.RegisterAddOnCategory(category)
		Postal.settingsCategory = category
	elseif InterfaceOptions_AddCategory then
		InterfaceOptions_AddCategory(panel)
	end
end

-- Menu des addons du jeu (toujours present) -------------------------------------
local function registerCompartment()
	if not (AddonCompartmentFrame and AddonCompartmentFrame.RegisterAddon) then return end
	AddonCompartmentFrame:RegisterAddon({
		text = TITLE,
		icon = ICON,
		notCheckable = true,
		-- Clic gauche : historique des envois ; clic droit : menu de Posty / aide.
		func = function(_, menuInputData)
			local button = type(menuInputData) == "table" and menuInputData.buttonName
			if button == "RightButton" then Postal:OpenMain() else Postal:ToggleHistory() end
		end,
		funcOnEnter = function(button)
			GameTooltip:SetOwner(button, "ANCHOR_LEFT")
			GameTooltip:SetText(TITLE .. " |cff808080v" .. VERSION .. "|r")
			GameTooltip:AddLine(L["Click: sent mail history. Right-click: Posty menu at a mailbox, or the help."], 1, 1, 1, true)
			GameTooltip:Show()
		end,
		funcOnLeave = function() GameTooltip:Hide() end,
	})
end

-- /posty -------------------------------------------------------------------------
SLASH_POSTYFOREVER1 = "/posty"
SlashCmdList["POSTYFOREVER"] = function(msg)
	local cmd, arg = strsplit(" ", strlower(strtrim(msg or "")), 2)
	if cmd == "history" or cmd == "hist" then
		Postal:ToggleHistory()
	elseif cmd == "version" then
		Postal:VersionCommand(arg and strtrim(arg) or nil)
	elseif cmd == "bug" then
		Postal.ReportBug()
	elseif cmd == "" or cmd == "help" then
		Postal:OpenMain()
	else
		Postal:Print(L["Usage: /posty [help | history | version [on|off]]"])
	end
end

registerSettings()
registerCompartment()

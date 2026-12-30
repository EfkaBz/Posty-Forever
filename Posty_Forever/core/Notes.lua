-- Posty (Forever) : notes sur les personnages ("tailleur", "banque"...).
-- Communes a tous vos personnages. Ecrites depuis la liste des destinataires
-- (Maj-clic) ou le carnet d'adresses, avec la fenetre de saisie du jeu.
local Postal = LibStub("AceAddon-3.0"):GetAddon("Posty_Forever")
local L = LibStub("AceLocale-3.0"):GetLocale("Posty_Forever")

local N = {}
Postal.Notes = N

local target -- personnage dont la note est en cours d'edition

-- Un meme personnage arrive avec ou sans son royaume selon la liste
local function key(name)
	name = strtrim(name or "")
	if name == "" then return nil end
	if Ambiguate then name = Ambiguate(name, "mail") end
	return strlower(name)
end

function N:Get(name)
	local k = key(name)
	return k and Postal.db.global.Notes[k]
end

-- Note en gris, a mettre apres un nom ; vide s'il n'y en a pas
function N:Suffix(name)
	local note = self:Get(name)
	return note and "  |cff999999"..note.."|r" or ""
end

function N:Set(name, text)
	local k = key(name)
	if not k then return end
	-- "|" ouvre les codes de couleur du jeu : il casserait l'affichage
	text = gsub(text or "", "|", "")
	text = strtrim(text)
	Postal.db.global.Notes[k] = text ~= "" and text or nil
	local QR = Postal:GetModule("QuickRecipients", true)
	if QR then QR:Refresh() end
end

function N:Edit(name)
	if not key(name) then return end
	target = strtrim(name)
	StaticPopupDialogs["POSTY_NOTE"].text = L["Note for %s:"]
	StaticPopup_Show("POSTY_NOTE", target)
end

local function editBox(dialog)
	return dialog.GetEditBox and dialog:GetEditBox() or dialog.editBox or _G[dialog:GetName().."EditBox"]
end

StaticPopupDialogs["POSTY_NOTE"] = {
	text = L["Note for %s:"],
	button1 = ACCEPT,
	button2 = CANCEL,
	hasEditBox = 1,
	maxLetters = 60,
	editBoxWidth = 260,
	OnShow = function(self)
		local box = editBox(self)
		box:SetText(N:Get(target) or "")
		box:HighlightText()
		box:SetFocus()
	end,
	OnAccept = function(self) N:Set(target, editBox(self):GetText()) end,
	EditBoxOnEnterPressed = function(self)
		N:Set(target, self:GetText())
		self:GetParent():Hide()
	end,
	EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
	timeout = 0,
	exclusive = 1,
	whileDead = 1,
	hideOnEscape = 1,
}

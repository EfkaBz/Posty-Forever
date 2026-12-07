-- Posty (Forever) - Historique des envois : chaque courrier envoye avec succes
-- est note (date, personnage, destinataire, objet, pieces jointes, or, contre-
-- remboursement) et partage entre les personnages du compte. Fenetre : /posty
-- history, menu de Posty, ou menu des addons du jeu.
local Postal = LibStub("AceAddon-3.0"):GetAddon("Posty_Forever")
local History = Postal:NewModule("History", "AceEvent-3.0")
local L = LibStub("AceLocale-3.0"):GetLocale("Posty_Forever")
History.description = L["Keeps a history of the mail you send: date, recipient, subject, items and gold."]
History.description2 = L[ [[|cFFFFCC00*|r Open it with /posty history, from the Posty menu or from the game's addon menu.
|cFFFFCC00*|r Click a mail to put its recipient in the To: field, right-click to remove it.
|cFFFFCC00*|r Shift-click an item to link it in chat.]] ]

local S -- Postal.Skin, lu a la creation de la fenetre
local MAX_CHOICES = { 50, 100, 200, 500, 1000 }
local ROW_H = 58
local ICON = 18

---------------------------------------------------------------------------
-- Donnees (communes a tout le compte)
---------------------------------------------------------------------------
local function DB()
	local g = Postal.db.global
	g.History = g.History or {}
	local db = g.History
	db.entries = db.entries or {}
	db.Max = db.Max or 200
	return db
end

local function trim(db)
	for i = #db.entries, db.Max + 1, -1 do tremove(db.entries, i) end
end

---------------------------------------------------------------------------
-- Capture : instantane pris juste avant l'envoi (Core appelle
-- Postal.HistorySnapshot), enregistre quand le serveur confirme l'envoi.
---------------------------------------------------------------------------
local pending = {}

local function itemIcon(link, texture)
	if texture then return texture end
	local id = link and tonumber(link:match("item:(%d+)"))
	if id and C_Item and C_Item.GetItemIconByID then return C_Item.GetItemIconByID(id) end
	return 134400 -- point d'interrogation
end

function Postal.HistorySnapshot(recipient, subject, body)
	if not History:IsEnabled() then return end
	local to = strtrim(tostring(recipient or ""))
	if to == "" then return end
	local entry = {
		t = time(),
		from = Postal:PlayerName(),
		to = to,
		subject = subject and strtrim(subject) or "",
		money = GetSendMailMoney and GetSendMailMoney() or 0,
		cod = GetSendMailCOD and GetSendMailCOD() or 0,
		items = {},
	}
	if body and body ~= "" then entry.body = strsub(body, 1, 500) end
	if GetSendMailItem then
		for i = 1, (ATTACHMENTS_MAX_SEND or 12) do
			local name, _, texture, count = GetSendMailItem(i)
			local link = GetSendMailItemLink and GetSendMailItemLink(i)
			if name or link then
				tinsert(entry.items, { link = link or name, icon = itemIcon(link, texture), count = count or 1 })
			end
		end
	end
	if #entry.items == 0 then entry.items = nil end
	if entry.money == 0 then entry.money = nil end
	if entry.cod == 0 then entry.cod = nil end
	tinsert(pending, entry)
	while #pending > 5 do tremove(pending, 1) end
end

function History:OnEnable()
	self:RegisterEvent("MAIL_SEND_SUCCESS")
	pcall(self.RegisterEvent, self, "MAIL_FAILED")
end

function History:OnDisable()
	wipe(pending)
end

function History:MAIL_SEND_SUCCESS()
	local entry = tremove(pending, 1)
	if not entry or time() - entry.t > 60 then return end
	entry.t = time()
	local db = DB()
	tinsert(db.entries, 1, entry)
	trim(db)
	History:Refresh()
end

function History:MAIL_FAILED()
	tremove(pending, 1)
end

---------------------------------------------------------------------------
-- Fenetre
---------------------------------------------------------------------------
local frame, scroll, content, search, countText, emptyText, rows
local filtered = {}

local function moneyText(copper)
	return Postal:GetMoneyString(copper)
end

local function matches(entry, q)
	if q == "" then return true end
	local function has(s) return s and strlower(s):find(q, 1, true) end
	if has(entry.to) or has(entry.from) or has(entry.subject) or has(entry.body) then return true end
	for _, it in ipairs(entry.items or {}) do
		if has(it.link and (it.link:match("%[(.-)%]") or it.link)) then return true end
	end
	return false
end

local function setRecipient(name)
	if SendMailNameEditBox and SendMailFrame and SendMailFrame:IsVisible() then
		SendMailNameEditBox:SetText(name)
		SendMailNameEditBox:SetCursorPosition(0)
		return true
	end
end

local function removeEntry(entry)
	local list = DB().entries
	for i = #list, 1, -1 do
		if list[i] == entry then tremove(list, i) break end
	end
	History:Refresh()
end

local function rowTooltip(row)
	local e = row.entry
	if not e then return end
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:AddLine(e.subject ~= "" and e.subject or e.to, 1, 0.82, 0)
	if e.body then GameTooltip:AddLine(e.body, 1, 1, 1, true) end
	if e.cod then GameTooltip:AddLine(L["COD"] .. " : " .. moneyText(e.cod), 1, 0.45, 0.4) end
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(L["Click: use as recipient (send tab open)."], 0.6, 0.6, 0.6, true)
	GameTooltip:AddLine(L["Right-click: remove from the history."], 0.6, 0.6, 0.6, true)
	GameTooltip:Show()
end

local function createRow(parent)
	local C = S.C
	local row = CreateFrame("Button", nil, parent)
	row:SetHeight(ROW_H)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	S.RowHighlight(row)

	local line = row:CreateTexture(nil, "BORDER")
	line:SetPoint("BOTTOMLEFT", 4, 0); line:SetPoint("BOTTOMRIGHT", -4, 0); line:SetHeight(1)
	S.Gradient(line, { C.trim[1], C.trim[2], C.trim[3], 0.7 }, { C.trim[1], C.trim[2], C.trim[3], 0 }, true)

	row.date = S.Text(row, 11, "muted")
	row.date:SetPoint("TOPLEFT", 10, -6)
	row.to = S.Text(row, 13, "gold")
	row.to:SetPoint("LEFT", row.date, "RIGHT", 10, 0)
	row.from = S.Text(row, 11, "muted")
	row.from:SetPoint("TOPRIGHT", -10, -6)
	row.from:SetJustifyH("RIGHT")
	row.subject = S.Text(row, 12, "text")
	row.subject:SetPoint("TOPLEFT", 10, -22)
	row.subject:SetPoint("RIGHT", -10, 0)
	row.subject:SetWordWrap(false)

	row.icons = {}
	for i = 1, (ATTACHMENTS_MAX_SEND or 12) do
		local ic = S.Icon(row, ICON)
		ic:SetPoint("TOPLEFT", 10 + (i - 1) * (ICON + 4), -37)
		ic.count = ic:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
		ic.count:SetPoint("BOTTOMRIGHT", 3, -2)
		ic:HookScript("OnEnter", function(self)
			if not self.link then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			if self.link:find("|H") then GameTooltip:SetHyperlink(self.link:match("|H(.-)|h") or self.link)
			else GameTooltip:SetText(self.link) end
			GameTooltip:Show()
		end)
		ic:HookScript("OnLeave", function() GameTooltip:Hide() end)
		ic:SetScript("OnClick", function(self)
			if IsModifiedClick("CHATLINK") and self.link and ChatEdit_InsertLink then
				ChatEdit_InsertLink(self.link)
			end
		end)
		row.icons[i] = ic
	end
	row.money = S.Text(row, 12, "text")

	row:HookScript("OnEnter", rowTooltip)
	row:HookScript("OnLeave", function() GameTooltip:Hide() end)
	row:SetScript("OnClick", function(self, button)
		if not self.entry then return end
		if button == "RightButton" then
			removeEntry(self.entry)
		elseif not setRecipient(self.entry.to) then
			Postal:Print(L["Open the Send Mail tab of a mailbox to use this recipient."])
		end
	end)
	return row
end

local function fillRow(row, e)
	row.entry = e
	row.date:SetText(date(L["DATE_FORMAT"], e.t))
	row.to:SetText(e.to)
	row.from:SetText(format(L["from %s"], e.from or "?"))
	row.subject:SetText(e.subject ~= "" and e.subject or "|cff808080-|r")
	local n = 0
	for i, ic in ipairs(row.icons) do
		local it = e.items and e.items[i]
		if it then
			n = i
			ic.link = it.link
			ic.tex:SetTexture(it.icon or 134400)
			ic.count:SetText((it.count or 1) > 1 and it.count or "")
			ic:Show()
		else
			ic.link = nil
			ic:Hide()
		end
	end
	local parts = {}
	if e.money then parts[#parts + 1] = moneyText(e.money) end
	if e.cod then parts[#parts + 1] = "|cffff7766" .. L["COD"] .. "|r " .. moneyText(e.cod) end
	row.money:ClearAllPoints()
	if n > 0 then
		row.money:SetPoint("LEFT", row.icons[n], "RIGHT", 10, 0)
	else
		row.money:SetPoint("TOPLEFT", 10, -39)
	end
	row.money:SetText(table.concat(parts, "   "))
end

-- Liste virtuelle : seules les lignes visibles existent.
local function layout()
	if not frame or not frame:IsShown() then return end
	local offset = scroll:GetVerticalScroll()
	local first = math.floor(offset / ROW_H) + 1
	for i, row in ipairs(rows) do
		local idx = first + i - 1
		local e = filtered[idx]
		if e then
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -(idx - 1) * ROW_H)
			row:SetPoint("RIGHT", content, "RIGHT")
			fillRow(row, e)
			row:Show()
		else
			row.entry = nil
			row:Hide()
		end
	end
end

function History:Refresh()
	if not frame or not frame:IsShown() then return end
	local q = strlower(strtrim(search:GetText() or ""))
	wipe(filtered)
	local all = DB().entries
	for _, e in ipairs(all) do
		if matches(e, q) then filtered[#filtered + 1] = e end
	end
	content:SetHeight(math.max(1, #filtered * ROW_H))
	if q ~= "" then
		countText:SetText(format(L["%d of %d mails"], #filtered, #all))
	else
		countText:SetText(format(L["%d mails"], #all))
	end
	emptyText:SetShown(#filtered == 0)
	emptyText:SetText(#all == 0 and L["No mail sent yet."] or L["No mail matches your search."])
	if History:IsEnabled() then
		frame.paused:Hide()
	else
		frame.paused:Show()
	end
	layout()
end

StaticPopupDialogs["POSTY_HISTORY_CLEAR"] = {
	text = L["Clear the whole sent mail history?"],
	button1 = YES,
	button2 = NO,
	OnAccept = function() wipe(DB().entries) History:Refresh() end,
	timeout = 0,
	whileDead = 1,
	hideOnEscape = 1,
	showAlert = 1,
}

StaticPopupDialogs["POSTY_RELOAD_THEME"] = {
	text = L["Reload the UI to apply the theme?"],
	button1 = ACCEPT,
	button2 = CANCEL,
	OnAccept = function() ReloadUI() end,
	timeout = 0,
	whileDead = 1,
	hideOnEscape = 1,
}

local function build()
	S = Postal.Skin
	S.ApplyTheme(Postal.db.global.Theme)
	local C = S.C
	local W, H = 600, 470
	frame = S.Window("PostyForeverHistoryFrame", UIParent, W, H,
		S.FOREVER and (L["Sent mail history"] .. "  |cffb0a080v" .. (Postal.version or "") .. "|r") or L["Sent mail history"])
	frame:SetFrameStrata("HIGH")
	frame:SetToplevel(true)
	local pos = DB().pos
	if pos then
		frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
	else
		frame:SetPoint("CENTER", 0, 40)
	end
	S.Draggable(frame, frame.titleBar, function(f)
		local p, _, rp, x, y = f:GetPoint(1)
		DB().pos = { p, rp, x, y }
	end)
	tinsert(UISpecialFrames, "PostyForeverHistoryFrame")

	if not S.FOREVER then
		local ver = S.Text(frame.titleBar, 11, "muted")
		ver:SetPoint("LEFT", frame.title, "RIGHT", 8, -1)
		ver:SetText("v" .. (Postal.version or ""))
	end

	-- Theme, dans la barre de titre
	local themes = {
		{ "default", L["Default theme"], L["Default theme"] },
		{ "forever", "Forever", "Forever" },
	}
	local theme = S.Dropdown(frame.titleBar, themes, 120, 140,
		function() return Postal.db.global.Theme or "default" end,
		function(v)
			if v == (Postal.db.global.Theme or "default") then return end
			Postal.db.global.Theme = v
			StaticPopup_Show("POSTY_RELOAD_THEME")
		end, L["Theme (reloads the UI)"])
	theme:SetPoint("RIGHT", frame.corner, "LEFT", S.FOREVER and -6 or -10, 0)
	theme:SetFrameLevel(frame.titleBar:GetFrameLevel() + 5)

	-- Barre d'outils : recherche, compteur, vider
	local pad = S.FOREVER and 18 or 14
	local top = S.FOREVER and 70 + frame.shift - 22 or 50
	search = S.EditBox(frame, 230, 22, L["Search (name, subject, item)"])
	search:SetPoint("TOPLEFT", pad + (S.FOREVER and 4 or 0), -top)
	search:HookScript("OnTextChanged", function()
		scroll.bar:SetValue(0)
		History:Refresh()
	end)

	local clear = S.Button(frame, L["Clear history"], 130, 22, function()
		StaticPopup_Show("POSTY_HISTORY_CLEAR")
	end)
	clear:SetPoint("TOPRIGHT", -pad, -top)

	countText = S.Text(frame, 12, "muted")
	countText:SetPoint("RIGHT", clear, "LEFT", -12, 0)
	countText:SetJustifyH("RIGHT")

	-- Liste
	local list = CreateFrame("Frame", nil, frame)
	list:SetPoint("TOPLEFT", pad, -(top + 32))
	list:SetPoint("BOTTOMRIGHT", -pad - 8, pad + 18)
	if not S.FOREVER then S.Box(list, { C.well[1], C.well[2], C.well[3], 0.55 }, { C.trim[1], C.trim[2], C.trim[3], 0.6 }) end
	scroll, content = S.Scroll(list)
	scroll:SetPoint("TOPLEFT", 2, -2)
	scroll:SetPoint("BOTTOMRIGHT", -2, 2)
	scroll.bar:HookScript("OnValueChanged", layout)
	scroll:SetScript("OnSizeChanged", function(self, w) content:SetWidth(w) end)
	content:SetWidth(W - 2 * pad - 12)

	rows = {}
	local visible = math.ceil((H - top - 32 - pad - 18) / ROW_H) + 1
	for i = 1, visible do rows[i] = createRow(content) end

	emptyText = S.Text(list, 13, "muted")
	emptyText:SetPoint("CENTER")

	-- Pied : enregistrement en pause si le module est desactive
	frame.paused = S.Text(frame, 11, "bad")
	frame.paused:SetPoint("BOTTOMLEFT", pad, pad - 2)
	frame.paused:SetText(L["Recording is off: enable History in the Posty menu."])

	local hint = S.Text(frame, 11, "muted")
	hint:SetPoint("BOTTOMRIGHT", -pad, pad - 2)
	hint:SetJustifyH("RIGHT")
	hint:SetText(L["Click: recipient  -  Right-click: remove  -  Shift-click an item: link"])

	frame:HookScript("OnShow", function() History:Refresh() end)
	frame:Hide()
end

function Postal:ToggleHistory()
	if not frame then build() end
	if frame:IsShown() then
		S.Close(frame)
	else
		frame:Show()
		History:Refresh()
	end
end

function Postal:OpenHistory()
	if not frame then build() end
	if not frame:IsShown() then frame:Show() end
	History:Refresh()
end

---------------------------------------------------------------------------
-- Menu de Posty (sous-menu du module)
---------------------------------------------------------------------------
function History.ModuleMenu(self, level)
	if not level then return end
	local info = self.info
	wipe(info)
	if level == 1 + self.levelAdjust then
		info.notCheckable = 1
		info.text = L["Sent mail history"]
		info.func = function() PostyDDM_Close() Postal:OpenHistory() end
		PostyDDM_AddButton(info, level)

		info.func = self.UncheckHack
		info.keepShownOnClick = 1
		info.hasArrow = 1
		info.text = L["Mails kept"]
		info.value = "HistoryMax"
		PostyDDM_AddButton(info, level)

		wipe(info)
		info.notCheckable = 1
		info.text = L["Clear history"]
		info.func = function() PostyDDM_Close() StaticPopup_Show("POSTY_HISTORY_CLEAR") end
		PostyDDM_AddButton(info, level)
	elseif level == 2 + self.levelAdjust and PostyDDM_MENU_VALUE == "HistoryMax" then
		local db = DB()
		for _, n in ipairs(MAX_CHOICES) do
			info.text = tostring(n)
			info.checked = db.Max == n
			info.func = function()
				db.Max = n
				trim(db)
				History:Refresh()
				PostyDDM_Close()
			end
			PostyDDM_AddButton(info, level)
		end
	end
end

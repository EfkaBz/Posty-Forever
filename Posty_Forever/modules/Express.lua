local Postal = LibStub("AceAddon-3.0"):GetAddon("Posty_Forever")
local Postal_Express = Postal:NewModule("Express", "AceEvent-3.0", "AceHook-3.0")
local L = LibStub("AceLocale-3.0"):GetLocale("Posty_Forever")
Postal_Express.description = L["Mouse click short cuts for mail."]
Postal_Express.description2 = L[ [[|cFFFFCC00*|r Shift-Click to take item/money from mail.
|cFFFFCC00*|r Ctrl-Click to return mail.
|cFFFFCC00*|r Alt-Click to move an item from your inventory to the current outgoing mail (same as right click in default UI).]] ]

local _G = getfenv(0)

-- WoW 10.0 Release Show/Hide Frame Handlers
function Postal_Express:PLAYER_INTERACTION_MANAGER_FRAME_SHOW(eventName, ...)
	local paneType = ...
	if paneType ==  Enum.PlayerInteractionType.MailInfo then Postal_Express:MAIL_SHOW() end
end

function Postal_Express:PLAYER_INTERACTION_MANAGER_FRAME_HIDE(eventName, ...)
	local paneType = ...
	if paneType ==  Enum.PlayerInteractionType.MailInfo then Postal_Express:MAIL_CLOSED() end
end

function Postal_Express:MAIL_SHOW()
	if Postal.db.profile.Express.EnableAltClick and not self:IsHooked(GameTooltip, "OnTooltipSetItem") then
		if Postal.WOWClassic or Postal.WOWBCClassic or Postal.WOWWotLKClassic or Postal.WOWCataClassic or Postal.WOWMists then
			self:HookScript(GameTooltip, "OnTooltipSetItem")
		else
			if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall then
				TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function (self, data)
					if self.OnTooltipSetItem then
						self:OnTooltipSetItem();
					end
				end)
			end
		end
		if Postal.WOWClassic or Postal.WOWBCClassic or Postal.WOWWotLKClassic or Postal.WOWCataClassic or Postal.WOWMists then
			self:RawHook("ContainerFrameItemButton_OnModifiedClick", true)
		end
		if Postal.WOWRetail then
			-- Un seul hook : hooksecurefunc ne peut pas etre retire.
			if HandleModifiedItemClick and not Postal_Express.modifiedClickHooked then
				hooksecurefunc("HandleModifiedItemClick", Postal_Express.HandleModifiedItemClick)
				Postal_Express.modifiedClickHooked = true
			end
		end
	end
	if Postal.WOWBCClassic then
		self:RegisterEvent("MAIL_CLOSED", "Reset")
	else
		Postal_Express:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", "Reset")
	end
	self:RegisterEvent("PLAYER_LEAVING_WORLD", "Reset")
end

function Postal_Express:MAIL_CLOSED()
end

function Postal_Express:Reset(event)
	if self:IsHooked(GameTooltip, "OnTooltipSetItem") then
		self:Unhook(GameTooltip, "OnTooltipSetItem")
		if Postal.WOWClassic or Postal.WOWBCClassic or Postal.WOWWotLKClassic or Postal.WOWCataClassic or Postal.WOWMists then
			self:Unhook("ContainerFrameItemButton_OnModifiedClick")
		end
	end
	if Postal.WOWBCClassic then
		self:UnregisterEvent("MAIL_CLOSED")
	else
		self:UnregisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE")
	end
	self:UnregisterEvent("PLAYER_LEAVING_WORLD")
end

-- Clics express sur les courriers.
-- Avant, InboxFrame_OnClick et InboxFrameItem_OnEnter etaient remplaces
-- (RawHook) : chaque clic sur un courrier passait par le code de l'addon,
-- l'ouverture du courrier etait contaminee et la barre d'action manette de
-- Blizzard levait ADDON_ACTION_FORBIDDEN (SetPreferredGamepadInteractTarget).
-- Desormais, le code de Blizzard n'est plus touche : des boutons a nous
-- recouvrent les courriers SEULEMENT pendant que Maj ou Ctrl est enfonce ;
-- sans modificateur, le clic va directement au bouton de Blizzard.
local catchers = {}

local function catcherOnClick(catcher)
	local index = catcher.real and catcher.real.index
	if not index then return end
	if IsShiftKeyDown() then
		local cod = select(6, GetInboxHeaderInfo(index))
		if cod and cod <= 0 then
			AutoLootMailItem(index)
		end
	elseif IsControlKeyDown() then
		local wasReturned, _, canReply = select(10, GetInboxHeaderInfo(index))
		if not wasReturned and canReply then
			ReturnInboxItem(index)
		end
	end
end

local function catcherOnEnter(catcher)
	local real = catcher.real
	if not real or not real.index then return end
	if InboxFrameItem_OnEnter then
		-- le hook de GameTooltip:Show ajoute nos lignes
		InboxFrameItem_OnEnter(real, false)
	else
		GameTooltip:SetOwner(real, "ANCHOR_RIGHT")
		Postal_Express:InboxFrameItem_OnEnter(real)
	end
end

local function catcherOnLeave()
	GameTooltip:Hide()
end

-- Apres un Maj-clic, le courrier est pris puis la boite se rafraichit : le
-- courrier suivant glisse sous la souris, mais aucun OnEnter n'est relance
-- (la souris n'a pas bouge) et l'infobulle disparaissait. On la reaffiche
-- tant que la souris reste sur le bouton.
local function catcherOnUpdate(catcher, elapsed)
	catcher.tipElapsed = (catcher.tipElapsed or 0) + elapsed
	if catcher.tipElapsed < 0.1 then return end
	catcher.tipElapsed = 0
	local real = catcher.real
	if not real or not real.index or not real:IsVisible() then return end
	if not catcher:IsMouseOver() then return end
	if GameTooltip:IsShown() and GameTooltip:IsOwned(real) then return end
	catcherOnEnter(catcher)
end

function Postal_Express:UpdateCatchers()
	local show = self.catchersActive and (IsShiftKeyDown() or IsControlKeyDown())
	for i = 1, #catchers do
		if show then catchers[i]:Show() else catchers[i]:Hide() end
	end
end

function Postal_Express:MODIFIER_STATE_CHANGED()
	self:UpdateCatchers()
end

function Postal_Express:CreateCatchers()
	if #catchers > 0 then return end
	for i = 1, 7 do
		local real = _G["MailItem" .. i .. "Button"]
		if real then
			local c = CreateFrame("Button", nil, real)
			c:SetAllPoints(real)
			c:SetFrameLevel(real:GetFrameLevel() + 5)
			c:RegisterForClicks("LeftButtonUp")
			c.real = real
			c:SetScript("OnClick", catcherOnClick)
			c:SetScript("OnEnter", catcherOnEnter)
			c:SetScript("OnLeave", catcherOnLeave)
			c:SetScript("OnUpdate", catcherOnUpdate)
			c:Hide()
			catchers[#catchers + 1] = c
		end
	end
end

-- Infobulle enrichie des courriers (liste des pieces jointes avec leur icone,
-- aides Maj/Ctrl-clic).
-- Un hook de la fonction globale InboxFrameItem_OnEnter ne suffisait pas : le
-- bouton du courrier garde une reference a la fonction d'origine (OnEnter et
-- rafraichissement de Blizzard), le hook n'etait donc jamais appele et seuls
-- le nom et la quantite de Blizzard restaient. On se branche plutot sur
-- GameTooltip:Show : quel que soit le chemin pris par Blizzard, l'infobulle
-- d'un courrier finit par etre affichee, et on y ajoute nos lignes une fois.
local tipAdding, tipDone
local function mailTipOwner()
	local owner = GameTooltip:GetOwner()
	if not owner or not owner.index or not owner.GetName then return end
	local name = owner:GetName()
	if name and name:match("^MailItem%d+Button$") then return owner end
end

local function tipCleared() tipDone = nil end

local function tipShown()
	if tipAdding or tipDone or not Postal_Express:IsEnabled() then return end
	if not (InboxFrame and InboxFrame:IsVisible()) then return end
	local owner = mailTipOwner()
	if not owner then return end
	tipAdding, tipDone = true, true
	pcall(Postal_Express.InboxFrameItem_OnEnter, Postal_Express, owner)
	tipAdding = nil
end

local tipHooked
local function hookMailTooltip()
	if tipHooked then return end
	tipHooked = true
	hooksecurefunc(GameTooltip, "Show", tipShown)
	hooksecurefunc(GameTooltip, "SetOwner", tipCleared)
	hooksecurefunc(GameTooltip, "ClearLines", tipCleared)
	pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipCleared", tipCleared)
	pcall(GameTooltip.HookScript, GameTooltip, "OnHide", tipCleared)
end

-- Icone d'une piece jointe : la texture renvoyee par GetInboxItem, sinon celle
-- de l'objet (lien ou ID).
local function attachmentIcon(index, i, itemID, itemTexture)
	if itemTexture and itemTexture ~= "" and itemTexture ~= 0 then return itemTexture end
	local link = GetInboxItemLink(index, i)
	if link and C_Item and C_Item.GetItemIconByID then
		local icon = C_Item.GetItemIconByID(link)
		if icon then return icon end
	end
	if itemID and C_Item and C_Item.GetItemIconByID then
		return C_Item.GetItemIconByID(itemID)
	end
end

function Postal_Express:OnDisable()
	self.catchersActive = nil
	self:UpdateCatchers()
end

function Postal_Express:OnEnable()
	self:CreateCatchers()
	-- Infobulle enrichie : voir hookMailTooltip (inactif si le module est
	-- desactive, IsEnabled est verifie a chaque affichage).
	hookMailTooltip()
	self.catchersActive = true
	self:RegisterEvent("MODIFIER_STATE_CHANGED")
	self:UpdateCatchers()

	if Postal.WOWBCClassic then
		self:RegisterEvent("MAIL_SHOW")
	else
		Postal_Express:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
	end
end


local Postal_Express_cTip = CreateFrame("GameTooltip",'MailBagScanTooltip',nil,"GameTooltipTemplate")
local function Postal_Express_IsSoulbound(bag, slot)
    Postal_Express_cTip:SetOwner(UIParent, "ANCHOR_NONE")
    Postal_Express_cTip:SetBagItem(bag, slot)
    Postal_Express_cTip:Show()
    for i = 1,Postal_Express_cTip:NumLines() do
		local str = _G['MailBagScanTooltipTextLeft' .. i]
		if str and (str:GetText() == ITEM_SOULBOUND) then
            return true
        end
    end
    Postal_Express_cTip:Hide()
    return false
end

function Postal_Express:InboxFrameItem_OnEnter(this)
	local tooltip = GameTooltip

	local money, COD, _, hasItem, _, wasReturned, _, canReply = select(5, GetInboxHeaderInfo(this.index))
	if Postal.db.profile.Express.MultiItemTooltip and hasItem and hasItem > 1 then
		for i = 1, ATTACHMENTS_MAX_RECEIVE do
			local name, itemID, itemTexture, count, quality, canUse = GetInboxItem(this.index, i);
			if name then
				local itemLink = GetInboxItemLink(this.index, i) or name
				local icon = attachmentIcon(this.index, i, itemID, itemTexture)
				local tex = icon and ("\124T%s:0\124t "):format(icon) or ""
				if count > 1 then
					tooltip:AddLine(("%s%sx%d"):format(tex, itemLink, count))
				else
					tooltip:AddLine(("%s%s"):format(tex, itemLink))
				end
				-- this only works for first 10 items:
				--tooltip:AddTexture(itemTexture)
			end
		end
	end
	if (money > 0 or hasItem) and (not COD or COD == 0) then
		tooltip:AddLine(L["|cffeda55fShift-Click|r to take the contents."])
	end
	if not wasReturned and canReply then
		tooltip:AddLine(L["|cffeda55fCtrl-Click|r to return it to sender."])
	end
	tooltip:Show()
end


function Postal_Express:OnTooltipSetItem(tooltip, ...)
	local recipient = SendMailNameEditBox:GetText()
	if Postal.db.profile.Express.AutoSend and recipient ~= "" and SendMailFrame:IsVisible() and not CursorHasItem() then
		tooltip:AddLine(string.format(L["|cffeda55fAlt-Click|r to send this item to %s."], recipient))
	end
	if Postal.db.profile.Express.BulkSend and SendMailFrame:IsVisible() and not CursorHasItem() then
		tooltip:AddLine(L["|cffeda55fControl-Click|r to attach similar items."])
	end
end

function Postal_Express:ContainerFrameItemButtonOnModifiedClick(bag, slot, button)
	-- Sur retail, le hook de HandleModifiedItemClick ne peut pas etre retire :
	-- l'option est donc verifiee a chaque clic (effet immediat, sans /reload).
	if not Postal.db.profile.Express.EnableAltClick then return end
	-- Modificateur SEUL : Ctrl+Alt+clic ou Maj+Alt+clic appartiennent a
	-- d'autres addons (ex. Bag Lock) et ne doivent jamais envoyer l'objet.
	local alt, ctrl, shift = IsAltKeyDown(), IsControlKeyDown(), IsShiftKeyDown()
	local altOnly = alt and not ctrl and not shift
	local ctrlOnly = ctrl and not alt and not shift
	if button == "LeftButton" and altOnly and SendMailFrame:IsVisible() and not CursorHasItem() then
		local texture, count
		if Postal.WOWBCClassic then
			texture = select(1, GetContainerItemInfo(bag, slot))
			count = select(2, GetContainerItemInfo(bag, slot))
		else
			if C_Container and C_Container.GetContainerItemInfo(bag, slot) then
				local itemInfo = C_Container.GetContainerItemInfo(bag, slot)
				texture = itemInfo.iconFileID
				count = itemInfo.stackCount
			else
				texture = 0
				count = 0
			end
		end
		if Postal.WOWBCClassic then
			PickupContainerItem(bag, slot)
		else
			C_Container.PickupContainerItem(bag, slot)
		end
		ClickSendMailItemButton()
		if Postal.db.profile.Express.AutoSend then
			for i = 1, ATTACHMENTS_MAX_SEND do
				-- get info about the attachment
				local itemName, itemID, itemTexture, stackCount, quality = GetSendMailItem(i)
				if SendMailNameEditBox:GetText() ~= "" and texture == itemTexture and count == stackCount then
					-- Le sujet est obligatoire : on le remplit avant d'envoyer.
					Postal:UpdateSendSubject()
					SendMailFrame_SendMail()
					break
				end
			end
		end
	elseif button == "LeftButton" and ctrlOnly and SendMailFrame:IsVisible() and not CursorHasItem() then
		local itemid
		if Postal.WOWBCClassic then
			itemid = GetContainerItemID(bag, slot)
		else
			itemid = C_Container.GetContainerItemID(bag, slot)
		end
		if not itemid then return end
		local itemlocked
		if Postal.WOWBCClassic then
			itemlocked = select(3, GetContainerItemInfo(bag,slot))
		else
			if C_Container and C_Container.GetContainerItemInfo(bag,slot) then
				local itemInfo = C_Container.GetContainerItemInfo(bag,slot)
				itemlocked = itemInfo.isLocked
			else
				itemlocked = false
			end
		end
		local itemq, _,_, itemc, itemsc, _, itemes = select(3,C_Item.GetItemInfo(itemid))
		itemes = itemes and #itemes > 0
		if Postal.db.profile.Express.BulkSend and itemq and itemc then
			local itemsinmail = 0
			for iloop = 1, ATTACHMENTS_MAX_SEND do
				if HasSendMailItem(iloop) then itemsinmail = itemsinmail + 1 end
			end
			-- itemc = itemq.."."..itemc
			itemsc = itemc.."."..(itemsc or "")
			local added = (itemlocked and 0) or -1
			for pass = 0,4 do
				local bmax = NUM_BAG_FRAMES
				if Postal.WOWRetail then
					bmax = bmax + (NUM_REAGENTBAG_FRAMES or 0)
				end
				for b = 0,bmax do
					local numberOfSlots
					if Postal.WOWBCClassic then
						numberOfSlots = GetContainerNumSlots(b)
					else
						numberOfSlots = C_Container.GetContainerNumSlots(b)
					end
					for s = 1, numberOfSlots do
						local tid
						if Postal.WOWBCClassic then
							tid = GetContainerItemID(b, s)
						else
							tid = C_Container.GetContainerItemID(b, s)
						end
						local itemlocked2
						if Postal.WOWBCClassic then
							itemlocked2 = select(3, GetContainerItemInfo(b,s))
						else
							if C_Container and C_Container.GetContainerItemInfo(b,s) then
								local itemInfo = C_Container.GetContainerItemInfo(b,s)
								itemlocked2 = itemInfo.isLocked
							else
								itemlocked2 = false
							end
						end
						if not tid or itemlocked2 or Postal_Express_IsSoulbound(b, s) then
							-- item locked, already attached, soulbound
						else
							local tq, _,_, tc, tsc, _, tes = select(3,C_Item.GetItemInfo(tid))
							-- tc = (tq or "").."."..(tc or "")
							tsc = (tc or "").."."..(tsc or "")
							tes = tes and #tes > 0
							if (pass == 0 and itemq == 0 and tq == 0) -- vendor trash
							or (pass == 0 and itemq == 2 and tq == 2 and itemes and tes) -- green boe gear
							or (pass == 1 and tid == itemid) -- identical items
							or (pass == 2 and tsc == itemsc) -- same subtype
							or (pass == 3 and tc == itemc)   -- same type
							or (pass == 4 and tq == itemq)   -- same quality
							then
								ClearCursor()
								if Postal.WOWBCClassic then
									PickupContainerItem(b, s)
								else
									C_Container.PickupContainerItem(b, s)
								end
								ClickSendMailItemButton()
								local itemlocked3
								if Postal.WOWBCClassic then
									itemlocked3 = select(3, GetContainerItemInfo(b,s))
								else
									if C_Container and C_Container.GetContainerItemInfo(b,s) then
										local itemInfo = C_Container.GetContainerItemInfo(b,s)
										itemlocked3 = itemInfo.isLocked
									else
										itemlocked3 = false
									end
								end
								if itemlocked3 then -- now locked => added
									added = added + 1
									itemsinmail = itemsinmail + 1
									if itemsinmail >= ATTACHMENTS_MAX_SEND then
										ClearCursor()
										return
									end
								else -- failed
									ClearCursor()
								end
							end
						end
					end
				end
				if added >= 1 then break end
			end
			ClearCursor()
		end
	else
		return
	end
end

function Postal_Express:ContainerFrameItemButton_OnModifiedClick(this, button, ...)
	local bag, slot = this:GetParent():GetID(), this:GetID()
	Postal_Express:ContainerFrameItemButtonOnModifiedClick(bag, slot, button)	
	return self.hooks["ContainerFrameItemButton_OnModifiedClick"](this, button, ...)
end

function Postal_Express.HandleModifiedItemClick(itemLink, itemLocation)
	if itemLocation ~= nil then -- item location is only not nil for bag item clicks
		local button = GetMouseButtonClicked()
		local bag, slot = itemLocation.bagID, itemLocation.slotIndex
		Postal_Express:ContainerFrameItemButtonOnModifiedClick(bag, slot, button)
	end
end

function Postal_Express.SetEnableAltClick(dropdownbutton, arg1, arg2, checked)
	local self = Postal_Express
	Postal.db.profile.Express.EnableAltClick = checked
	if checked then
		if MailFrame:IsVisible() and not self:IsHooked(GameTooltip, "OnTooltipSetItem") then
			self:HookScript(GameTooltip, "OnTooltipSetItem")
			if Postal.WOWClassic or Postal.WOWBCClassic or Postal.WOWWotLKClassic or Postal.WOWCataClassic or Postal.WOWMists then
				self:RawHook("ContainerFrameItemButton_OnModifiedClick", true)
			end
		end
	else
		if self:IsHooked(GameTooltip, "OnTooltipSetItem") then
			self:Unhook(GameTooltip, "OnTooltipSetItem")
			if Postal.WOWClassic or Postal.WOWBCClassic or Postal.WOWWotLKClassic or Postal.WOWCataClassic or Postal.WOWMists then
				self:Unhook("ContainerFrameItemButton_OnModifiedClick")
			end	
		end
	end
	-- A hack to get the next button to disable/enable
	local i, j = string.match(dropdownbutton:GetName(), "PostyDDList(%d+)Button(%d+)")
	j = tonumber(j) + 1
	if checked then
		_G["PostyDDList"..i.."Button"..j]:Enable()
		_G["PostyDDList"..i.."Button"..j.."InvisibleButton"]:Hide()
	else
		_G["PostyDDList"..i.."Button"..j]:Disable()
		_G["PostyDDList"..i.."Button"..j.."InvisibleButton"]:Show()
	end
end

function Postal_Express.SetAutoSend(dropdownbutton, arg1, arg2, checked)
	Postal.db.profile.Express.AutoSend = checked
end

function Postal_Express.SetBulkSend(dropdownbutton, arg1, arg2, checked)
	Postal.db.profile.Express.BulkSend = checked
end

function Postal_Express.ModuleMenu(self, level)
	if not level then return end
	local info = self.info
	wipe(info)
	info.isNotRadio = 1
	if level == 1 + self.levelAdjust then
		local db = Postal.db.profile.Express
		info.keepShownOnClick = 1

		info.text = L["Enable Alt-Click to send mail"]
		info.func = Postal_Express.SetEnableAltClick
		info.checked = db.EnableAltClick
		PostyDDM_AddButton(info, level)

		info.text = L["Auto-Send on Alt-Click"]
		info.func = Postal_Express.SetAutoSend
		info.checked = db.AutoSend
		info.disabled = not Postal.db.profile.Express.EnableAltClick
		PostyDDM_AddButton(info, level)

		info.text = L["Auto-Attach similar items on Control-Click"]
		info.func = Postal_Express.SetBulkSend
		info.checked = db.BulkSend
		info.disabled = nil
		PostyDDM_AddButton(info, level)

		info.text = L["Add multiple item mail tooltips"]
		info.func = Postal.SaveOption
		info.checked = db.MultiItemTooltip
		info.arg1 = "Express"
		info.arg2 = "MultiItemTooltip"
		info.disabled = nil
		PostyDDM_AddButton(info, level)
	end
end

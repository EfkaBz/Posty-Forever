-- Posty (Forever) : alerte de nouvelle version.
-- Les addons n'ont pas acces a Internet (CurseForge) : on compare la version
-- avec celle des autres joueurs qui ont Posty. "V:<version>" part a la guilde
-- a la connexion et au groupe / raid quand il change. Une version plus recente
-- entendue affiche une ligne dans le chat, puis un rappel a chaque connexion
-- jusqu'a la mise a jour. Un joueur en retard recoit notre version en
-- chuchotement d'addon (une fois).
local Postal = LibStub("AceAddon-3.0"):GetAddon("Posty_Forever")
local L = LibStub("AceLocale-3.0"):GetLocale("Posty_Forever")

local PREFIX = "PostyFEV"
local getMeta = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
local VERSION = getMeta("Posty_Forever", "Version") or "?"
local CHAT_PREFIX = "|cff33ff99Posty|r: "

local function numbers(v)
	local t = {}
	for n in tostring(v or ""):gmatch("%d+") do t[#t + 1] = tonumber(n) end
	return t
end

-- true si la version a est plus recente que b
function Postal.IsNewerVersion(a, b)
	local x, y = numbers(a), numbers(b)
	if #x == 0 or #y == 0 then return false end
	for i = 1, math.max(#x, #y) do
		local p, q = x[i] or 0, y[i] or 0
		if p ~= q then return p > q end
	end
	return false
end

local function enabled()
	return Postal.db and not Postal.db.global.NoVersionCheck
end

local warned = false
local function warn(v)
	if warned then return end
	warned = true
	print(CHAT_PREFIX .. L["A new version of Posty is available on CurseForge (v%s, you have v%s)."]:format(v, VERSION))
end

local lastSent, replied = {}, {}
local function sendVersion(channel, target)
	if not (enabled() and C_ChatInfo and C_ChatInfo.SendAddonMessage) then return end
	local key, now = channel .. (target or ""), GetTime()
	if lastSent[key] and now - lastSent[key] < 10 then return end
	lastSent[key] = now
	pcall(C_ChatInfo.SendAddonMessage, PREFIX, "V:" .. VERSION, channel, target)
end

local function broadcast()
	if IsInGuild() then sendVersion("GUILD") end
	if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then sendVersion("INSTANCE_CHAT")
	elseif IsInRaid() then sendVersion("RAID")
	elseif IsInGroup() then sendVersion("PARTY") end
end

local function onPeerVersion(v, sender)
	if not enabled() or not v or v == "" or v == "?" then return end
	local g = Postal.db.global
	if Postal.IsNewerVersion(v, VERSION) then
		if not g.NewestVersion or Postal.IsNewerVersion(v, g.NewestVersion) then
			g.NewestVersion = v
		end
		warn(v)
	elseif sender and Postal.IsNewerVersion(VERSION, v) and not replied[sender] then
		replied[sender] = true
		C_Timer.After(1 + math.random() * 4, function() sendVersion("WHISPER", sender) end)
	end
end

-- /posty version [on|off]
function Postal:VersionCommand(arg)
	if arg == "on" or arg == "off" then
		self.db.global.NoVersionCheck = (arg == "off") or nil
		if arg == "on" then broadcast() end
	end
	print(CHAT_PREFIX .. L["Version %s - new version alert: %s"]:format(VERSION,
		enabled() and L["|cff00ff00on|r"] or L["|cffff5555off|r"]))
end

local function init()
	-- Mis a jour depuis la derniere alerte : on l'oublie ; sinon, rappel.
	local g = Postal.db.global
	local newest = g.NewestVersion
	if newest and not Postal.IsNewerVersion(newest, VERSION) then
		g.NewestVersion = nil
	elseif newest and enabled() then
		C_Timer.After(8, function() warn(newest) end)
	end

	if not (C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix) then return end
	C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
	local me = strlower(Postal:PlayerName() or "")
	local f = CreateFrame("Frame")
	f:RegisterEvent("CHAT_MSG_ADDON")
	f:RegisterEvent("GROUP_ROSTER_UPDATE")
	f:SetScript("OnEvent", function(_, event, prefix, msg, _, sender)
		if event == "GROUP_ROSTER_UPDATE" then
			C_Timer.After(2, broadcast)
		elseif prefix == PREFIX and type(msg) == "string" then
			local v = msg:match("^V:(.+)$")
			if v and sender and strlower((sender:gsub("%-[^%-]*$", ""))) ~= me then
				onPeerVersion(v, sender)
			end
		end
	end)
	C_Timer.After(10, broadcast) -- la liste de guilde n'est pas prete a la connexion
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self)
	self:UnregisterAllEvents()
	if Postal.db then init() end
end)

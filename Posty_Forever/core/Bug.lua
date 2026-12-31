-- Posty (Forever): "Bug" button. The game can't open links, so the Discord invite is shown
-- selected, ready for Ctrl+C.
local Postal = LibStub("AceAddon-3.0"):GetAddon("Posty_Forever")

local DISCORD = "https://discord.gg/SdFjskmcKp"

local TEXTS = {
  enUS = { bug = "Bug", report = "Report a bug", copy = "Copy the link of the Discord server",
    hint = "Report a bug on Discord: press Ctrl+C to copy the link." },
  frFR = { bug = "Bug", report = "Signaler un bug", copy = "Copier le lien du serveur Discord",
    hint = "Signalez un bug sur Discord : Ctrl+C pour copier le lien." },
  deDE = { bug = "Bug", report = "Fehler melden", copy = "Link zum Discord-Server kopieren",
    hint = "Fehler auf Discord melden: Strg+C kopiert den Link." },
  esES = { bug = "Bug", report = "Informar de un error", copy = "Copiar el enlace del servidor de Discord",
    hint = "Informa de un error en Discord: pulsa Ctrl+C para copiar el enlace." },
  itIT = { bug = "Bug", report = "Segnala un bug", copy = "Copia il link del server Discord",
    hint = "Segnala un bug su Discord: premi Ctrl+C per copiare il link." },
  ptBR = { bug = "Bug", report = "Relatar um bug", copy = "Copiar o link do servidor do Discord",
    hint = "Relate um bug no Discord: pressione Ctrl+C para copiar o link." },
  ruRU = { bug = "Баг", report = "Сообщить об ошибке", copy = "Скопировать ссылку на сервер Discord",
    hint = "Сообщите об ошибке в Discord: нажмите Ctrl+C, чтобы скопировать ссылку." },
  koKR = { bug = "버그", report = "버그 신고", copy = "Discord 서버 링크 복사",
    hint = "Discord에서 버그를 신고하세요: Ctrl+C로 링크를 복사합니다." },
  zhCN = { bug = "报错", report = "报告错误", copy = "复制 Discord 服务器链接",
    hint = "在 Discord 上报告错误：按 Ctrl+C 复制链接。" },
  zhTW = { bug = "回報", report = "回報錯誤", copy = "複製 Discord 伺服器連結",
    hint = "在 Discord 上回報錯誤：按 Ctrl+C 複製連結。" },
}
local ALIASES = { enGB = "enUS", esMX = "esES", ptPT = "ptBR" }

-- the addon's language; for a text drawn in the game's own fonts (popup, tooltip), the client's
-- when the chosen one needs an alphabet those fonts may not have
local OWN_ALPHABET = { ruRU = true, koKR = true, zhCN = true, zhTW = true }
local function text(key, gameFont)
  local lang = Postal.db and Postal.db.global.Language or GetLocale()
  lang = ALIASES[lang] or lang
  local client = ALIASES[GetLocale()] or GetLocale()
  if gameFont and OWN_ALPHABET[lang] and lang ~= client then lang = client end
  return (TEXTS[lang] or TEXTS.enUS)[key]
end

-- typing can't change the link
local function keepLink(box)
  if box:GetText() ~= DISCORD then
    box:SetText(DISCORD)
    box:HighlightText()
  end
end

StaticPopupDialogs.POSTYFOREVER_BUG = {
  text = "", button1 = CLOSE,
  hasEditBox = true, editBoxWidth = 260,
  OnShow = function(self)
    local box = self.editBox or self.EditBox or (self.GetEditBox and self:GetEditBox())
    box:SetText(DISCORD)
    box:HighlightText()
    box:SetFocus()
  end,
  EditBoxOnTextChanged = keepLink,
  EditBoxOnEnterPressed = function(self) self:GetParent():Hide() end,
  EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
  timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

function Postal.ReportBug()
  StaticPopupDialogs.POSTYFOREVER_BUG.text = text("hint", true)
  StaticPopup_Show("POSTYFOREVER_BUG")
end

-- small button of the title row
function Postal.BugButton(parent)
  local b = (function()
    local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    btn:SetSize(56, 22)
    btn:SetText(text("bug", true))
    btn:SetScript("OnClick", function() Postal.ReportBug() end)
    return btn
  end)()
  b:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine(text("report", true), 1, 1, 1)
    GameTooltip:AddLine(text("copy", true), 1, 0.82, 0)
    GameTooltip:Show()
  end)
  b:HookScript("OnLeave", function() GameTooltip:Hide() end)
  return b
end

function Postal.BugText(key) return text(key, true) end

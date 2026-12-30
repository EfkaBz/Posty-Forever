-- Posty (Forever) : textes de l'historique, du panneau d'envoi et des commandes.
-- Ajoutes a AceLocale (langue du client) et a PostyForever_Translations (langue
-- forcee depuis le menu de Posty).
local AL3 = LibStub("AceLocale-3.0")

local DESC2 = [[|cFFFFCC00*|r Open it with /posty history, from the Posty menu or from the game's addon menu.
|cFFFFCC00*|r Click a mail to put its recipient in the To: field, right-click to remove it.
|cFFFFCC00*|r Shift-click an item to link it in chat.]]
local HINT = "All settings are in the menu button at the top right of the mail window. Commands: /posty, /posty history, /posty version [on|off]."
local TIP = "Click: sent mail history. Right-click: Posty menu at a mailbox, or the help."
local USAGE = "Usage: /posty [help | history | version [on|off]]"

local T = {}

T.enUS = {
	["Note for %s:"] = true,
	["Add or Edit Note"] = true,
	["|cffeda55fShift-Click|r to write a note."] = true,
	["Minimalist"] = true,
	["Shows only the buttons next to the mail window, without the panel."] = true,
	["Items"] = true,
	["Recipients"] = true,
	["History"] = "Sent Mail History",
	["Keeps a history of the mail you send: date, recipient, subject, items and gold."] = true,
	[DESC2] = true,
	["Sent mail history"] = true,
	["Search (name, subject, item)"] = true,
	["Clear history"] = true,
	["Clear the whole sent mail history?"] = true,
	["%d mails"] = true,
	["%d of %d mails"] = true,
	["No mail sent yet."] = true,
	["No mail matches your search."] = true,
	["COD"] = true,
	["Click: use as recipient (send tab open)."] = true,
	["Right-click: remove from the history."] = true,
	["Open the Send Mail tab of a mailbox to use this recipient."] = true,
	["DATE_FORMAT"] = "%m/%d/%Y %H:%M",
	["from %s"] = true,
	["Recording is off: enable History in the Posty menu."] = "Recording is off: enable Sent Mail History in the Posty menu.",
	["Click: recipient  -  Right-click: remove  -  Shift-click an item: link"] = true,
	["Mails kept"] = true,
	[HINT] = true,
	[TIP] = true,
	[USAGE] = true,
}

T.frFR = {
	["Note for %s:"] = "Note pour %s :",
	["Add or Edit Note"] = "Ajouter ou modifier une note",
	["|cffeda55fShift-Click|r to write a note."] = "|cffeda55fMaj-clic|r pour écrire une note.",
	["Minimalist"] = "Minimaliste",
	["Shows only the buttons next to the mail window, without the panel."] = "N'affiche que les boutons à côté du courrier, sans le panneau.",
	["Items"] = "Objets",
	["Recipients"] = "Destinataires",
	["History"] = "Historique des envois",
	["Keeps a history of the mail you send: date, recipient, subject, items and gold."] = "Garde un historique des courriers envoyés : date, destinataire, objet, pièces jointes et or.",
	[DESC2] = [[|cFFFFCC00*|r Ouvrez-le avec /posty history, depuis le menu de Posty ou depuis le menu des addons du jeu.
|cFFFFCC00*|r Cliquez sur un courrier pour mettre son destinataire dans le champ À :, clic droit pour le retirer.
|cFFFFCC00*|r Maj-clic sur un objet pour le lier dans le chat.]],
	["Sent mail history"] = "Historique des envois",
	["Search (name, subject, item)"] = "Rechercher (nom, objet, pièce jointe)",
	["Clear history"] = "Vider l'historique",
	["Clear the whole sent mail history?"] = "Vider tout l'historique des envois ?",
	["%d mails"] = "%d courriers",
	["%d of %d mails"] = "%d sur %d courriers",
	["No mail sent yet."] = "Aucun courrier envoyé pour l'instant.",
	["No mail matches your search."] = "Aucun courrier ne correspond à la recherche.",
	["COD"] = "C. R.",
	["Click: use as recipient (send tab open)."] = "Clic : en faire le destinataire (onglet Envoyer ouvert).",
	["Right-click: remove from the history."] = "Clic droit : retirer de l'historique.",
	["Open the Send Mail tab of a mailbox to use this recipient."] = "Ouvrez l'onglet Envoyer d'une boîte aux lettres pour utiliser ce destinataire.",
	["DATE_FORMAT"] = "%d/%m/%Y %H:%M",
	["from %s"] = "par %s",
	["Recording is off: enable History in the Posty menu."] = "Enregistrement arrêté : activez Historique des envois dans le menu de Posty.",
	["Click: recipient  -  Right-click: remove  -  Shift-click an item: link"] = "Clic : destinataire  -  Clic droit : retirer  -  Maj-clic sur un objet : lien",
	["Mails kept"] = "Courriers conservés",
	[HINT] = "Tous les réglages sont dans le bouton de menu en haut à droite de la fenêtre du courrier. Commandes : /posty, /posty history, /posty version [on|off].",
	[TIP] = "Clic : historique des envois. Clic droit : menu de Posty à une boîte aux lettres, ou l'aide.",
	[USAGE] = "Utilisation : /posty [help | history | version [on|off]]",
}

T.deDE = {
	["Note for %s:"] = "Notiz für %s:",
	["Add or Edit Note"] = "Notiz hinzufügen oder bearbeiten",
	["|cffeda55fShift-Click|r to write a note."] = "|cffeda55fUmschalt-Klick|r, um eine Notiz zu schreiben.",
	["Minimalist"] = "Minimalistisch",
	["Shows only the buttons next to the mail window, without the panel."] = "Zeigt nur die Schaltflächen neben dem Postfenster, ohne das Fenster.",
	["Items"] = "Gegenstände",
	["Recipients"] = "Empfänger",
	["History"] = "Versandverlauf",
	["Keeps a history of the mail you send: date, recipient, subject, items and gold."] = "Speichert einen Verlauf deiner versendeten Post: Datum, Empfänger, Betreff, Gegenstände und Gold.",
	[DESC2] = [[|cFFFFCC00*|r Öffnen mit /posty history, über das Posty-Menü oder das Addon-Menü des Spiels.
|cFFFFCC00*|r Klicke auf einen Brief, um seinen Empfänger ins An:-Feld zu setzen, Rechtsklick zum Entfernen.
|cFFFFCC00*|r Umschalt-Klick auf einen Gegenstand verlinkt ihn im Chat.]],
	["Sent mail history"] = "Versandverlauf",
	["Search (name, subject, item)"] = "Suchen (Name, Betreff, Gegenstand)",
	["Clear history"] = "Verlauf leeren",
	["Clear the whole sent mail history?"] = "Den gesamten Versandverlauf leeren?",
	["%d mails"] = "%d Briefe",
	["%d of %d mails"] = "%d von %d Briefen",
	["No mail sent yet."] = "Noch keine Post versendet.",
	["No mail matches your search."] = "Kein Brief entspricht der Suche.",
	["COD"] = "Nachnahme",
	["Click: use as recipient (send tab open)."] = "Klick: als Empfänger verwenden (Reiter Senden offen).",
	["Right-click: remove from the history."] = "Rechtsklick: aus dem Verlauf entfernen.",
	["Open the Send Mail tab of a mailbox to use this recipient."] = "Öffne den Reiter Senden eines Briefkastens, um diesen Empfänger zu verwenden.",
	["DATE_FORMAT"] = "%d.%m.%Y %H:%M",
	["from %s"] = "von %s",
	["Recording is off: enable History in the Posty menu."] = "Aufzeichnung aus: aktiviere Versandverlauf im Posty-Menü.",
	["Click: recipient  -  Right-click: remove  -  Shift-click an item: link"] = "Klick: Empfänger  -  Rechtsklick: entfernen  -  Umschalt-Klick auf Gegenstand: Link",
	["Mails kept"] = "Gespeicherte Briefe",
	[HINT] = "Alle Einstellungen findest du über die Menüschaltfläche oben rechts im Postfenster. Befehle: /posty, /posty history, /posty version [on|off].",
	[TIP] = "Klick: Versandverlauf. Rechtsklick: Posty-Menü am Briefkasten, sonst die Hilfe.",
	[USAGE] = "Verwendung: /posty [help | history | version [on|off]]",
}

T.esES = {
	["Note for %s:"] = "Nota para %s:",
	["Add or Edit Note"] = "Añadir o editar nota",
	["|cffeda55fShift-Click|r to write a note."] = "|cffeda55fMayús-clic|r para escribir una nota.",
	["Minimalist"] = "Minimalista",
	["Shows only the buttons next to the mail window, without the panel."] = "Muestra solo los botones junto a la ventana del correo, sin el panel.",
	["Items"] = "Objetos",
	["Recipients"] = "Destinatarios",
	["History"] = "Historial de envíos",
	["Keeps a history of the mail you send: date, recipient, subject, items and gold."] = "Guarda un historial del correo que envías: fecha, destinatario, asunto, objetos y oro.",
	[DESC2] = [[|cFFFFCC00*|r Ábrelo con /posty history, desde el menú de Posty o desde el menú de addons del juego.
|cFFFFCC00*|r Haz clic en un correo para poner su destinatario en el campo Para:, clic derecho para quitarlo.
|cFFFFCC00*|r Mayús-clic en un objeto para enlazarlo en el chat.]],
	["Sent mail history"] = "Historial de envíos",
	["Search (name, subject, item)"] = "Buscar (nombre, asunto, objeto)",
	["Clear history"] = "Vaciar historial",
	["Clear the whole sent mail history?"] = "¿Vaciar todo el historial de envíos?",
	["%d mails"] = "%d correos",
	["%d of %d mails"] = "%d de %d correos",
	["No mail sent yet."] = "Aún no has enviado correo.",
	["No mail matches your search."] = "Ningún correo coincide con la búsqueda.",
	["COD"] = "C. R.",
	["Click: use as recipient (send tab open)."] = "Clic: usar como destinatario (pestaña Enviar abierta).",
	["Right-click: remove from the history."] = "Clic derecho: quitar del historial.",
	["Open the Send Mail tab of a mailbox to use this recipient."] = "Abre la pestaña Enviar de un buzón para usar este destinatario.",
	["DATE_FORMAT"] = "%d/%m/%Y %H:%M",
	["from %s"] = "de %s",
	["Recording is off: enable History in the Posty menu."] = "Registro desactivado: activa Historial de envíos en el menú de Posty.",
	["Click: recipient  -  Right-click: remove  -  Shift-click an item: link"] = "Clic: destinatario  -  Clic derecho: quitar  -  Mayús-clic en objeto: enlace",
	["Mails kept"] = "Correos guardados",
	[HINT] = "Todos los ajustes están en el botón de menú arriba a la derecha de la ventana de correo. Comandos: /posty, /posty history, /posty version [on|off].",
	[TIP] = "Clic: historial de envíos. Clic derecho: menú de Posty en un buzón, o la ayuda.",
	[USAGE] = "Uso: /posty [help | history | version [on|off]]",
}

T.itIT = {
	["Note for %s:"] = "Nota per %s:",
	["Add or Edit Note"] = "Aggiungi o modifica nota",
	["|cffeda55fShift-Click|r to write a note."] = "|cffeda55fMaiusc-clic|r per scrivere una nota.",
	["Minimalist"] = "Minimalista",
	["Shows only the buttons next to the mail window, without the panel."] = "Mostra solo i pulsanti accanto alla finestra della posta, senza il pannello.",
	["Items"] = "Oggetti",
	["Recipients"] = "Destinatari",
	["History"] = "Cronologia invii",
	["Keeps a history of the mail you send: date, recipient, subject, items and gold."] = "Conserva una cronologia della posta inviata: data, destinatario, oggetto, allegati e oro.",
	[DESC2] = [[|cFFFFCC00*|r Aprila con /posty history, dal menu di Posty o dal menu degli addon del gioco.
|cFFFFCC00*|r Clicca su una lettera per mettere il destinatario nel campo A:, clic destro per rimuoverla.
|cFFFFCC00*|r Maiusc-clic su un oggetto per collegarlo in chat.]],
	["Sent mail history"] = "Cronologia invii",
	["Search (name, subject, item)"] = "Cerca (nome, oggetto, allegato)",
	["Clear history"] = "Svuota cronologia",
	["Clear the whole sent mail history?"] = "Svuotare tutta la cronologia degli invii?",
	["%d mails"] = "%d lettere",
	["%d of %d mails"] = "%d di %d lettere",
	["No mail sent yet."] = "Nessuna lettera inviata finora.",
	["No mail matches your search."] = "Nessuna lettera corrisponde alla ricerca.",
	["COD"] = "Contrassegno",
	["Click: use as recipient (send tab open)."] = "Clic: usa come destinatario (scheda Invia aperta).",
	["Right-click: remove from the history."] = "Clic destro: rimuovi dalla cronologia.",
	["Open the Send Mail tab of a mailbox to use this recipient."] = "Apri la scheda Invia di una cassetta postale per usare questo destinatario.",
	["DATE_FORMAT"] = "%d/%m/%Y %H:%M",
	["from %s"] = "da %s",
	["Recording is off: enable History in the Posty menu."] = "Registrazione disattivata: attiva Cronologia invii nel menu di Posty.",
	["Click: recipient  -  Right-click: remove  -  Shift-click an item: link"] = "Clic: destinatario  -  Clic destro: rimuovi  -  Maiusc-clic su oggetto: link",
	["Mails kept"] = "Lettere conservate",
	[HINT] = "Tutte le impostazioni sono nel pulsante del menu in alto a destra della finestra della posta. Comandi: /posty, /posty history, /posty version [on|off].",
	[TIP] = "Clic: cronologia invii. Clic destro: menu di Posty a una cassetta postale, o la guida.",
	[USAGE] = "Uso: /posty [help | history | version [on|off]]",
}

T.ptBR = {
	["Note for %s:"] = "Nota para %s:",
	["Add or Edit Note"] = "Adicionar ou editar nota",
	["|cffeda55fShift-Click|r to write a note."] = "|cffeda55fShift-clique|r para escrever uma nota.",
	["Minimalist"] = "Minimalista",
	["Shows only the buttons next to the mail window, without the panel."] = "Mostra apenas os botões ao lado da janela do correio, sem o painel.",
	["Items"] = "Itens",
	["Recipients"] = "Destinatários",
	["History"] = "Histórico de envios",
	["Keeps a history of the mail you send: date, recipient, subject, items and gold."] = "Mantém um histórico do correio enviado: data, destinatário, assunto, itens e ouro.",
	[DESC2] = [[|cFFFFCC00*|r Abra com /posty history, pelo menu do Posty ou pelo menu de addons do jogo.
|cFFFFCC00*|r Clique em uma carta para colocar o destinatário no campo Para:, clique direito para removê-la.
|cFFFFCC00*|r Shift-clique em um item para vinculá-lo no chat.]],
	["Sent mail history"] = "Histórico de envios",
	["Search (name, subject, item)"] = "Buscar (nome, assunto, item)",
	["Clear history"] = "Limpar histórico",
	["Clear the whole sent mail history?"] = "Limpar todo o histórico de envios?",
	["%d mails"] = "%d cartas",
	["%d of %d mails"] = "%d de %d cartas",
	["No mail sent yet."] = "Nenhuma carta enviada ainda.",
	["No mail matches your search."] = "Nenhuma carta corresponde à busca.",
	["COD"] = "C. E.",
	["Click: use as recipient (send tab open)."] = "Clique: usar como destinatário (aba Enviar aberta).",
	["Right-click: remove from the history."] = "Clique direito: remover do histórico.",
	["Open the Send Mail tab of a mailbox to use this recipient."] = "Abra a aba Enviar de uma caixa de correio para usar este destinatário.",
	["DATE_FORMAT"] = "%d/%m/%Y %H:%M",
	["from %s"] = "por %s",
	["Recording is off: enable History in the Posty menu."] = "Registro desativado: ative Histórico de envios no menu do Posty.",
	["Click: recipient  -  Right-click: remove  -  Shift-click an item: link"] = "Clique: destinatário  -  Clique direito: remover  -  Shift-clique em item: link",
	["Mails kept"] = "Cartas mantidas",
	[HINT] = "Todas as configurações estão no botão de menu no canto superior direito da janela de correio. Comandos: /posty, /posty history, /posty version [on|off].",
	[TIP] = "Clique: histórico de envios. Clique direito: menu do Posty em uma caixa de correio, ou a ajuda.",
	[USAGE] = "Uso: /posty [help | history | version [on|off]]",
}

T.ruRU = {
	["Note for %s:"] = "Заметка о персонаже %s:",
	["Add or Edit Note"] = "Добавить или изменить заметку",
	["|cffeda55fShift-Click|r to write a note."] = "|cffeda55fShift-щелчок|r, чтобы написать заметку.",
	["Minimalist"] = "Минимализм",
	["Shows only the buttons next to the mail window, without the panel."] = "Показывать только кнопки рядом с окном почты, без панели.",
	["Items"] = "Предметы",
	["Recipients"] = "Получатели",
	["History"] = "История отправки",
	["Keeps a history of the mail you send: date, recipient, subject, items and gold."] = "Хранит историю отправленной почты: дата, получатель, тема, предметы и золото.",
	[DESC2] = [[|cFFFFCC00*|r Открыть: /posty history, меню Posty или меню модификаций игры.
|cFFFFCC00*|r Щелкните письмо, чтобы вставить получателя в поле «Кому», правый щелчок — удалить.
|cFFFFCC00*|r Shift-щелчок по предмету — ссылка в чат.]],
	["Sent mail history"] = "История отправки",
	["Search (name, subject, item)"] = "Поиск (имя, тема, предмет)",
	["Clear history"] = "Очистить историю",
	["Clear the whole sent mail history?"] = "Очистить всю историю отправки?",
	["%d mails"] = "Писем: %d",
	["%d of %d mails"] = "Писем: %d из %d",
	["No mail sent yet."] = "Писем пока не отправлено.",
	["No mail matches your search."] = "Нет писем по запросу.",
	["COD"] = "Наложенный платеж",
	["Click: use as recipient (send tab open)."] = "Щелчок: сделать получателем (вкладка «Отправить» открыта).",
	["Right-click: remove from the history."] = "Правый щелчок: удалить из истории.",
	["Open the Send Mail tab of a mailbox to use this recipient."] = "Откройте вкладку «Отправить» почтового ящика, чтобы выбрать этого получателя.",
	["DATE_FORMAT"] = "%d.%m.%Y %H:%M",
	["from %s"] = "от %s",
	["Recording is off: enable History in the Posty menu."] = "Запись выключена: включите «История отправки» в меню Posty.",
	["Click: recipient  -  Right-click: remove  -  Shift-click an item: link"] = "Щелчок: получатель  -  Правый щелчок: удалить  -  Shift-щелчок по предмету: ссылка",
	["Mails kept"] = "Хранить писем",
	[HINT] = "Все настройки находятся в кнопке меню в правом верхнем углу окна почты. Команды: /posty, /posty history, /posty version [on|off].",
	[TIP] = "Щелчок: история отправки. Правый щелчок: меню Posty у почтового ящика или справка.",
	[USAGE] = "Использование: /posty [help | history | version [on|off]]",
}

T.koKR = {
	["Note for %s:"] = "%s 메모:",
	["Add or Edit Note"] = "메모 추가 또는 편집",
	["|cffeda55fShift-Click|r to write a note."] = "|cffeda55fShift-클릭|r: 메모 작성",
	["Minimalist"] = "간단히",
	["Shows only the buttons next to the mail window, without the panel."] = "패널 없이 우편 창 옆에 버튼만 표시합니다.",
	["Items"] = "아이템",
	["Recipients"] = "받는 사람",
	["History"] = "발송 기록",
	["Keeps a history of the mail you send: date, recipient, subject, items and gold."] = "보낸 우편의 기록을 저장합니다: 날짜, 받는 사람, 제목, 아이템, 골드.",
	[DESC2] = [[|cFFFFCC00*|r /posty history, Posty 메뉴 또는 게임의 애드온 메뉴에서 엽니다.
|cFFFFCC00*|r 우편을 클릭하면 받는 사람 칸에 넣고, 오른쪽 클릭하면 삭제합니다.
|cFFFFCC00*|r 아이템을 Shift-클릭하면 대화창에 링크합니다.]],
	["Sent mail history"] = "발송 기록",
	["Search (name, subject, item)"] = "검색 (이름, 제목, 아이템)",
	["Clear history"] = "기록 지우기",
	["Clear the whole sent mail history?"] = "발송 기록을 모두 지우시겠습니까?",
	["%d mails"] = "우편 %d통",
	["%d of %d mails"] = "우편 %d / %d통",
	["No mail sent yet."] = "아직 보낸 우편이 없습니다.",
	["No mail matches your search."] = "검색과 일치하는 우편이 없습니다.",
	["COD"] = "대금 청구",
	["Click: use as recipient (send tab open)."] = "클릭: 받는 사람으로 사용 (보내기 탭이 열려 있을 때).",
	["Right-click: remove from the history."] = "오른쪽 클릭: 기록에서 삭제.",
	["Open the Send Mail tab of a mailbox to use this recipient."] = "이 받는 사람을 사용하려면 우체통의 보내기 탭을 여세요.",
	["DATE_FORMAT"] = "%Y-%m-%d %H:%M",
	["from %s"] = "%s 발송",
	["Recording is off: enable History in the Posty menu."] = "기록 꺼짐: Posty 메뉴에서 발송 기록을 켜세요.",
	["Click: recipient  -  Right-click: remove  -  Shift-click an item: link"] = "클릭: 받는 사람  -  오른쪽 클릭: 삭제  -  아이템 Shift-클릭: 링크",
	["Mails kept"] = "보관할 우편 수",
	[HINT] = "모든 설정은 우편함 창 오른쪽 위의 메뉴 버튼에 있습니다. 명령어: /posty, /posty history, /posty version [on|off].",
	[TIP] = "클릭: 발송 기록. 오른쪽 클릭: 우체통에서 Posty 메뉴, 그 외에는 도움말.",
	[USAGE] = "사용법: /posty [help | history | version [on|off]]",
}

T.zhCN = {
	["Note for %s:"] = "%s 的备注：",
	["Add or Edit Note"] = "添加或编辑备注",
	["|cffeda55fShift-Click|r to write a note."] = "|cffeda55fShift-点击|r编写备注。",
	["Minimalist"] = "简洁",
	["Shows only the buttons next to the mail window, without the panel."] = "只在邮件窗口旁显示按钮，不显示面板。",
	["Items"] = "物品",
	["Recipients"] = "收件人",
	["History"] = "发件记录",
	["Keeps a history of the mail you send: date, recipient, subject, items and gold."] = "保存你发出的邮件记录：日期、收件人、主题、物品和金币。",
	[DESC2] = [[|cFFFFCC00*|r 通过 /posty history、Posty 菜单或游戏的插件菜单打开。
|cFFFFCC00*|r 点击邮件可将收件人填入“收件人”栏，右键点击可删除。
|cFFFFCC00*|r Shift-点击物品可在聊天中链接。]],
	["Sent mail history"] = "发件记录",
	["Search (name, subject, item)"] = "搜索（名字、主题、物品）",
	["Clear history"] = "清空记录",
	["Clear the whole sent mail history?"] = "清空全部发件记录？",
	["%d mails"] = "%d 封邮件",
	["%d of %d mails"] = "%d / %d 封邮件",
	["No mail sent yet."] = "尚未发送邮件。",
	["No mail matches your search."] = "没有符合搜索的邮件。",
	["COD"] = "付款取信",
	["Click: use as recipient (send tab open)."] = "点击：设为收件人（发送页已打开）。",
	["Right-click: remove from the history."] = "右键：从记录中删除。",
	["Open the Send Mail tab of a mailbox to use this recipient."] = "请打开邮箱的发送页以使用此收件人。",
	["DATE_FORMAT"] = "%Y-%m-%d %H:%M",
	["from %s"] = "由 %s 发送",
	["Recording is off: enable History in the Posty menu."] = "记录已关闭：请在 Posty 菜单中启用发件记录。",
	["Click: recipient  -  Right-click: remove  -  Shift-click an item: link"] = "点击：收件人  -  右键：删除  -  Shift-点击物品：链接",
	["Mails kept"] = "保留邮件数",
	[HINT] = "所有设置都在邮件窗口右上角的菜单按钮中。命令：/posty、/posty history、/posty version [on|off]。",
	[TIP] = "点击：发件记录。右键：在邮箱处打开 Posty 菜单，否则打开帮助。",
	[USAGE] = "用法：/posty [help | history | version [on|off]]",
}

T.zhTW = {
	["Note for %s:"] = "%s 的備註：",
	["Add or Edit Note"] = "新增或編輯備註",
	["|cffeda55fShift-Click|r to write a note."] = "|cffeda55fShift-點擊|r編寫備註。",
	["Minimalist"] = "簡潔",
	["Shows only the buttons next to the mail window, without the panel."] = "只在郵件視窗旁顯示按鈕，不顯示面板。",
	["Items"] = "物品",
	["Recipients"] = "收件人",
	["History"] = "寄件紀錄",
	["Keeps a history of the mail you send: date, recipient, subject, items and gold."] = "保存你寄出的郵件紀錄：日期、收件人、主旨、物品和金幣。",
	[DESC2] = [[|cFFFFCC00*|r 透過 /posty history、Posty 選單或遊戲的插件選單開啟。
|cFFFFCC00*|r 點擊郵件可將收件人填入「收件人」欄，右鍵點擊可刪除。
|cFFFFCC00*|r Shift-點擊物品可在聊天中連結。]],
	["Sent mail history"] = "寄件紀錄",
	["Search (name, subject, item)"] = "搜尋（名字、主旨、物品）",
	["Clear history"] = "清除紀錄",
	["Clear the whole sent mail history?"] = "清除全部寄件紀錄？",
	["%d mails"] = "%d 封郵件",
	["%d of %d mails"] = "%d / %d 封郵件",
	["No mail sent yet."] = "尚未寄出郵件。",
	["No mail matches your search."] = "沒有符合搜尋的郵件。",
	["COD"] = "貨到付款",
	["Click: use as recipient (send tab open)."] = "點擊：設為收件人（寄件頁已開啟）。",
	["Right-click: remove from the history."] = "右鍵：從紀錄中刪除。",
	["Open the Send Mail tab of a mailbox to use this recipient."] = "請開啟郵箱的寄件頁以使用此收件人。",
	["DATE_FORMAT"] = "%Y-%m-%d %H:%M",
	["from %s"] = "由 %s 寄出",
	["Recording is off: enable History in the Posty menu."] = "紀錄已關閉：請在 Posty 選單中啟用寄件紀錄。",
	["Click: recipient  -  Right-click: remove  -  Shift-click an item: link"] = "點擊：收件人  -  右鍵：刪除  -  Shift-點擊物品：連結",
	["Mails kept"] = "保留郵件數",
	[HINT] = "所有設定都在郵件視窗右上角的選單按鈕中。指令：/posty、/posty history、/posty version [on|off]。",
	[TIP] = "點擊：寄件紀錄。右鍵：在郵箱處開啟 Posty 選單，否則開啟說明。",
	[USAGE] = "用法：/posty [help | history | version [on|off]]",
}

local store = PostyForever_Translations or {}
local function add(locale, src, isDefault)
	local t = store[locale]
	if not t then t = {}; store[locale] = t end
	local real = AL3:NewLocale("Posty_Forever", locale, isDefault)
	for k, v in pairs(src) do
		v = (v == true) and k or v
		t[k] = v
		if real then real[k] = v end
	end
end

add("enUS", T.enUS, true)
for _, lang in ipairs({ "frFR", "deDE", "esES", "itIT", "ptBR", "ruRU", "koKR", "zhCN", "zhTW" }) do
	add(lang, T[lang])
end
-- esMX partage la table d'esES dans les traductions ; pour AceLocale il faut l'enregistrer a part.
local mx = AL3:NewLocale("Posty_Forever", "esMX")
if mx then for k, v in pairs(T.esES) do mx[k] = (v == true) and k or v end end

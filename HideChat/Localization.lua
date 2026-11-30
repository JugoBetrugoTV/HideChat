local _, ns = ...

---------------------------------------------------------------------------
-- Localization table  (English fallback via __index)
---------------------------------------------------------------------------
local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L

---------------------------------------------------------------------------
-- Languages
--
-- Every language is a block that fills L; the active one is chosen by
-- ns.ApplyLanguage(code) (the client language by default, or the language
-- picked in the settings). Text that is computed once at load time registers a
-- hook with ns.OnLocale so it is refreshed whenever the language changes.
---------------------------------------------------------------------------
ns.LocaleBlocks = {}
ns.LocaleAlias  = { esMX = "esES" }
ns.localeHooks  = {}

function ns.AddLocale(lang, fn)
    local list = ns.LocaleBlocks[lang]
    if not list then list = {}; ns.LocaleBlocks[lang] = list end
    list[#list + 1] = fn
end

function ns.RunLocaleHooks()
    for _, fn in ipairs(ns.localeHooks) do fn() end
end

-- Runs fn now and again after every language change.
function ns.OnLocale(fn)
    ns.localeHooks[#ns.localeHooks + 1] = fn
    fn()
end

function ns.ApplyLanguage(lang)
    lang = ns.LocaleAlias[lang] or lang
    for k in pairs(L) do L[k] = nil end
    for _, fn in ipairs(ns.LocaleBlocks[lang] or {}) do fn() end
    ns.activeLanguage = lang
    ns.RunLocaleHooks()
end

---------------------------------------------------------------------------
-- Simplified Chinese  (zhCN)  -  China mainland
---------------------------------------------------------------------------
ns.AddLocale("zhCN", function()
    L["Mouse-over fade duration"]   = "悬停淡入淡出时长"
    L["How long the mouse-over fade in and out takes."] = "鼠标悬停时淡入和淡出所需的时间。"

    -- Events / screenshot / import (1.8.0)
    L["Events"]                     = "事件"
    L["Auto-hide during cinematics"] = "过场动画时隐藏"
    L["Auto-hide during pet battles"] = "宠物对战时隐藏"
    L["Auto-hide in vehicles"]      = "乘坐载具时隐藏"
    L["Hide chat bubbles while hidden"] = "同时隐藏聊天气泡"
    L["Screenshot without chat"]    = "无聊天截图"
    L["HideChat - Name for the imported profile:"] = "HideChat - 导入配置文件的名称："
    L["Unknown command - use /hc config for the settings."] = "未知命令 - 请使用 /hc config 打开设置。"
    L["Only works when an addon takes the shot. For the screenshot key, bind Screenshot without chat."] = "仅当由插件截图时生效。截图按键请绑定“无聊天截图”。"

    -- Settings panel (1.6.x / 1.7.0)
    L["About"]                      = "关于"
    L["Minimap"]                    = "小地图"
    L["Accessibility"]              = "辅助功能"
    L["Instances"]                  = "副本"
    L["Inactivity"]                 = "闲置"
    L["Whispers"]                   = "密语"
    L["Behaviour"]                  = "行为"
    L["Share"]                      = "分享"
    L["Specialization"]             = "专精"
    L["Commands"]                   = "命令"
    L["Fade"]                       = "淡入淡出"
    L["Opacity"]                    = "不透明度"
    L["Mouse-over"]                 = "鼠标悬停"
    L["Accent color"]               = "主题色"
    L["or"]                         = "或"
    L["Open Settings"]              = "打开设置"
    L["Mouse-over opacity"]         = "悬停不透明度"
    L["Peek opacity"]               = "窥视不透明度"
    L["Opens the HideChat settings window."] = "打开 HideChat 设置窗口。"
    L["0% fully hides the chat, higher values keep it faintly visible."] = "0% 完全隐藏聊天，数值越高越隐约可见。"
    L["Hide the chat after this many seconds without activity."] = "在无活动达到该秒数后隐藏聊天。"
    L["Whispers appear as on-screen text while the chat is hidden."] = "聊天隐藏时，密语以屏幕文字显示。"
    L["Temporarily hides the chat while a screenshot is taken."] = "截图时临时隐藏聊天。"
    L["Pressing Enter reveals the chat so you can type."] = "按下回车键显示聊天以便输入。"
    L["Restores the hidden/visible state each time you enter a zone."] = "每次进入区域时恢复隐藏/显示状态。"
    L["How visible the chat becomes when revealed by the mouse."] = "鼠标悬停显示聊天时的可见程度。"
    L["How visible the chat becomes while the peek key is held."] = "按住窥视键时聊天的可见程度。"

    -- Keybindings
    L["Toggle Chat Visibility"]     = "切换聊天可见性"
    L["Hold to Peek"]               = "按住窥视"

    -- Config panel title / status
    L["Settings"]                   = "设置"
    L["Hidden"]                     = "已隐藏"
    L["Visible"]                    = "可见"

    -- Config sections
    L["General"]                    = "常规"
    L["Combat"]                     = "战斗"
    L["Automation"]                 = "自动化"
    L["Appearance"]                 = "外观"
    L["Chat"]                       = "聊天"
    L["Zone Memory"]                = "区域记忆"
    L["Compatibility"]              = "兼容性"
    L["Profiles"]                   = "配置文件"

    -- General
    L["Show toggle button"]         = "显示切换按钮"
    L["Lock button position"]       = "锁定按钮位置"
    L["Reset Position"]             = "重置位置"
    L["Show minimap button"]        = "显示小地图按钮"
    L["Reset Minimap Pos"]          = "重置小地图位置"

    -- Combat
    L["Auto-hide in combat"]        = "战斗中自动隐藏"
    L["Auto-show after combat"]     = "战斗后自动显示"
    L["Auto-show on ready-check / encounter"] = "就绪确认/首领战自动显示"

    -- Automation
    L["Auto-hide in instances"]     = "副本中自动隐藏"
    L["Dungeons"]                   = "地下城"
    L["Raids"]                      = "团队副本"
    L["PvP"]                        = "PvP"
    L["Arenas"]                     = "竞技场"
    L["Scenarios"]                  = "场景战役"
    L["Inactivity timer"]           = "不活动计时器"
    L["off"]                        = "关闭"
    L["Show chat on new message"]   = "收到新消息时显示聊天"

    -- Appearance
    L["Fade transition (smooth easing)"]    = "淡入淡出过渡（平滑缓动）"
    L["Fade duration"]              = "淡入淡出时长"
    L["Hidden opacity"]             = "隐藏时透明度"
    L["Show on mouse-over"]         = "鼠标悬停时显示"
    L["Mouseover fade-out delay"]   = "鼠标移开后淡出延迟"
    L["Colorblind mode (high contrast)"]    = "色盲模式（高对比度）"

    -- Chat
    L["Blink button on whisper"]    = "收到密语时按钮闪烁"
    L["Show whispers while hidden"] = "隐藏时显示密语"
    L["Play sound on whisper"]      = "收到密语时播放声音"
    L["Keep combat log visible"]    = "保持战斗记录可见"
    L["Hide chat for screenshots"]  = "截图时隐藏聊天"
    L["Scroll to recent on unhide"] = "显示时滚动到最新消息"
    L["Hide typing area"]           = "隐藏输入区域"
    L["Show chat on Enter key"]     = "按回车键时显示聊天"

    -- Zone Memory
    L["Remember chat state per zone"] = "按区域记住聊天状态"
    L["Clear Memory"]               = "清除记忆"
    L["Zone memory cleared."]       = "区域记忆已清除。"

    -- Compatibility
    L["Alpha mode (Chattynator / Prat / ElvUI)"] = "透明度模式 (Chattynator / Prat / ElvUI)"
    L["No third-party chat addons detected"]     = "未检测到第三方聊天插件"
    L["Detected:"]                  = "已检测到:"
    L["enable Alpha mode"]          = "请启用透明度模式"

    -- Profiles
    L["Active:"]                    = "当前:"
    L["New"]                        = "新建"
    L["Copy"]                       = "复制"
    L["Rename"]                     = "重命名"
    L["Delete"]                     = "删除"
    L["Export"]                     = "导出"
    L["Import"]                     = "导入"
    L["Bind to Spec"]               = "绑定到专精"
    L["No spec binding"]            = "未绑定专精"
    L["Spec profiles: not available on this client"] = "专精配置: 此客户端不支持"
    L["Client"]                     = "客户端"
    L["Distance from minimap"]      = "与小地图的距离"
    L["Gap between the minimap edge and the button."] = "小地图边缘与按钮之间的间距。"
    L["Cannot rename the Default profile."]  = "无法重命名默认配置文件。"
    L["Cannot delete Default profile."]      = "无法删除默认配置文件。"

    -- Profile popup dialogs
    L["Create"]                     = "创建"
    L["Cancel"]                     = "取消"
    L["Reset"]                      = "重置"
    L["OK"]                         = "确定"
    L["HideChat - New profile name:"]       = "HideChat - 新配置文件名称:"
    L["HideChat - Copy current profile to:"] = "HideChat - 复制当前配置文件到:"
    L["HideChat - Rename profile \"%s\" to:"] = "HideChat - 将配置文件「%s」重命名为:"
    L["HideChat - Delete profile \"%s\"?"]    = "HideChat - 删除配置文件「%s」？"
    L["HideChat - Reset all settings to defaults?"] = "HideChat - 重置所有设置为默认值？"
    L["HideChat - Paste import string:"]    = "HideChat - 粘贴导入字符串:"
    L["HideChat - Export string (copy this):"] = "HideChat - 导出字符串（复制此内容）:"

    -- Reset + commands
    L["Reset All Settings"]         = "重置所有设置"
    L["Key Bindings: ESC > Key Bindings > HideChat"] = "按键绑定: ESC > 按键绑定 > HideChat"
    L["Hold to Peek: bindable key, shows chat while held"] = "按住窥视: 可绑定按键，按住时显示聊天"
    L["toggle"]                     = "切换"
    L["force state"]                = "强制状态"
    L["this panel"]                 = "此面板"
    L["diagnostics"]                = "诊断信息"
    L["detailed debug output"]      = "详细调试输出"
    L["profiles"]                   = "配置文件"
    L["restore defaults"]           = "恢复默认"

    -- Notifications
    L["Chat hidden"]                = "聊天已隐藏"
    L["Chat visible"]               = "聊天可见"

    -- Config buttons
    L["Toggle"]                     = "切换"

    -- Tooltips
    L["Status: Hidden"]             = "状态: 已隐藏"
    L["Status: Visible"]            = "状态: 可见"
    L["Left-click: Toggle chat"]    = "左键点击: 切换聊天"
    L["Left-click: Toggle"]         = "左键点击: 切换"
    L["Right-click: Settings"]      = "右键点击: 设置"
    L["Middle-click: Quick reply"]  = "中键点击: 快速回复"
    L["Drag: Move button"]          = "拖拽: 移动按钮"
    L["Drag: Reposition"]           = "拖拽: 重新定位"
    L["New whisper!"]               = "新密语！"

    -- Slash command messages
    L["Profile \"%s\" already exists."]       = "配置文件「%s」已存在。"
    L["Profile \"%s\" imported successfully."] = "配置文件「%s」导入成功。"
    L["Export string for \"%s\":"]            = "「%s」的导出字符串:"
    L["Profile not found."]         = "未找到配置文件。"
    L["Invalid import string."]     = "无效的导入字符串。"
    L["Failed to decode import string."]     = "解码导入字符串失败。"
    L["Failed to parse import data."]        = "解析导入数据失败。"
    L["Import data contains no valid settings."] = "导入数据不包含有效设置。"
    L["Usage: /hc import HC1:..."]  = "用法: /hc import HC1:..."
    L["Settings reset to defaults."] = "设置已重置为默认值。"
    L["No recent whisper to reply to."] = "没有最近的密语可回复。"

    -- Status command
    L["Profile:"]                   = "配置文件:"
    L["Chat:"]                      = "聊天:"
    L["hidden"]                     = "已隐藏"
    L["visible"]                    = "可见"
    L["Mode:"]                      = "模式:"
    L["Fade:"]                      = "淡出:"
    L["Opacity:"]                   = "透明度:"
    L["Instance auto-hide: on"]     = "副本自动隐藏: 开启"
    L["Inactivity:"]                = "不活动:"
    L["Mouseover reveal: on"]       = "鼠标悬停显示: 开启"
    L["Combat log kept: on"]        = "保持战斗记录: 开启"
    L["Raid auto-show: on"]         = "团队自动显示: 开启"
    L["Whisper sound: on"]          = "密语提示音: 开启"
    L["Zone memory: on"]            = "区域记忆: 开启"
    L["Chat addons:"]               = "聊天插件:"
    L["on"]                         = "开启"
    L["Combat:"]                    = "战斗:"
end)

---------------------------------------------------------------------------
-- German  (deDE)
---------------------------------------------------------------------------
ns.AddLocale("deDE", function()
    L["Mouse-over fade duration"]   = "Dauer der Mausüberfahrt-Blende"
    L["How long the mouse-over fade in and out takes."] = "Wie lange das Ein- und Ausblenden bei Mausüberfahrt dauert."

    -- Events / screenshot / import (1.8.0)
    L["Events"]                     = "Ereignisse"
    L["Auto-hide during cinematics"] = "Bei Zwischensequenzen ausblenden"
    L["Auto-hide during pet battles"] = "Bei Haustierkämpfen ausblenden"
    L["Auto-hide in vehicles"]      = "In Fahrzeugen ausblenden"
    L["Hide chat bubbles while hidden"] = "Chat-Blasen mit ausblenden"
    L["Screenshot without chat"]    = "Screenshot ohne Chat"
    L["HideChat - Name for the imported profile:"] = "HideChat - Name für das importierte Profil:"
    L["Unknown command - use /hc config for the settings."] = "Unbekannter Befehl - /hc config öffnet die Einstellungen."
    L["Only works when an addon takes the shot. For the screenshot key, bind Screenshot without chat."] = "Wirkt nur, wenn ein Addon den Screenshot auslöst. Für die Screenshot-Taste bitte Screenshot ohne Chat belegen."

    -- Keybindings
    L["Toggle Chat Visibility"]     = "Chat-Sichtbarkeit umschalten"
    L["Hold to Peek"]               = "Halten zum Vorschau"

    -- Config panel title / status
    L["Settings"]                   = "Einstellungen"
    L["Hidden"]                     = "Versteckt"
    L["Visible"]                    = "Sichtbar"

    -- Config sections
    L["General"]                    = "Allgemein"
    L["Combat"]                     = "Kampf"
    L["Automation"]                 = "Automatisierung"
    L["Appearance"]                 = "Darstellung"
    L["Chat"]                       = "Chat"
    L["Zone Memory"]                = "Gebietsspeicher"
    L["Compatibility"]              = "Kompatibilität"
    L["Profiles"]                   = "Profile"
    L["About"]                      = "Über"
    L["Minimap"]                    = "Minikarte"
    L["Accessibility"]              = "Barrierefreiheit"
    L["Instances"]                  = "Instanzen"
    L["Inactivity"]                 = "Inaktivität"
    L["Whispers"]                   = "Flüstern"
    L["Behaviour"]                  = "Verhalten"
    L["Share"]                      = "Teilen"
    L["Specialization"]             = "Spezialisierung"
    L["Commands"]                   = "Befehle"
    L["Fade"]                       = "Überblendung"
    L["Opacity"]                    = "Deckkraft"
    L["Mouse-over"]                 = "Mausüberfahrt"
    L["Accent color"]               = "Akzentfarbe"
    L["or"]                         = "oder"

    -- Option descriptions (settings panel)
    L["0% fully hides the chat, higher values keep it faintly visible."] =
        "0% blendet den Chat komplett aus, höhere Werte lassen ihn schwach sichtbar."
    L["Hide the chat after this many seconds without activity."] =
        "Chat nach dieser Anzahl Sekunden ohne Aktivität ausblenden."
    L["Whispers appear as on-screen text while the chat is hidden."] =
        "Flüsternachrichten erscheinen als Bildschirmtext, während der Chat versteckt ist."
    L["Temporarily hides the chat while a screenshot is taken."] =
        "Blendet den Chat für die Dauer des Screenshots kurz aus."
    L["Pressing Enter reveals the chat so you can type."] =
        "Enter blendet den Chat ein, damit du tippen kannst."
    L["Restores the hidden/visible state each time you enter a zone."] =
        "Stellt den Versteckt-/Sichtbar-Zustand beim Betreten eines Gebiets wieder her."
    L["Open Settings"]              = "Einstellungen öffnen"
    L["Opens the HideChat settings window."] =
        "Öffnet das Einstellungsfenster von HideChat."
    L["Mouse-over opacity"]         = "Deckkraft bei Mausüberfahrt"
    L["Peek opacity"]               = "Deckkraft bei Vorschau"
    L["How visible the chat becomes when revealed by the mouse."] =
        "Wie sichtbar der Chat wird, wenn die Maus ihn einblendet."
    L["How visible the chat becomes while the peek key is held."] =
        "Wie sichtbar der Chat wird, während die Vorschau-Taste gehalten wird."

    -- General
    L["Show toggle button"]         = "Umschaltknopf anzeigen"
    L["Lock button position"]       = "Knopfposition sperren"
    L["Reset Position"]             = "Position zurücksetzen"
    L["Show minimap button"]        = "Minikarten-Knopf anzeigen"
    L["Reset Minimap Pos"]          = "Minikarten-Pos. zurücksetzen"

    -- Combat
    L["Auto-hide in combat"]        = "Im Kampf automatisch ausblenden"
    L["Auto-show after combat"]     = "Nach dem Kampf automatisch einblenden"
    L["Auto-show on ready-check / encounter"] = "Bei Bereitschaftscheck/Begegnung automatisch einblenden"

    -- Automation
    L["Auto-hide in instances"]     = "In Instanzen automatisch ausblenden"
    L["Dungeons"]                   = "Dungeons"
    L["Raids"]                      = "Schlachtzüge"
    L["PvP"]                        = "PvP"
    L["Arenas"]                     = "Arenen"
    L["Scenarios"]                  = "Szenarien"
    L["Inactivity timer"]           = "Inaktivitäts-Timer"
    L["off"]                        = "aus"
    L["Show chat on new message"]   = "Chat bei neuer Nachricht anzeigen"

    -- Appearance
    L["Fade transition (smooth easing)"]    = "Überblendung (sanfter Verlauf)"
    L["Fade duration"]              = "Überblendungsdauer"
    L["Hidden opacity"]             = "Deckkraft im verborgenen Zustand"
    L["Show on mouse-over"]         = "Bei Mausberührung anzeigen"
    L["Mouseover fade-out delay"]   = "Maus-Ausblendverzögerung"
    L["Colorblind mode (high contrast)"]    = "Farbenblind-Modus (hoher Kontrast)"

    -- Chat
    L["Blink button on whisper"]    = "Knopf bei Flüstern blinken"
    L["Show whispers while hidden"] = "Flüsternachrichten im verborgenen Zustand anzeigen"
    L["Play sound on whisper"]      = "Ton bei Flüstern abspielen"
    L["Keep combat log visible"]    = "Kampflog sichtbar halten"
    L["Hide chat for screenshots"]  = "Chat für Screenshots ausblenden"
    L["Scroll to recent on unhide"] = "Beim Einblenden zu neuesten Nachrichten scrollen"
    L["Hide typing area"]           = "Eingabebereich ausblenden"
    L["Show chat on Enter key"]     = "Chat bei Eingabetaste anzeigen"

    -- Zone Memory
    L["Remember chat state per zone"] = "Chat-Status pro Gebiet merken"
    L["Clear Memory"]               = "Speicher löschen"
    L["Zone memory cleared."]       = "Gebietsspeicher gelöscht."

    -- Compatibility
    L["Alpha mode (Chattynator / Prat / ElvUI)"] = "Alpha-Modus (Chattynator / Prat / ElvUI)"
    L["No third-party chat addons detected"]     = "Keine Chat-Addons von Drittanbietern erkannt"
    L["Detected:"]                  = "Erkannt:"
    L["enable Alpha mode"]          = "Alpha-Modus aktivieren"

    -- Profiles
    L["Active:"]                    = "Aktiv:"
    L["New"]                        = "Neu"
    L["Copy"]                       = "Kopieren"
    L["Rename"]                     = "Umbenennen"
    L["Delete"]                     = "Löschen"
    L["Export"]                     = "Exportieren"
    L["Import"]                     = "Importieren"
    L["Bind to Spec"]               = "An Spezialisierung binden"
    L["No spec binding"]            = "Keine Spezialisierung gebunden"
    L["Spec profiles: not available on this client"] = "Spezialisierungsprofile: auf diesem Client nicht verfügbar"
    L["Client"]                     = "Client"
    L["Distance from minimap"]      = "Abstand zur Minimap"
    L["Gap between the minimap edge and the button."] = "Abstand zwischen dem Minimap-Rand und dem Knopf."
    L["Cannot rename the Default profile."]  = "Das Standardprofil kann nicht umbenannt werden."
    L["Cannot delete Default profile."]      = "Das Standardprofil kann nicht gelöscht werden."

    -- Profile popup dialogs
    L["Create"]                     = "Erstellen"
    L["Cancel"]                     = "Abbrechen"
    L["Reset"]                      = "Zurücksetzen"
    L["OK"]                         = "OK"
    L["HideChat - New profile name:"]       = "HideChat - Neuer Profilname:"
    L["HideChat - Copy current profile to:"] = "HideChat - Aktuelles Profil kopieren nach:"
    L["HideChat - Rename profile \"%s\" to:"] = "HideChat - Profil \"%s\" umbenennen in:"
    L["HideChat - Delete profile \"%s\"?"]    = "HideChat - Profil \"%s\" löschen?"
    L["HideChat - Reset all settings to defaults?"] = "HideChat - Alle Einstellungen auf Standard zurücksetzen?"
    L["HideChat - Paste import string:"]    = "HideChat - Import-String einfügen:"
    L["HideChat - Export string (copy this):"] = "HideChat - Export-String (dies kopieren):"

    -- Reset + commands
    L["Reset All Settings"]         = "Alle Einstellungen zurücksetzen"
    L["Key Bindings: ESC > Key Bindings > HideChat"] = "Tastenbelegung: ESC > Tastenbelegung > HideChat"
    L["Hold to Peek: bindable key, shows chat while held"] = "Halten zum Vorschau: belegbare Taste, zeigt Chat beim Halten"
    L["toggle"]                     = "umschalten"
    L["force state"]                = "Zustand erzwingen"
    L["this panel"]                 = "dieses Fenster"
    L["diagnostics"]                = "Diagnose"
    L["detailed debug output"]      = "detaillierte Debug-Ausgabe"
    L["profiles"]                   = "Profile"
    L["restore defaults"]           = "Standards wiederherstellen"

    -- Notifications
    L["Chat hidden"]                = "Chat versteckt"
    L["Chat visible"]               = "Chat sichtbar"

    -- Config buttons
    L["Toggle"]                     = "Umschalten"

    -- Tooltips
    L["Status: Hidden"]             = "Status: Versteckt"
    L["Status: Visible"]            = "Status: Sichtbar"
    L["Left-click: Toggle chat"]    = "Linksklick: Chat umschalten"
    L["Left-click: Toggle"]         = "Linksklick: Umschalten"
    L["Right-click: Settings"]      = "Rechtsklick: Einstellungen"
    L["Middle-click: Quick reply"]  = "Mittelklick: Schnellantwort"
    L["Drag: Move button"]          = "Ziehen: Knopf bewegen"
    L["Drag: Reposition"]           = "Ziehen: Neu positionieren"
    L["New whisper!"]               = "Neue Flüsternachricht!"

    -- Slash command messages
    L["Profile \"%s\" already exists."]       = "Profil \"%s\" existiert bereits."
    L["Profile \"%s\" imported successfully."] = "Profil \"%s\" erfolgreich importiert."
    L["Export string for \"%s\":"]            = "Export-String für \"%s\":"
    L["Profile not found."]         = "Profil nicht gefunden."
    L["Invalid import string."]     = "Ungültiger Import-String."
    L["Failed to decode import string."]     = "Import-String konnte nicht dekodiert werden."
    L["Failed to parse import data."]        = "Importdaten konnten nicht analysiert werden."
    L["Import data contains no valid settings."] = "Importdaten enthalten keine gültigen Einstellungen."
    L["Usage: /hc import HC1:..."]  = "Verwendung: /hc import HC1:..."
    L["Settings reset to defaults."] = "Einstellungen auf Standard zurückgesetzt."
    L["No recent whisper to reply to."] = "Keine aktuelle Flüsternachricht zum Antworten."

    -- Status command
    L["Profile:"]                   = "Profil:"
    L["Chat:"]                      = "Chat:"
    L["hidden"]                     = "versteckt"
    L["visible"]                    = "sichtbar"
    L["Mode:"]                      = "Modus:"
    L["Fade:"]                      = "Überblendung:"
    L["Opacity:"]                   = "Deckkraft:"
    L["Instance auto-hide: on"]     = "Instanz-Autoverbergen: an"
    L["Inactivity:"]                = "Inaktivität:"
    L["Mouseover reveal: on"]       = "Mausberührungs-Anzeige: an"
    L["Combat log kept: on"]        = "Kampflog behalten: an"
    L["Raid auto-show: on"]         = "Schlachtzug-Autoanzeige: an"
    L["Whisper sound: on"]          = "Flüsterton: an"
    L["Zone memory: on"]            = "Gebietsspeicher: an"
    L["Chat addons:"]               = "Chat-Addons:"
    L["on"]                         = "an"
    L["Combat:"]                    = "Kampf:"
end)

---------------------------------------------------------------------------
-- Spanish  (esES / esMX)
---------------------------------------------------------------------------
ns.AddLocale("esES", function()
    L["Mouse-over fade duration"]   = "Duración del fundido al pasar el ratón"
    L["How long the mouse-over fade in and out takes."] = "Cuánto tarda el fundido de entrada y salida al pasar el ratón."

    -- Events / screenshot / import (1.8.0)
    L["Events"]                     = "Eventos"
    L["Auto-hide during cinematics"] = "Ocultar en escenas cinemáticas"
    L["Auto-hide during pet battles"] = "Ocultar en duelos de mascotas"
    L["Auto-hide in vehicles"]      = "Ocultar en vehículos"
    L["Hide chat bubbles while hidden"] = "Ocultar también los bocadillos"
    L["Screenshot without chat"]    = "Captura sin el chat"
    L["HideChat - Name for the imported profile:"] = "HideChat - Nombre del perfil importado:"
    L["Unknown command - use /hc config for the settings."] = "Comando desconocido: usa /hc config para los ajustes."
    L["Only works when an addon takes the shot. For the screenshot key, bind Screenshot without chat."] = "Solo funciona si un addon toma la captura. Para la tecla de captura, asigna Captura sin el chat."

    -- Settings panel (1.6.x / 1.7.0)
    L["About"]                      = "Acerca de"
    L["Minimap"]                    = "Minimapa"
    L["Accessibility"]              = "Accesibilidad"
    L["Instances"]                  = "Instancias"
    L["Inactivity"]                 = "Inactividad"
    L["Whispers"]                   = "Susurros"
    L["Behaviour"]                  = "Comportamiento"
    L["Share"]                      = "Compartir"
    L["Specialization"]             = "Especialización"
    L["Commands"]                   = "Comandos"
    L["Fade"]                       = "Desvanecimiento"
    L["Opacity"]                    = "Opacidad"
    L["Mouse-over"]                 = "Pasar el ratón"
    L["Accent color"]               = "Color de acento"
    L["or"]                         = "o"
    L["Open Settings"]              = "Abrir ajustes"
    L["Mouse-over opacity"]         = "Opacidad al pasar el ratón"
    L["Peek opacity"]               = "Opacidad del vistazo"
    L["Opens the HideChat settings window."] = "Abre la ventana de ajustes de HideChat."
    L["0% fully hides the chat, higher values keep it faintly visible."] = "0% oculta el chat por completo; valores mayores lo dejan tenuemente visible."
    L["Hide the chat after this many seconds without activity."] = "Oculta el chat tras estos segundos sin actividad."
    L["Whispers appear as on-screen text while the chat is hidden."] = "Los susurros aparecen como texto en pantalla mientras el chat está oculto."
    L["Temporarily hides the chat while a screenshot is taken."] = "Oculta el chat temporalmente mientras se toma una captura."
    L["Pressing Enter reveals the chat so you can type."] = "Pulsar Intro muestra el chat para que puedas escribir."
    L["Restores the hidden/visible state each time you enter a zone."] = "Restaura el estado oculto/visible al entrar en cada zona."
    L["How visible the chat becomes when revealed by the mouse."] = "Cuán visible se vuelve el chat al mostrarlo con el ratón."
    L["How visible the chat becomes while the peek key is held."] = "Cuán visible se vuelve el chat mientras se mantiene la tecla de vistazo."

    -- Keybindings
    L["Toggle Chat Visibility"]     = "Alternar visibilidad del chat"
    L["Hold to Peek"]               = "Mantener para espiar"

    -- Config panel title / status
    L["Settings"]                   = "Ajustes"
    L["Hidden"]                     = "Oculto"
    L["Visible"]                    = "Visible"

    -- Config sections
    L["General"]                    = "General"
    L["Combat"]                     = "Combate"
    L["Automation"]                 = "Automatización"
    L["Appearance"]                 = "Apariencia"
    L["Chat"]                       = "Chat"
    L["Zone Memory"]                = "Memoria de zona"
    L["Compatibility"]              = "Compatibilidad"
    L["Profiles"]                   = "Perfiles"

    -- General
    L["Show toggle button"]         = "Mostrar botón de alternancia"
    L["Lock button position"]       = "Bloquear posición del botón"
    L["Reset Position"]             = "Restablecer posición"
    L["Show minimap button"]        = "Mostrar botón del minimapa"
    L["Reset Minimap Pos"]          = "Restablecer pos. del minimapa"

    -- Combat
    L["Auto-hide in combat"]        = "Ocultar automáticamente en combate"
    L["Auto-show after combat"]     = "Mostrar automáticamente tras el combate"
    L["Auto-show on ready-check / encounter"] = "Mostrar en verificación/encuentro"

    -- Automation
    L["Auto-hide in instances"]     = "Ocultar automáticamente en instancias"
    L["Dungeons"]                   = "Mazmorras"
    L["Raids"]                      = "Bandas"
    L["PvP"]                        = "PvP"
    L["Arenas"]                     = "Arenas"
    L["Scenarios"]                  = "Escenarios"
    L["Inactivity timer"]           = "Temporizador de inactividad"
    L["off"]                        = "desactivado"
    L["Show chat on new message"]   = "Mostrar chat con mensaje nuevo"

    -- Appearance
    L["Fade transition (smooth easing)"]    = "Transición suave (atenuación)"
    L["Fade duration"]              = "Duración de la transición"
    L["Hidden opacity"]             = "Opacidad al ocultar"
    L["Show on mouse-over"]         = "Mostrar al pasar el ratón"
    L["Mouseover fade-out delay"]   = "Retardo de desvanecimiento del ratón"
    L["Colorblind mode (high contrast)"]    = "Modo daltónico (alto contraste)"

    -- Chat
    L["Blink button on whisper"]    = "Parpadear botón con susurro"
    L["Show whispers while hidden"] = "Mostrar susurros mientras está oculto"
    L["Play sound on whisper"]      = "Reproducir sonido con susurro"
    L["Keep combat log visible"]    = "Mantener registro de combate visible"
    L["Hide chat for screenshots"]  = "Ocultar chat para capturas"
    L["Scroll to recent on unhide"] = "Desplazar a recientes al mostrar"
    L["Hide typing area"]           = "Ocultar área de escritura"
    L["Show chat on Enter key"]     = "Mostrar chat al pulsar Intro"

    -- Zone Memory
    L["Remember chat state per zone"] = "Recordar estado del chat por zona"
    L["Clear Memory"]               = "Borrar memoria"
    L["Zone memory cleared."]       = "Memoria de zona borrada."

    -- Compatibility
    L["Alpha mode (Chattynator / Prat / ElvUI)"] = "Modo alfa (Chattynator / Prat / ElvUI)"
    L["No third-party chat addons detected"]     = "No se detectaron addons de chat de terceros"
    L["Detected:"]                  = "Detectado:"
    L["enable Alpha mode"]          = "activar modo alfa"

    -- Profiles
    L["Active:"]                    = "Activo:"
    L["New"]                        = "Nuevo"
    L["Copy"]                       = "Copiar"
    L["Rename"]                     = "Renombrar"
    L["Delete"]                     = "Eliminar"
    L["Export"]                     = "Exportar"
    L["Import"]                     = "Importar"
    L["Bind to Spec"]               = "Vincular a especialización"
    L["No spec binding"]            = "Sin vínculo de especialización"
    L["Spec profiles: not available on this client"] = "Perfiles de espec.: no disponible en este cliente"
    L["Client"]                     = "Cliente"
    L["Distance from minimap"]      = "Distancia al minimapa"
    L["Gap between the minimap edge and the button."] = "Espacio entre el borde del minimapa y el botón."
    L["Cannot rename the Default profile."]  = "No se puede renombrar el perfil predeterminado."
    L["Cannot delete Default profile."]      = "No se puede eliminar el perfil predeterminado."

    -- Profile popup dialogs
    L["Create"]                     = "Crear"
    L["Cancel"]                     = "Cancelar"
    L["Reset"]                      = "Restablecer"
    L["OK"]                         = "Aceptar"
    L["HideChat - New profile name:"]       = "HideChat - Nombre del nuevo perfil:"
    L["HideChat - Copy current profile to:"] = "HideChat - Copiar perfil actual a:"
    L["HideChat - Rename profile \"%s\" to:"] = "HideChat - Renombrar perfil \"%s\" a:"
    L["HideChat - Delete profile \"%s\"?"]    = "HideChat - ¿Eliminar perfil \"%s\"?"
    L["HideChat - Reset all settings to defaults?"] = "HideChat - ¿Restablecer todos los ajustes?"
    L["HideChat - Paste import string:"]    = "HideChat - Pegar cadena de importación:"
    L["HideChat - Export string (copy this):"] = "HideChat - Cadena de exportación (copiar):"

    -- Reset + commands
    L["Reset All Settings"]         = "Restablecer todos los ajustes"
    L["Key Bindings: ESC > Key Bindings > HideChat"] = "Atajos: ESC > Atajos de teclado > HideChat"
    L["Hold to Peek: bindable key, shows chat while held"] = "Mantener para espiar: tecla asignable, muestra el chat"
    L["toggle"]                     = "alternar"
    L["force state"]                = "forzar estado"
    L["this panel"]                 = "este panel"
    L["diagnostics"]                = "diagnósticos"
    L["detailed debug output"]      = "salida de depuración detallada"
    L["profiles"]                   = "perfiles"
    L["restore defaults"]           = "restaurar valores predeterminados"

    -- Notifications
    L["Chat hidden"]                = "Chat oculto"
    L["Chat visible"]               = "Chat visible"

    -- Config buttons
    L["Toggle"]                     = "Alternar"

    -- Tooltips
    L["Status: Hidden"]             = "Estado: Oculto"
    L["Status: Visible"]            = "Estado: Visible"
    L["Left-click: Toggle chat"]    = "Clic izquierdo: Alternar chat"
    L["Left-click: Toggle"]         = "Clic izquierdo: Alternar"
    L["Right-click: Settings"]      = "Clic derecho: Ajustes"
    L["Middle-click: Quick reply"]  = "Clic central: Respuesta rápida"
    L["Drag: Move button"]          = "Arrastrar: Mover botón"
    L["Drag: Reposition"]           = "Arrastrar: Reposicionar"
    L["New whisper!"]               = "¡Nuevo susurro!"

    -- Slash command messages
    L["Profile \"%s\" already exists."]       = "El perfil \"%s\" ya existe."
    L["Profile \"%s\" imported successfully."] = "Perfil \"%s\" importado correctamente."
    L["Export string for \"%s\":"]            = "Cadena de exportación para \"%s\":"
    L["Profile not found."]         = "Perfil no encontrado."
    L["Invalid import string."]     = "Cadena de importación no válida."
    L["Failed to decode import string."]     = "Error al decodificar la cadena de importación."
    L["Failed to parse import data."]        = "Error al analizar los datos de importación."
    L["Import data contains no valid settings."] = "Los datos no contienen ajustes válidos."
    L["Usage: /hc import HC1:..."]  = "Uso: /hc import HC1:..."
    L["Settings reset to defaults."] = "Ajustes restablecidos."
    L["No recent whisper to reply to."] = "No hay susurro reciente para responder."

    -- Status command
    L["Profile:"]                   = "Perfil:"
    L["Chat:"]                      = "Chat:"
    L["hidden"]                     = "oculto"
    L["visible"]                    = "visible"
    L["Mode:"]                      = "Modo:"
    L["Fade:"]                      = "Transición:"
    L["Opacity:"]                   = "Opacidad:"
    L["Instance auto-hide: on"]     = "Ocultación en instancia: activada"
    L["Inactivity:"]                = "Inactividad:"
    L["Mouseover reveal: on"]       = "Mostrar con ratón: activado"
    L["Combat log kept: on"]        = "Registro de combate: activado"
    L["Raid auto-show: on"]         = "Mostrar en banda: activado"
    L["Whisper sound: on"]          = "Sonido de susurro: activado"
    L["Zone memory: on"]            = "Memoria de zona: activada"
    L["Chat addons:"]               = "Addons de chat:"
    L["on"]                         = "activado"
    L["Combat:"]                    = "Combate:"
end)

---------------------------------------------------------------------------
-- French  (frFR)
---------------------------------------------------------------------------
ns.AddLocale("frFR", function()
    L["Mouse-over fade duration"]   = "Durée du fondu au survol"
    L["How long the mouse-over fade in and out takes."] = "Durée du fondu d'apparition et de disparition au survol."

    -- Events / screenshot / import (1.8.0)
    L["Events"]                     = "Événements"
    L["Auto-hide during cinematics"] = "Masquer pendant les cinématiques"
    L["Auto-hide during pet battles"] = "Masquer pendant les combats de mascottes"
    L["Auto-hide in vehicles"]      = "Masquer dans les véhicules"
    L["Hide chat bubbles while hidden"] = "Masquer aussi les bulles de discussion"
    L["Screenshot without chat"]    = "Capture sans la fenêtre"
    L["HideChat - Name for the imported profile:"] = "HideChat - Nom du profil importé :"
    L["Unknown command - use /hc config for the settings."] = "Commande inconnue - utilisez /hc config pour les réglages."
    L["Only works when an addon takes the shot. For the screenshot key, bind Screenshot without chat."] = "Ne fonctionne que si un addon déclenche la capture. Pour la touche de capture, assignez Capture sans la fenêtre."

    -- Settings panel (1.6.x / 1.7.0)
    L["About"]                      = "À propos"
    L["Minimap"]                    = "Minicarte"
    L["Accessibility"]              = "Accessibilité"
    L["Instances"]                  = "Instances"
    L["Inactivity"]                 = "Inactivité"
    L["Whispers"]                   = "Chuchotements"
    L["Behaviour"]                  = "Comportement"
    L["Share"]                      = "Partager"
    L["Specialization"]             = "Spécialisation"
    L["Commands"]                   = "Commandes"
    L["Fade"]                       = "Fondu"
    L["Opacity"]                    = "Opacité"
    L["Mouse-over"]                 = "Survol"
    L["Accent color"]               = "Couleur d'accent"
    L["or"]                         = "ou"
    L["Open Settings"]              = "Ouvrir les réglages"
    L["Mouse-over opacity"]         = "Opacité au survol"
    L["Peek opacity"]               = "Opacité de l'aperçu"
    L["Opens the HideChat settings window."] = "Ouvre la fenêtre de réglages de HideChat."
    L["0% fully hides the chat, higher values keep it faintly visible."] = "0 % masque totalement la fenêtre ; des valeurs plus élevées la laissent légèrement visible."
    L["Hide the chat after this many seconds without activity."] = "Masquer la fenêtre après ce nombre de secondes sans activité."
    L["Whispers appear as on-screen text while the chat is hidden."] = "Les chuchotements s'affichent à l'écran lorsque la fenêtre est masquée."
    L["Temporarily hides the chat while a screenshot is taken."] = "Masque temporairement la fenêtre pendant une capture d'écran."
    L["Pressing Enter reveals the chat so you can type."] = "Appuyer sur Entrée affiche la fenêtre pour écrire."
    L["Restores the hidden/visible state each time you enter a zone."] = "Restaure l'état masqué/visible à chaque entrée dans une zone."
    L["How visible the chat becomes when revealed by the mouse."] = "Visibilité de la fenêtre lorsqu'elle est révélée par la souris."
    L["How visible the chat becomes while the peek key is held."] = "Visibilité de la fenêtre pendant que la touche d'aperçu est maintenue."

    -- Keybindings
    L["Toggle Chat Visibility"]     = "Basculer la visibilité du chat"
    L["Hold to Peek"]               = "Maintenir pour apercevoir"

    -- Config panel title / status
    L["Settings"]                   = "Paramètres"
    L["Hidden"]                     = "Masqué"
    L["Visible"]                    = "Visible"

    -- Config sections
    L["General"]                    = "Général"
    L["Combat"]                     = "Combat"
    L["Automation"]                 = "Automatisation"
    L["Appearance"]                 = "Apparence"
    L["Chat"]                       = "Discussion"
    L["Zone Memory"]                = "Mémoire de zone"
    L["Compatibility"]              = "Compatibilité"
    L["Profiles"]                   = "Profils"

    -- General
    L["Show toggle button"]         = "Afficher le bouton bascule"
    L["Lock button position"]       = "Verrouiller la position du bouton"
    L["Reset Position"]             = "Réinitialiser la position"
    L["Show minimap button"]        = "Afficher le bouton minicarte"
    L["Reset Minimap Pos"]          = "Réinitialiser pos. minicarte"

    -- Combat
    L["Auto-hide in combat"]        = "Masquer auto en combat"
    L["Auto-show after combat"]     = "Afficher auto après le combat"
    L["Auto-show on ready-check / encounter"] = "Afficher auto en appel/rencontre"

    -- Automation
    L["Auto-hide in instances"]     = "Masquer auto en instance"
    L["Dungeons"]                   = "Donjons"
    L["Raids"]                      = "Raids"
    L["PvP"]                        = "PvP"
    L["Arenas"]                     = "Arènes"
    L["Scenarios"]                  = "Scénarios"
    L["Inactivity timer"]           = "Minuteur d'inactivité"
    L["off"]                        = "désactivé"
    L["Show chat on new message"]   = "Afficher le chat lors d'un nouveau message"

    -- Appearance
    L["Fade transition (smooth easing)"]    = "Transition en fondu (atténuation douce)"
    L["Fade duration"]              = "Durée du fondu"
    L["Hidden opacity"]             = "Opacité masquée"
    L["Show on mouse-over"]         = "Afficher au survol de la souris"
    L["Mouseover fade-out delay"]   = "Délai de disparition au survol"
    L["Colorblind mode (high contrast)"]    = "Mode daltonien (contraste élevé)"

    -- Chat
    L["Blink button on whisper"]    = "Clignoter le bouton lors d'un chuchotement"
    L["Show whispers while hidden"] = "Afficher les chuchotements quand masqué"
    L["Play sound on whisper"]      = "Jouer un son lors d'un chuchotement"
    L["Keep combat log visible"]    = "Garder le journal de combat visible"
    L["Hide chat for screenshots"]  = "Masquer le chat pour les captures d'écran"
    L["Scroll to recent on unhide"] = "Défiler vers les récents à l'affichage"
    L["Hide typing area"]           = "Masquer la zone de saisie"
    L["Show chat on Enter key"]     = "Afficher le chat avec la touche Entrée"

    -- Zone Memory
    L["Remember chat state per zone"] = "Mémoriser l'état du chat par zone"
    L["Clear Memory"]               = "Effacer la mémoire"
    L["Zone memory cleared."]       = "Mémoire de zone effacée."

    -- Compatibility
    L["Alpha mode (Chattynator / Prat / ElvUI)"] = "Mode alpha (Chattynator / Prat / ElvUI)"
    L["No third-party chat addons detected"]     = "Aucun addon de chat tiers détecté"
    L["Detected:"]                  = "Détecté :"
    L["enable Alpha mode"]          = "activer le mode alpha"

    -- Profiles
    L["Active:"]                    = "Actif :"
    L["New"]                        = "Nouveau"
    L["Copy"]                       = "Copier"
    L["Rename"]                     = "Renommer"
    L["Delete"]                     = "Supprimer"
    L["Export"]                     = "Exporter"
    L["Import"]                     = "Importer"
    L["Bind to Spec"]               = "Lier à la spécialisation"
    L["No spec binding"]            = "Aucune liaison de spéc."
    L["Spec profiles: not available on this client"] = "Profils de spéc. : indisponible sur ce client"
    L["Client"]                     = "Client"
    L["Distance from minimap"]      = "Distance de la minicarte"
    L["Gap between the minimap edge and the button."] = "Espace entre le bord de la minicarte et le bouton."
    L["Cannot rename the Default profile."]  = "Impossible de renommer le profil par défaut."
    L["Cannot delete Default profile."]      = "Impossible de supprimer le profil par défaut."

    -- Profile popup dialogs
    L["Create"]                     = "Créer"
    L["Cancel"]                     = "Annuler"
    L["Reset"]                      = "Réinitialiser"
    L["OK"]                         = "OK"
    L["HideChat - New profile name:"]       = "HideChat - Nom du nouveau profil :"
    L["HideChat - Copy current profile to:"] = "HideChat - Copier le profil actuel vers :"
    L["HideChat - Rename profile \"%s\" to:"] = "HideChat - Renommer le profil « %s » en :"
    L["HideChat - Delete profile \"%s\"?"]    = "HideChat - Supprimer le profil « %s » ?"
    L["HideChat - Reset all settings to defaults?"] = "HideChat - Réinitialiser tous les paramètres ?"
    L["HideChat - Paste import string:"]    = "HideChat - Coller la chaîne d'import :"
    L["HideChat - Export string (copy this):"] = "HideChat - Chaîne d'export (copier) :"

    -- Reset + commands
    L["Reset All Settings"]         = "Réinitialiser tous les paramètres"
    L["Key Bindings: ESC > Key Bindings > HideChat"] = "Raccourcis : ESC > Raccourcis > HideChat"
    L["Hold to Peek: bindable key, shows chat while held"] = "Maintenir pour apercevoir : touche assignable, affiche le chat"
    L["toggle"]                     = "basculer"
    L["force state"]                = "forcer l'état"
    L["this panel"]                 = "ce panneau"
    L["diagnostics"]                = "diagnostics"
    L["detailed debug output"]      = "sortie de débogage détaillée"
    L["profiles"]                   = "profils"
    L["restore defaults"]           = "restaurer les valeurs par défaut"

    -- Notifications
    L["Chat hidden"]                = "Chat masqué"
    L["Chat visible"]               = "Chat visible"

    -- Config buttons
    L["Toggle"]                     = "Basculer"

    -- Tooltips
    L["Status: Hidden"]             = "Statut : Masqué"
    L["Status: Visible"]            = "Statut : Visible"
    L["Left-click: Toggle chat"]    = "Clic gauche : Basculer le chat"
    L["Left-click: Toggle"]         = "Clic gauche : Basculer"
    L["Right-click: Settings"]      = "Clic droit : Paramètres"
    L["Middle-click: Quick reply"]  = "Clic milieu : Réponse rapide"
    L["Drag: Move button"]          = "Glisser : Déplacer le bouton"
    L["Drag: Reposition"]           = "Glisser : Repositionner"
    L["New whisper!"]               = "Nouveau chuchotement !"

    -- Slash command messages
    L["Profile \"%s\" already exists."]       = "Le profil « %s » existe déjà."
    L["Profile \"%s\" imported successfully."] = "Profil « %s » importé avec succès."
    L["Export string for \"%s\":"]            = "Chaîne d'export pour « %s » :"
    L["Profile not found."]         = "Profil introuvable."
    L["Invalid import string."]     = "Chaîne d'import invalide."
    L["Failed to decode import string."]     = "Échec du décodage de la chaîne d'import."
    L["Failed to parse import data."]        = "Échec de l'analyse des données d'import."
    L["Import data contains no valid settings."] = "Les données d'import ne contiennent aucun paramètre valide."
    L["Usage: /hc import HC1:..."]  = "Utilisation : /hc import HC1:..."
    L["Settings reset to defaults."] = "Paramètres réinitialisés."
    L["No recent whisper to reply to."] = "Aucun chuchotement récent pour répondre."

    -- Status command
    L["Profile:"]                   = "Profil :"
    L["Chat:"]                      = "Chat :"
    L["hidden"]                     = "masqué"
    L["visible"]                    = "visible"
    L["Mode:"]                      = "Mode :"
    L["Fade:"]                      = "Fondu :"
    L["Opacity:"]                   = "Opacité :"
    L["Instance auto-hide: on"]     = "Masquage auto en instance : activé"
    L["Inactivity:"]                = "Inactivité :"
    L["Mouseover reveal: on"]       = "Affichage au survol : activé"
    L["Combat log kept: on"]        = "Journal de combat : activé"
    L["Raid auto-show: on"]         = "Affichage auto en raid : activé"
    L["Whisper sound: on"]          = "Son de chuchotement : activé"
    L["Zone memory: on"]            = "Mémoire de zone : activée"
    L["Chat addons:"]               = "Addons de chat :"
    L["on"]                         = "activé"
    L["Combat:"]                    = "Combat :"
end)

---------------------------------------------------------------------------
-- Italian  (itIT)
---------------------------------------------------------------------------
ns.AddLocale("itIT", function()
    L["Mouse-over fade duration"]   = "Durata della dissolvenza al passaggio"
    L["How long the mouse-over fade in and out takes."] = "Quanto dura la dissolvenza in entrata e in uscita al passaggio del mouse."

    -- Events / screenshot / import (1.8.0)
    L["Events"]                     = "Eventi"
    L["Auto-hide during cinematics"] = "Nascondi durante i filmati"
    L["Auto-hide during pet battles"] = "Nascondi durante le lotte tra mascotte"
    L["Auto-hide in vehicles"]      = "Nascondi nei veicoli"
    L["Hide chat bubbles while hidden"] = "Nascondi anche i fumetti"
    L["Screenshot without chat"]    = "Screenshot senza chat"
    L["HideChat - Name for the imported profile:"] = "HideChat - Nome del profilo importato:"
    L["Unknown command - use /hc config for the settings."] = "Comando sconosciuto: usa /hc config per le impostazioni."
    L["Only works when an addon takes the shot. For the screenshot key, bind Screenshot without chat."] = "Funziona solo se un addon scatta la foto. Per il tasto screenshot, assegna Screenshot senza chat."

    -- Settings panel (1.6.x / 1.7.0)
    L["About"]                      = "Informazioni"
    L["Minimap"]                    = "Minimappa"
    L["Accessibility"]              = "Accessibilità"
    L["Instances"]                  = "Istanze"
    L["Inactivity"]                 = "Inattività"
    L["Whispers"]                   = "Sussurri"
    L["Behaviour"]                  = "Comportamento"
    L["Share"]                      = "Condividi"
    L["Specialization"]             = "Specializzazione"
    L["Commands"]                   = "Comandi"
    L["Fade"]                       = "Dissolvenza"
    L["Opacity"]                    = "Opacità"
    L["Mouse-over"]                 = "Passaggio del mouse"
    L["Accent color"]               = "Colore principale"
    L["or"]                         = "o"
    L["Open Settings"]              = "Apri impostazioni"
    L["Mouse-over opacity"]         = "Opacità al passaggio del mouse"
    L["Peek opacity"]               = "Opacità anteprima"
    L["Opens the HideChat settings window."] = "Apre la finestra delle impostazioni di HideChat."
    L["0% fully hides the chat, higher values keep it faintly visible."] = "0% nasconde del tutto la chat; valori più alti la lasciano appena visibile."
    L["Hide the chat after this many seconds without activity."] = "Nasconde la chat dopo questi secondi di inattività."
    L["Whispers appear as on-screen text while the chat is hidden."] = "I sussurri appaiono come testo a schermo mentre la chat è nascosta."
    L["Temporarily hides the chat while a screenshot is taken."] = "Nasconde temporaneamente la chat durante uno screenshot."
    L["Pressing Enter reveals the chat so you can type."] = "Premendo Invio la chat si mostra per poter scrivere."
    L["Restores the hidden/visible state each time you enter a zone."] = "Ripristina lo stato nascosto/visibile all'ingresso in ogni zona."
    L["How visible the chat becomes when revealed by the mouse."] = "Quanto diventa visibile la chat quando la mostra il mouse."
    L["How visible the chat becomes while the peek key is held."] = "Quanto diventa visibile la chat mentre si tiene premuto il tasto anteprima."

    -- Keybindings
    L["Toggle Chat Visibility"]     = "Attiva/Disattiva visibilità chat"
    L["Hold to Peek"]               = "Tieni premuto per sbirciare"

    -- Config panel title / status
    L["Settings"]                   = "Impostazioni"
    L["Hidden"]                     = "Nascosto"
    L["Visible"]                    = "Visibile"

    -- Config sections
    L["General"]                    = "Generale"
    L["Combat"]                     = "Combattimento"
    L["Automation"]                 = "Automazione"
    L["Appearance"]                 = "Aspetto"
    L["Chat"]                       = "Chat"
    L["Zone Memory"]                = "Memoria di zona"
    L["Compatibility"]              = "Compatibilità"
    L["Profiles"]                   = "Profili"

    -- General
    L["Show toggle button"]         = "Mostra pulsante di attivazione"
    L["Lock button position"]       = "Blocca posizione pulsante"
    L["Reset Position"]             = "Reimposta posizione"
    L["Show minimap button"]        = "Mostra pulsante minimappa"
    L["Reset Minimap Pos"]          = "Reimposta pos. minimappa"

    -- Combat
    L["Auto-hide in combat"]        = "Nascondi auto in combattimento"
    L["Auto-show after combat"]     = "Mostra auto dopo il combattimento"
    L["Auto-show on ready-check / encounter"] = "Mostra auto in verifica/incontro"

    -- Automation
    L["Auto-hide in instances"]     = "Nascondi auto nelle istanze"
    L["Dungeons"]                   = "Dungeon"
    L["Raids"]                      = "Incursioni"
    L["PvP"]                        = "PvP"
    L["Arenas"]                     = "Arene"
    L["Scenarios"]                  = "Scenari"
    L["Inactivity timer"]           = "Timer di inattività"
    L["off"]                        = "disattivato"
    L["Show chat on new message"]   = "Mostra chat con nuovo messaggio"

    -- Appearance
    L["Fade transition (smooth easing)"]    = "Transizione dissolvenza (attenuazione morbida)"
    L["Fade duration"]              = "Durata dissolvenza"
    L["Hidden opacity"]             = "Opacità da nascosto"
    L["Show on mouse-over"]         = "Mostra al passaggio del mouse"
    L["Mouseover fade-out delay"]   = "Ritardo dissolvenza al passaggio"
    L["Colorblind mode (high contrast)"]    = "Modalità daltonici (alto contrasto)"

    -- Chat
    L["Blink button on whisper"]    = "Lampeggia pulsante con sussurro"
    L["Show whispers while hidden"] = "Mostra sussurri quando nascosto"
    L["Play sound on whisper"]      = "Riproduci suono con sussurro"
    L["Keep combat log visible"]    = "Mantieni registro combattimento visibile"
    L["Hide chat for screenshots"]  = "Nascondi chat per screenshot"
    L["Scroll to recent on unhide"] = "Scorri ai recenti quando mostrato"
    L["Hide typing area"]           = "Nascondi area di digitazione"
    L["Show chat on Enter key"]     = "Mostra chat con tasto Invio"

    -- Zone Memory
    L["Remember chat state per zone"] = "Ricorda stato chat per zona"
    L["Clear Memory"]               = "Cancella memoria"
    L["Zone memory cleared."]       = "Memoria di zona cancellata."

    -- Compatibility
    L["Alpha mode (Chattynator / Prat / ElvUI)"] = "Modalità alfa (Chattynator / Prat / ElvUI)"
    L["No third-party chat addons detected"]     = "Nessun addon chat di terze parti rilevato"
    L["Detected:"]                  = "Rilevato:"
    L["enable Alpha mode"]          = "attiva modalità alfa"

    -- Profiles
    L["Active:"]                    = "Attivo:"
    L["New"]                        = "Nuovo"
    L["Copy"]                       = "Copia"
    L["Rename"]                     = "Rinomina"
    L["Delete"]                     = "Elimina"
    L["Export"]                     = "Esporta"
    L["Import"]                     = "Importa"
    L["Bind to Spec"]               = "Associa a specializzazione"
    L["No spec binding"]            = "Nessuna associazione di spec."
    L["Spec profiles: not available on this client"] = "Profili spec.: non disponibile su questo client"
    L["Client"]                     = "Client"
    L["Distance from minimap"]      = "Distanza dalla minimappa"
    L["Gap between the minimap edge and the button."] = "Spazio tra il bordo della minimappa e il pulsante."
    L["Cannot rename the Default profile."]  = "Impossibile rinominare il profilo predefinito."
    L["Cannot delete Default profile."]      = "Impossibile eliminare il profilo predefinito."

    -- Profile popup dialogs
    L["Create"]                     = "Crea"
    L["Cancel"]                     = "Annulla"
    L["Reset"]                      = "Reimposta"
    L["OK"]                         = "OK"
    L["HideChat - New profile name:"]       = "HideChat - Nome nuovo profilo:"
    L["HideChat - Copy current profile to:"] = "HideChat - Copia profilo attuale in:"
    L["HideChat - Rename profile \"%s\" to:"] = "HideChat - Rinomina profilo \"%s\" in:"
    L["HideChat - Delete profile \"%s\"?"]    = "HideChat - Eliminare il profilo \"%s\"?"
    L["HideChat - Reset all settings to defaults?"] = "HideChat - Reimpostare tutte le impostazioni?"
    L["HideChat - Paste import string:"]    = "HideChat - Incolla stringa di importazione:"
    L["HideChat - Export string (copy this):"] = "HideChat - Stringa di esportazione (copia):"

    -- Reset + commands
    L["Reset All Settings"]         = "Reimposta tutte le impostazioni"
    L["Key Bindings: ESC > Key Bindings > HideChat"] = "Tasti: ESC > Associazioni tasti > HideChat"
    L["Hold to Peek: bindable key, shows chat while held"] = "Tieni per sbirciare: tasto assegnabile, mostra chat"
    L["toggle"]                     = "attiva/disattiva"
    L["force state"]                = "forza stato"
    L["this panel"]                 = "questo pannello"
    L["diagnostics"]                = "diagnostica"
    L["detailed debug output"]      = "output di debug dettagliato"
    L["profiles"]                   = "profili"
    L["restore defaults"]           = "ripristina predefiniti"

    -- Notifications
    L["Chat hidden"]                = "Chat nascosta"
    L["Chat visible"]               = "Chat visibile"

    -- Config buttons
    L["Toggle"]                     = "Attiva/Disattiva"

    -- Tooltips
    L["Status: Hidden"]             = "Stato: Nascosto"
    L["Status: Visible"]            = "Stato: Visibile"
    L["Left-click: Toggle chat"]    = "Clic sinistro: Attiva/Disattiva chat"
    L["Left-click: Toggle"]         = "Clic sinistro: Attiva/Disattiva"
    L["Right-click: Settings"]      = "Clic destro: Impostazioni"
    L["Middle-click: Quick reply"]  = "Clic centrale: Risposta rapida"
    L["Drag: Move button"]          = "Trascina: Sposta pulsante"
    L["Drag: Reposition"]           = "Trascina: Riposiziona"
    L["New whisper!"]               = "Nuovo sussurro!"

    -- Slash command messages
    L["Profile \"%s\" already exists."]       = "Il profilo \"%s\" esiste già."
    L["Profile \"%s\" imported successfully."] = "Profilo \"%s\" importato con successo."
    L["Export string for \"%s\":"]            = "Stringa di esportazione per \"%s\":"
    L["Profile not found."]         = "Profilo non trovato."
    L["Invalid import string."]     = "Stringa di importazione non valida."
    L["Failed to decode import string."]     = "Decodifica stringa di importazione fallita."
    L["Failed to parse import data."]        = "Analisi dati di importazione fallita."
    L["Import data contains no valid settings."] = "I dati non contengono impostazioni valide."
    L["Usage: /hc import HC1:..."]  = "Uso: /hc import HC1:..."
    L["Settings reset to defaults."] = "Impostazioni reimpostate."
    L["No recent whisper to reply to."] = "Nessun sussurro recente a cui rispondere."

    -- Status command
    L["Profile:"]                   = "Profilo:"
    L["Chat:"]                      = "Chat:"
    L["hidden"]                     = "nascosto"
    L["visible"]                    = "visibile"
    L["Mode:"]                      = "Modalità:"
    L["Fade:"]                      = "Dissolvenza:"
    L["Opacity:"]                   = "Opacità:"
    L["Instance auto-hide: on"]     = "Nascondi auto in istanza: attivo"
    L["Inactivity:"]                = "Inattività:"
    L["Mouseover reveal: on"]       = "Mostra al passaggio: attivo"
    L["Combat log kept: on"]        = "Registro combattimento: attivo"
    L["Raid auto-show: on"]         = "Mostra auto in incursione: attivo"
    L["Whisper sound: on"]          = "Suono sussurro: attivo"
    L["Zone memory: on"]            = "Memoria di zona: attivo"
    L["Chat addons:"]               = "Addon chat:"
    L["on"]                         = "attivo"
    L["Combat:"]                    = "Combattimento:"
end)

---------------------------------------------------------------------------
-- Russian  (ruRU)
---------------------------------------------------------------------------
ns.AddLocale("ruRU", function()
    L["Mouse-over fade duration"]   = "Длительность плавности при наведении"
    L["How long the mouse-over fade in and out takes."] = "Сколько длится плавное появление и исчезновение при наведении."

    -- Events / screenshot / import (1.8.0)
    L["Events"]                     = "События"
    L["Auto-hide during cinematics"] = "Скрывать во время роликов"
    L["Auto-hide during pet battles"] = "Скрывать в битвах питомцев"
    L["Auto-hide in vehicles"]      = "Скрывать в транспорте"
    L["Hide chat bubbles while hidden"] = "Скрывать также облачка чата"
    L["Screenshot without chat"]    = "Снимок без чата"
    L["HideChat - Name for the imported profile:"] = "HideChat - Имя импортированного профиля:"
    L["Unknown command - use /hc config for the settings."] = "Неизвестная команда - откройте настройки через /hc config."
    L["Only works when an addon takes the shot. For the screenshot key, bind Screenshot without chat."] = "Работает только когда снимок делает аддон. Для клавиши снимка назначьте Снимок без чата."

    -- Settings panel (1.6.x / 1.7.0)
    L["About"]                      = "О дополнении"
    L["Minimap"]                    = "Миникарта"
    L["Accessibility"]              = "Доступность"
    L["Instances"]                  = "Подземелья"
    L["Inactivity"]                 = "Бездействие"
    L["Whispers"]                   = "Шёпот"
    L["Behaviour"]                  = "Поведение"
    L["Share"]                      = "Обмен"
    L["Specialization"]             = "Специализация"
    L["Commands"]                   = "Команды"
    L["Fade"]                       = "Затухание"
    L["Opacity"]                    = "Прозрачность"
    L["Mouse-over"]                 = "Наведение мыши"
    L["Accent color"]               = "Цвет акцента"
    L["or"]                         = "или"
    L["Open Settings"]              = "Открыть настройки"
    L["Mouse-over opacity"]         = "Прозрачность при наведении"
    L["Peek opacity"]               = "Прозрачность просмотра"
    L["Opens the HideChat settings window."] = "Открывает окно настроек HideChat."
    L["0% fully hides the chat, higher values keep it faintly visible."] = "0% полностью скрывает чат, большие значения оставляют его едва заметным."
    L["Hide the chat after this many seconds without activity."] = "Скрывать чат после указанного числа секунд без активности."
    L["Whispers appear as on-screen text while the chat is hidden."] = "Шёпот отображается на экране, пока чат скрыт."
    L["Temporarily hides the chat while a screenshot is taken."] = "Временно скрывает чат во время снимка экрана."
    L["Pressing Enter reveals the chat so you can type."] = "Нажатие Enter показывает чат для ввода."
    L["Restores the hidden/visible state each time you enter a zone."] = "Восстанавливает состояние чата при входе в зону."
    L["How visible the chat becomes when revealed by the mouse."] = "Насколько виден чат при наведении мыши."
    L["How visible the chat becomes while the peek key is held."] = "Насколько виден чат при удержании клавиши просмотра."

    -- Keybindings
    L["Toggle Chat Visibility"]     = "Переключить видимость чата"
    L["Hold to Peek"]               = "Удерживать для просмотра"

    -- Config panel title / status
    L["Settings"]                   = "Настройки"
    L["Hidden"]                     = "Скрыт"
    L["Visible"]                    = "Виден"

    -- Config sections
    L["General"]                    = "Общие"
    L["Combat"]                     = "Бой"
    L["Automation"]                 = "Автоматизация"
    L["Appearance"]                 = "Внешний вид"
    L["Chat"]                       = "Чат"
    L["Zone Memory"]                = "Память зоны"
    L["Compatibility"]              = "Совместимость"
    L["Profiles"]                   = "Профили"

    -- General
    L["Show toggle button"]         = "Показать кнопку переключения"
    L["Lock button position"]       = "Заблокировать позицию кнопки"
    L["Reset Position"]             = "Сбросить позицию"
    L["Show minimap button"]        = "Показать кнопку миникарты"
    L["Reset Minimap Pos"]          = "Сбросить позицию миникарты"

    -- Combat
    L["Auto-hide in combat"]        = "Скрывать автоматически в бою"
    L["Auto-show after combat"]     = "Показывать после боя"
    L["Auto-show on ready-check / encounter"] = "Показывать при проверке/бое с боссом"

    -- Automation
    L["Auto-hide in instances"]     = "Скрывать в подземельях"
    L["Dungeons"]                   = "Подземелья"
    L["Raids"]                      = "Рейды"
    L["PvP"]                        = "PvP"
    L["Arenas"]                     = "Арены"
    L["Scenarios"]                  = "Сценарии"
    L["Inactivity timer"]           = "Таймер бездействия"
    L["off"]                        = "выкл"
    L["Show chat on new message"]   = "Показать чат при новом сообщении"

    -- Appearance
    L["Fade transition (smooth easing)"]    = "Плавный переход (мягкое затухание)"
    L["Fade duration"]              = "Длительность затухания"
    L["Hidden opacity"]             = "Прозрачность в скрытом режиме"
    L["Show on mouse-over"]         = "Показывать при наведении мыши"
    L["Mouseover fade-out delay"]   = "Задержка скрытия после наведения"
    L["Colorblind mode (high contrast)"]    = "Режим для дальтоников (высокий контраст)"

    -- Chat
    L["Blink button on whisper"]    = "Мигать кнопкой при шёпоте"
    L["Show whispers while hidden"] = "Показывать шёпот, когда скрыт"
    L["Play sound on whisper"]      = "Звук при шёпоте"
    L["Keep combat log visible"]    = "Оставить журнал боя видимым"
    L["Hide chat for screenshots"]  = "Скрыть чат для скриншотов"
    L["Scroll to recent on unhide"] = "Прокрутить к последним при показе"
    L["Hide typing area"]           = "Скрыть область ввода"
    L["Show chat on Enter key"]     = "Показать чат по нажатию Enter"

    -- Zone Memory
    L["Remember chat state per zone"] = "Запоминать состояние чата по зоне"
    L["Clear Memory"]               = "Очистить память"
    L["Zone memory cleared."]       = "Память зоны очищена."

    -- Compatibility
    L["Alpha mode (Chattynator / Prat / ElvUI)"] = "Режим альфа (Chattynator / Prat / ElvUI)"
    L["No third-party chat addons detected"]     = "Сторонние аддоны чата не обнаружены"
    L["Detected:"]                  = "Обнаружено:"
    L["enable Alpha mode"]          = "включить режим альфа"

    -- Profiles
    L["Active:"]                    = "Активный:"
    L["New"]                        = "Новый"
    L["Copy"]                       = "Копировать"
    L["Rename"]                     = "Переименовать"
    L["Delete"]                     = "Удалить"
    L["Export"]                     = "Экспорт"
    L["Import"]                     = "Импорт"
    L["Bind to Spec"]               = "Привязать к специализации"
    L["No spec binding"]            = "Без привязки к спец."
    L["Spec profiles: not available on this client"] = "Профили спец.: недоступно на этом клиенте"
    L["Client"]                     = "Клиент"
    L["Distance from minimap"]      = "Расстояние от миникарты"
    L["Gap between the minimap edge and the button."] = "Отступ между краем миникарты и кнопкой."
    L["Cannot rename the Default profile."]  = "Невозможно переименовать профиль по умолчанию."
    L["Cannot delete Default profile."]      = "Невозможно удалить профиль по умолчанию."

    -- Profile popup dialogs
    L["Create"]                     = "Создать"
    L["Cancel"]                     = "Отмена"
    L["Reset"]                      = "Сбросить"
    L["OK"]                         = "OK"
    L["HideChat - New profile name:"]       = "HideChat - Имя нового профиля:"
    L["HideChat - Copy current profile to:"] = "HideChat - Скопировать текущий профиль в:"
    L["HideChat - Rename profile \"%s\" to:"] = "HideChat - Переименовать профиль «%s» в:"
    L["HideChat - Delete profile \"%s\"?"]    = "HideChat - Удалить профиль «%s»?"
    L["HideChat - Reset all settings to defaults?"] = "HideChat - Сбросить все настройки?"
    L["HideChat - Paste import string:"]    = "HideChat - Вставьте строку импорта:"
    L["HideChat - Export string (copy this):"] = "HideChat - Строка экспорта (скопируйте):"

    -- Reset + commands
    L["Reset All Settings"]         = "Сбросить все настройки"
    L["Key Bindings: ESC > Key Bindings > HideChat"] = "Назначение клавиш: ESC > Назначение клавиш > HideChat"
    L["Hold to Peek: bindable key, shows chat while held"] = "Удерживать для просмотра: назначаемая клавиша, показывает чат"
    L["toggle"]                     = "переключить"
    L["force state"]                = "принудительное состояние"
    L["this panel"]                 = "эта панель"
    L["diagnostics"]                = "диагностика"
    L["detailed debug output"]      = "подробный отладочный вывод"
    L["profiles"]                   = "профили"
    L["restore defaults"]           = "восстановить по умолчанию"

    -- Notifications
    L["Chat hidden"]                = "Чат скрыт"
    L["Chat visible"]               = "Чат виден"

    -- Config buttons
    L["Toggle"]                     = "Переключить"

    -- Tooltips
    L["Status: Hidden"]             = "Статус: Скрыт"
    L["Status: Visible"]            = "Статус: Виден"
    L["Left-click: Toggle chat"]    = "ЛКМ: Переключить чат"
    L["Left-click: Toggle"]         = "ЛКМ: Переключить"
    L["Right-click: Settings"]      = "ПКМ: Настройки"
    L["Middle-click: Quick reply"]  = "СКМ: Быстрый ответ"
    L["Drag: Move button"]          = "Перетащить: Переместить кнопку"
    L["Drag: Reposition"]           = "Перетащить: Изменить позицию"
    L["New whisper!"]               = "Новый шёпот!"

    -- Slash command messages
    L["Profile \"%s\" already exists."]       = "Профиль «%s» уже существует."
    L["Profile \"%s\" imported successfully."] = "Профиль «%s» успешно импортирован."
    L["Export string for \"%s\":"]            = "Строка экспорта для «%s»:"
    L["Profile not found."]         = "Профиль не найден."
    L["Invalid import string."]     = "Недопустимая строка импорта."
    L["Failed to decode import string."]     = "Не удалось декодировать строку импорта."
    L["Failed to parse import data."]        = "Не удалось разобрать данные импорта."
    L["Import data contains no valid settings."] = "Данные не содержат допустимых настроек."
    L["Usage: /hc import HC1:..."]  = "Использование: /hc import HC1:..."
    L["Settings reset to defaults."] = "Настройки сброшены."
    L["No recent whisper to reply to."] = "Нет недавнего шёпота для ответа."

    -- Status command
    L["Profile:"]                   = "Профиль:"
    L["Chat:"]                      = "Чат:"
    L["hidden"]                     = "скрыт"
    L["visible"]                    = "виден"
    L["Mode:"]                      = "Режим:"
    L["Fade:"]                      = "Затухание:"
    L["Opacity:"]                   = "Прозрачность:"
    L["Instance auto-hide: on"]     = "Скрытие в подземельях: вкл"
    L["Inactivity:"]                = "Бездействие:"
    L["Mouseover reveal: on"]       = "Показ при наведении: вкл"
    L["Combat log kept: on"]        = "Журнал боя: вкл"
    L["Raid auto-show: on"]         = "Показ в рейде: вкл"
    L["Whisper sound: on"]          = "Звук шёпота: вкл"
    L["Zone memory: on"]            = "Память зоны: вкл"
    L["Chat addons:"]               = "Аддоны чата:"
    L["on"]                         = "вкл"
    L["Combat:"]                    = "Бой:"
end)

---------------------------------------------------------------------------
-- Traditional Chinese (zhTW) - converted from the Simplified text
---------------------------------------------------------------------------
ns.AddLocale("zhTW", function()
    L["Mouse-over fade duration"]   = "懸停淡入淡出時長"
    L["How long the mouse-over fade in and out takes."] = "滑鼠懸停時淡入和淡出所需的時間。"

    -- Events / screenshot / import (1.8.0)
    L["Events"]                     = "事件"
    L["Auto-hide during cinematics"] = "過場動畫時隱藏"
    L["Auto-hide during pet battles"] = "寵物對戰時隱藏"
    L["Auto-hide in vehicles"]      = "乘坐載具時隱藏"
    L["Hide chat bubbles while hidden"] = "同時隱藏聊天氣泡"
    L["Screenshot without chat"]    = "無聊天截圖"
    L["HideChat - Name for the imported profile:"] = "HideChat - 匯入配置檔案的名稱："
    L["Unknown command - use /hc config for the settings."] = "未知命令 - 請使用 /hc config 開啟設定。"
    L["Only works when an addon takes the shot. For the screenshot key, bind Screenshot without chat."] = "僅當由外掛截圖時生效。截圖按鍵請繫結“無聊天截圖”。"

    -- Settings panel (1.6.x / 1.7.0)
    L["About"]                      = "關於"
    L["Minimap"]                    = "小地圖"
    L["Accessibility"]              = "輔助功能"
    L["Instances"]                  = "副本"
    L["Inactivity"]                 = "閒置"
    L["Whispers"]                   = "密語"
    L["Behaviour"]                  = "行為"
    L["Share"]                      = "分享"
    L["Specialization"]             = "專精"
    L["Commands"]                   = "命令"
    L["Fade"]                       = "淡入淡出"
    L["Opacity"]                    = "不透明度"
    L["Mouse-over"]                 = "滑鼠懸停"
    L["Accent color"]               = "主題色"
    L["or"]                         = "或"
    L["Open Settings"]              = "開啟設定"
    L["Mouse-over opacity"]         = "懸停不透明度"
    L["Peek opacity"]               = "窺視不透明度"
    L["Opens the HideChat settings window."] = "開啟 HideChat 設定視窗。"
    L["0% fully hides the chat, higher values keep it faintly visible."] = "0% 完全隱藏聊天，數值越高越隱約可見。"
    L["Hide the chat after this many seconds without activity."] = "在無活動達到該秒數後隱藏聊天。"
    L["Whispers appear as on-screen text while the chat is hidden."] = "聊天隱藏時，密語以螢幕文字顯示。"
    L["Temporarily hides the chat while a screenshot is taken."] = "截圖時臨時隱藏聊天。"
    L["Pressing Enter reveals the chat so you can type."] = "按下回車鍵顯示聊天以便輸入。"
    L["Restores the hidden/visible state each time you enter a zone."] = "每次進入區域時恢復隱藏/顯示狀態。"
    L["How visible the chat becomes when revealed by the mouse."] = "滑鼠懸停顯示聊天時的可見程度。"
    L["How visible the chat becomes while the peek key is held."] = "按住窺視鍵時聊天的可見程度。"

    -- Keybindings
    L["Toggle Chat Visibility"]     = "切換聊天可見性"
    L["Hold to Peek"]               = "按住窺視"

    -- Config panel title / status
    L["Settings"]                   = "設定"
    L["Hidden"]                     = "已隱藏"
    L["Visible"]                    = "可見"

    -- Config sections
    L["General"]                    = "常規"
    L["Combat"]                     = "戰鬥"
    L["Automation"]                 = "自動化"
    L["Appearance"]                 = "外觀"
    L["Chat"]                       = "聊天"
    L["Zone Memory"]                = "區域記憶"
    L["Compatibility"]              = "相容性"
    L["Profiles"]                   = "配置檔案"

    -- General
    L["Show toggle button"]         = "顯示切換按鈕"
    L["Lock button position"]       = "鎖定按鈕位置"
    L["Reset Position"]             = "重置位置"
    L["Show minimap button"]        = "顯示小地圖按鈕"
    L["Reset Minimap Pos"]          = "重置小地圖位置"

    -- Combat
    L["Auto-hide in combat"]        = "戰鬥中自動隱藏"
    L["Auto-show after combat"]     = "戰鬥後自動顯示"
    L["Auto-show on ready-check / encounter"] = "就緒確認/首領戰自動顯示"

    -- Automation
    L["Auto-hide in instances"]     = "副本中自動隱藏"
    L["Dungeons"]                   = "地下城"
    L["Raids"]                      = "團隊副本"
    L["PvP"]                        = "PvP"
    L["Arenas"]                     = "競技場"
    L["Scenarios"]                  = "場景戰役"
    L["Inactivity timer"]           = "不活動計時器"
    L["off"]                        = "關閉"
    L["Show chat on new message"]   = "收到新訊息時顯示聊天"

    -- Appearance
    L["Fade transition (smooth easing)"]    = "淡入淡出過渡（平滑緩動）"
    L["Fade duration"]              = "淡入淡出時長"
    L["Hidden opacity"]             = "隱藏時透明度"
    L["Show on mouse-over"]         = "滑鼠懸停時顯示"
    L["Mouseover fade-out delay"]   = "滑鼠移開後淡出延遲"
    L["Colorblind mode (high contrast)"]    = "色盲模式（高對比度）"

    -- Chat
    L["Blink button on whisper"]    = "收到密語時按鈕閃爍"
    L["Show whispers while hidden"] = "隱藏時顯示密語"
    L["Play sound on whisper"]      = "收到密語時播放聲音"
    L["Keep combat log visible"]    = "保持戰鬥記錄可見"
    L["Hide chat for screenshots"]  = "截圖時隱藏聊天"
    L["Scroll to recent on unhide"] = "顯示時滾動到最新訊息"
    L["Hide typing area"]           = "隱藏輸入區域"
    L["Show chat on Enter key"]     = "按回車鍵時顯示聊天"

    -- Zone Memory
    L["Remember chat state per zone"] = "按區域記住聊天狀態"
    L["Clear Memory"]               = "清除記憶"
    L["Zone memory cleared."]       = "區域記憶已清除。"

    -- Compatibility
    L["Alpha mode (Chattynator / Prat / ElvUI)"] = "透明度模式 (Chattynator / Prat / ElvUI)"
    L["No third-party chat addons detected"]     = "未檢測到第三方聊天外掛"
    L["Detected:"]                  = "已檢測到:"
    L["enable Alpha mode"]          = "請啟用透明度模式"

    -- Profiles
    L["Active:"]                    = "當前:"
    L["New"]                        = "新建"
    L["Copy"]                       = "複製"
    L["Rename"]                     = "重新命名"
    L["Delete"]                     = "刪除"
    L["Export"]                     = "匯出"
    L["Import"]                     = "匯入"
    L["Bind to Spec"]               = "繫結到專精"
    L["No spec binding"]            = "未繫結專精"
    L["Spec profiles: not available on this client"] = "專精配置: 此客戶端不支援"
    L["Client"]                     = "客戶端"
    L["Distance from minimap"]      = "與小地圖的距離"
    L["Gap between the minimap edge and the button."] = "小地圖邊緣與按鈕之間的間距。"
    L["Cannot rename the Default profile."]  = "無法重新命名預設配置檔案。"
    L["Cannot delete Default profile."]      = "無法刪除預設配置檔案。"

    -- Profile popup dialogs
    L["Create"]                     = "建立"
    L["Cancel"]                     = "取消"
    L["Reset"]                      = "重置"
    L["OK"]                         = "確定"
    L["HideChat - New profile name:"]       = "HideChat - 新配置檔名稱:"
    L["HideChat - Copy current profile to:"] = "HideChat - 複製當前配置檔案到:"
    L["HideChat - Rename profile \"%s\" to:"] = "HideChat - 將配置檔案「%s」重新命名為:"
    L["HideChat - Delete profile \"%s\"?"]    = "HideChat - 刪除配置檔案「%s」？"
    L["HideChat - Reset all settings to defaults?"] = "HideChat - 重置所有設定為預設值？"
    L["HideChat - Paste import string:"]    = "HideChat - 貼上匯入字串:"
    L["HideChat - Export string (copy this):"] = "HideChat - 匯出字串（複製此內容）:"

    -- Reset + commands
    L["Reset All Settings"]         = "重置所有設定"
    L["Key Bindings: ESC > Key Bindings > HideChat"] = "按鍵繫結: ESC > 按鍵繫結 > HideChat"
    L["Hold to Peek: bindable key, shows chat while held"] = "按住窺視: 可繫結按鍵，按住時顯示聊天"
    L["toggle"]                     = "切換"
    L["force state"]                = "強制狀態"
    L["this panel"]                 = "此面板"
    L["diagnostics"]                = "診斷資訊"
    L["detailed debug output"]      = "詳細除錯輸出"
    L["profiles"]                   = "配置檔案"
    L["restore defaults"]           = "恢復預設"

    -- Notifications
    L["Chat hidden"]                = "聊天已隱藏"
    L["Chat visible"]               = "聊天可見"

    -- Config buttons
    L["Toggle"]                     = "切換"

    -- Tooltips
    L["Status: Hidden"]             = "狀態: 已隱藏"
    L["Status: Visible"]            = "狀態: 可見"
    L["Left-click: Toggle chat"]    = "左鍵點選: 切換聊天"
    L["Left-click: Toggle"]         = "左鍵點選: 切換"
    L["Right-click: Settings"]      = "右鍵點選: 設定"
    L["Middle-click: Quick reply"]  = "中鍵點選: 快速回復"
    L["Drag: Move button"]          = "拖拽: 移動按鈕"
    L["Drag: Reposition"]           = "拖拽: 重新定位"
    L["New whisper!"]               = "新密語！"

    -- Slash command messages
    L["Profile \"%s\" already exists."]       = "配置檔案「%s」已存在。"
    L["Profile \"%s\" imported successfully."] = "配置檔案「%s」匯入成功。"
    L["Export string for \"%s\":"]            = "「%s」的匯出字串:"
    L["Profile not found."]         = "未找到配置檔案。"
    L["Invalid import string."]     = "無效的匯入字串。"
    L["Failed to decode import string."]     = "解碼匯入字串失敗。"
    L["Failed to parse import data."]        = "解析匯入資料失敗。"
    L["Import data contains no valid settings."] = "匯入資料不包含有效設定。"
    L["Usage: /hc import HC1:..."]  = "用法: /hc import HC1:..."
    L["Settings reset to defaults."] = "設定已重置為預設值。"
    L["No recent whisper to reply to."] = "沒有最近的密語可回覆。"

    -- Status command
    L["Profile:"]                   = "配置檔案:"
    L["Chat:"]                      = "聊天:"
    L["hidden"]                     = "已隱藏"
    L["visible"]                    = "可見"
    L["Mode:"]                      = "模式:"
    L["Fade:"]                      = "淡出:"
    L["Opacity:"]                   = "透明度:"
    L["Instance auto-hide: on"]     = "副本自動隱藏: 開啟"
    L["Inactivity:"]                = "不活動:"
    L["Mouseover reveal: on"]       = "滑鼠懸停顯示: 開啟"
    L["Combat log kept: on"]        = "保持戰鬥記錄: 開啟"
    L["Raid auto-show: on"]         = "團隊自動顯示: 開啟"
    L["Whisper sound: on"]          = "密語提示音: 開啟"
    L["Zone memory: on"]            = "區域記憶: 開啟"
    L["Chat addons:"]               = "聊天外掛:"
    L["on"]                         = "開啟"
    L["Combat:"]                    = "戰鬥:"
end)

# Changelog

## 2.6.3

### Fixed
- **Community chat and emotes were invisible to HideChat.** Messages from
  Communities channels and text emotes (/dance and the like) are now logged,
  count for the inactivity timer and can alert like their category (Channels,
  Say / Yell).
- **Windows opened later** (a whisper in its own tab, a new window) now react
  to Enter and to a click in their typing area while the chat is hidden, like
  the first ten windows did.

## 2.6.2

### Added
- **Portuguese (Brazil) and Korean** translations (settings language list and
  client language).
- `/hc debug` now shows for every chat frame whether it is shown, visible and
  which parent it has, and lists the chat addon frames it found. That makes
  reports about chat replacements (Chattynator, ElvUI, Glass) much easier to
  follow.

### Fixed
- **Renaming or deleting a profile** no longer throws another character back
  to "Default" without a trace: a renamed profile is followed to its new name,
  only a deleted one falls back to Default.
- **Windows opened while the chat is hidden** (a whisper in its own tab, a new
  window from the menu) are hidden together with the chat and come back with it,
  instead of staying on screen or staying closed.
- **Statistics counted a hide at every login**, because the chat is put back as
  it was at logout. That restore is no longer counted.

### Changed
- HideChat is now distributed through Wago.io and GitHub only. The CurseForge
  references (TOC fields, README, license) were replaced.

## 2.6.1

### Fixed
- **Importing a profile under the name of the profile in use** was lost: the
  imported settings were not applied and the running settings overwrote them at
  logout. The import is now applied at once.
- **Presets did nothing with the chat mode on "Show" or "Hide"**, because all
  of them are automatic triggers. Applying a preset now switches to Automatic
  (and "Undo last preset" switches back).
- **Mouse-over reveal blinked** when the cursor came back over the chat while the
  fade-out delay was still running. It simply stays revealed now.
- **Showing the chat with another dock tab open** (General closed) skipped the
  tab refresh that 2.5.6 limited to chat replacements. Any open Blizzard chat
  window counts again.
- **Import strings with "nan" or "inf" numbers** are rejected instead of
  reaching the settings.
- The "Spec N > profile" message after binding a profile to a specialization is
  translated.

## 2.6.0

### Changed
- **Behavior page follows the chat mode.** Combat, instance, inactivity, event
  and zone-memory options only act in Automatic mode. With "Show" or "Hide"
  selected they are now greyed out and a note says so, instead of being
  switches that silently do nothing. They follow the mode when it is changed
  with the button or a key while the window is open.
- **Short explanations for options that had none:** typing area, combat log,
  scroll to recent, chat bubbles and Alpha mode. They also show up in the
  settings search. Translated into all supported languages.

## 2.5.6

### Fixed
- **Chat replacements such as Chattynator: the Blizzard chat could come back
  when the chat was shown.** HideChat re-selects the open chat tab after showing
  the chat; that also reopened ChatFrame1 when the replacement keeps it closed.
  The tab is only re-selected now if the Blizzard chat was actually open before.
- **Chat addons that create their frames late** (after HideChat's list of chat
  elements was built) were skipped until some setting changed or another addon
  loaded, so they stayed visible when hiding. The list now notices them at once.
- **Chat hidden at login, chat addon appears afterwards.** When the chat was
  already hidden (saved state, "always hidden") before Chattynator built its
  frames, those frames were never hidden. HideChat now checks again after
  addons load, on entering the world and once a second for the first minute,
  and hides the newcomers too.
- **Mouse-over reveal with such addons.** The hover zone of Chattynator, ElvUI
  and Glass panels is now picked up when the panel appears, not only if it
  already existed at login, and follows its moves and resizes from then on.

## 2.5.5

### Fixed
- **Changing "Alpha mode" or "Hidden opacity" while the chat was hidden could
  leave it stranded** (invisible after "show", or clicks passing through the
  chat windows). The frames are now taken back with the method that hid them
  and parked again with the new one; the chat stays hidden meanwhile.
  Hide reasons (combat, instance, ...) are no longer dropped by that switch.
- **Cut-off text in non-Latin languages.** Alert toasts, the button tooltip,
  keywords, muted names, rule texts and profile names were shortened by bytes,
  which broke Cyrillic, Chinese and accented characters in half. They are
  shortened by characters now.
- **Upper/lower case in other languages.** Section titles showed "üBERBLICK" /
  "APERçU", and keywords, muted names, log search and settings search missed
  matches that differed only in the case of an umlaut, accent or Cyrillic
  letter.
- **"Reset page" while the settings search is open** reset the page behind it
  without showing it. The button is disabled while searching.
- **Enter in the profile name dialogs** (new, copy, rename, import) now
  confirms them.

## 2.5.4

### Fixed
- **Showing the chat jumped back to the General tab.** Every unhide re-selected
  tab 1; the tab that was open (Trade, a whisper tab, ...) is kept now.
- **Typing "/" (or any key that opens the box with text) while the chat was
  hidden opened an empty box.** The text the key asked for is passed on when
  the chat is revealed and the box is opened again.

## 2.5.3

### Fixed
- **Typing area still vanished with "Hide typing area" off** (classic chat
  style, "Show chat on Enter" off). Clicking the box while the chat is hidden
  takes the focus away, and Blizzard's own handler then closes the box; 2.5.2
  did not notice that and never put it back. The box now stays on screen when
  the option is off (it just does not start typing), and with the option on it
  returns together with the chat.

## 2.5.2

### Fixed
- **Typing area stayed on screen while the chat was hidden, and could vanish
  for good.** "Hide typing area" is now on by default (new profiles; an
  existing profile keeps its choice - Settings -> Windows). When typing is
  blocked while hidden ("Show chat on Enter" off), the box that was closed
  by the click now comes back together with the chat in the classic chat
  style; before, it stayed gone until the next reload.

## 2.5.1

### Fixed
- **Endless new chat tabs when moving the cursor** (reported on Steam Deck).
  The mouse-over reveal and the hold-to-peek key brought back every parked
  chat window, including the unused ones (windows 3-10), and Blizzard's chat
  treats a freshly shown window as a new tab. Only windows that were open
  before hiding are shown again now.

## 2.5.0

### Added
- **Language selection** (Display -> Language, or `/hc lang <code|auto>`). Pick
  any supported language independent of the game client; "Auto" follows the
  client. The choice is account-wide and applied after a reload (the addon
  offers to reload for you).
- **Traditional Chinese (zhTW)** - converted from the Simplified text, so
  wording may differ slightly from the game's own terms. Supported languages
  now: English, Deutsch, Espanol (ES/MX), Francais, Italiano, Russian,
  Chinese (Simplified and Traditional). Other clients (Portuguese, Korean)
  show English until translations are added.

### Changed
- Translations are now switchable language blocks, and every text that was
  computed once at load (category names, presets, rule conditions, page titles,
  key-binding names, popups, command help) is refreshed when the language is
  applied.

Note: Cyrillic and Chinese text only displays correctly if the client font has
those glyphs (clients in that language do).

## 2.4.0

### Added
- **Icon button style - and it is the new default.** The toggle button is a
  small neat icon again instead of a wide text box. Its border shows the state
  (accent = visible, red = hidden, amber = new message), the icon is greyed out
  while the chat is hidden, and a small "A" marks automatic mode. Mode, reason
  and unread count are in the tooltip and in the unread badge.
- **Choose your own icon**: eight stock icons to pick from, or any texture path
  or file ID (`Interface\Icons\INV_Misc_Note_01` / `134400`) on the Buttons page.
- The Pill, Bubble (the classic look) and Orb styles stay available there.

## 2.3.0

### Changed
- **The chat button is now a three-way mode switch: show / hide / automatic.**
  Left-click steps through *Always shown* -> *Always hidden* -> *Automatic*;
  the mode is saved and stays until you change it.
  - *Always shown*: the chat stays visible - combat, instances, cinematics, the
    inactivity timer and rules cannot hide it.
  - *Always hidden*: nothing reveals the chat on its own (no ready-check, no
    messages, no combat end). Mouse-over, peek, typing and alerts still work.
  - *Automatic*: the previous behaviour - triggers, rules and timers decide.
    Switching back re-checks combat, instance and rules at once.
- The toggle key and `/hc` flip between *shown* and *hidden*; `/hc show`,
  `/hc hide` and `/hc auto` (or `/hc mode ...`) set a mode directly. New key
  binding "Chat mode" cycles like the button.
- The Pill button shows the mode as its title and the state / reason below it;
  the Orb shows an "A" while automatic. The Dashboard has a Show / Hide /
  Automatic switch, Behavior has a "Chat mode" option.
- Replaces the "Manual show stays visible" option of 2.1.0: *Always shown* does
  that and more.

## 2.2.0

### Fixed
- **Clicking the toggle button could appear to do nothing.** The button's default
  position lies inside the chat area, so after hiding the chat the cursor was
  still "over the chat" and the mouse-over reveal brought it straight back. The
  cursor on the toggle button no longer counts as hovering the chat.
- A problem while building one button style can no longer disable the button's
  click handling; the bubble is used as a fallback.

### Added
- **New toggle button design.** Three styles to pick from on the Buttons page,
  with live previews: *Pill* (state word plus the reason below it - "Hidden /
  Combat", "3 unread", "Do not disturb", "Pinned"; coloured border), the
  classic *Bubble*, and a small *Orb*. All follow the accent colour, the
  attention blink and colorblind mode. The new default is Pill.
- **Fade the button when idle** - dims it until you hover it or a message arrives.
- **Quiet hours** - do not disturb switches on by itself in a time window such
  as `22:00-06:00`.
- **Muted senders** - messages from these names are logged but never alert or
  count as unread.
- **Search in the message log.**
- Settings: section captions now carry a rule line, the window header has an
  accent marker, invalid time input is flagged in red.

### Changed
- The attention blink is now part of the normal button painting, so every
  button style (and the minimap button) blinks the same way.

## 2.1.0

### Fixed
- **A chat you showed yourself hid again a few seconds later.** The inactivity
  timer (5 s by default) did not distinguish between a chat it could hide and one
  you had just shown on purpose. Showing the chat by button, key, `/hc show` or
  the API now *pins* it: the timer leaves it alone until you hide it again.
  Combat, instances, cinematics and rules still hide it. Switch it off under
  Behavior -> Inactivity -> "Manual show stays visible".

### Added
- **Do not disturb** - silences alerts, sounds, blinking and keyword peeks while
  messages are still logged and counted. Switch: Messages page, Dashboard tile,
  `/hc dnd`, key binding.
- **Selectable alert sounds** (whisper, raid warning, toast, ping, off) for
  alerts and for keyword hits, with a preview when you pick one.
- **Time-of-day rule condition** - e.g. `22:00-06:00` (wraps over midnight,
  local time).
- Three more Dashboard quick switches (do not disturb, message log, keyword peek).
- Tooltip and Dashboard show when do-not-disturb is on.

### Changed
- The sound for Battle.net whispers now follows the alert sound setting.

## 2.0.0

A ground-up rework. The proven hide / show engine is kept; everything around
it was rebuilt as modules, and the settings window was redesigned from scratch.
Existing settings, profiles, button positions and spec bindings carry over.

### Added
- **Dashboard** - live state with the reasons keeping the chat hidden, quick
  switches, presets, statistics (times hidden, time hidden, missed messages,
  what hides the chat) and a health check (key bindings, chat addons, rules).
- **Rules engine** - own "when <condition> then <action>" triggers. Conditions:
  in combat, mounted, flying, rested area, AFK, dead or ghost, solo / party /
  raid, PvP flagged, instance type, zone name contains (each with NOT).
  Actions: hide while true, show once, keep visible while true. Up to 20 rules,
  templates, reordering, live "active now" state.
- **Visibility locks** - "keep visible" rules (and `HideChatAPI.KeepVisible`)
  postpone every automatic hide and re-apply the pending ones when released.
- **Message log** with category filters, mentions, click-to-reply, copy and an
  unread counter on the buttons (badge) and the tooltip. Optional persistence
  between sessions (off by default).
- **Message categories** (whispers, Battle.net, guild, party, raid, instance,
  say / yell, channels, system) with three switches each: *Log*, *Alert* and
  *Activity*. The activity switch replaces the old hard-coded list of events
  that revived an inactivity-hidden chat.
- **Keywords** and own-name mentions: alert, distinct sound, optional short
  peek of the chat.
- **Alerts as toasts** (click to reply) next to the old on-screen text style.
- **Managed chat windows** - leave individual windows alone.
- **Presets** (Immersive, Raider, Social, Minimal, Streamer) with undo.
- **Settings search**, per-option "modified" marker, right-click to reset an
  option, "reset page", settings window scale.
- Button size / opacity / badge options.
- New key bindings: message log, quick reply, settings.
- New commands: `/hc log`, `preset`, `rules`, `reasons`, `stats`, `help`;
  `/hc config <page>` opens a page directly.
- `HideChatAPI` (API version 1) for other addons.
- **Diagnostic report** (Tools page / `/hc debug`) including changed settings,
  rules, managed frames and collected errors.
- Export format `HC2:` (length-prefixed, carries lists such as rules and
  keywords). `HC1:` strings from older versions still import.

### Changed
- Source split into `Core/`, `Modules/` and `UI/`; all modules talk through a
  central event dispatcher and callbacks. A failing handler can no longer stop
  the others.
- Settings window: new layout, dashboard-first navigation grouped into
  Overview / Chat / Interface / Data, header search, footer with profile
  switcher. The accent colour now re-themes the open window instead of
  rebuilding it.
- "Show whispers while hidden" is now **Show alerts while hidden** and covers
  every category marked *Alert* (defaults keep the old whisper behaviour).
- The inactivity timer no longer creates a timer object per chat message.
- Imports are validated per setting (types, ranges, list sizes, rule fields)
  and the decoder is bounded in size and depth.
- "New" profile now starts from the defaults; "Copy" clones the active one.

### Fixed
- **Profiles shared their tables.** Sub-tables such as the instance types were
  shared between profiles, so changing one profile changed others.
- **The hidden state and recent changes could be lost.** The settings were
  loaded from a profile snapshot that was only refreshed when the settings
  window closed, so the saved hidden state (and options changed without
  closing the window) could revert after a reload. Settings are now written
  through to the active profile immediately and flushed on logout.
- **A short combat could leave the chat hidden.** A hide that was still fading
  out ignored the "show" request; the fade finished and parked the chat. A
  pending hide is now cancelled by show / toggle / reason release.
- The chat-opened hook only used `ChatFrame_OpenChat`; 12.x moved the function
  to `ChatFrameUtil` and keeps the old name as an alias, so both are hooked.
- The LibDataBroker icon path lost its backslashes.
- Message text is only touched after checking for "secret" values (12.x), so
  restricted chat can no longer raise errors.
- Corrupt or partial saved variables are repaired at login instead of failing.

### Notes
- Verified with the API linter and a scripted mock of the WoW environment
  (load, login, hide / show, rules, messages, settings pages, profiles,
  import / export, migration from 1.9.5, a Classic Era client). It has not
  been run inside a real game client yet.

## 1.9.5

### Changed
- **Settings window redesign.** Same options, new look:
  - **Section cards.** Each section is now one outlined surface with inset
    dividers instead of a stack of loose full-width stripes. Section captions
    are a light label with an accent marker; the rule under them is gone.
  - **Sidebar with a brand block.** The HideChat bubble mark, name and version
    sit at the top of a full-height sidebar; the active page is an inset pill
    with an accent edge, and the old title bar is gone.
  - **Page header.** The current page's name is the window title, with the
    live status pill and close button next to it.
  - **Controls.** Larger switches with an outline, sliders with a thicker
    track, a light thumb and the value on a tinted chip, instance-type chips
    with an accent outline when on, and slightly taller buttons.
  - The status hero on General is a bordered panel; the profile selector and
    its New / Copy / Rename / Delete buttons share one card.
- The window is 20 px wider to make room for the sidebar, so the content
  area keeps its width.

## 1.9.4

### Fixed
- **The minimap button's icon sat off-centre in its gold ring.** The ring
  art does not sit in the middle of its texture file, and centring the
  texture pushed the ring up and to the left of the icon. The button now uses
  the standard minimap-button layout, with a round dark disc behind the icon
  and a round hover glow instead of a square one.
- **The minimap button sat on top of the map.** It was placed at a fixed
  78 px from the centre, which is inside the map on anything bigger than
  the old Classic minimap. It is now measured from the live minimap size and
  always sits outside the edge, including on square or partly square
  minimaps (SexyMap, ElvUI) and after the minimap is resized.
- Dragging the minimap button followed the cursor at a skewed angle on a
  scaled minimap.

### Added
- **Distance from minimap** slider (General → Minimap, 0-30 px, default 8)
  to move the button further out when a minimap skin has a thick border.

## 1.9.3

### Changed
- **Updated for the current patches of every client.** Retail lists both
  12.1.0 (`120100`) and the upcoming 12.1.5 (`120105`), so the addon stays
  current on live, on the PTR and on the day 12.1.5 releases. Forever beta
  build 1.60.1.70009 still reports `16001` and needs no change.
- **Cataclysm Classic and Wrath Classic load without "out of date".** Cata
  shares `HideChat_Classic.toc` with Mists but was missing from its interface
  list, and Wrath Classic (`30405`) was missing next to Titan Reforged. Both
  are listed now, and the fallback `HideChat.toc` covers every version.
- The addon list descriptions name the clients each TOC now serves.

## 1.9.2

### Added
- **Support for World of Warcraft: Forever (patch 1.60.1, interface 16001).**
  The addon ships a `HideChat_Camelot.toc` and an identical
  `HideChat_Forever.toc` - the flavor suffix is documented as `_Camelot`
  while the addon build tools expect `_Forever`, so the client finds a
  manifest either way - and the fallback `HideChat.toc` now lists every
  supported interface version.
- The settings now adapt to the client instead of assuming retail. Triggers
  a client does not have are probed at login and their rows disappear:
  **pet battles** and **vehicles** (neither exists on Forever or Classic
  Era), the **Scenarios** instance chip, and the **specialization** profile
  binding, which now needs a client that actually reports specializations
  rather than just exposing the API.
- About shows the detected client (flavor, version and interface number),
  and `/hc debug` reports it together with the triggers this client cannot
  fire - useful when a bug report arrives from a new flavor.

### Fixed
- The number of chat windows is read from the client instead of assuming the
  constant exists, so a client line that drops or renames it cannot break
  hiding, the edit-box hooks or the mouse-over detectors.

## 1.9.1

### Fixed
- **Overlapping auto-hide conditions cancelled each other out.** Each trigger
  used its own boolean, and whichever fired second never recorded itself
  because the chat was already hidden. Ending the first condition then
  revealed the chat while the second was still true — a cinematic during
  combat, for instance, put the chat back in the middle of the fight. Hiding
  is now reason-based: the chat stays hidden while any condition holds and
  only returns once the last one is released.
- A ready check left its "auto-shown" marker set when the group never pulled.
  Hiding and showing the chat by hand in between did not clear it, so the
  next encounter hid the chat unexpectedly. It is cleared on every manual
  toggle now.
- Interrupting the mouse-over fade by toggling the chat could leave it dimmed
  at a partial opacity in reparent mode, since reparenting alone never
  touches alpha.

### Changed
- `/hc debug` reports the active hide reasons instead of four separate flags.

## 1.9.0

### Added
- **The mouse-over reveal now fades** instead of popping in and out, with a
  new **Mouse-over fade duration** slider (Appearance → Mouse-over, 0 turns
  the animation off). Defaults to a quarter second.

### Fixed
- In reparent mode the mouse-over left the chat frames at the mouse-over
  opacity. Unhiding afterwards with fading switched off kept the chat dimmed
  instead of fully visible.

Thanks to **malven3189565** for the suggestion.

## 1.8.1

### Fixed
- **"Show chat on new message" made it impossible to keep the chat hidden.**
  The option revived the chat after *any* hide, so on busy realms an incoming
  channel message reopened it instantly. It now only revives a chat that the
  inactivity timer hid — which is what it sits next to in the options. A
  deliberate hide via the button, keybind or `/hc hide` stays hidden.
- **The fade was invisible together with chat addons such as Prat.** Our
  SetAlpha guard only engaged once the chat counted as hidden, which happens
  *after* the fade. Until then the other addon overwrote every animation step,
  so the chat appeared to jump straight between visible and hidden. The guard
  is now active during the fade as well.
- Fading in no longer flashes at full alpha for one frame before starting.

Thanks to **alven3189565** for the report.

## 1.8.0

### Fixed
- "Hide chat for screenshots" never fired for the normal screenshot key. It
  hooked the Lua `Screenshot()` function, but the default key is an engine
  binding that bypasses Lua entirely. There is now a **Screenshot without
  chat** keybind that drives the whole sequence itself. The old option
  remains for addons that call `Screenshot()` and is labelled accordingly.

### Added
- Auto-hide during **cinematics and movies**, **pet battles** and **while in a
  vehicle** — each a separate switch on the Automation page.
- Option to hide the **chat bubbles** along with the chat window.
- Importing a profile now asks for the name to store it under instead of
  silently naming it "Imported HH:MM".
- Broker (LibDataBroker) launcher, so displays such as Titan Panel or
  ChocolateBar can show and toggle HideChat. Registers only when another
  addon already provides the library; no library is shipped.
- TOC metadata: license, website, category and localized titles.

### Changed
- An unrecognised `/hc` argument now points at the settings panel instead of
  silently toggling the chat. Everything configurable lives in the UI.

### Performance
- The chat element list is cached instead of being rebuilt on every hide,
  show, mouse-over and peek; it is refreshed when another addon loads.
- The minimap fallback check stops early when the minimap button is disabled.

## 1.7.1

### Localization
- Completed the translations for the redesigned settings panel. 27 strings
  (section titles, option descriptions, accent colors, the new opacity
  sliders and the Blizzard options entry) existed only in German and showed
  up in English for every other client language. Español, Français, Italiano,
  Русский and 简体中文 are complete again.

### Performance
- The minimap button no longer runs a per-frame script when it is not being
  dragged.
- The mouse-over detector is throttled instead of testing every frame.
- Recalculating the hover zones is debounced, so a burst of chat window
  movements results in a single update.

### Packaging
- Added README, CHANGELOG, LICENSE and `.pkgmeta`.

## 1.7.0

- Updated for **patch 12.1.0 (Midnight)** — interface `120100`.
- Classic Era `11509`, Wrath/Titan Reforged `38002`.
- Hardened every reparenting call. Patch 12.1.0 makes `SetParent` raise an
  error when an object would implicitly gain "Forbidden Aspects", which could
  otherwise abort a hide/show pass halfway through and leave the chat
  partially hidden.

## 1.6.3

- **Fixed:** sending a message or a slash command was not detected, so the
  chat hid again immediately. Blizzard clears the edit box and drops focus
  before addon hooks run, so the decision is now deferred by one frame and
  backed by a separate "did the user type anything" signal. Slash commands
  and shift-clicked item links count as well.
- **Fixed:** the mouse-over reveal used one bounding box spanning all chat
  windows, so with an undocked window the chat appeared when the cursor
  crossed unrelated parts of the screen. Every undocked window now has its
  own hover zone.

Thanks to **AndyPandy44** for both reports and the detailed analysis.

## 1.6.2

- **Fixed:** importing a profile stored the entire decoded payload, so a
  corrupt or crafted string could overwrite the profile table itself and
  destroy every stored profile. Imports are now restricted to known settings
  with matching value types.
- **Fixed:** quick-reply used `/w` for Battle.net whispers, which never
  reaches the recipient. It now uses `/bnwhisper`.
- Settings are reachable via **ESC → Options → AddOns → HideChat**.
- The settings panel is built on first use instead of at login.

## 1.6.1

- Added sliders for the mouse-over and hold-to-peek opacity.
- The inactivity timer can be set up to 3 minutes.

Thanks to **AndyPandy44** for the suggestions.

## 1.6.0

- Rebuilt the settings panel: sidebar navigation with icons, per-option rows
  with animated toggle switches, descriptions for the less obvious options
  and six selectable accent colors.

## 1.5.6

- TBC Anniversary `20506`, Wrath/Titan Reforged `38001`.
- The zone-change handler no longer schedules work when zone memory is off.

## 1.5.5

- **Fixed:** `/hc import` could never work — the command handler lowercased
  its argument, corrupting the case-sensitive import string.
- **Fixed:** Chattynator was detected through a frame that does not exist,
  so it never showed up in the status output and the mouse-over area was not
  aligned to it.
- The toggle and minimap buttons follow the selected accent color.

## 1.5.4

- Updated for **patch 12.0.7 (Midnight)** — interface `120007`.

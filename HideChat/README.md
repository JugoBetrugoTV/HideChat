# HideChat

Hide and show the World of Warcraft chat with a slash command, keybind, minimap
button or a movable on-screen button - and let rules, triggers and a message
log take care of everything in between.

Works on Retail (Midnight), World of Warcraft: Forever (patch 1.60.1) and
every current Classic flavor.

## Features

**Hiding and showing**
- **Chat mode** - the button steps through *always shown*, *always hidden* and
  *automatic* (triggers, rules and timers decide); the choice is saved.
- Toggle via `/hc`, a keybind, the minimap button, the addon compartment or a
  draggable on-screen button - a small icon by default (pick one of eight or your
  own texture), or pill, classic bubble, orb - that shows the state and the
  unread count.
- **Hold to Peek** - reveals the chat only while the key is held.
- **Screenshot without chat** - hides the chat, takes the shot, restores it.
- **Mouse-over reveal** - fades the chat back in under the cursor; every
  undocked window has its own hover zone.
- Smooth fading, hidden / mouse-over / peek opacity, reparent or alpha mode
  (alpha mode for Chattynator, Prat, ElvUI and Glass).
- Choose which chat windows are managed; leave the others alone.

**Automation**
- Built-in triggers: combat, instances (per type), cinematics, pet battles,
  vehicles, ready-check / encounter, inactivity timer, per-zone memory.
- **Rules** - your own "when ... then ..." triggers: in combat, mounted,
  flying, in a rested area, AFK, dead, solo / party / raid, PvP flagged, inside
  an instance type, zone name contains, time of day (e.g. `22:00-06:00`). Actions: hide while true, show once,
  or keep the chat visible while true (postpones every automatic hide).
  Up to 20 rules, with a NOT switch and ready-made templates.
- Everything is reason based: overlapping triggers cannot cancel each other.

**Messages**
- One capture point classifies chat into nine categories. For each category
  choose whether it is **logged**, **announced** while hidden, and counts as
  chat **activity** (inactivity timer / revive).
- **Message log** window with filters (whispers, guild, group, public,
  mentions), click-to-reply, copy to clipboard and an unread counter.
- **Keywords** and your own character name raise alerts, play their own sound
  and can briefly peek the chat.
- Alerts as toasts (click to reply) or classic screen text; selectable alert and
  keyword sounds, button blink and quick reply (middle-click).
- **Do not disturb** mutes alerts while everything is still logged and counted;
  optional quiet hours switch it on by itself. Senders can be muted.
- The log lives in memory; storing it between sessions is opt-in.

**Interface**
- Settings window with a dashboard, live status, quick switches, presets,
  statistics (what hides the chat, how long, what you missed), a health
  check, **settings search**, per-option "modified" markers and right-click
  reset, per-page reset, six accent colors, window scale, colorblind mode.
- Profiles per character with spec binding, five built-in presets
  (Immersive, Raider, Social, Minimal, Streamer) with undo, and import /
  export (`HC2:` strings; old `HC1:` strings still import).
- Localized in English, Deutsch, Espanol (ES/MX), Francais, Italiano, Portugues (BR), Korean,
Russian, Chinese (Simplified and Traditional). The language can be chosen in the settings
(Display -> Language) independent of the game client.

## Supported clients

| Client | Patch | Interface | TOC file |
| --- | --- | --- | --- |
| Midnight (Retail) | 12.1.0 / 12.1.5 PTR | 120100, 120105 | `HideChat_Mainline.toc` |
| Forever (Beta) | 1.60.1 | 16001 | `HideChat_Camelot.toc` + `HideChat_Forever.toc` |
| Mists of Pandaria Classic | 5.5.4 | 50504 | `HideChat_Classic.toc` |
| Cataclysm Classic | 4.4.2 | 40402 | `HideChat_Classic.toc` |
| Wrath / Titan Reforged | 3.8.0 | 38002 | `HideChat_Wrath.toc` |
| Wrath Classic | 3.4.5 | 30405 | `HideChat_Wrath.toc` |
| Burning Crusade (Anniversary) | 2.5.6 | 20506 | `HideChat_TBC.toc` |
| Classic Era | 1.15.9 | 11509 | `HideChat_Vanilla.toc` |

Forever ships with two identical TOC files because the flavor suffix is
documented as `_Camelot` while the addon build tools expect `_Forever`; the
client loads whichever one it asks for. One of them can be deleted once the
name is final.

Options for systems a client does not have (pet battles, vehicles, scenarios,
specialization profiles, some rule conditions) are probed at load and simply
not shown.

## Commands

| Command | Effect |
| --- | --- |
| `/hc` or `/hidechat` | Toggle the chat |
| `/hc show` / `/hc hide` / `/hc auto` | Set the chat mode (`/hc mode <show\|hide\|auto>`) |
| `/hc config [page]` | Open the settings (`dashboard`, `display`, `behavior`, `rules`, `messages`, `windows`, `buttons`, `profiles`, `tools`) |
| `/hc log` | Message log |
| `/hc dnd` | Toggle do not disturb |
| `/hc preset [name \| undo]` | List / apply / undo a preset |
| `/hc rules` | List rules and whether they are active |
| `/hc reasons` | What currently keeps the chat hidden |
| `/hc stats` | Statistics |
| `/hc status` / `/hc debug` | Short status / full diagnostic report |
| `/hc export [profile]` / `/hc import <string>` | Share profiles |
| `/hc reset` | Restore defaults |
| `/hc help` | Command list |

Settings are also reachable via **ESC -> Options -> AddOns -> HideChat**.
Keybinds (toggle, peek, screenshot, message log, quick reply, settings) live
under **ESC -> Key Bindings -> HideChat**.

## For addon authors

`HideChatAPI` (API version 1) is a global table:

```lua
HideChatAPI.Toggle() / Show() / Hide() / IsHidden()
HideChatAPI.HideFor("myreason") / ShowFor("myreason")           -- reason based, namespaced
HideChatAPI.KeepVisible("myreason") / ReleaseVisible("myreason")
HideChatAPI.GetUnread(), OpenLog(), OpenSettings([page]), GetProfile(), ApplyPreset(key)
HideChatAPI.RegisterCallback(owner, "STATE_CHANGED" | "REASONS_CHANGED" | "UNREAD_CHANGED" | "PROFILE_CHANGED", fn)
```

Message text is deliberately not exposed through callbacks.

## Source layout

```
Core/      Init (client detection, helpers), Events (dispatcher, callbacks,
           modules), Serializer, Database (defaults, profiles, presets),
           Engine (hide / show / fade / reasons / locks), Core (slash
           commands, API, bootstrap)
Modules/   Automation, Inactivity, Mouseover, EditBox, Messages, Rules, Stats
UI/        Widgets (theme + controls + page layout), Toast, Buttons,
           LogWindow, Config (window + search), Pages/*
Locales/   strings added in 2.0.0 (Localization.lua holds the older ones)
```

## Installation

Install through the [Wago Addons app](https://addons.wago.io/addons/Q6aqbj6W)
(search for "Hide Chat"), or drop the `HideChat` folder into
`World of Warcraft/_retail_/Interface/AddOns/` - or the matching folder for
your client, for example `_classic_era_` for Classic Era or the Forever
install directory.

## Author

JugoBetrugoTV

See [CHANGELOG.md](CHANGELOG.md) for release notes and [LICENSE](LICENSE) for
usage terms.

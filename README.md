# Gladius Reloaded

Gladius Reloaded is a modular arena UI for Retail, Mists of Pandaria Classic,
and Burning Crusade Anniversary. It uses one Lua codebase with client-specific
TOCs.

## Client files

- `GladiusReloaded_Mainline.toc`: Retail
- `GladiusReloaded_Mists.toc`: Mists of Pandaria Classic
- `GladiusReloaded_TBC.toc`: Burning Crusade Anniversary

Install the complete `GladiusReloaded` folder in the selected client's
`Interface/AddOns` directory.

Downloads: [GitHub releases](https://github.com/JugoBetrugoTV/GladiusReloaded/releases)
and [Wago.io](https://addons.wago.io/addons/gladius-reloaded).

## Implemented modules

- secure arena frames with left-click target and right-click focus
- arena pet health bars driven by Blizzard's unit watch
- self-identifying enemy dispel tracking (combat-log clients)
- castbars with Retail secret-value guards
- DR, PvP trinket and racial tracking with native Retail and Classic paths
- interrupt-lockout display over the class icon (combat-log clients)
- chat announcements for enemies, specs, drinking, low health and resurrects
- important buffs and crowd-control/dispel debuffs
- target, focus, range, specialization and healer indicators
- safe AceDB profiles, layout presets, import/export, backups and migration from `GladiusCoreDB`
- test mode and a fully AceConfig/AceGUI-based configuration window

## Commands

- `/gr` or `/gladiusreloaded`: open configuration
- `/gr test`: toggle simulated arena opponents
- `/gr unlock` and `/gr lock`: change frame movement
- `/gr reset`: reset the active profile
- `/gr diag`: report which frames the client and other addons are drawing
- `/gr castdebug`: report what reached the cast bar during the last match

The legacy `/gc` alias remains available.

The settings do not depend on the minimap button. They can also be opened from
any LibDataBroker display (Titan Panel, ChocolateBar, ElvUI data texts and
similar; left click opens the settings, right click toggles test mode), from the
game's Options -> AddOns list, and from the add-on compartment.

## Event callback contract

Callbacks receive `(owner, eventName, ...)`. A colon-defined handler declares
`function Module:Handler(eventName, ...)`; `self` already occupies the owner
argument.

## Performance

There is no permanent global `OnUpdate`. Cast progress updates only while a
readable cast is active. Range and compact cooldown text use owner-bound timers
only while their corresponding feature is active.

## Retail restrictions

Retail combat values may be protected or secret. Every module must guard such
values through `API:IsSecret` before comparison, arithmetic, formatting, table
indexing or conditional branching. Unsupported information degrades safely.
Version 0.13.0 removes generic enemy cooldown rows and keeps the focused arena-frame feature set in one cross-version codebase.

Version 0.14.0 adds the explicitly requested minimap/configuration launchers, an AddOn Settings redirect, original artwork and procedural category glyphs. Supported clients remain Retail 12.0.7, Mists of Pandaria Classic 5.5.4 and Burning Crusade Classic 2.5.6.

Version 0.14.1 keeps secure arena frames visible during the preparation phase even when Blizzard specialization data arrives late, and restores that state after reloading in the preparation room.

Version 0.14.2 removes the redundant profile-wide enable switch that could suppress an otherwise enabled ArenaFrames module. Arena state, opponent state and module state are authoritative.

Version 0.14.3 adds the explicitly requested one-time Retail preparation-room reload gate. Its non-dismissible dialog records completion before invoking ReloadUI, preventing a reload loop; Classic clients do not enable the gate.

Version 0.15.0 adds player-interrupt readiness colors on castbars, composable opponent/range/connection opacity, stealth and Feign Death presentation, party-target markers, combat status, target-of-target text and arena-frame tooltips.

Version 0.19.0 updates all client metadata for 18 July 2026 (Retail 12.0.7,
TBC Anniversary 2.5.6 and MoP Classic 5.5.4). It ports
the reference fixes for delayed `ARENA_OPPONENT_UPDATE` unit availability,
stale stealth/Feign Death state, MoP trinket fallback and castbar stop events,
and the current TBC interrupt list.

Version 0.20.0 adds the combat suite: aura and immunity highlights, class-icon
auras, party trinkets and class icons, party Big Debuffs, healer CC alerts,
arena nameplates, Shadowsight timing, separate Sap/combat widgets,
category-based aura sorting, party target text, secure arena click-through
handling and party-frame anchors for ElvUI, Cell, Grid2, DandersFrames and
VuhDo.

Version 0.20.1 fixes out-of-range arena unit events in Widgets and adds DR
severity display and protected Retail Blizzard-DR mirroring.

Version 0.21.0 replaces the settings window with the Obsidian interface:
a wider grouped navigation, searchable configuration paths, flat module cards,
compact modern controls, responsive columns and a dedicated live arena preview.

Version 0.21.1 removes the legacy settings implementation, adds live module
status indicators, visually groups disabled module controls and protects full
profile resets with an in-window confirmation step.

Version 0.21.2 fixes the minimap launcher geometry on Retail, MoP Classic and
TBC Anniversary by using the native Blizzard/LibDBIcon border alignment.

Version 0.21.3 removes the invalid channel-interrupted cast event, retains
channel cleanup through the supported stop event and makes event registration
transactional when the game rejects an event.

Version 0.21.4 makes arena rows reliable secure unit buttons: left click targets
the arena opponent and right click sets focus, matching ArenaCore's proven
SecureUnitButtonTemplate setup.

Version 0.22.0 replaces all visual presets with one original Gladius layout:
160x40 bars, a left class icon, right trinket and racial icons, left-growing DR
icons and the original castbar geometry and media. The custom settings window
has been removed and replaced by embedded AceConfig/AceGUI controls with AceDB
and AceDBOptions profile management.

Version 0.22.1 moves the complete AceConfig tree into an exclusive custom
AceGUI control center. It uses a Gladius-themed window and themed Ace widgets
without registering a panel in Blizzard's AddOn Settings interface.

Version 0.22.2 fixes custom AceGUI font initialization and follows ArenaCore's
Midnight event path by avoiding legacy combat-log registration. Unsupported
native events are rejected transactionally without disabling their module.

Version 0.22.3 restores every layout-independent control from the 0.21.4
control center inside the custom Ace3 GUI, including frame and tracker sizing,
complete DR positioning, separate Buffs/Debuffs and Fonts/Colors categories,
and quick Global, Realm and Character profile actions. The removed multi-layout
gallery remains intentionally excluded in favor of the original Gladius layout.

Version 0.22.4 completes the Ace3 migration with the profile detail settings
stored by the previous control center: minimap position; arena, castbar, buff,
debuff, trinket, racial and DR anchors; offsets and growth directions; frame
text and border controls; and an explicit active-profile reset. Profile
migration now preserves every user-adjustable value and only locks the visual
structure and texture to the single original Gladius design.

Version 0.22.5 fixes the custom AceGUI checkbox skin reading its border from
the wrong owner. That runtime error stopped AceConfig after the first option
and made every settings category appear empty.

Version 0.23.0 redesigns the standalone Ace3 control center around the former
backup UI: responsive two-column setting cards, stronger section hierarchy,
selected-category accents, consistent control heights and hover states, concise
category descriptions, and a larger resizable workspace. No setting paths or
profile behavior were removed.

Version 0.23.1 makes themed AceGUI buttons compatible with the stricter Retail
texture API by hiding existing state textures instead of passing nil assets to
SetNormalTexture and its related methods.

Version 0.23.2 makes category rendering deterministic across AceGUI pooling.
Every tree selection now receives a complete post-render skin and layout pass,
and recycled containers are re-wrapped whenever AceGUI replaces AddChild.

Version 0.24.0 refines the settings experience with clean section cards,
consistent control padding, module activity indicators in the navigation and a
profile/client status footer. The presentation follows the former backup
control center while retaining the standalone Ace3 implementation.

Version 0.24.1 adopts ArenaCore's fixed PvP DR category icons for stun,
incapacitate, silence and disorient. The fallback tracker no longer replaces a
category icon with the most recently applied spell icon.

Version 0.25.0 completes the settings-to-runtime audit. Every visual module now
re-renders while test mode is active, including buffs, debuffs, absorbs, DR,
trinkets, racials, cast bars, target/focus indicators, range and opponent-state
opacity. Party support, arena nameplates and Shadowsight receive dedicated live
previews; frame text colors, indicator thickness, active tracker colors and
Shadowsight respawn timing now also update their real runtime presentation.

Version 0.26.0 redesigns the standalone settings presentation with compact
filled sliders, dedicated value fields, clean dropdown selectors and a themed
high-spacing dropdown menu. Navigation, section descriptions, content spacing,
window sizing and status context were reorganized for a clearer overview. The
former Ace3 Control Center subtitle was removed from the visible interface.

Version 0.27.0 turns Advanced into the addon's permanent information center.
It adds copyable Discord and Twitch addresses, creator details, installed
version and client diagnostics, plus the complete documented changelog from
0.13.0 onward directly inside the custom settings window.

Version 0.28.0 rebuilds the custom Ace3 settings layout around the ArenaCore
reference without copying its colors. The window now uses large icon-based
module navigation, contextual page tabs, collapsible setting sections, useful
header actions and a fixed footer for Discord, creator, profile, client and
version information. Existing setting paths and live behavior remain intact.

Version 0.28.1 fixes the empty settings pages introduced by the first tabbed
layout. Page introductions now live inside the first tab so AceGUI can give the
tab container the complete content area. All collapsible sections start open,
making every setting immediately visible while retaining optional collapsing.

Version 0.28.2 removes the unreliable automatic tab and accordion conversion.
Every control is restored to its proven direct AceConfig category, with no
intermediate wrapper capable of hiding it. The redesigned window, large icon
navigation, header actions, footer and improved control styling remain active.

Version 0.29.0 removes the repeated control-card backgrounds from normal menu
content and replaces them with clean spacing, compact separators and standalone
controls. Advanced now presents the complete version history in one scrollable
text field, Colors uses a cross-client icon, and Profile actions use stable
two-column rows with additional section padding to prevent overlap.

Version 0.30.0 makes module startup and shutdown transactional so failed modules
cannot leave listeners or timers behind. Event delivery now tolerates listeners
being removed during a callback, ignores duplicate registrations and cancels all
pending timers during shutdown. Retail healer-CC detection now follows
ArenaCore's priority-based LossOfControl data, with the existing aura scan kept
as a safe fallback for Retail and the supported classic clients.

Version 0.31.0 makes the reset-spiral and instant-cooldown options update both
the classic fallback and Retail mirror immediately. Active timers retain their real
start and duration, and readable Blizzard DR cooldowns are mirrored exactly
instead of being replaced by a guessed reset timer.

Version 0.31.1 fixes all Ace3 dropdown pullouts centrally. Pooled menu rows are
restyled both when they are added and whenever a menu opens, explicitly restoring
their text alpha, readable color and draw layer while recalculating the pullout
height from the available entries.

Version 0.32.0 completes a cross-client stability pass. Legacy and imported
profiles are type-checked and clamped before they reach frame APIs, unavailable
events are rejected before native registration, and invalid fonts fall back to a
known game font. Retail DR and trinket integration now observes Blizzard's
protected widgets without reparenting or mutating them, with secret-value-safe
API reads throughout. Runtime state, timers, previews and cooldowns are cleared
reliably when modules are disabled and rebuilt when they are enabled again.

Version 0.32.1 fixes the Ace3 dropdown draw-layer regression. Every themed
region sublevel is now constrained to WoW's valid -8 through 7 range, and
dropdown checkmarks use overlay sublevel 7 instead of the invalid value 8.

Version 0.32.2 removes the fragile custom manipulation of Ace3 dropdown menu
entries. Ace3 once again owns item height, anchors, scrolling, pullout sizing,
pooled widget state and open/close behavior; Gladius Reloaded only themes the
outer control and menu backdrop. This fixes every blank oversized dropdown,
including anchors, growth, fonts, aura sorting and profile selectors.

Version 0.32.3 fixes the live preview being rendered behind the custom settings
window. While preview mode is active, every arena frame and its attached widgets
are raised above the configuration window; their original strata and frame
levels are restored when preview ends. The header action now also displays a
clear PREVIEW ON state.

Version 0.32.4 completes the preview lifecycle pass. The standalone Shadowsight
timer and healer-CC alert are now layered above the settings as well, legacy
profiles cannot leave the internal test-mode handler inactive, and preview
refresh or layer changes requested during combat are deferred until protected
frame operations are safe again.

Version 0.32.5 preserves arena frames when an opponent becomes unavailable due
to stealth, Vanish or another unseen state. The last known slot identity and
health presentation remain visible
and faded until Blizzard explicitly reports the slot as cleared or the player
leaves the arena. Later name, connection, spec and match-state refreshes no
longer erase that preserved slot.

Version 0.32.6 makes preview mode clearly visible and directly draggable. A
highlighted test title sits above the rows and the whole group shares one drag
anchor: hold the left mouse button on the preview header or any arena row to
move the complete group. Releasing the button saves the canonical frame anchor
and immediately updates the position controls.

Version 0.32.7 keeps the normal preview fully readable. Disconnected, stealth,
destroyed, Feign Death and out-of-range alpha are no longer multiplied across
the three sample rows at all times; each state is demonstrated only while its
corresponding setting is changed. The drag header also ignores inherited arena
row alpha and therefore remains opaque even during an opacity demonstration.

Version 0.32.8 fixes the empty TBC configuration window when JugoUI is enabled.
JugoUI 1.0.113 publishes a reduced AceGUI core as a newer shared library and
therefore replaced Ace3's complete Flow/List layout engine. Gladius Reloaded now
keeps its complete bundled AceGUI implementation regardless of addon load order.

Version 0.33.0 adds two features to the existing client lineup: the
interrupt-lockout display that shows the kick spell and its remaining lockout
over the class icon, using the client-specific lockout durations already
shipped in Data/Spells.lua (combat-log based, so it degrades safely on Retail
Midnight), and the announcement suite for new enemies, detected specs,
drinking, low health and resurrects with configurable chat destinations,
throttling and a skirmish/unrated redirect to instance chat. Both modules
follow the existing secret-value guards, transactional event registration and
live test-mode previews.

Version 0.33.1 corrects how the trackers share screen space. The interrupt
lockout no longer draws its own icon on top of the class-icon aura; it is one
more candidate for that single slot, ranked below crowd control, shown without
the highlight glow and suppressed while "only crowd control" is active. The
absorb amount moved left of the health percentage instead
of sharing its corner, the preview drag header clears the buff row above the
first frame, and the arena nameplate demonstration moved out of the second row
into the panel column below the frames.

Version 0.33.2 stops the announcement module from triggering blocked-action
errors. Midnight replaced `SendChatMessage` with a protected deprecated
function, so every addon call was rejected by the client instead of being sent,
and `pcall` cannot suppress that rejection. Chat availability is now a client
capability like combat-log access: where sending is protected, announcements
print to the player's own chat frame and the destination selector is disabled
with an explanation. Classic clients keep the full Gladius channel list.

Version 0.33.3 removes an interface taint that could leave action buttons
unclickable after a Mind Control ended. To reach Blizzard's protected
SpellDiminish tray, `DRTracker` briefly opened and closed the Edit Mode manager
and could call `CompactArenaFrame_Generate` itself. Edit Mode owns the layout of
the action bars, so driving it from insecure addon code taints them; the taint
stays invisible until protected code rebuilds those bars, which is precisely
what `PLAYER_CONTROL_GAINED` triggers when Mind Control ends. Gladius Reloaded
now hooks `SpellDiminishStatusTrayItemMixin` alone: it observes only frames
Blizzard has built itself and retries attaching on arena events. Retail DR display therefore
requires Blizzard's arena frames to be enabled in Edit Mode, which the
Diminishing Returns page now states.

Version 0.34.0 declares interface 20505 next to 20506 in the Burning Crusade
client file, so it also loads on the previous client build.

Version 0.35.0 updates all client metadata for Midnight 12.1.0, released
11 August 2026. The Retail client file declares `## Interface: 120100` next to
120007 so it loads on both builds; Burning Crusade Anniversary stays on 2.5.6
(20505 and 20506) and Mists of Pandaria Classic on 5.5.4 (50504).

Patch 12.1.0 makes arena aura data fully secret. Reading auras by index, slot or
instance ID now raises a Lua error for addons, `UNIT_AURA` delivers a secret
payload, and `AuraData` structs are always secret. Every aura read in this addon
already goes through `API:GetUnitAura`, which wraps the call and rejects secret
results, so no errors are raised and `ForEachAura` simply stops. The consequence
is that aura-driven displays — buffs, debuffs, class-icon auras, immunity and
big-debuff highlights, drink announcements — stay empty in Retail arenas.
Blizzard's replacement is the new `AuraContainer`/`AuraButton` frame types, which
render auras without the addon reading them; `SecureAuraHeaderTemplate` was
removed in the same patch. Adopting them is the next Retail work item and is
deliberately not guessed at here. Diminishing returns, trinkets, racials, cast
bars, health, power and every target/focus feature are unaffected because they
do not read aura data. Enemy names improved: `UnitName` no longer returns
secrets during an active PvP match, so real names now appear instead of the
`Enemy` placeholder.

Raid rank queries (`UnitIsGroupLeader`, `UnitIsGroupAssistant`) also became
secret in 12.1.0 and are no longer branched on directly. Beyond that, every game
function the addon calls without a modern replacement was audited, which
hardened three remaining paths. `SetPortraitTexture` is now existence-checked and wrapped, falling back
to the class icon when Retail refuses a portrait for a protected unit instead of
raising an error inside a frame update. The interrupt lockout reads channel
state through `API:GetUnitCast` rather than calling `UnitChannelInfo` directly,
reusing the guarded path that already handles protected values. The legacy
`UnitAura` fallbacks verify the function exists, because current Retail no
longer ships it.

Version 0.36.0 removes every part of the addon that was derived from another
author's work, so that all remaining code and data are original to Gladius
Reloaded. Deleted: the arena pet frames, the enemy dispel cooldown tracker, the
Burning Crusade specialization detection together with its spell table, and the
extended diminishing-returns spell lists. Diminishing returns are unaffected in
substance: every client keeps the addon's own built-in category list, and Retail
continues to read Blizzard's native tracker. Burning Crusade no longer shows
opponent specializations, because that client exposes no specialization API and
the detection depended on the removed data. Settings saved for the removed
features are ignored and can stay in existing profiles.

Version 0.37.0 rebuilds the arena pet frames and the enemy dispel tracker as
original implementations, designed around what the game itself already provides
instead of around a maintained data set.

The pet bar drops the class filter entirely. `RegisterUnitWatch` on
`arenapetN` already shows a secure frame exactly while that unit exists, so the
bar now appears for every class that can summon a pet rather than for a
hard-coded pair of classes, and the visibility logic reduces to three states:
driven by Blizzard during a match, forced on in preview, off otherwise.

The dispel tracker carries no spell list. A spell that produces a `SPELL_DISPEL`
combat log entry is a dispel by definition, and the entry names it, so an
opponent's dispel identifies itself the first time it is cast. Its cooldown
comes from `GetSpellBaseCooldown`, the game's own spell data, which stays correct
for long-cooldown dispels such as Cauterizing Flame or Mass Dispel without any
table to maintain; an adjustable assumed cooldown covers spells the game reports
as global-cooldown only. Once seen, the icon stays on the frame and shows when
the dispel is available again. Detection needs the combat log, so both features
are unavailable on Retail Midnight.

Version 0.37.1 corrects the diminishing returns curve on Midnight. Patch 12.0.0
made a target fully immune after two applications instead of three and shortened
the category reset to 16 seconds. The tracker still used the three step curve,
so it advertised a quarter-duration third cast that the client would already
refuse. The curve and the reset default now follow the client in use: two steps
and 16 seconds on Midnight, three steps and 18 seconds on earlier retail builds,
and the longer legacy window on the classic clients.

Version 0.38.0 adopts `DRList-1.0` as the diminishing returns data source. It is
an MIT licensed library by Wardz that maintains the categorisation for every
supported client, bundled unmodified in `Libs/DRList-1.0` together with its
license; see `LICENSE.txt` for the attribution. Tracked crowd control grows from
roughly a hundred spells to over a thousand, and the reduction curve is now read
per category rather than assumed to be uniform: knockbacks are immune
immediately, and each client contributes its own number of steps and reset
window. The severity marker is derived from the real multiplier, so a category
that is already immune can no longer show a quarter-duration icon. Categories
the library does not track on a given client, and the ones it has no row for at
all, still resolve through the addon's own compact list, which remains as the
fallback.

Version 0.39.0 stops the game's own arena frames from being drawn underneath
these ones. On the classic clients Blizzard shows its own enemy and preparation
frames, so every opponent appeared twice: once on a Gladius Reloaded row with
the player name, and once on Blizzard's frame with the specialisation name and
icon. The addon now disables them through the client's own interface setting
(`showArenaEnemyFrames`), passing the script argument that lets `Blizzard_ArenaUI`
run its normal handler. Nothing is hidden, reparented or otherwise touched on a
protected frame, so this cannot taint the interface. A switch on the General
page controls it, and the change is deferred while in combat. Retail keeps its
native frames: Edit Mode governs them there, and the Retail diminishing returns
mirror reads Blizzard's arena tray.

Version 0.39.1 fixes that switch never taking effect. `BlizzardFrames:IsSupported`
required the `C_CVar` namespace, which the classic clients do not all provide, so
the module disabled itself without a word and the native frames stayed on screen.
It now prefers `C_CVar` and falls back to the plain `GetCVar`/`SetCVar` globals
that every client has. `/gr diag` was added to make duplicated rows attributable
rather than guessed at: it reports the client, the Blizzard arena frame setting,
which of the game's own arena frames are currently visible, any other arena
addons detected, and how many rows this addon is drawing itself.

Version 0.39.2 records that state on its own. The interesting information only
exists while a match is running, and reading it off a screenshot costs the player
a real game, so entering any arena, including a skirmish, now stores which of the
client's own arena frames were visible and how many rows this addon drew.
`/gr diag` prints that recording afterwards, from anywhere. The General page also
states what applies on Retail: the client draws its own arena frames there and
they cannot be switched off from an addon without tainting the interface, so
either these frames are moved to a free spot, or Arena Frames is turned off in
Edit Mode, which also removes the source the Retail diminishing returns display
reads.

Version 0.39.3 extends `/gr diag` to find duplicated frames without entering a
match. A second, older copy of this addon in the AddOns folder is invisible to
every other check: it receives its own private namespace, registers its own
modules and draws its own rows without ever colliding with these ones. On screen
that looks like every frame existing twice, with the older copy still using the
layout and preview it shipped with. The report now lists every other Gladius
folder found in the AddOns directory and whether it is loaded, and prints the
real geometry of the first row so the running layout can be compared against the
current one.

Version 0.40.0 makes the preview show what a real match shows. It used to
demonstrate one feature per row — diminishing returns only on the first row,
auras and indicators only on the second, the interrupt lockout only on the third
— because each sample was chosen to illustrate one group of settings. A real
arena gives every opponent all of them at once, so the preview looked nothing
like the thing it exists to preview. Every row now receives the same widgets it
would receive live: absorbs, cast bar, diminishing returns, trinket, racial,
buffs, debuffs, dispel, indicators and class-icon auras. `Widgets:Preview` no
longer hides the combat, party target and target-of-target indicators on all
rows but one. Target and focus still apply to a single opponent each, because
that is also true in a match.

Version 0.41.0 lets the switch for Blizzard's arena frames work on Retail as
well. It was restricted to the classic clients on the assumption that Retail
offered no supported way to turn them off. That was wrong: the client exposes
the same `showArenaEnemyFrames` setting there, as its own diagnostic output had
been reporting all along. Leaving it untouched meant every opponent was drawn
twice in a match, once on a Gladius Reloaded row and once on the client's own
frame with an entirely different design. The switch now applies on every client
and reports the resulting value in chat, because the effect is only visible
inside an arena. On Retail it also disables the diminishing returns display,
which reads Blizzard's arena tray and only works while those frames exist; the
option states that, and the choice is the player's.

Version 0.43.0: Removes the interrupt tables for Burning Crusade and Mists,
which were taken from another addon. Detection never needed them: a
SPELL_INTERRUPT entry in the combat log identifies the interrupt and names the
spell by itself. Only the school lockout needs a length, which no API exposes;
Retail keeps its own verified durations and the classic clients use an
adjustable estimate.

Version 0.44.1: Stops arena announcements repeating. The marks that record which
opponent was already announced were cleared on every preparation event, and the
client fires that event repeatedly, so every opponent was announced again each
time. The marks are now kept until the arena is left. An unknown class no longer
produces a trailing dash either.

Version 0.46.0: Clears whatever draws on top of the arena rows instead of trying
to name it in advance. Anything visible that overlaps the rows, is not part of
this addon and is of comparable size is hidden through a secure visibility
driver, and every removal is reported by name so it can be undone. Adds /gr
sweep to run it on demand and /gr overlap to list what overlaps a row, this
addon's own widgets included. Blizzard's arena frames are hidden through that
same driver, because a plain hide never held: the client drives them from the
secure environment and restored them immediately.

Version 0.47.0: Rebuilds the arena rows from scratch. The old implementation
created every row in one arrangement and then rearranged it into a second, so
two layouts lived in the same file and could disagree; it also still built
decorations of a retired design that existed only to be hidden again. Each row
is now constructed once, in its final shape, and a separate step applies only
what the settings control. Everything other modules attach to is unchanged: the
row itself, its health and power bars, the portrait, the specialisation icon and
the alpha and portrait state helpers. Behaviour is unchanged too, including
secret-value guards, deferred changes during combat, click handling, the movable
preview and saved positions.

Version 0.50.0: Detects the arena addons that actually matter. The conflict
check only looked for three addon folders and sArena was not among them, so it
reported that nothing else was running while another addon drew a second row for
every opponent right next to these ones. That single blind spot is what made
duplicated frames impossible to explain. The list now covers sArena, sArena
Reloaded, Gladius, GladiusEx, ArenaCore and the common repackages, the warning
states plainly that two addons are each drawing their own rows, and it is
repeated when an arena starts instead of once at login where it scrolls away
unseen. The diagnostic commands built while hunting this are gone again.

Version 0.51.0: Brings back every settings page. The bundled checkbox widget
still called SetDesaturation, a helper function the game itself provided for
years and removed in Midnight. Creating the very first checkbox therefore
failed, and because the settings window is built one control at a time,
everything after that first checkbox was never created. That is why each
category showed its heading and at most a slider or two and then stopped, and
why disabling every other addon made it worse rather than better: another addon
happened to carry a repaired copy of that widget, and while it was loaded it was
the one being used. The widget is now on the fixed version and asks the texture
to desaturate itself. On top of that the window styling can no longer take a
page down with it: a control that cannot be styled is shown plain and named once
in the chat frame, and the rest of the page is built as normal.

Version 0.52.0: Range is readable now and class colours never wash out. An
opponent out of range used to make the whole row transparent, which on a bright
arena floor took the class colour, the name and the health text with it: three
rows that all looked like nothing in particular. The row now stays fully opaque
and only the health and power bar are darkened, so an out-of-range opponent
reads at a glance while staying a paladin or a rogue the entire time. The slider
that used to set the transparency now sets that brightness and starts a little
stronger than before, since darkening no longer costs any legibility. Greying
out the class icon as well remains optional, and class-coloured names are on by
default for new profiles.

Version 0.53.0: Class colours appear in a live match and the range check works
on opponents at all. Two separate faults made the rows look dead. The class was
read from UnitClass, which answers with a secret for arena opponents on
Midnight, so there was no class token and every bar fell back to the same
neutral grey; the announced opponent specialization already carries the class
but was only used in the preparation room. The class is now taken from the
specialization and from the player record behind the opponent's identifier as
well, and once any source has answered it is kept for the rest of the match. The
range check asked UnitInRange, which the client answers only for party and raid
members and reports as unchecked for everyone else -- so the answer was always
nothing, and no row was ever dimmed. It now rides on a harmful spell the player
actually knows, picked once per match from a candidate list per class: a
candidate that is unknown or wrong for the client is skipped without cost, and
the first one that answers is used.

Version 0.54.0: Range now works the way Blizzard's raid frames do. Darkening
only the bars, as the previous version did, turned out to be too quiet to read
at a glance: on a partly emptied bar there is very little colour left to darken.
The whole row is faded instead, to the same 0.55 the raid frames use, and back
to full when the opponent is in range -- one uniform step across the entire row
rather than a shade of a shade. A check that cannot answer counts as in range,
exactly as an unchecked unit does there, so a row is never faded on a guess.
This is the same mechanism the very first versions used; what made it unreadable
back then was not the fading but the class colour being missing, which the
previous version fixed. Greying out the class icon as well is still available as
an extra signal.

Version 0.55.0: The Buffs, Debuffs and Combat Modules pages now say when the
client will not let them work. All three drive displays built from an opponent's
auras, and Retail Midnight makes arena aura data secret: the game simply refuses
to name an opponent's auras to addons. Nothing errors, but the display stays
empty no matter how those settings are configured, which is indistinguishable
from a broken setting. Each of the three pages now carries a line explaining
that, shown only on a client where it applies. The settings themselves are
untouched and apply again the moment the client answers. The dispel tracker, the
interrupt lockout and the announcement destination already stated their own
limits and are unchanged.

Version 0.56.0: Gives the rows an actual finish. The bar fill was hardcoded to
the flat minimalist texture, even though a setting for choosing one has existed
since the first version and five other fills ship in the addon folder -- nothing
ever read that setting, so it did nothing. It now works, and the default is the
Gladius fill rather than the flat one. On top of that each bar carries a
highlight so it catches the light instead of reading as a solid block, a thin
line separates health from power, a soft dark ring sits outside the row to lift
it off bright arena floors without covering anything, and the class icon is
framed in the class colour. Every one of those is a separate switch and every
one can be turned off. Nothing about the layout, the anchors or the widgets
other modules attach to has changed.

Version 0.57.0: Removes the drop shadow added in the previous version. The
texture it was drawn with is segmented rather than a smooth gradient, so at that
edge width it did not read as a shadow at all but as a dashed black box hugging
every row. The switch is gone with it instead of being left off by default,
because an option nobody would ever turn on is not worth carrying. The bar
texture, the highlight on the bars, the line between health and power and the
class-coloured icon border are unaffected.

Version 0.58.0: The preview now marks the healer, which it never did. Both
states were run side by side outside the game and every visible widget compared,
and exactly one thing appeared in a real match but never in the preview: the
role icon on the healer's row. It was drawn only in response to an opponent
update, an event the preview does not raise, so it had no way to appear there.
The look of that icon now lives in one place that both the preview and a live
match go through, so the two cannot drift apart again. Everything the preview
shows and a quiet arena does not -- casts, auras, diminishing returns, the
trinket flash -- is event-driven and correct: those appear live the moment they
happen.

Version 0.59.0: Labels the two sample panels in the preview. Party support and
the arena nameplate markers do not draw on the opponent rows at all -- one
belongs on your own party frames, the other on enemy nameplates -- so in the
preview, where neither of those exists, both show a sample below the last row.
Sitting there unlabelled they read like a fourth and fifth opponent. Each now
carries a small caption saying it is a sample and where it appears in a real
match. Nothing about either feature changed.

Version 0.60.0: Drops the two sample panels from the preview. Party support and
the arena nameplate markers draw on your party frames and on enemy nameplates,
never on the opponent rows, so the preview had been standing in for them with
mock panels below the last row. Labelling them as samples in the previous
version did not help: they still took up the space where a fourth and fifth
opponent would be and drew the eye away from the frames the preview exists to
show. Both are gone, along with the code that built and positioned them. The
features themselves are untouched and work exactly as before in a match, and the
healer crowd control alert still has its own preview button on the Combat
Modules page.

Version 0.61.0: Removes three settings that no code has read for a long time: a
class icon switch superseded by the portrait option, an accent colour whose
decoration was deleted when the rows were rebuilt, and a cast bar placement key
replaced by the anchor controls. They sat in every saved profile pretending to
do something. This is the same class of dead key as the bar texture found in
0.56.0, except these three turned out to be leftovers rather than lost features.
The whole configuration was checked in both directions afterwards: no setting is
read that has no default, and no default goes unread.

Version 0.62.0: Brings the dispel tracker and the interrupt lockout back on
Retail. Both were switched off for the entire session on Midnight, on the
assumption that the client no longer gives addons the combat log there. That
assumption was too broad: the game does not take the combat log away from a
client, it withholds it while a match restricts addons and hands it back
afterwards, and it answers that question directly through its own query. Both
modules now load everywhere and simply receive nothing while a restriction is
active. An event registration the client refuses is also no longer written off
forever -- it is remembered and asked for again the moment the client reports
its restrictions changed, so detection resumes on its own without a reload. The
two settings pages state that instead of claiming the features do not exist on
Retail.

Version 0.63.0: Reworks how a row reads, following what Gladius does rather than
inventing a look. The empty part of a bar was a flat white wash: on a bright
arena floor a full bar and an almost empty one looked nearly the same. It now
carries the same texture as the filled part, tinted to a dark shade of the same
colour, so the fill stands in a trough instead of a haze. Names are drawn in
white with a black shadow again rather than in the class colour, because the bar
underneath already carries that colour and a red name on a red bar is the
hardest thing on the frame to read -- the class-coloured name remains available
as a setting. Every label gained a real shadow, which it never had, and the
health bar takes more of the row height than the resource bar, since health is
what the row exists to show.

Version 0.64.0: Stops marking every opponent's trinket as spent before the gates
open. On Retail the tracker asked the client for a crowd control duration and
treated merely being handed one as proof the trinket had been used -- but the
client returns a duration object either way, so the icon went dark and red for
all three opponents in the preparation room, which is exactly when it is read
most carefully. It now checks whether that cooldown is actually counting, falls
back to the client's own tray where it cannot tell, and treats a trinket as
ready when neither answers: claiming an opponent has no trinket when they do is
the costlier mistake. The racial slot no longer shows a question mark framed in
the ready colour while an opponent's race is still unknown either -- it stays
empty until the race is known and then fills in by itself.

Version 0.65.0: Fixes diminishing returns showing up only sometimes on Retail.
Two faults, both in how Blizzard's own tray was followed. The tracker refused to
attach to that tray while the player was in combat, even though only the
settings write it performs needs to wait -- reading and hooking do not -- so
throughout an arena, where combat never drops, every retry did nothing and
whether the icons appeared came down to whether the tray happened to exist in
the seconds before the gates opened. And it followed only the call that says
which category an entry stands for, not the one that refreshes an entry that
already exists, so a second crowd control of the same kind against the same
opponent often changed nothing. Both calls are now followed, along with the one
that clears an entry, and each is treated purely as a reason to re-read the
entry rather than as data, so nothing depends on an undocumented structure. The
test harness gained a real function hook -- it had been doing nothing at all --
and a regression test that drives the tray through all three calls in combat.

Version 0.66.0: Two additions for the things that get in the way of hitting the
right target. Tab targets the nearest enemy, and an enemy is anything hostile --
a Grounding Totem, a pet, a Mirror Image -- so for as long as a match runs,
whatever key currently targets the nearest enemy is pointed at the action that
only ever picks enemy players, and put back exactly afterwards. Your saved key
layout is never written to: the swap lives in this session only, a key you had
unbound stays unbound, and a swap that falls in combat is carried out the moment
combat ends. It is off by default, because changing what a key does is not
something to do uninvited. Second, anything hostile in an arena that is not one
of the three opponents is a summon, and its nameplate is now named in its own
colour -- no list of creature identifiers is involved, so it covers every summon
and keeps working when a new one is added. The client hides those nameplates by
default; a separate switch turns the three game settings on and names each one
in chat.

Version 0.66.1: Fixes a flood of errors from the diminishing returns tracker in
rated matches, introduced in 0.65.0. In a restricted match the client passes the
entries of its own diminishing returns tray to observers as secret values, and
the new hook on entry updates called a method on one straight away. That update
fires constantly, so a single unguarded line produced hundreds of errors per
arena. Every value read from Blizzard's tray -- the tray, its entries and
whether an entry is shown -- is now checked before it is touched and treated as
unavailable when it cannot be read, and the observers run protected so a future
restriction cannot turn them into an error stream again. A regression test
drives a secret entry through the tray.

Version 0.67.0: Fixes imported profiles losing their bar texture, and adds two
things the other arena addons offer. Importing a profile ran it through an old
migration that forced the original design values -- written when the bar texture
was not yet a setting -- so every shared profile arrived with the default fill
no matter what its author had chosen. That value is no longer forced, and an
export and import of a profile with every switch flipped now comes back
unchanged. New: the icon beside each row can show the opponent's specialization
instead of the class, which is what tells a Holy Paladin from a Retribution
Paladin; it falls back to the class icon while the specialization is unknown and
a live unit portrait keeps priority. New: a middle click on a row can target the
opponent or set focus, alongside the existing left and right click.

Version 0.68.0: Stops the settings window restyling other addons, and makes the
settings reachable without the minimap button. Both were reported by a player.
AceGUI keeps one shared pool of widgets for every addon in the game: a checkbox,
slider or tree released by this window goes back into that pool and is handed to
the next addon that builds an options page. The dark styling changed those
widgets in place -- hidden template textures, extra textures, replaced fonts and
anchors, even wrapped methods -- so once this window had been opened, other
addons' settings came up in this addon's colours, and some kept restyling their
own pages. Only the window itself is styled now; it is a widget type nobody else
creates, and everything built inside it is left exactly as AceGUI made it, the
way sArena and the other arena addons treat the shared library. About 650 lines
of styling went with it. The settings can now also be opened from any data
broker display such as Titan Panel, ChocolateBar or an ElvUI data text (left
click opens them, right click toggles test mode), from the game's own Options -
AddOns list, from the add-on compartment on every client, and with /gr as
before. A reload is needed for other addons to lose the old styling.

Version 0.68.1: Fixes a blocked-action error from range fading in combat. When
none of the spells the range check rides on could answer, it fell back to the
game's inspect distance -- a function the client protects while in combat. A
protected call is not an error that can be caught, so the client blamed the
addon every time. The fallback is now only asked out of combat; during a fight a
row whose range cannot be read is left at full strength instead of being faded
on a guess.

Version 0.69.0: Brings the dark settings back without touching any other addon.
0.68.0 stopped restyling AceGUI's shared widgets by leaving everything inside
the window plain. The window now builds its controls from widget types of its
own instead: every checkbox, slider, dropdown, colour swatch, button, text box,
heading and description is created under a name only this addon uses, through
the option setting AceConfig provides for exactly that. AceGUI keeps released
widgets in pools sorted by that name, so these can keep their styling for good
and still never reach another addon. The category tree on the left, which
AceConfig can only build from the shared widget, is replaced by a list of the
window's own, and each category is built on its own when it is chosen; the page
still refreshes after every change. Left in their standard look are the scroll
bar, the frame around embedded groups and the list a dropdown opens, because
those always come from the shared pool. A new test opens every page of the
window, checks that each shows the same controls as before and that none of them
is a shared widget, and then takes fresh widgets from the shared pool the way
another addon would, to make sure none of them carries anything of ours.

Version 0.69.1: Corrects the version the addon reports. From 0.66.0 on, the
three client files kept announcing 0.65.0 while the code moved on, so the add-on
list and the download page showed a version several releases old; the step that
updated them silently stopped matching after a change in line endings, and now
checks its own result. The Retail file also declares interface 120105 for patch
12.1.5, which is live since September, instead of only 12.1.0.

Version 0.69.2: Adds /gr castdebug. The cast bar shows in test mode but stays
empty in a Retail arena, and nothing in the addon's own code explains it. The
bar now counts, during a match, how many cast events for arena opponents
actually reach it, what the game answers when asked for the cast -- nothing, a
hidden value or a readable one -- and whether the bar was shown. Play one match,
then type /gr castdebug to see where the chain breaks.

Version 0.70.0: Fixes the question marks in the preparation room, and names
drawn as rows of empty boxes. Since patch 12.1.5 the client keeps an opponent's
specialization from addons, so there was no spec, no class and no name to show
and every icon fell back to a question mark. The client now provides its own
helpers that write the specialization icon, the specialization name and the
class colour straight into a widget, and those are used: the big icon shows the
specialization while the class is unknown (the corner icon is then hidden so it
is not shown twice), the name line shows the specialization name until the gates
open, the corner icon in a live match is drawn the same way, and the bar takes
the class colour the client hands out. Values that arrive this way can be
secret, so they are only passed to widgets and never calculated with; the dark
trough behind a bar is the same colour at low opacity instead of a darker one.
The client reports an opponent's class colour only while its game setting
pvpFramesDisplayClassColor is on and plain red otherwise, so a red bar is never
trusted without checking, and the setting is turned on once, out of combat, only
while class colouring is switched on, and named in chat. Separately, names that
are not plain ASCII were drawn as boxes because the font file in use holds only
Latin letters, and players from every realm of a region meet in one arena; those
names are now set in one of the game's own fonts, which have a replacement for
every alphabet, at the size already chosen. Latin names keep the font from the
settings. Not covered yet: the healer marker and the role icon, which also
depend on the hidden specialization. Names in other alphabets could only be
checked as a decision, not as a drawing, outside the game.

Version 0.70.1: Makes the specialization display work whether or not the
client's helper behaves the way it was assumed to, and adds /gr specdebug.
0.70.0 relied on three things that cannot be told apart from outside the game:
that the game reports the spec as a secret, that its display helper is called
without error, and that the helper then really draws something. The icon and the
name are now written by the helper first, and the texture or text is then asked
what it holds: a value that came from a secret reads back as a secret, a plain
answer means the helper did nothing, and in that case the same icon and name are
written from the client's own info table instead. A helper that raises an error
no longer disappears without a trace; its message is kept. A spec also counts as
present when the client announces one for an opponent but returns nothing at
all, not only when it returns a secret. Secret values are no longer compared
with nil anywhere, which the game may refuse. /gr specdebug prints, for every
row, what the client answers (types only, never the values), which route drew
the icon and the name, and the last helper error, so a display that stays empty
can be explained instead of guessed at.

Version 0.71.0: Rebuilds the Midnight specialization display on exactly what
sArena Reloaded 2.6.7 does, and nothing else, after 0.70.0 and 0.70.1 stayed
empty in the game. The specialization icon and name of an opponent now come only
from the client's info table (UnitFrameUtil.GetArenaOpponentSpecDisplayInfo) and
are written straight into the row's own texture and text; the extra helper
routes and the read-back test of 0.70.1 are gone. The client's role helper is
used for one thing only, the healer marker: it draws the healer symbol on the
row's own icon and nothing for the other roles, so the marker works again while
the role is hidden. The options that depend on a hidden role say so instead of
silently doing nothing: 'Glow only for healers' now glows for everyone while the
role is hidden, and the nameplate healer marker shows a notice because
nameplates cannot be told apart. Cast bars on Midnight now follow the client's
cast duration object (StatusBar:SetTimerDuration), so a bar runs and empties
like the cast does instead of staying full. The diminishing returns reset time
defaults to 16.1 seconds on Midnight so a reset is never shown a moment early.
All Blizzard arena frames stay untouched; only the addon's own rows are changed.
As before, the result was checked against a model of the client, not inside the
game: /gr specdebug (prep room) and /gr castdebug (after a match) print what the
client really answers.

Version 0.71.1: Fixes a flood of blocked-action errors from Blizzard's Backdrop
code ("attempt to perform arithmetic on local 'width' (a secret number value)",
53 times in one session). Every outline in the arena rows -- the border around
the portrait, the row border, the target marker and the trinket glow -- was a
frame with Blizzard's BackdropTemplate hung on another region. The template
recalculates its edge textures from the frame's own width and height whenever
the size changes, and on Midnight a frame anchored to another region can report
those as secret numbers, which the template then multiplies, with the error
blamed on the addon. These outlines are now four plain coloured textures that
follow the frame's corners and never need its size, so there is nothing to
calculate. Look, thickness and colour settings are unchanged. The preview handle
no longer carries the template either. The settings window and the two panels
anchored to the screen keep theirs, because their sizes are always fixed
numbers.

Version 0.72.0: New design: the row is now the health bar alone, in the class
colour, with a strip of icons on its left, the way the compact arena addons draw
it. From the bar outwards the strip holds the trinket, the racial and then the
diminishing returns, each a 36 pixel icon in a two pixel border of its state
colour (green, amber or red for the diminishing returns, the ready and used
colours for trinket and racial) with the remaining time large and outlined in
the middle. Inside the bar the line of text is the opponent's specialization
(the client's own text while the game hides it, the player name when that is not
available), and the health value sits small in the upper right corner. The class
icon beside the row, the arena number, the power bar and the severity marks are
off by default; they come back with 'Show class icon beside the row', 'Show
power bar', 'Show arena numbers' and 'Show severity'. New settings: 'Show class
icon beside the row', 'Show power bar' and 'Text in the bar' (specialization or
player name). When the class icon is switched on the strip starts at its edge
instead of at the bar, and the corner marker moves into the bar when there is no
icon to sit on. Profiles saved before this version get the new arrangement once:
row size, the anchors of trinket, racial, diminishing returns and dispel icon
and their icon sizes are rewritten; colours, text sizes, the position of the
first row and every other choice stay. The default row is 190 by 30, the gap
between rows 14. A new test (striptest) checks the anchor chain, both optional
pieces and the text line.

Version 0.72.1: Brings the diminishing returns tracker back when the game's own
arena frames are switched off, and makes the settings say what depends on what.
On Retail the tracker mirrors Blizzard's tray of diminishing returns, and the
trinket mirrors Blizzard's crowd-control remover; both are parts of the game's
arena frames, and with the game setting showArenaEnemyFrames at 0 those frames
are hidden, so the parts stopped updating and there was nothing to mirror.
sArena solves this by hanging both parts under its own rows and making them
invisible; the same is done here: out of combat, before the match, only the tray
and the remover themselves are moved under the addon's rows (never the arena
frames they belong to), made invisible so Blizzard's copy is not drawn next to
ours, and put back when the module is switched off. In combat the move waits for
the end of it. /gr drdebug now also prints the value of showArenaEnemyFrames and
of the enemy DR setting, whether each tray was moved, and for every row how many
icons are followed and how many are showing. Settings: the options that only act
on the class icon (use unit portrait, icon style, class-coloured icon border,
arena numbers) and on the power bar (line between health and power) are greyed
out with a hint while that part is switched off, instead of looking dead; the
notes on the Diminishing Returns page now describe the icon strip and the new
method instead of asking for Edit Mode. A new test (claimtest) checks the move
in and out of combat, a secret or missing part, an error in the client call, and
the release.

Version 0.73.0: Makes the icon strip freely configurable, with the tracker
settings written from scratch after studying what sArena offers. Diminishing
returns: the growth direction can now be left, right, up or down (it was left or
right); the frame round each icon can follow the severity (green, amber, red),
be plain black or be switched off, with a width of 1 to 4 pixels; the time text
has its own size, apart from the severity mark, and can be coloured by severity;
the cooldown spiral can be reversed; on the Classic clients each diminishing
returns category can be switched off on its own (the Retail tracker follows
Blizzard's own tray, which does not tell the categories apart). Placement: the
offsets of the trinket, racial, dispel and diminishing returns icons reach 400
pixels in either direction instead of 100 to 200, and in test mode any of these
icons can be dragged with the left mouse button; the group moves as one, the
offsets above follow while the mouse moves and are saved when it is released.
The texts on the Trinket & Racial page now describe the new default arrangement.
A new test (drconfigtest, 27 checks) drives all four growth directions through
the anchor chain, the three frame styles, the width limit, a switched-off
category, the drag of each of the four icon groups and its release in test mode.

Version 0.73.1: Fixes the live arena display after comparing it with sArena. The main fault: the game's own arena frames were never hidden on any client, so every opponent was drawn twice, once as a row of this addon and once as the client's frame. They are now moved under a parent that is never shown while you are in an arena (out of combat, restored afterwards), exactly as sArena does it; they keep running in the background, which the diminishing returns and trinket mirrors need. The new switch 'Hide the game's own arena frames' on the General page turns this off. Rows are also decided the way sArena decides them: in an arena there is one row per opponent the match has (the announced number of specs), whether or not the unit can be seen at that moment, and an opponent who is not known yet or any more is a faded full bar in the last class colour instead of a missing row. Second, the health percentage stayed empty in a Retail match: the health numbers are secret there, so the old code gave up and wrote nothing. The percentage is now computed by the client (UnitHealthPercent) and handed straight to the text, as sArena does. Third, rows could not be shown or hidden once combat had started, which in an arena is the whole match, so a row that was cleared or only became known after a reload in combat stayed wrong until the match ended. A row that is already on screen now fades in and out through its alpha during combat, and the real show or hide follows when combat ends. An opponent who is out of sight also keeps the last health on the bar when a setting changes instead of being emptied.

Version 0.74.0: Rebuilds the look of the arena rows after sArena's default layout. The class icon is now a square at the left edge of the row, inside it; to its right the health bar carries the player name on the left and the health value on the right, and a thin power bar under it carries the specialization on its own line. Trinket, racial and dispel icons hang on the right of the row, one after the other, the diminishing returns grow to the left of the row, and the cast bar sits under the bars next to the class icon. The default row is 168 by 44 with a 22 pixel gap, a 9 pixel power bar and 40, 32, 28 and 30 pixel icons. The earlier icon strip on the left of a bar-only row is gone as the default; every position is still adjustable, and a power bar switched off gives one line of text on a full-height bar as before. Profiles saved before this version get the new geometry once: row size, the class icon and power bar switches, the anchors and sizes of trinket, racial, dispel and diminishing returns and the cast bar offset are rewritten; colours, the position of the first row and every other choice stay. The setting 'Show class icon beside the row' is now called 'Show class icon', and the line setting 'Text in the bar' is now 'Specialization line'.

Version 0.75.0: Rebuilds the preview so that it shows what a match shows, and trims what the addon costs on Retail. The preview used to draw its rows by a path of its own, which had drifted from the live one: it ignored the icon style, set the two text lines by itself and coloured the power bar one fixed blue. Now each sample opponent is turned into a slot of the same shape a real opponent has and goes through the very function that draws a live row, so class colour, name and specialization lines, icon type, healer marker, health value and power colour per power type are produced by the live code, and a change to the live look needs no second edit. Only the health and power numbers come from the sample. The samples are a Holy Priest, an Elemental Shaman and a Subtlety Rogue, as in a 3v3, and while the preview is up a live update can no longer overwrite a sample row. Where the client keeps arena auras from addons (Retail since 12.1.0) a real match shows no buffs, debuffs or class-icon auras, so the preview no longer draws them either. Retail: the events of the arena opponents (health, power, name, absorb, connection, every cast event, racial and announcement casts) are now registered per unit with the client, the way sArena registers each of its rows, instead of being delivered for every unit in the game and thrown away in Lua; an event that any module wants for all units still goes back to being delivered for all of them. Event delivery also no longer builds its argument table for an event nobody listens to. A disconnect of an opponent is now noticed, which the game does not report as an event for arena units: the game's own arena frame writes it into its status text, and that text is followed, as sArena does.

Version 0.75.1: Makes the class and specialization of the opponents show up in the preparation room and after the gates open, where rows stayed on question marks, the placeholder name and a neutral bar. The cause was a chain of assumptions: a row only used the client's own specialization helper when the specialization query answered with a secret, so if the client phrased hidden differently in the first moments (nothing, or 0) the helper was never asked. A specialization now counts as hidden as soon as the helper has an icon or a name for that opponent, which is proof enough, and the secret answer remains the second test. The class colour is also read when the client hands it out as one colour table instead of three numbers. The preparation room is refreshed twice more, after 1.5 and 3.5 seconds, because the client fills the specializations in over the first seconds and the class colour only reaches the rows after its game setting is on. If nothing at all has arrived after that, the addon says so once in chat and asks for the output of /gr specdebug, instead of leaving question marks without explanation.

Version 0.75.2: Fixes the empty health bars and the question marks that stayed in the preparation room and after the gates opened. Two separate faults. First, the opponents' units can already exist behind closed gates, with a health that says nothing yet, so the health bar was drawn empty while the power bar next to it was full; as in sArena the bar is now full for as long as the gates are shut (the match state is asked every half second, not only when an event arrives, so a missed event cannot leave the bars full for a whole match). Second, the client's specialization helper was read through spelled-out key names taken from another addon, so a client that names a field differently gave no icon and no name and no error. The icon and the name are now found by what the field means (the first key that contains icon, or spec and name, and is not a role or border), and the keys of the table are listed once in chat when the class of the opponents is still unknown after five seconds, so the next fix does not need to guess.

Version 0.75.3: Fixes the health display in a running match, where the bars stayed full and the percentage stayed empty. The health value is no longer held back by a guess about the gates: being in combat, or the client reporting the match as engaged, now settles that the gates are open, and the match state counts only the states before the fight as preparation, so the end of a match (or the break between two Solo Shuffle rounds) no longer turns the rows back into full placeholder bars. The rows are also read again when the fight starts (at once, after 0.3 and after 1.5 seconds, because the arena units can still be missing in the first instant) and once per second during a match, so a row that was drawn full behind the gates and is never damaged still gets its number, and a missed event can no longer leave a stale bar. If the client's percentage does not work, the health is shown abbreviated instead of leaving the text empty, and a unit that is gone for a moment (stealth) keeps its last values instead of dropping to 0%. New command /gr hpdebug prints the match state, the gate flags, the unit's health values (only named as secret, never shown) and which route wrote the text, per opponent. Names in other alphabets (Cyrillic, Chinese, Korean) were drawn as empty boxes even with the fallback font; they now use the game's shadowed font family, which carries those alphabets.

Version 0.75.4: Distribution moves to GitHub releases and Wago.io. The TOC files now carry the Wago project id and the project website, and a release workflow builds the package from a version tag, publishes the GitHub release and uploads it to Wago. The addon itself is unchanged.

Version 0.75.5: Removed a leftover download-site link from a comment of the embedded DRList library. The addon itself is unchanged.

Version 0.75.6: Rewords the previous changelog entry. The addon itself is unchanged.

Version 0.75.7: Prepares the addon for the WowUp Hub. The Retail TOC is now named GladiusReloaded_Mainline.toc, like the Mists and TBC ones. The addon itself is unchanged.

Version 0.75.8: The README now links the Wago page by its readable address. The addon itself is unchanged.

Version 0.76.0: New layout presets under Profiles: Classic, Compact, Large and Minimal. A preset sets the size and spacing of the rows and the icons around them in one click. Colours, fonts, the position of the first row and all switches stay as they are, and a backup of the active profile is stored first, so a preset can be undone from the backup list.

Version 0.77.0: Translations. The settings window, its buttons, tooltips and the messages it prints are now available in German; every other client language keeps English. The language follows the game client, and any text without a translation is shown in English. Translations live in the Locales folder, one file per language (GC:RegisterLocale with English text as key), so further languages can be added without touching the code.

Version 0.78.0: French and Spanish translations of the settings window, its buttons, tooltips and messages. Spanish is also used for the Latin American client. Like the German one they follow the game client language, and any text without a translation stays English.

:P

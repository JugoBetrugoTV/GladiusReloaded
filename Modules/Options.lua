local _, GC = ...

local Options = { priority = 950 }
GC:RegisterModule("Options", Options, 950)

local APP_NAME = "GladiusReloaded"
local COMMUNITY_DISCORD = "discord.gg/rv2BsbE"
local TWITCH_CHANNEL = "twitch.tv/JugoBetrugoTV"

local CHANGELOG = {
    { "0.78.0", "New: French and Spanish translations of the settings window, its buttons, tooltips and messages. Spanish is also used for the Latin American client. Like the German one they follow the game client language, and any text without a translation stays English." },
    { "0.77.0", "New: translations. The settings window, its buttons, tooltips and the messages it prints are now available in German; every other client language keeps English. The language follows the game client, and any text without a translation is shown in English. Translations live in the Locales folder, one file per language, so further languages can be added without touching the code." },
    { "0.76.0", "New: layout presets (Classic, Compact, Large, Minimal) under Profiles. A preset sets the size and spacing of the rows and the icons around them in one click, in the way the other arena addons ship layouts. Colours, fonts, the position of the first row and all switches stay as they are, and a backup of the active profile is stored first so a preset can be undone from the backup list. Every value lies inside the limits the settings already enforce." },
    { "0.75.8", "The README now links the Wago page by its readable address. No change to the addon itself." },
    { "0.75.7", "Prepares the addon for the WowUp Hub: the Retail TOC is now named GladiusReloaded_Mainline.toc, like the Mists and TBC ones. No change to the addon itself." },
    { "0.75.6", "Reworded the previous changelog entry. No change to the addon itself." },
    { "0.75.5", "Removed a leftover download-site link from a comment of the embedded DRList library. No change to the addon itself." },
    { "0.75.4", "Moves distribution to GitHub releases and Wago.io. Adds the Wago project id and the project website to the TOC files, and a release workflow that builds the package from a version tag. No change to the addon itself." },
    { "0.75.3", "Fixes the health display in a running match, where the bars stayed full and the percentage stayed empty. The health value is no longer held back by a guess about the gates: being in combat, or the client reporting the match as engaged, now settles that the gates are open, and the match state counts only the states before the fight as preparation, so the end of a match (or the break between two Solo Shuffle rounds) no longer turns the rows back into full placeholder bars. The rows are also read again when the fight starts (at once, after 0.3 and after 1.5 seconds, because the arena units can still be missing in the first instant) and once per second during a match, so a row that was drawn full behind the gates and is never damaged still gets its number, and a missed event can no longer leave a stale bar. If the client's percentage does not work, the health is shown abbreviated instead of leaving the text empty, and a unit that is gone for a moment (stealth) keeps its last values instead of dropping to 0%. New command /gr hpdebug prints the match state, the gate flags, the unit's health values (only named as secret, never shown) and which route wrote the text, per opponent. Names in other alphabets (Cyrillic, Chinese, Korean) were drawn as empty boxes even with the fallback font; they now use the game's shadowed font family, which carries those alphabets." },
    { "0.75.2", "Fixes the empty health bars and the question marks that stayed in the preparation room and after the gates opened. Two separate faults. First, the opponents' units can already exist behind closed gates, with a health that says nothing yet, so the health bar was drawn empty while the power bar next to it was full; as in sArena the bar is now full for as long as the gates are shut (the match state is asked every half second, not only when an event arrives, so a missed event cannot leave the bars full for a whole match). Second, the client's specialization helper was read through spelled-out key names taken from another addon, so a client that names a field differently gave no icon and no name and no error. The icon and the name are now found by what the field means (the first key that contains icon, or spec and name, and is not a role or border), and the keys of the table are listed once in chat when the class of the opponents is still unknown after five seconds, so the next fix does not need to guess." },
    { "0.75.1", "Makes the class and specialization of the opponents show up in the preparation room and after the gates open, where rows stayed on question marks, the placeholder name and a neutral bar. The cause was a chain of assumptions: a row only used the client's own specialization helper when the specialization query answered with a secret, so if the client phrased hidden differently in the first moments (nothing, or 0) the helper was never asked. A specialization now counts as hidden as soon as the helper has an icon or a name for that opponent, which is proof enough, and the secret answer remains the second test. The class colour is also read when the client hands it out as one colour table instead of three numbers. The preparation room is refreshed twice more, after 1.5 and 3.5 seconds, because the client fills the specializations in over the first seconds and the class colour only reaches the rows after its game setting is on. If nothing at all has arrived after that, the addon says so once in chat and asks for the output of /gr specdebug, instead of leaving question marks without explanation." },
    { "0.75.0", "Rebuilds the preview so that it shows what a match shows, and trims what the addon costs on Retail. The preview used to draw its rows by a path of its own, which had drifted from the live one: it ignored the icon style, set the two text lines by itself and coloured the power bar one fixed blue. Now each sample opponent is turned into a slot of the same shape a real opponent has and goes through the very function that draws a live row, so class colour, name and specialization lines, icon type, healer marker, health value and power colour per power type are produced by the live code, and a change to the live look needs no second edit. Only the health and power numbers come from the sample. The samples are a Holy Priest, an Elemental Shaman and a Subtlety Rogue, as in a 3v3, and while the preview is up a live update can no longer overwrite a sample row. Where the client keeps arena auras from addons (Retail since 12.1.0) a real match shows no buffs, debuffs or class-icon auras, so the preview no longer draws them either. Retail: the events of the arena opponents (health, power, name, absorb, connection, every cast event, racial and announcement casts) are now registered per unit with the client, the way sArena registers each of its rows, instead of being delivered for every unit in the game and thrown away in Lua; an event that any module wants for all units still goes back to being delivered for all of them. Event delivery also no longer builds its argument table for an event nobody listens to. A disconnect of an opponent is now noticed, which the game does not report as an event for arena units: the game's own arena frame writes it into its status text, and that text is followed, as sArena does." },
    { "0.74.0", "Rebuilds the look of the arena rows after sArena's default layout. The class icon is now a square at the left edge of the row, inside it; to its right the health bar carries the player name on the left and the health value on the right, and a thin power bar under it carries the specialization on its own line. Trinket, racial and dispel icons hang on the right of the row, one after the other, the diminishing returns grow to the left of the row, and the cast bar sits under the bars next to the class icon. The default row is 168 by 44 with a 22 pixel gap, a 9 pixel power bar and 40, 32, 28 and 30 pixel icons. The earlier icon strip on the left of a bar-only row is gone as the default; every position is still adjustable, and a power bar switched off gives one line of text on a full-height bar as before. Profiles saved before this version get the new geometry once: row size, the class icon and power bar switches, the anchors and sizes of trinket, racial, dispel and diminishing returns and the cast bar offset are rewritten; colours, the position of the first row and every other choice stay. The setting 'Show class icon beside the row' is now called 'Show class icon', and the line setting 'Text in the bar' is now 'Specialization line'." },
    { "0.73.1", "Fixes the live arena display after comparing it with sArena. The main fault: the game's own arena frames were never hidden on any client, so every opponent was drawn twice, once as a row of this addon and once as the client's frame. They are now moved under a parent that is never shown while you are in an arena (out of combat, restored afterwards), exactly as sArena does it; they keep running in the background, which the diminishing returns and trinket mirrors need. The new switch 'Hide the game's own arena frames' on the General page turns this off. Rows are also decided the way sArena decides them: in an arena there is one row per opponent the match has (the announced number of specs), whether or not the unit can be seen at that moment, and an opponent who is not known yet or any more is a faded full bar in the last class colour instead of a missing row. Second, the health percentage stayed empty in a Retail match: the health numbers are secret there, so the old code gave up and wrote nothing. The percentage is now computed by the client (UnitHealthPercent) and handed straight to the text, as sArena does. Third, rows could not be shown or hidden once combat had started, which in an arena is the whole match, so a row that was cleared or only became known after a reload in combat stayed wrong until the match ended. A row that is already on screen now fades in and out through its alpha during combat, and the real show or hide follows when combat ends. An opponent who is out of sight also keeps the last health on the bar when a setting changes instead of being emptied." },
    { "0.73.0", "Makes the icon strip freely configurable, with the tracker settings written from scratch after studying what sArena offers. Diminishing returns: the growth direction can now be left, right, up or down (it was left or right); the frame round each icon can follow the severity (green, amber, red), be plain black or be switched off, with a width of 1 to 4 pixels; the time text has its own size, apart from the severity mark, and can be coloured by severity; the cooldown spiral can be reversed; on the Classic clients each diminishing returns category can be switched off on its own (the Retail tracker follows Blizzard's own tray, which does not tell the categories apart). Placement: the offsets of the trinket, racial, dispel and diminishing returns icons reach 400 pixels in either direction instead of 100 to 200, and in test mode any of these icons can be dragged with the left mouse button; the group moves as one, the offsets above follow while the mouse moves and are saved when it is released. The texts on the Trinket & Racial page now describe the new default arrangement. A new test (drconfigtest, 27 checks) drives all four growth directions through the anchor chain, the three frame styles, the width limit, a switched-off category, the drag of each of the four icon groups and its release in test mode." },
    { "0.72.1", "Brings the diminishing returns tracker back when the game's own arena frames are switched off, and makes the settings say what depends on what. On Retail the tracker mirrors Blizzard's tray of diminishing returns, and the trinket mirrors Blizzard's crowd-control remover; both are parts of the game's arena frames, and with the game setting showArenaEnemyFrames at 0 those frames are hidden, so the parts stopped updating and there was nothing to mirror. sArena solves this by hanging both parts under its own rows and making them invisible; the same is done here: out of combat, before the match, only the tray and the remover themselves are moved under the addon's rows (never the arena frames they belong to), made invisible so Blizzard's copy is not drawn next to ours, and put back when the module is switched off. In combat the move waits for the end of it. /gr drdebug now also prints the value of showArenaEnemyFrames and of the enemy DR setting, whether each tray was moved, and for every row how many icons are followed and how many are showing. Settings: the options that only act on the class icon (use unit portrait, icon style, class-coloured icon border, arena numbers) and on the power bar (line between health and power) are greyed out with a hint while that part is switched off, instead of looking dead; the notes on the Diminishing Returns page now describe the icon strip and the new method instead of asking for Edit Mode. A new test (claimtest) checks the move in and out of combat, a secret or missing part, an error in the client call, and the release." },
    { "0.72.0", "New design: the row is now the health bar alone, in the class colour, with a strip of icons on its left, the way the compact arena addons draw it. From the bar outwards the strip holds the trinket, the racial and then the diminishing returns, each a 36 pixel icon in a two pixel border of its state colour (green, amber or red for the diminishing returns, the ready and used colours for trinket and racial) with the remaining time large and outlined in the middle. Inside the bar the line of text is the opponent's specialization (the client's own text while the game hides it, the player name when that is not available), and the health value sits small in the upper right corner. The class icon beside the row, the arena number, the power bar and the severity marks are off by default; they come back with 'Show class icon', 'Show power bar', 'Show arena numbers' and 'Show severity'. New settings: 'Show class icon', 'Show power bar' and 'Text in the bar' (specialization or player name). When the class icon is switched on the strip starts at its edge instead of at the bar, and the corner marker moves into the bar when there is no icon to sit on. Profiles saved before this version get the new arrangement once: row size, the anchors of trinket, racial, diminishing returns and dispel icon and their icon sizes are rewritten; colours, text sizes, the position of the first row and every other choice stay. The default row is 190 by 30, the gap between rows 14. A new test (striptest) checks the anchor chain, both optional pieces and the text line." },
    { "0.71.1", "Fixes a flood of blocked-action errors from Blizzard's Backdrop code (\"attempt to perform arithmetic on local 'width' (a secret number value)\", 53 times in one session). Every outline in the arena rows -- the border around the portrait, the row border, the target marker and the trinket glow -- was a frame with Blizzard's BackdropTemplate hung on another region. The template recalculates its edge textures from the frame's own width and height whenever the size changes, and on Midnight a frame anchored to another region can report those as secret numbers, which the template then multiplies, with the error blamed on the addon. These outlines are now four plain coloured textures that follow the frame's corners and never need its size, so there is nothing to calculate. Look, thickness and colour settings are unchanged. The preview handle no longer carries the template either. The settings window and the two panels anchored to the screen keep theirs, because their sizes are always fixed numbers." },
    { "0.71.0", "Rebuilds the Midnight specialization display on exactly what sArena Reloaded 2.6.7 does, and nothing else, after 0.70.0 and 0.70.1 stayed empty in the game. The specialization icon and name of an opponent now come only from the client's info table (UnitFrameUtil.GetArenaOpponentSpecDisplayInfo) and are written straight into the row's own texture and text; the extra helper routes and the read-back test of 0.70.1 are gone. The client's role helper is used for one thing only, the healer marker: it draws the healer symbol on the row's own icon and nothing for the other roles, so the marker works again while the role is hidden. The options that depend on a hidden role say so instead of silently doing nothing: 'Glow only for healers' now glows for everyone while the role is hidden, and the nameplate healer marker shows a notice because nameplates cannot be told apart. Cast bars on Midnight now follow the client's cast duration object (StatusBar:SetTimerDuration), so a bar runs and empties like the cast does instead of staying full. The diminishing returns reset time defaults to 16.1 seconds on Midnight so a reset is never shown a moment early. All Blizzard arena frames stay untouched; only the addon's own rows are changed. As before, the result was checked against a model of the client, not inside the game: /gr specdebug (prep room) and /gr castdebug (after a match) print what the client really answers." },
    { "0.70.1", "Makes the specialization display work whether or not the client's helper behaves the way it was assumed to, and adds /gr specdebug. 0.70.0 relied on three things that cannot be told apart from outside the game: that the game reports the spec as a secret, that its display helper is called without error, and that the helper then really draws something. The icon and the name are now written by the helper first, and the texture or text is then asked what it holds: a value that came from a secret reads back as a secret, a plain answer means the helper did nothing, and in that case the same icon and name are written from the client's own info table instead. A helper that raises an error no longer disappears without a trace; its message is kept. A spec also counts as present when the client announces one for an opponent but returns nothing at all, not only when it returns a secret. Secret values are no longer compared with nil anywhere, which the game may refuse. /gr specdebug prints, for every row, what the client answers (types only, never the values), which route drew the icon and the name, and the last helper error, so a display that stays empty can be explained instead of guessed at." },
    { "0.70.0", "Fixes the question marks in the preparation room, and names drawn as rows of empty boxes. Since patch 12.1.5 the client keeps an opponent's specialization from addons, so there was no spec, no class and no name to show and every icon fell back to a question mark. The client now provides its own helpers that write the specialization icon, the specialization name and the class colour straight into a widget, and those are used: the big icon shows the specialization while the class is unknown (the corner icon is then hidden so it is not shown twice), the name line shows the specialization name until the gates open, the corner icon in a live match is drawn the same way, and the bar takes the class colour the client hands out. Values that arrive this way can be secret, so they are only passed to widgets and never calculated with; the dark trough behind a bar is the same colour at low opacity instead of a darker one. The client reports an opponent's class colour only while its game setting pvpFramesDisplayClassColor is on and plain red otherwise, so a red bar is never trusted without checking, and the setting is turned on once, out of combat, only while class colouring is switched on, and named in chat. Separately, names that are not plain ASCII were drawn as boxes because the font file in use holds only Latin letters, and players from every realm of a region meet in one arena; those names are now set in one of the game's own fonts, which have a replacement for every alphabet, at the size already chosen. Latin names keep the font from the settings. Not covered yet: the healer marker and the role icon, which also depend on the hidden specialization. Names in other alphabets could only be checked as a decision, not as a drawing, outside the game." },
    { "0.69.2", "Adds /gr castdebug. The cast bar shows in test mode but stays empty in a Retail arena, and nothing in the addon's own code explains it. The bar now counts, during a match, how many cast events for arena opponents actually reach it, what the game answers when asked for the cast -- nothing, a hidden value or a readable one -- and whether the bar was shown. Play one match, then type /gr castdebug to see where the chain breaks." },
    { "0.69.1", "Corrects the version the addon reports. From 0.66.0 on, the three client files kept announcing 0.65.0 while the code moved on, so the add-on list and the download page showed a version several releases old; the step that updated them silently stopped matching after a change in line endings, and now checks its own result. The Retail file also declares interface 120105 for patch 12.1.5, which is live since September, instead of only 12.1.0." },
    { "0.69.0", "Brings the dark settings back without touching any other addon. 0.68.0 stopped restyling AceGUI's shared widgets by leaving everything inside the window plain. The window now builds its controls from widget types of its own instead: every checkbox, slider, dropdown, colour swatch, button, text box, heading and description is created under a name only this addon uses, through the option setting AceConfig provides for exactly that. AceGUI keeps released widgets in pools sorted by that name, so these can keep their styling for good and still never reach another addon. The category tree on the left, which AceConfig can only build from the shared widget, is replaced by a list of the window's own, and each category is built on its own when it is chosen; the page still refreshes after every change. Left in their standard look are the scroll bar, the frame around embedded groups and the list a dropdown opens, because those always come from the shared pool. A new test opens every page of the window, checks that each shows the same controls as before and that none of them is a shared widget, and then takes fresh widgets from the shared pool the way another addon would, to make sure none of them carries anything of ours." },
    { "0.68.1", "Fixes a blocked-action error from range fading in combat. When none of the spells the range check rides on could answer, it fell back to the game's inspect distance -- a function the client protects while in combat. A protected call is not an error that can be caught, so the client blamed the addon every time. The fallback is now only asked out of combat; during a fight a row whose range cannot be read is left at full strength instead of being faded on a guess." },
    { "0.68.0", "Stops the settings window restyling other addons, and makes the settings reachable without the minimap button. Both were reported by a player. AceGUI keeps one shared pool of widgets for every addon in the game: a checkbox, slider or tree released by this window goes back into that pool and is handed to the next addon that builds an options page. The dark styling changed those widgets in place -- hidden template textures, extra textures, replaced fonts and anchors, even wrapped methods -- so once this window had been opened, other addons' settings came up in this addon's colours, and some kept restyling their own pages. Only the window itself is styled now; it is a widget type nobody else creates, and everything built inside it is left exactly as AceGUI made it, the way sArena and the other arena addons treat the shared library. About 650 lines of styling went with it. The settings can now also be opened from any data broker display such as Titan Panel, ChocolateBar or an ElvUI data text (left click opens them, right click toggles test mode), from the game's own Options - AddOns list, from the add-on compartment on every client, and with /gr as before. A reload is needed for other addons to lose the old styling." },
    { "0.67.0", "Fixes imported profiles losing their bar texture, and adds two things the other arena addons offer. Importing a profile ran it through an old migration that forced the original design values -- written when the bar texture was not yet a setting -- so every shared profile arrived with the default fill no matter what its author had chosen. That value is no longer forced, and an export and import of a profile with every switch flipped now comes back unchanged. New: the icon beside each row can show the opponent's specialization instead of the class, which is what tells a Holy Paladin from a Retribution Paladin; it falls back to the class icon while the specialization is unknown and a live unit portrait keeps priority. New: a middle click on a row can target the opponent or set focus, alongside the existing left and right click." },
    { "0.66.1", "Fixes a flood of errors from the diminishing returns tracker in rated matches, introduced in 0.65.0. In a restricted match the client passes the entries of its own diminishing returns tray to observers as secret values, and the new hook on entry updates called a method on one straight away. That update fires constantly, so a single unguarded line produced hundreds of errors per arena. Every value read from Blizzard's tray -- the tray, its entries and whether an entry is shown -- is now checked before it is touched and treated as unavailable when it cannot be read, and the observers run protected so a future restriction cannot turn them into an error stream again. A regression test drives a secret entry through the tray." },
    { "0.66.0", "Two additions for the things that get in the way of hitting the right target. Tab targets the nearest enemy, and an enemy is anything hostile -- a Grounding Totem, a pet, a Mirror Image -- so for as long as a match runs, whatever key currently targets the nearest enemy is pointed at the action that only ever picks enemy players, and put back exactly afterwards. Your saved key layout is never written to: the swap lives in this session only, a key you had unbound stays unbound, and a swap that falls in combat is carried out the moment combat ends. It is off by default, because changing what a key does is not something to do uninvited. Second, anything hostile in an arena that is not one of the three opponents is a summon, and its nameplate is now named in its own colour -- no list of creature identifiers is involved, so it covers every summon and keeps working when a new one is added. The client hides those nameplates by default; a separate switch turns the three game settings on and names each one in chat." },
    { "0.65.0", "Fixes diminishing returns showing up only sometimes on Retail. Two faults, both in how Blizzard's own tray was followed. The tracker refused to attach to that tray while the player was in combat, even though only the settings write it performs needs to wait -- reading and hooking do not -- so throughout an arena, where combat never drops, every retry did nothing and whether the icons appeared came down to whether the tray happened to exist in the seconds before the gates opened. And it followed only the call that says which category an entry stands for, not the one that refreshes an entry that already exists, so a second crowd control of the same kind against the same opponent often changed nothing. Both calls are now followed, along with the one that clears an entry, and each is treated purely as a reason to re-read the entry rather than as data, so nothing depends on an undocumented structure. The test harness gained a real function hook -- it had been doing nothing at all -- and a regression test that drives the tray through all three calls in combat." },
    { "0.64.0", "Stops marking every opponent's trinket as spent before the gates open. On Retail the tracker asked the client for a crowd control duration and treated merely being handed one as proof the trinket had been used -- but the client returns a duration object either way, so the icon went dark and red for all three opponents in the preparation room, which is exactly when it is read most carefully. It now checks whether that cooldown is actually counting, falls back to the client's own tray where it cannot tell, and treats a trinket as ready when neither answers: claiming an opponent has no trinket when they do is the costlier mistake. The racial slot no longer shows a question mark framed in the ready colour while an opponent's race is still unknown either -- it stays empty until the race is known and then fills in by itself." },
    { "0.63.0", "Reworks how a row reads, following what Gladius does rather than inventing a look. The empty part of a bar was a flat white wash: on a bright arena floor a full bar and an almost empty one looked nearly the same. It now carries the same texture as the filled part, tinted to a dark shade of the same colour, so the fill stands in a trough instead of a haze. Names are drawn in white with a black shadow again rather than in the class colour, because the bar underneath already carries that colour and a red name on a red bar is the hardest thing on the frame to read -- the class-coloured name remains available as a setting. Every label gained a real shadow, which it never had, and the health bar takes more of the row height than the resource bar, since health is what the row exists to show." },
    { "0.62.0", "Brings the dispel tracker and the interrupt lockout back on Retail. Both were switched off for the entire session on Midnight, on the assumption that the client no longer gives addons the combat log there. That assumption was too broad: the game does not take the combat log away from a client, it withholds it while a match restricts addons and hands it back afterwards, and it answers that question directly through its own query. Both modules now load everywhere and simply receive nothing while a restriction is active. An event registration the client refuses is also no longer written off forever -- it is remembered and asked for again the moment the client reports its restrictions changed, so detection resumes on its own without a reload. The two settings pages state that instead of claiming the features do not exist on Retail." },
    { "0.61.0", "Removes three settings that no code has read for a long time: a class icon switch superseded by the portrait option, an accent colour whose decoration was deleted when the rows were rebuilt, and a cast bar placement key replaced by the anchor controls. They sat in every saved profile pretending to do something. This is the same class of dead key as the bar texture found in 0.56.0, except these three turned out to be leftovers rather than lost features. The whole configuration was checked in both directions afterwards: no setting is read that has no default, and no default goes unread." },
    { "0.60.0", "Drops the two sample panels from the preview. Party support and the arena nameplate markers draw on your party frames and on enemy nameplates, never on the opponent rows, so the preview had been standing in for them with mock panels below the last row. Labelling them as samples in the previous version did not help: they still took up the space where a fourth and fifth opponent would be and drew the eye away from the frames the preview exists to show. Both are gone, along with the code that built and positioned them. The features themselves are untouched and work exactly as before in a match, and the healer crowd control alert still has its own preview button on the Combat Modules page." },
    { "0.59.0", "Labels the two sample panels in the preview. Party support and the arena nameplate markers do not draw on the opponent rows at all -- one belongs on your own party frames, the other on enemy nameplates -- so in the preview, where neither of those exists, both show a sample below the last row. Sitting there unlabelled they read like a fourth and fifth opponent. Each now carries a small caption saying it is a sample and where it appears in a real match. Nothing about either feature changed." },
    { "0.58.0", "The preview now marks the healer, which it never did. Both states were run side by side outside the game and every visible widget compared, and exactly one thing appeared in a real match but never in the preview: the role icon on the healer's row. It was drawn only in response to an opponent update, an event the preview does not raise, so it had no way to appear there. The look of that icon now lives in one place that both the preview and a live match go through, so the two cannot drift apart again. Everything the preview shows and a quiet arena does not -- casts, auras, diminishing returns, the trinket flash -- is event-driven and correct: those appear live the moment they happen." },
    { "0.57.0", "Removes the drop shadow added in the previous version. The texture it was drawn with is segmented rather than a smooth gradient, so at that edge width it did not read as a shadow at all but as a dashed black box hugging every row. The switch is gone with it instead of being left off by default, because an option nobody would ever turn on is not worth carrying. The bar texture, the highlight on the bars, the line between health and power and the class-coloured icon border are unaffected." },
    { "0.56.0", "Gives the rows an actual finish. The bar fill was hardcoded to the flat minimalist texture, even though a setting for choosing one has existed since the first version and five other fills ship in the addon folder -- nothing ever read that setting, so it did nothing. It now works, and the default is the Gladius fill rather than the flat one. On top of that each bar carries a highlight so it catches the light instead of reading as a solid block, a thin line separates health from power, a soft dark ring sits outside the row to lift it off bright arena floors without covering anything, and the class icon is framed in the class colour. Every one of those is a separate switch and every one can be turned off. Nothing about the layout, the anchors or the widgets other modules attach to has changed." },
    { "0.55.0", "The Buffs, Debuffs and Combat Modules pages now say when the client will not let them work. All three drive displays built from an opponent's auras, and Retail Midnight makes arena aura data secret: the game simply refuses to name an opponent's auras to addons. Nothing errors, but the display stays empty no matter how those settings are configured, which is indistinguishable from a broken setting. Each of the three pages now carries a line explaining that, shown only on a client where it applies. The settings themselves are untouched and apply again the moment the client answers. The dispel tracker, the interrupt lockout and the announcement destination already stated their own limits and are unchanged." },
    { "0.54.0", "Range now works the way Blizzard's raid frames do. Darkening only the bars, as the previous version did, turned out to be too quiet to read at a glance: on a partly emptied bar there is very little colour left to darken. The whole row is faded instead, to the same 0.55 the raid frames use, and back to full when the opponent is in range -- one uniform step across the entire row rather than a shade of a shade. A check that cannot answer counts as in range, exactly as an unchecked unit does there, so a row is never faded on a guess. This is the same mechanism the very first versions used; what made it unreadable back then was not the fading but the class colour being missing, which the previous version fixed. Greying out the class icon as well is still available as an extra signal." },
    { "0.53.0", "Class colours appear in a live match and the range check works on opponents at all. Two separate faults made the rows look dead. The class was read from UnitClass, which answers with a secret for arena opponents on Midnight, so there was no class token and every bar fell back to the same neutral grey; the announced opponent specialization already carries the class but was only used in the preparation room. The class is now taken from the specialization and from the player record behind the opponent's identifier as well, and once any source has answered it is kept for the rest of the match. The range check asked UnitInRange, which the client answers only for party and raid members and reports as unchecked for everyone else -- so the answer was always nothing, and no row was ever dimmed. It now rides on a harmful spell the player actually knows, picked once per match from a candidate list per class: a candidate that is unknown or wrong for the client is skipped without cost, and the first one that answers is used." },
    { "0.52.0", "Range is readable now and class colours never wash out. An opponent out of range used to make the whole row transparent, which on a bright arena floor took the class colour, the name and the health text with it: three rows that all looked like nothing in particular. The row now stays fully opaque and only the health and power bar are darkened, so an out-of-range opponent reads at a glance while staying a paladin or a rogue the entire time. The slider that used to set the transparency now sets that brightness and starts a little stronger than before, since darkening no longer costs any legibility. Greying out the class icon as well remains optional, and class-coloured names are on by default for new profiles." },
    { "0.51.0", "Brings back every settings page. The bundled checkbox widget still called SetDesaturation, a helper function the game itself provided for years and removed in Midnight. Creating the very first checkbox therefore failed, and because the settings window is built one control at a time, everything after that first checkbox was never created. That is why each category showed its heading and at most a slider or two and then stopped, and why disabling every other addon made it worse rather than better: another addon happened to carry a repaired copy of that widget, and while it was loaded it was the one being used. The widget is now on the fixed version and asks the texture to desaturate itself. On top of that the window styling can no longer take a page down with it: a control that cannot be styled is shown plain and named once in the chat frame, and the rest of the page is built as normal." },
    { "0.50.0", "Detects the arena addons that actually matter. The conflict check only looked for three addon folders and sArena was not among them, so it reported that nothing else was running while another addon drew a second row for every opponent right next to these ones. That single blind spot is what made duplicated frames impossible to explain. The list now covers sArena, sArena Reloaded, Gladius, GladiusEx, ArenaCore and the common repackages, the warning states plainly that two addons are each drawing their own rows, and it is repeated when an arena starts instead of once at login where it scrolls away unseen. The diagnostic commands built while hunting this are gone again." },
    { "0.47.0", "Rebuilds the arena rows from scratch. The old implementation created every row in one arrangement and then rearranged it into a second, so two layouts lived in the same file and could disagree; it also still built decorations of a retired design that existed only to be hidden again. Each row is now constructed once, in its final shape, and a separate step applies only what the settings control. Everything other modules attach to is unchanged: the row itself, its health and power bars, the portrait, the specialisation icon and the alpha and portrait state helpers. Behaviour is unchanged too, including secret-value guards, deferred changes during combat, click handling, the movable preview and saved positions." },
    { "0.46.0", "Clears whatever draws on top of the arena rows instead of trying to name it in advance. Anything visible that overlaps the rows, is not part of this addon and is of comparable size is hidden through a secure visibility driver, and every removal is reported by name so it can be undone. Adds /gr sweep to run it on demand and /gr overlap to list what overlaps a row, this addon's own widgets included. Blizzard's arena frames are hidden through that same driver, because a plain hide never held: the client drives them from the secure environment and restored them immediately." },
    { "0.44.1", "Stops arena announcements repeating. The marks that record which opponent was already announced were cleared on every preparation event, and the client fires that event repeatedly, so every opponent was announced again each time. The marks are now kept until the arena is left. An unknown class no longer produces a trailing dash either." },
    { "0.43.0", "Removes the interrupt tables for Burning Crusade and Mists, which were taken from another addon. Detection never needed them: a SPELL_INTERRUPT entry in the combat log identifies the interrupt and names the spell by itself. Only the school lockout needs a length, which no API exposes; Retail keeps its own verified durations and the classic clients use an adjustable estimate." },
    { "0.41.0", "Lets the switch for Blizzard's arena frames work on Retail as well. It was restricted to the classic clients on the assumption that Retail offered no supported way to turn them off, which was wrong: the client exposes the same interface setting there, and leaving it untouched meant every opponent kept being drawn twice, once on a Gladius Reloaded row and once on the client's own frame with a different design. The switch now applies on every client and reports the resulting setting in chat, since the effect is only visible inside an arena. On Retail it also switches off the diminishing returns display, which reads Blizzard's arena tray; the option states that." },
    { "0.40.0", "Makes the preview show what a real match shows. Until now it demonstrated one feature per row: diminishing returns only on the first, auras and indicators only on the second, the interrupt lockout only on the third. A real arena gives every opponent all of them, so the preview looked nothing like the thing it was supposed to preview. Every row now receives the same widgets it would receive live, and the combat, party target and target-of-target indicators are drawn on all rows instead of a single one." },
    { "0.39.3", "Extends /gr diag to find the cause of duplicated frames without entering a match. It now lists every other Gladius folder in the AddOns directory and whether it is loaded, because a second, older copy receives its own private namespace: it registers its own modules and draws its own rows without ever colliding with these, which on screen looks like every frame existing twice while the older copy keeps its own preview. The report also prints the real geometry of the first row, so the running layout can be compared against the current one." },
    { "0.39.2", "Records the state that matters during a match by itself, so duplicated frames no longer have to be captured from inside a live game. Entering any arena, including a skirmish, stores which of the client's own arena frames were visible and how many rows this addon drew; /gr diag prints that afterwards from anywhere. The General page now also states plainly what applies on Retail: the client's arena frames cannot be switched off from an addon without tainting the interface, so they are either moved apart or turned off in Edit Mode, at the cost of the source the diminishing returns display reads there." },
    { "0.39.1", "Fixes the previous version's switch for Blizzard's arena frames never taking effect on the classic clients: it required the newer C_CVar namespace, which those clients do not all provide, so the module disabled itself silently. It now falls back to the plain interface functions that every client has. Adds /gr diag, which prints the client, the Blizzard arena frame setting, which of the game's own arena frames are currently visible, any other arena addons detected and how many rows this addon itself is drawing, so duplicated rows can be attributed instead of guessed at." },
    { "0.39.0", "Turns off the game's own arena enemy and preparation frames on the classic clients, where they were drawn underneath these frames and repeated every opponent twice, once with the player name and once with the specialisation. This goes through the client's own interface setting, so no protected frame is hidden or reparented from addon code. A switch on the General page controls it. Retail keeps its native frames, because Edit Mode governs them there and the diminishing returns mirror reads Blizzard's arena tray." },
    { "0.38.0", "Adopts DRList-1.0 as the diminishing returns data source, an MIT licensed library by Wardz that maintains the categorisation for every supported client. Tracked crowd control grows from roughly a hundred spells to over a thousand, and the curve is now read per category instead of assumed: knockbacks become immune immediately, and every client gets its own number of reduction steps. The severity marker is derived from the real multiplier, so a category that is already immune can no longer display a quarter-duration icon. The addon's own compact list remains as the fallback for anything the library does not carry." },
    { "0.37.1", "Corrects the diminishing returns curve on Midnight. Patch 12.0.0 made a target fully immune after two applications instead of three and shortened the category reset to 16 seconds, but the tracker still advertised a quarter-duration third cast that the client would already refuse. The curve and the reset default now follow the client in use; earlier retail builds use 18 seconds and the classic clients keep their longer legacy window." },
    { "0.37.0", "Rebuilds arena pet frames and the enemy dispel tracker as original implementations. The pet bar no longer relies on a class list: Blizzard's own unit watch shows it exactly when an opponent has a pet, so it now covers every class that can summon one instead of only Warlocks and Hunters. The dispel tracker carries no spell table at all. A spell that produces a dispel entry in the combat log identifies itself, and its cooldown is read from the game's spell data, which keeps long-cooldown dispels such as Cauterizing Flame or Mass Dispel correct without any list to maintain. The icon appears once an opponent has actually dispelled and then stays, showing when it is ready again. Both require combat log access for detection and are therefore unavailable on Retail Midnight." },
    { "0.36.0", "Removes every part of the addon that was derived from another author's work, so that all remaining code and data are original to Gladius Reloaded. Arena pet frames, the enemy dispel cooldown tracker, the Burning Crusade specialization detection and its spell table, and the extended diminishing-returns spell lists have been deleted. Diminishing returns continue to work from the addon's own built-in category list on every client and from Blizzard's native tracker on Retail; Burning Crusade no longer shows opponent specializations, because that client provides no specialization API. Any saved settings for the removed features are ignored." },
    { "0.35.0", "Updates all client metadata for Midnight 12.1.0, released 11 August 2026. The Retail file declares interface 120100 alongside 120007 so it loads on both builds; Burning Crusade Anniversary stays on 2.5.6 and Mists of Pandaria Classic on 5.5.4. Patch 12.1.0 makes arena aura data fully secret: reading auras by index, slot or instance ID now raises a Lua error for addons, and UNIT_AURA delivers a secret payload. Every aura path already runs through the addon's guarded reader, so nothing errors, but aura-driven displays stay empty in Retail arenas until Blizzard's new aura containers are adopted. Enemy names, in exchange, are no longer secret during a match and now appear normally. Raid rank queries also became secret and are no longer branched on directly. Portraits fall back to the class icon when Retail refuses a protected unit, the interrupt lockout reads channel state through the guarded cast API, and the legacy aura accessor is checked for existence before use." },
    { "0.34.0", "Declares interface 20505 next to 20506 in the Burning Crusade client file, so it also loads on the previous client build." },
    { "0.33.3", "Removes the interface taint that could leave action buttons unclickable after Mind Control. To obtain Blizzard's protected DR tray, the addon briefly opened and closed Edit Mode and could generate Blizzard's compact arena frames itself. Edit Mode manages the action bar layout, so driving it from addon code taints those bars; the damage only surfaced once protected code rebuilt them, which is exactly what a Mind Control ending does. Diminishing returns are now read only from frames Blizzard has built itself, using a hook that waits for them instead of forcing Edit Mode open." },
    { "0.33.2", "Fixes blocked-action errors from arena announcements. Midnight turned SendChatMessage into a protected function, so any addon call was rejected instead of sent; announcements now detect that and print to your own chat frame, with the destination selector disabled and explained on affected clients." },
    { "0.33.1", "Fixes the crowded preview and the layering of the trackers. The interrupt lockout now shares the class-icon slot instead of stacking a second icon on top of the aura highlight, the absorb amount no longer overlaps the health percentage, the preview drag header clears the buff row and the arena nameplate demonstration moved out of the second row into the panel column below the frames." },
    { "0.33.0", "Adds the interrupt-lockout display over the class icon and an announcement suite for drinking, low health, resurrects, new enemies and detected specs." },
    { "0.32.8", "Fixes the empty TBC settings window when JugoUI is enabled. JugoUI 1.0.113 exposes a reduced AceGUI core as a newer shared library and replaces Ace3's full Flow/List layout engine; Gladius Reloaded now keeps its complete AceGUI implementation regardless of addon load order." },
    { "0.32.7", "Keeps the normal preview fully readable instead of permanently stacking disconnected, stealth, destroyed, Feign Death and range opacity across all sample rows. Each reduced-opacity state is now demonstrated only while its own setting is changed, and the preview drag header ignores inherited row alpha so it stays opaque." },
    { "0.32.6", "Makes preview mode unmistakable and directly movable. A highlighted preview handle sits above the rows, and holding the left mouse button on either the handle or any arena row moves the complete group and saves the canonical frame position." },
    { "0.32.5", "Keeps arena frames visible when opponents enter stealth, Vanish or another unseen state. Known slots stay visible as faded unknown players until Blizzard explicitly clears them or the player leaves the arena; follow-up name, connection, spec and match-state refreshes can no longer delete them." },
    { "0.32.4", "Completes the preview layering and lifecycle pass: Shadowsight and the standalone healer-CC alert now render above settings, legacy-disabled test mode initializes itself when requested, and deferred refresh/layer work waits safely until combat protection ends." },
    { "0.32.3", "Fixes the live preview being hidden behind the custom settings window. Arena frames and all attached widgets are raised above the configuration while preview is active, their original strata are restored afterwards, and the header button now shows the active PREVIEW ON state." },
    { "0.32.2", "Rebuilds every settings dropdown around Ace3's native pullout lifecycle. The theme no longer overrides pooled item height, anchors, scroll-child geometry, menu height, draw layers, AddItem or Open, eliminating blank oversized menus across all settings and profile selectors." },
    { "0.32.1", "Fixes repeated settings-window errors by clamping every themed Ace3 region draw sublevel to WoW's supported -8 through 7 range; dropdown checkmarks now use the highest valid overlay sublevel." },
    { "0.32.0", "Full stability pass for Retail, MoP and TBC: validates imported and legacy settings, blocks unavailable native events before registration, adds safe font fallback, hardens secret-value API reads, observes Blizzard DR/trinket frames without protected mutations, and resets every runtime tracker cleanly across module disable, re-enable and preview transitions." },
    { "0.31.1", "Fixes every Ace3 dropdown menu centrally: pooled entries are restyled when added and whenever the pullout opens, with explicit text visibility, readable colors, stable draw layers and correctly recalculated menu height." },
    { "0.31.0", "Makes reset-spiral and instant-cooldown settings affect both fallback and Retail mirror trackers live; preserves exact cooldown start/duration data and mirrors readable Blizzard DR cooldowns instead of estimating them." },
    { "0.30.0", "Hardens module startup and shutdown with transactional cleanup, prevents duplicate or mutation-sensitive event delivery, cancels pending timers cleanly and adopts ArenaCore's priority-based LossOfControl healer-CC detection with cross-client aura fallback." },
    { "0.29.0", "Removes menu control tiles, compacts Advanced into one release-history field, fixes the Colors navigation icon and gives Profile controls reliable two-column spacing." },
    { "0.28.2", "Removes the unreliable automatic tab/accordion transformation and restores every setting to its proven AceConfig page while keeping the new window, icon navigation, header and footer." },
    { "0.28.1", "Fixes empty settings pages by giving each Ace3 tab the full content area and opening every collapsible section by default." },
    { "0.28.0", "Rebuilds the settings layout around the ArenaCore reference: icon navigation, page tabs, collapsible sections, header actions and a fixed community/version footer." },
    { "0.27.0", "Fills Advanced with community links, creator information, client diagnostics and the complete documented version history." },
    { "0.26.0", "Redesigned sliders, dropdowns, navigation and window spacing; removed the visible Ace3 Control Center label." },
    { "0.25.0", "Audited every visible setting against live runtime behavior and preview mode; expanded party, nameplate and Shadowsight previews." },
    { "0.24.1", "Uses the fixed ArenaCore DR category icons." },
    { "0.24.0", "Improved settings cards, padding, active navigation state and footer presentation." },
    { "0.23.2", "Made category rendering deterministic across repeated switches and corrected pooled AceGUI widget handling." },
    { "0.23.1", "Fixed unsafe texture clearing in the custom theme that caused SetNormalTexture errors." },
    { "0.23.0", "Reworked the standalone configuration window with responsive columns, stronger hierarchy, hover states and clearer descriptions." },
    { "0.22.5", "Fixed checkbox skin ownership so categories no longer appeared empty." },
    { "0.22.4", "Completed the Ace3 migration for anchors, offsets, growth, text, borders, reset actions and legacy-setting migration." },
    { "0.22.3", "Restored all layout-independent options for sizing, positioning, auras, fonts, colors and quick profiles." },
    { "0.22.2", "Fixed custom-window font initialization and made unsupported combat events fail safely and transactionally." },
    { "0.22.1", "Moved configuration into an exclusive custom AceGUI window instead of the Blizzard Settings interface." },
    { "0.22.0", "Reduced the addon to the original Gladius layout and integrated AceConfig, AceGUI, AceDB and AceDBOptions." },
    { "0.21.4", "Added secure arena-frame interaction: left click targets the opponent and right click sets focus." },
    { "0.21.3", "Removed an invalid channel-interrupted event and hardened cross-client event registration." },
    { "0.21.2", "Corrected minimap launcher geometry and native border presentation on all supported clients." },
    { "0.21.1", "Removed legacy settings, added live module indicators, grouped unavailable controls and added reset confirmation." },
    { "0.21.0", "Introduced the Obsidian settings interface with grouped navigation, searchable paths, control cards, responsive columns and live preview." },
    { "0.20.1", "Added out-of-range widget events, complete Retail/MoP/TBC DR maps, DR severity and Retail protected-value mirroring." },
    { "0.20.0", "Added aura highlights, party support, arena nameplates, the Shadowsight timer, extended widgets and click-through mode." },
    { "0.19.0", "Updated all supported clients for 18 July 2026 and fixed delayed arena units, stealth state, MoP trinkets, cast stops and TBC interrupts." },
    { "0.15.0", "Added interrupt-aware cast bars, composable opacity states, stealth/Feign handling, party targets, combat state, target-of-target and tooltips." },
    { "0.14.3", "Added a guarded one-time Retail preparation-room reload path with loop prevention; Classic clients remain unaffected." },
    { "0.14.2", "Removed redundant profile activation behavior." },
    { "0.14.1", "Kept secure arena frames visible during preparation even when specialization data arrives late or after reload." },
    { "0.14.0", "Added minimap and configuration launchers, artwork and category glyphs; updated Retail, MoP Classic and TBC Anniversary metadata." },
    { "0.13.0", "Removed generic enemy cooldown rows and consolidated the addon into one cross-version codebase." },
}

local ANCHOR_POINTS = {
    TOPLEFT = "Top left", TOP = "Top", TOPRIGHT = "Top right",
    LEFT = "Left", CENTER = "Center", RIGHT = "Right",
    BOTTOMLEFT = "Bottom left", BOTTOM = "Bottom", BOTTOMRIGHT = "Bottom right",
}
local BAR_STYLES = {
    GLADIUS = "Gladius", MINIMALIST = "Minimalist", BRIGHT = "Bright",
    SMOOTH = "Smooth", STIPPLED = "Stippled", FLAT = "Flat",
}
local HORIZONTAL_GROWTH = { LEFT = "Left", RIGHT = "Right" }
local FOUR_GROWTH = { LEFT = "Left", RIGHT = "Right", UP = "Up", DOWN = "Down" }
local DR_BORDERS = { STATE = "Severity colour", BLACK = "Black", NONE = "None" }
local DR_CATEGORY_ORDER = {
    "stun", "incapacitate", "disorient", "fear", "cyclone", "silence", "root",
    "disarm", "mindcontrol", "horror", "randomstun", "randomroot", "knockback",
    "charge", "scatter", "counterattack", "chastise", "kidneyshot",
    "unstableaffliction", "deathcoil",
}
local function DRCategoryToggles()
    local args = {}
    for position, category in ipairs(DR_CATEGORY_ORDER) do
        local label = category:sub(1, 1):upper() .. category:sub(2)
        args[category] = {
            type = "toggle", name = label, arg = "dr.categories." .. category, order = position,
            get = function(info) return GC.Config:Get("dr.categories." .. category) ~= false end,
            set = function(info, value) GC.Config:Set("dr.categories." .. category, value and true or false) end,
            disabled = function() return not GC.Config:Get("dr.enabled") end, width = "relative", relWidth = 0.32,
        }
    end
    return args
end
local ICON_SIDES = { LEFT = "Left", RIGHT = "Right" }
local TRACKER_ANCHORS = { FRAME = "Arena frame", TRINKET = "Trinket", RACIAL = "Racial" }
local RACIAL_ANCHORS = { FRAME = "Arena frame", TRINKET = "Trinket" }
local ANNOUNCE_DESTINATIONS = {
    self = "Self (chat window)", party = "Party", instance = "Instance chat",
    raid = "Raid", say = "Say", rw = "Raid warning",
}

local function Get(info)
    return GC.Config:Get(info.arg)
end

local function Set(info, value)
    GC.Config:Set(info.arg, value)
    if info.arg == "frames.point" or info.arg == "frames.relativePoint"
        or info.arg == "frames.x" or info.arg == "frames.y" then
        GC.Config:Set("frames.individualPositions", {})
    end
end

local function GetColor(info)
    local color = GC.Config:Get(info.arg) or { 1, 1, 1, 1 }
    return color[1], color[2], color[3], color[4] or 1
end

local function SetColor(info, red, green, blue, alpha)
    GC.Config:Set(info.arg, { red, green, blue, alpha or 1 })
end

local function DisabledUnless(path)
    return function() return not GC.Config:Get(path) end
end

local function Header(name, order)
    return { type = "header", name = name, order = order, width = "full" }
end

local function Description(name, order)
    return { type = "description", name = name, fontSize = "medium", order = order, width = "full" }
end

-- Shown only on a client where the capability is missing. Everything below it on
-- the page still applies the moment the client can answer again, so the controls
-- stay usable rather than being greyed out for good.
local function CapabilityNotice(capability, text, order)
    return {
        type = "description", order = order, width = "full", fontSize = "medium",
        name = text,
        hidden = function() return GC.API:Has(capability) end,
    }
end

local function ReadOnlyInput(name, value, order, description)
    return {
        type = "input", name = name, desc = description, order = order,
        get = function() return value end,
        set = function() end,
        width = "relative", relWidth = 0.49,
    }
end

local function BuildChangelogText()
    local lines = {
        "GLADIUS RELOADED",
        "COMPLETE RELEASE HISTORY",
        "",
    }
    for _, entry in ipairs(CHANGELOG) do
        lines[#lines + 1] = "VERSION " .. entry[1]
        lines[#lines + 1] = entry[2]
        lines[#lines + 1] = ""
    end
    return table.concat(lines, "\n")
end

local function Toggle(name, path, order, description, disabled)
    return {
        type = "toggle", name = name, desc = description, arg = path, order = order,
        get = Get, set = Set, disabled = disabled, width = "relative", relWidth = 0.49,
    }
end

local function Range(name, path, order, minimum, maximum, step, description, disabled)
    return {
        type = "range", name = name, desc = description, arg = path, order = order,
        min = minimum, max = maximum, step = step, bigStep = step,
        get = Get, set = Set, disabled = disabled, width = "relative", relWidth = 0.49,
    }
end

local function Color(name, path, order, description, disabled)
    return {
        type = "color", name = name, desc = description, arg = path, order = order,
        hasAlpha = true, get = GetColor, set = SetColor, disabled = disabled,
        width = "relative", relWidth = 0.49,
    }
end

local function Select(name, path, order, values, description, disabled)
    return {
        type = "select", name = name, desc = description, arg = path, order = order,
        values = values, get = Get, set = Set, disabled = disabled,
        width = "relative", relWidth = 0.49,
    }
end

local function Execute(name, order, callback, description, confirm)
    return {
        type = "execute", name = name, desc = description, order = order,
        func = callback, confirm = confirm, width = "relative", relWidth = 0.32,
    }
end

local PAGE_ICONS = {
    general = "Interface\\Icons\\INV_Misc_Gear_01",
    frames = "Interface\\Icons\\Ability_Warrior_OffensiveStance",
    castbar = "Interface\\Icons\\Spell_Holy_MagicalSentry",
    trinkets = "Interface\\Icons\\INV_Jewelry_TrinketPVP_01",
    buffs = "Interface\\Icons\\Spell_Holy_PowerWordShield",
    debuffs = "Interface\\Icons\\Spell_Shadow_CurseOfTounges",
    dr = "Interface\\Icons\\Spell_Nature_Polymorph",
    announce = "Interface\\Icons\\Ability_Warrior_BattleShout",
    combat = "Interface\\Icons\\Ability_DualWield",
    fonts = "Interface\\Icons\\INV_Misc_Note_01",
    colors = "Interface\\Icons\\INV_Potion_02",
    profiles = "Interface\\Icons\\INV_Misc_GroupLooking",
    advanced = "Interface\\Icons\\Trade_Engineering",
}

function Options:BuildOptions()
    local profileOptions = LibStub("AceDBOptions-3.0"):GetOptionsTable(GC.Config.aceDB)
    profileOptions.name = "Profiles"
    profileOptions.order = 90
    profileOptions.args.quickProfiles = {
        type = "group", name = "Quick profiles", inline = true, order = 1,
        args = {
            global = Execute("Use Global profile", 1, function()
                GC.Config:SetProfile("Global")
                GC:GetModule("Profiles"):ApplyActive()
            end),
            realm = Execute("Use or create Realm profile", 2, function()
                local profiles = GC:GetModule("Profiles")
                profiles:SelectOrCreate(profiles:GetRealmKey())
            end),
            character = Execute("Use or create Character profile", 3, function()
                local profiles = GC:GetModule("Profiles")
                profiles:SelectOrCreate(profiles:GetCharacterKey())
            end),
            duplicate = Execute("Duplicate active profile", 4, function()
                local source = GC.Config.db.profileKey
                local destination, suffix = source .. " Copy", 2
                while GC.Config.db.profiles[destination] do
                    destination = source .. " Copy " .. suffix
                    suffix = suffix + 1
                end
                GC.Config:CopyProfile(source, destination)
                GC.Config:SetProfile(destination)
            end),
            reset = Execute("Reset active profile", 5, function()
                GC.Config:ResetProfile()
            end, "Restores the original Gladius defaults for the active profile.", true),
        },
    }
    for _, key in ipairs({ "global", "realm", "character", "duplicate", "reset" }) do
        profileOptions.args.quickProfiles.args[key].relWidth = 0.49
    end
    profileOptions.args.presets = {
        type = "group", name = "Layout presets", inline = true, order = 2,
        args = {
            intro = Description("Sets the size and spacing of the rows and the icons around them. Colours, fonts, the position of the first row and your switches stay as they are. A backup of the active profile is stored first.", 0),
        },
    }
    for index, preset in ipairs(GC:GetModule("Profiles").presets) do
        profileOptions.args.presets.args[preset.key] = Execute(preset.name, index, function()
            local name = GC:GetModule("Profiles"):ApplyPreset(preset.key)
            if name then GC:Print(GC.L["Applied the "] .. GC.L[name] .. GC.L[" layout preset. The previous settings are in the backup list."]) end
        end, preset.description)
        profileOptions.args.presets.args[preset.key].relWidth = 0.24
    end
    profileOptions.args.transfer = {
        type = "group", name = "Import, export and backups", inline = true, order = 90,
        args = {
            backup = Execute("Create backup", 1, function() GC:GetModule("Profiles"):Backup("manual") end,
                "Stores a rolling backup of the active profile."),
            generate = Execute("Generate export", 2, function()
                self.exportText = GC:GetModule("Profiles"):Export()
                LibStub("AceConfigRegistry-3.0"):NotifyChange(APP_NAME)
            end, "Creates a checksum-protected text export."),
            exportText = {
                type = "input", name = "Export data", order = 3, multiline = 6, width = "full",
                get = function() return self.exportText or "" end,
                set = function(_, value) self.exportText = value end,
            },
            importText = {
                type = "input", name = "Import data", order = 4, multiline = 6, width = "full",
                get = function() return self.importText or "" end,
                set = function(_, value) self.importText = value end,
            },
            import = Execute("Import as new profile", 5, function()
                local name, importError = GC:GetModule("Profiles"):Import(self.importText or "")
                if name then
                    self.importText = ""
                    GC:Print(GC.L["Imported profile: "] .. name)
                else
                    GC:Print(GC.L["Import failed: "] .. tostring(importError))
                end
            end, "Imports profile data without executing Lua code."),
        },
    }
    profileOptions.args.transfer.args.backup.relWidth = 0.49
    profileOptions.args.transfer.args.generate.relWidth = 0.49
    profileOptions.args.transfer.args.import.relWidth = 0.49

    local advancedArgs = {
        intro = Description("Community, release history and cross-client diagnostics.", 0),
        communityHeader = Header("Community & creator", 10),
        discord = ReadOnlyInput("Discord invite", COMMUNITY_DISCORD, 11,
            "Select the address and press Ctrl+C to copy it."),
        twitch = ReadOnlyInput("Twitch channel", TWITCH_CHANNEL, 12,
            "Creator channel: JugoBetrugoTV. Select the address and press Ctrl+C to copy it."),
        diagnosticsHeader = Header("Diagnostics", 20),
        debug = Toggle("Debug output", "advanced.debug", 21),
        secret = Description("Retail protected-value safeguards are always enabled. Ace3 provides the configuration, widgets and profile database.", 22),
        version = Description(GC.L["Installed version: "] .. GC.version .. GC.L["  |  Client project: "] .. tostring(GC.API.project), 23),
        changelogHeader = Header("Changelog", 30),
        changelog = {
            type = "input", name = "Release history", order = 31, multiline = 26, width = "full",
            get = function() return BuildChangelogText() end,
            set = function() end,
        },
    }

    local options = {
        type = "group",
        name = "Gladius Reloaded",
        childGroups = "tree",
        args = {
            general = {
                type = "group", name = "General", order = 10,
                args = {
                    intro = Description("Original Gladius presentation with secure arena targeting and cross-client combat modules.", 1),
                    visibility = Header("Visibility", 10),
                    hideOutside = Toggle("Hide outside arenas", "general.hideOutsideArena", 11),
                    hideBlizzard = Toggle("Hide the game's own arena frames", "general.hideBlizzardFrames", 11.5,
                        "Moves the client's arena frames out of sight while you are in an arena, so every opponent is drawn once. They keep running in the background, which the diminishing returns and trinket tracking rely on."),
                    arenaNumbers = Toggle("Show arena numbers", "general.showArenaNumber", 12,
                        "The number is drawn on the class icon, so it needs 'Show class icon' on the Arena Frames page.",
                        DisabledUnless("frames.showClassIcon")),
                    minimap = Toggle("Show minimap button", "launcher.showMinimap", 13),
                    minimapAngle = Range("Minimap button position", "launcher.angle", 14, 0, 359, 1, nil, DisabledUnless("launcher.showMinimap")),
                    interaction = Header("Interaction", 20),
                    locked = Toggle("Lock frame position", "general.locked", 21),
                    target = Toggle("Left click targets opponent", "general.clickTarget", 22),
                    focus = Toggle("Right click sets focus", "general.rightClickFocus", 23),
                    middle = Select("Middle click", "general.middleClick", 23.5,
                        { NONE = "Nothing", TARGET = "Target opponent", FOCUS = "Set focus" }),
                    clickThrough = Toggle("Click-through during arena", "general.clickThrough", 24,
                        "Disables all mouse interaction with arena frames while a match is active."),
                    scale = Range("Frame scale", "general.scale", 25, 0.5, 2, 0.05),
                    alpha = Range("Frame opacity", "general.alpha", 26, 0.2, 1, 0.05),
                    previewHeader = Header("Preview", 30),
                    preview = Execute("Toggle arena preview", 31, function() GC:GetModule("TestMode"):Toggle() end),
                    indicatorHeader = Header("Indicators", 40),
                    targetIndicator = Toggle("Target indicator", "indicators.target", 41),
                    focusIndicator = Toggle("Focus indicator", "indicators.focus", 42),
                    partyTargets = Toggle("Party target indicators", "indicators.partyTargets", 43),
                    combatIndicator = Toggle("Combat indicator", "indicators.combat", 44),
                    targetOfTarget = Toggle("Target-of-target text", "indicators.targetOfTarget", 45),
                    tooltips = Toggle("Arena frame tooltips", "indicators.tooltips", 46),
                    combatTooltips = Toggle("Allow tooltips in combat", "indicators.tooltipsInCombat", 47, nil, DisabledUnless("indicators.tooltips")),
                    targetLabel = Toggle("Show TARGET label", "indicators.targetLabel", 48, nil, DisabledUnless("indicators.target")),
                    focusLabel = Toggle("Show FOCUS label", "indicators.focusLabel", 49, nil, DisabledUnless("indicators.focus")),
                    thickness = Range("Indicator border size", "indicators.thickness", 50, 1, 6, 1),
                    widgetHeader = Header("Extended widgets", 60),
                    outOfCombat = Toggle("Show combat indicator out of combat", "indicators.showOutOfCombat", 61),
                    inCombat = Toggle("Show combat indicator in combat", "indicators.showInCombat", 62),
                    sap = Toggle("Use Sap and combat icons", "indicators.useSapIcon", 63),
                    partyText = Toggle("Arena target text on party frames", "indicators.partyTargetText", 64),
                    rangeHeader = Header("Range fading", 70),
                    range = Toggle("Fade opponents out of range", "range.enabled", 71),
                    rangeAlpha = Range("Out-of-range opacity", "range.alpha", 72, 0.1, 1, 0.05,
                        "Opacity of the whole row while the opponent is out of range, the way Blizzard fades a raid frame. 0.55 is the value the raid frames use.", DisabledUnless("range.enabled")),
                    portraitFade = Toggle("Also grey out the class icon", "range.fadePortrait", 73, nil, DisabledUnless("range.enabled")),
                },
            },
            frames = {
                type = "group", name = "Arena Frames", order = 20,
                args = {
                    design = Description("Laid out like sArena: class icon at the left of the row, health bar with the name and health value, a thin power bar with the specialization under it. Trinket, racial and dispel hang on the right of the row, diminishing returns on its left, the cast bar under it.", 1),
                    geometry = Header("Row geometry", 10),
                    width = Range("Bar width", "frames.width", 11, 100, 500, 1),
                    height = Range("Frame height", "frames.height", 12, 28, 100, 1),
                    spacing = Range("Row margin", "frames.spacing", 13, 0, 130, 1),
                    growUp = Toggle("Grow upward", "frames.growUp", 14),
                    placement = Header("Frame anchor", 15),
                    point = Select("Frame point", "frames.point", 16, ANCHOR_POINTS),
                    relativePoint = Select("Screen point", "frames.relativePoint", 17, ANCHOR_POINTS),
                    positionX = Range("Horizontal position", "frames.x", 18, -2000, 2000, 1),
                    positionY = Range("Vertical position", "frames.y", 19, -1200, 1200, 1),
                    resetPosition = Execute("Reset frame position", 20, function()
                        GC.Config:Set("frames.individualPositions", {})
                        GC.Config:Set("frames.point", "CENTER")
                        GC.Config:Set("frames.relativePoint", "CENTER")
                        GC.Config:Set("frames.x", 360)
                        GC.Config:Set("frames.y", 70)
                        GC:GetModule("ArenaFrames"):Layout()
                    end, nil, "Reset the frame position to the original default?"),
                    identity = Header("Unit information", 30),
                    classIcon = Toggle("Show class icon", "frames.showClassIcon", 30.5,
                        "A square icon at the left edge of the row, inside it. Without it the bars fill the whole row."),
                    portrait = Toggle("Use unit portrait instead of class icon", "frames.showPortrait", 31,
                        "Applies to the class icon, so it needs 'Show class icon'.",
                        DisabledUnless("frames.showClassIcon")),
                    portraitStyle = Select("Icon type", "frames.portraitStyle", 31.5,
                        { CLASS_ICON = "Class", SPEC_ICON = "Specialization" },
                        "Specialization tells a Holy Paladin from a Retribution Paladin at a glance. Falls back to the class icon while the specialization is unknown.",
                        function() return GC.Config:Get("frames.showPortrait") or not GC.Config:Get("frames.showClassIcon") end),
                    spec = Toggle("Show specialization icon", "frames.showSpecIcon", 32),
                    healer = Toggle("Show healer marker", "frames.showHealer", 33),
                    power = Toggle("Show power bar", "frames.showPower", 33.5,
                        "A thin bar under the health bar that also carries the specialization. Without it the health bar fills the whole row and shows one line of text."),
                    healthText = Toggle("Show health percentage", "frames.healthText", 34),
                    classHealth = Toggle("Class-colored health bar", "frames.classColorHealth", 35),
                    className = Toggle("Class-colored name", "frames.classColorName", 36),
                    nameMode = Select("Specialization line", "frames.nameMode", 36.5,
                        { SPEC = "Specialization", NAME = "Player name" },
                        "With the power bar on, the name stands on the health bar and the specialization on the power bar; choosing the player name here drops the specialization line. Without the power bar it picks the single line shown. With the specialization hidden by the game, the client's own text is used."),
                    nameSize = Range("Name text size", "frames.nameSize", 37, 8, 24, 1),
                    healthTextSize = Range("Health text size", "frames.healthTextSize", 38, 8, 24, 1),
                    appearance = Header("Frame background and border", 40),
                    showBackdrop = Toggle("Show frame background", "frames.showBackdrop", 41),
                    borderSize = Range("Border size", "frames.borderSize", 42, 0, 6, 1),
                    barStyle = Select("Bar texture", "frames.statusBarStyle", 43, BAR_STYLES,
                        "Fill used by the health and power bar."),
                    gloss = Toggle("Glossy bars", "frames.gloss", 44,
                        "Lays a highlight over both bars so they catch the light instead of reading as flat blocks."),
                    separator = Toggle("Line between health and power", "frames.separator", 45,
                        "Needs 'Show power bar'.", DisabledUnless("frames.showPower")),
                    classPortraitBorder = Toggle("Class-colored icon border", "frames.classPortraitBorder", 47,
                        "Needs 'Show class icon'.", DisabledUnless("frames.showClassIcon")),
                    states = Header("State opacity", 50),
                    disconnected = Range("Disconnected", "frames.disconnectedAlpha", 51, 0.1, 1, 0.05),
                    stealth = Range("Stealthed", "frames.stealthAlpha", 52, 0.1, 1, 0.05),
                    destroyed = Range("Destroyed", "frames.destroyedAlpha", 53, 0.1, 1, 0.05),
                    feign = Range("Feign Death", "frames.feignAlpha", 54, 0.1, 1, 0.05),
                    absorbs = Header("Absorb overlay", 60),
                    absorbEnabled = Toggle("Enable absorbs", "absorbs.enabled", 61),
                    absorbText = Toggle("Show absorb amount", "absorbs.showText", 62, nil, DisabledUnless("absorbs.enabled")),
                    absorbAlpha = Range("Absorb opacity", "absorbs.alpha", 63, 0.15, 1, 0.05, nil, DisabledUnless("absorbs.enabled")),
                    absorbColor = Color("Absorb color", "absorbs.color", 64, nil, DisabledUnless("absorbs.enabled")),
                },
            },
            castbar = {
                type = "group", name = "Cast Bar", order = 30,
                args = {
                    intro = Description("Enemy casts, latency feedback, icon placement and interrupt states.", 0),
                    enabled = Toggle("Enable cast bars", "castbar.enabled", 1),
                    presentation = Header("Presentation", 10),
                    icon = Toggle("Show spell icon", "castbar.showIcon", 11, nil, DisabledUnless("castbar.enabled")),
                    latency = Toggle("Show latency area", "castbar.latency", 12, nil, DisabledUnless("castbar.enabled")),
                    interrupt = Toggle("Color unavailable interrupts", "castbar.interruptStatus", 13, nil, DisabledUnless("castbar.enabled")),
                    height = Range("Height", "castbar.height", 14, 8, 36, 1, nil, DisabledUnless("castbar.enabled")),
                    iconPosition = Select("Spell icon side", "castbar.iconPosition", 15, ICON_SIDES, nil, DisabledUnless("castbar.enabled")),
                    iconScale = Range("Spell icon scale", "castbar.iconScale", 16, 0.5, 2, 0.05, nil, DisabledUnless("castbar.enabled")),
                    anchor = Header("Start anchor", 20),
                    point = Select("Cast bar point", "castbar.point", 21, ANCHOR_POINTS, nil, DisabledUnless("castbar.enabled")),
                    relativePoint = Select("Frame point", "castbar.relativePoint", 22, ANCHOR_POINTS, nil, DisabledUnless("castbar.enabled")),
                    x = Range("Start horizontal offset", "castbar.x", 23, -300, 300, 1, nil, DisabledUnless("castbar.enabled")),
                    y = Range("Start vertical offset", "castbar.y", 24, -300, 300, 1, nil, DisabledUnless("castbar.enabled")),
                    endAnchor = Header("End anchor", 30),
                    endPoint = Select("Cast bar end point", "castbar.endPoint", 31, ANCHOR_POINTS, nil, DisabledUnless("castbar.enabled")),
                    endRelativePoint = Select("Frame end point", "castbar.endRelativePoint", 32, ANCHOR_POINTS, nil, DisabledUnless("castbar.enabled")),
                    endX = Range("End horizontal offset", "castbar.endX", 33, -300, 300, 1, nil, DisabledUnless("castbar.enabled")),
                    endY = Range("End vertical offset", "castbar.endY", 34, -300, 300, 1, nil, DisabledUnless("castbar.enabled")),
                    colors = Header("Colors", 40),
                    interruptible = Color("Interruptible", "castbar.interruptibleColor", 41, nil, DisabledUnless("castbar.enabled")),
                    protected = Color("Uninterruptible", "castbar.protectedColor", 42, nil, DisabledUnless("castbar.enabled")),
                    channel = Color("Channel", "castbar.channelColor", 43, nil, DisabledUnless("castbar.enabled")),
                    unavailable = Color("Interrupt unavailable", "castbar.interruptUnavailableColor", 44, nil, DisabledUnless("castbar.enabled")),
                },
            },
            trinkets = {
                type = "group", name = "Trinket & Racial", order = 40,
                args = {
                    intro = Description("Original Gladius trinket and racial trackers with independent positioning.", 0),
                    roleNote = CapabilityNotice("arenaRoles", "Since patch 12.1.5 the game hides an arena opponent's role from addons. 'Glow only for healers' cannot be honoured there and is ignored, so every trinket glows.", 0.6),
                    trinketHeader = Header("PvP trinket", 1),
                    trinket = Toggle("Enable trinket tracker", "trinket.enabled", 2),
                    trinketSize = Range("Trinket size", "trinket.iconSize", 3, 24, 64, 1, nil, DisabledUnless("trinket.enabled")),
                    oldStyle = Toggle("Old faction trinket icon", "trinket.oldStyle", 4, nil, DisabledUnless("trinket.enabled")),
                    useGlow = Toggle("Glow when used", "trinket.useGlow", 5, nil, DisabledUnless("trinket.enabled")),
                    healerGlow = Toggle("Glow only for healers", "trinket.glowHealerOnly", 6, nil, DisabledUnless("trinket.enabled")),
                    glowDuration = Range("Glow duration", "trinket.glowDuration", 7, 0.3, 3, 0.1, nil, DisabledUnless("trinket.enabled")),
                    ready = Color("Ready border", "trinket.readyColor", 8, nil, DisabledUnless("trinket.enabled")),
                    used = Color("Used border", "trinket.usedColor", 9, nil, DisabledUnless("trinket.enabled")),
                    trinketPosition = Header("PvP trinket position", 10),
                    trinketPoint = Select("Trinket point", "trinket.point", 11, ANCHOR_POINTS, nil, DisabledUnless("trinket.enabled")),
                    trinketRelativePoint = Select("Frame point", "trinket.relativePoint", 12, ANCHOR_POINTS, nil, DisabledUnless("trinket.enabled")),
                    trinketX = Range("Horizontal offset", "trinket.offsetX", 13, -400, 400, 1, nil, DisabledUnless("trinket.enabled")),
                    trinketY = Range("Vertical offset", "trinket.offsetY", 14, -400, 400, 1, nil, DisabledUnless("trinket.enabled")),
                    racialHeader = Header("Racial ability", 20),
                    racial = Toggle("Enable racial tracker", "racials.enabled", 21),
                    racialSize = Range("Racial size", "racials.iconSize", 22, 24, 64, 1, nil, DisabledUnless("racials.enabled")),
                    racialReady = Color("Ready border", "racials.readyColor", 23, nil, DisabledUnless("racials.enabled")),
                    racialUsed = Color("Used border", "racials.usedColor", 24, nil, DisabledUnless("racials.enabled")),
                    racialPosition = Header("Racial position", 30),
                    racialRelativeTo = Select("Anchor racial to", "racials.relativeTo", 31, RACIAL_ANCHORS, nil, DisabledUnless("racials.enabled")),
                    racialPoint = Select("Racial point", "racials.point", 32, ANCHOR_POINTS, nil, DisabledUnless("racials.enabled")),
                    racialRelativePoint = Select("Anchor point", "racials.relativePoint", 33, ANCHOR_POINTS, nil, DisabledUnless("racials.enabled")),
                    racialX = Range("Horizontal offset", "racials.offsetX", 34, -400, 400, 1, nil, DisabledUnless("racials.enabled")),
                    racialY = Range("Vertical offset", "racials.offsetY", 35, -400, 400, 1, nil, DisabledUnless("racials.enabled")),
                    note = Description("By default the trinket sits on the right of the row, the racial next to it, the dispel after that and the diminishing returns on the left of the row. Every icon can be moved: change the offsets here, or switch on test mode and drag the icon with the left mouse button.", 40),
                    dispelHeader = Header("Enemy dispel", 50),
                    dispelNote = Description("The tracker learns an opponent's dispel the first time they cast one: the combat log names the spell, and its cooldown is read from the game's own spell data. The icon then stays on the frame and shows when the dispel is back up. It reads the combat log, which the client withholds from addons while a match restricts them; detection resumes by itself once the restriction lifts.", 51),
                    dispelEnabled = Toggle("Enable dispel tracker", "dispels.enabled", 52),
                    dispelSize = Range("Dispel icon size", "dispels.iconSize", 53, 16, 64, 1, nil, DisabledUnless("dispels.enabled")),
                    dispelFallback = Range("Assumed cooldown", "dispels.fallbackCooldown", 54, 3, 60, 1,
                        "Used only when the game reports no cooldown for the observed spell.", DisabledUnless("dispels.enabled")),
                    dispelPosition = Header("Dispel position", 60),
                    dispelRelativeTo = Select("Anchor dispel to", "dispels.relativeTo", 61, TRACKER_ANCHORS, nil, DisabledUnless("dispels.enabled")),
                    dispelPoint = Select("Dispel point", "dispels.point", 62, ANCHOR_POINTS, nil, DisabledUnless("dispels.enabled")),
                    dispelRelativePoint = Select("Anchor point", "dispels.relativePoint", 63, ANCHOR_POINTS, nil, DisabledUnless("dispels.enabled")),
                    dispelX = Range("Horizontal offset", "dispels.offsetX", 64, -400, 400, 1, nil, DisabledUnless("dispels.enabled")),
                    dispelY = Range("Vertical offset", "dispels.offsetY", 65, -400, 400, 1, nil, DisabledUnless("dispels.enabled")),
                },
            },
            buffs = {
                type = "group", name = "Buffs", order = 50,
                args = {
                    intro = Description("Important beneficial arena effects, duration display and row placement.", 0),
                    auraNote = CapabilityNotice("arenaAuras", "This client makes arena aura data secret, so the game refuses to tell addons which auras an opponent has. These settings are kept and apply again as soon as the client answers, but the display stays empty in a Retail arena.", 0.5),
                    buffsHeader = Header("Important buffs", 1),
                    buffs = Toggle("Enable buffs", "buffs.enabled", 2),
                    important = Toggle("Only important arena buffs", "buffs.onlyImportant", 3, nil, DisabledUnless("buffs.enabled")),
                    buffDuration = Toggle("Show duration", "buffs.showDuration", 4, nil, DisabledUnless("buffs.enabled")),
                    buffMax = Range("Maximum buff icons", "buffs.maxIcons", 5, 1, 16, 1, nil, DisabledUnless("buffs.enabled")),
                    buffSize = Range("Buff icon size", "buffs.iconSize", 6, 12, 40, 1, nil, DisabledUnless("buffs.enabled")),
                    buffSpacing = Range("Buff icon spacing", "buffs.spacing", 7, 0, 10, 1, nil, DisabledUnless("buffs.enabled")),
                    position = Header("Position", 10),
                    point = Select("Buff row point", "buffs.point", 11, ANCHOR_POINTS, nil, DisabledUnless("buffs.enabled")),
                    relativePoint = Select("Frame point", "buffs.relativePoint", 12, ANCHOR_POINTS, nil, DisabledUnless("buffs.enabled")),
                    x = Range("Horizontal offset", "buffs.x", 13, -300, 300, 1, nil, DisabledUnless("buffs.enabled")),
                    y = Range("Vertical offset", "buffs.y", 14, -300, 300, 1, nil, DisabledUnless("buffs.enabled")),
                    growth = Select("Growth direction", "buffs.growth", 15, HORIZONTAL_GROWTH, nil, DisabledUnless("buffs.enabled")),
                },
            },
            debuffs = {
                type = "group", name = "Debuffs", order = 55,
                args = {
                    intro = Description("Crowd control and dispellable enemy effects with configurable growth.", 0),
                    auraNote = CapabilityNotice("arenaAuras", "This client makes arena aura data secret, so the game refuses to tell addons which auras an opponent has. These settings are kept and apply again as soon as the client answers, but the display stays empty in a Retail arena.", 0.5),
                    debuffsHeader = Header("Debuffs and crowd control", 1),
                    debuffs = Toggle("Enable debuffs", "debuffs.enabled", 2),
                    debuffDuration = Toggle("Show duration", "debuffs.showDuration", 3, nil, DisabledUnless("debuffs.enabled")),
                    dispel = Toggle("Color by dispel type", "debuffs.showDispelType", 4, nil, DisabledUnless("debuffs.enabled")),
                    debuffMax = Range("Maximum debuff icons", "debuffs.maxIcons", 5, 1, 16, 1, nil, DisabledUnless("debuffs.enabled")),
                    debuffSize = Range("Debuff icon size", "debuffs.iconSize", 6, 12, 40, 1, nil, DisabledUnless("debuffs.enabled")),
                    debuffSpacing = Range("Debuff icon spacing", "debuffs.spacing", 7, 0, 10, 1, nil, DisabledUnless("debuffs.enabled")),
                    position = Header("Position", 10),
                    point = Select("Debuff row point", "debuffs.point", 11, ANCHOR_POINTS, nil, DisabledUnless("debuffs.enabled")),
                    relativePoint = Select("Frame point", "debuffs.relativePoint", 12, ANCHOR_POINTS, nil, DisabledUnless("debuffs.enabled")),
                    x = Range("Horizontal offset", "debuffs.x", 13, -300, 300, 1, nil, DisabledUnless("debuffs.enabled")),
                    y = Range("Vertical offset", "debuffs.y", 14, -300, 300, 1, nil, DisabledUnless("debuffs.enabled")),
                    growth = Select("Growth direction", "debuffs.growth", 15, HORIZONTAL_GROWTH, nil, DisabledUnless("debuffs.enabled")),
                },
            },
            dr = {
                type = "group", name = "Diminishing Returns", order = 60,
                args = {
                    intro = Description("DR categories, severity, reset timing and original Gladius tracker placement.", 0),
                    enabled = Toggle("Enable DR tracking", "dr.enabled", 1),
                    original = Description("Diminishing returns sit on the left of the row and grow to the left, one icon after the other with a 4 px gap. Trinket, racial and dispel icons are on its right.", 2),
                    retailNote = {
                        type = "description", order = 3, width = "full", fontSize = "medium",
                        name = "On this client the diminishing returns are read from Blizzard's own arena tracker. Its tray is hung under this addon's rows and made invisible (out of combat, before the match), so it keeps updating even when the game's arena frames are switched off. Switching Edit Mode on from an addon is deliberately not done: it taints the interface and can leave action buttons unresponsive. /gr drdebug prints whether the trays were found and followed.",
                        hidden = function() return not GC.API.isRetail end,
                    },
                    severity = Toggle("Show severity (½ / ¼ / %)", "dr.showPercent", 10, nil, DisabledUnless("dr.enabled")),
                    cooldown = Toggle("Show reset spiral and time", "dr.showCooldown", 11, nil, DisabledUnless("dr.enabled")),
                    instant = Toggle("Start reset immediately", "dr.instantCooldown", 12, nil, DisabledUnless("dr.enabled")),
                    reset = Range("Reset duration", "dr.reset", 13, 15, 25, 0.1, nil, DisabledUnless("dr.enabled")),
                    maximum = Range("Maximum icons", "dr.maxIcons", 14, 1, 8, 1, nil, DisabledUnless("dr.enabled")),
                    iconSize = Range("Icon size", "dr.iconSize", 15, 20, 64, 1, nil, DisabledUnless("dr.enabled")),
                    fontSize = Range("Severity text size", "dr.fontSize", 16, 8, 24, 1, nil, DisabledUnless("dr.enabled")),
                    timerSize = Range("Time text size", "dr.timerSize", 16.2, 8, 28, 1, nil, DisabledUnless("dr.enabled")),
                    colorTimer = Toggle("Colour the time by severity", "dr.colorTimer", 16.4,
                        "Green while the next application is not immune, red when it would be.", DisabledUnless("dr.enabled")),
                    reverse = Toggle("Reverse the spiral", "dr.reverse", 16.6, nil, DisabledUnless("dr.enabled")),
                    borderStyle = Select("Frame colour", "dr.borderStyle", 16.8, DR_BORDERS,
                        "The frame round each DR icon: green, amber or red by severity, plain black, or none.", DisabledUnless("dr.enabled")),
                    borderSize = Range("Frame width", "dr.borderSize", 16.9, 1, 4, 1, nil,
                        function() return not GC.Config:Get("dr.enabled") or GC.Config:Get("dr.borderStyle") == "NONE" end),
                    position = Header("Position", 20),
                    spacing = Range("Icon spacing", "dr.spacing", 21, 0, 16, 1, nil, DisabledUnless("dr.enabled")),
                    anchorGap = Range("Tracker gap", "dr.anchorGap", 22, 0, 80, 1, nil, DisabledUnless("dr.enabled")),
                    offsetX = Range("Horizontal offset", "dr.offsetX", 23, -400, 400, 1, nil, DisabledUnless("dr.enabled")),
                    offsetY = Range("Vertical offset", "dr.offsetY", 24, -400, 400, 1, nil, DisabledUnless("dr.enabled")),
                    anchorTarget = Select("Anchor tracker to", "dr.anchorTarget", 25, TRACKER_ANCHORS, nil, DisabledUnless("dr.enabled")),
                    point = Select("Tracker point", "dr.point", 26, ANCHOR_POINTS, nil, DisabledUnless("dr.enabled")),
                    relativePoint = Select("Anchor point", "dr.relativePoint", 27, ANCHOR_POINTS, nil, DisabledUnless("dr.enabled")),
                    growth = Select("Growth direction", "dr.growth", 28, FOUR_GROWTH, nil, DisabledUnless("dr.enabled")),
                    dragNote = Description("Test mode: drag any DR icon with the left mouse button to move the whole group; the offsets above follow.", 29),
                    categories = {
                        type = "group", name = "Categories followed", inline = true, order = 40,
                        hidden = function() return GC.API.isRetail end,
                        args = DRCategoryToggles(),
                    },
                },
            },
            combat = {
                type = "group", name = "Combat Modules", order = 70,
                args = {
                    intro = Description("Aura highlights, party support, arena nameplates and Shadowsight timers.", 0),
                    roleNote = CapabilityNotice("arenaRoles", "Since patch 12.1.5 the game hides an arena opponent's role from addons, so the healer marker on enemy nameplates cannot be shown there. The healer marker on the arena frames still works, because the game draws that icon itself.", 0.6),
                    auraNote = CapabilityNotice("arenaAuras", "This client makes arena aura data secret, so the game refuses to tell addons which auras an opponent has. These settings are kept and apply again as soon as the client answers, but the display stays empty in a Retail arena.", 0.5),
                    overlayHeader = Header("Aura highlights", 1),
                    overlay = Toggle("Enable aura highlights", "auraOverlay.enabled", 2),
                    classAuras = Toggle("Show auras on class icon", "auraOverlay.classIconAuras", 3, nil, DisabledUnless("auraOverlay.enabled")),
                    onlyCC = Toggle("Only show crowd control", "auraOverlay.onlyCC", 4, nil, DisabledUnless("auraOverlay.enabled")),
                    bigDebuffs = Toggle("Highlight big debuffs", "auraOverlay.bigDebuffs", 5, nil, DisabledUnless("auraOverlay.enabled")),
                    immunities = Toggle("Highlight immunities", "auraOverlay.immunities", 6, nil, DisabledUnless("auraOverlay.enabled")),
                    auraSize = Range("Class icon aura size", "auraOverlay.iconSize", 7, 24, 58, 1, nil, DisabledUnless("auraOverlay.enabled")),
                    ccSort = Select("CC sorting", "auraOverlay.ccSort", 8, { LAST_ADDED = "Last added", BLIZZARD = "Blizzard order", LAST_ENDING = "Longest remaining", FIRST_ENDING = "Shortest remaining" }, nil, DisabledUnless("auraOverlay.enabled")),
                    defensiveSort = Select("Defensive sorting", "auraOverlay.defensiveSort", 9, { LAST_ADDED = "Last added", BLIZZARD = "Blizzard order", LAST_ENDING = "Longest remaining", FIRST_ENDING = "Shortest remaining" }, nil, DisabledUnless("auraOverlay.enabled")),
                    importantSort = Select("Important aura sorting", "auraOverlay.importantSort", 10, { LAST_ADDED = "Last added", BLIZZARD = "Blizzard order", LAST_ENDING = "Longest remaining", FIRST_ENDING = "Shortest remaining" }, nil, DisabledUnless("auraOverlay.enabled")),
                    partyHeader = Header("Party support", 20),
                    party = Toggle("Enable party support", "partySupport.enabled", 21),
                    partyTrinkets = Toggle("Party trinkets", "partySupport.trinkets", 22, nil, DisabledUnless("partySupport.enabled")),
                    classIndicators = Toggle("Party class indicators", "partySupport.classIndicators", 23, nil, DisabledUnless("partySupport.enabled")),
                    partyDebuffs = Toggle("Party big debuffs", "partySupport.bigDebuffs", 24, nil, DisabledUnless("partySupport.enabled")),
                    healerCC = Toggle("Healer CC alert", "partySupport.healerCC", 25, nil, DisabledUnless("partySupport.enabled")),
                    healerPreview = Execute("Preview healer CC alert", 26, function() GC:GetModule("PartySupport"):PreviewAlert() end),
                    partySize = Range("Party icon size", "partySupport.iconSize", 27, 16, 42, 1, nil, DisabledUnless("partySupport.enabled")),
                    nameplateHeader = Header("Arena nameplates", 40),
                    nameplates = Toggle("Enable arena nameplates", "arenaNameplates.enabled", 41),
                    plateSpec = Toggle("Show specialization", "arenaNameplates.showSpec", 42, nil, DisabledUnless("arenaNameplates.enabled")),
                    plateHealer = Toggle("Show healer marker", "arenaNameplates.showHealer", 43, nil, DisabledUnless("arenaNameplates.enabled")),
                    plateMinions = Toggle("Mark totems, pets and guardians", "arenaNameplates.showMinions", 44,
                        "Anything hostile in the arena that is not one of the three opponents is a summon. Its nameplate is named in a separate colour so a Grounding Totem stops looking like part of the floor.",
                        DisabledUnless("arenaNameplates.enabled")),
                    plateCVars = Toggle("Let the game show enemy summons", "arenaNameplates.forcePlateCVars", 45,
                        "The client hides enemy totems, pets and guardians from the nameplate layer by default, so marking them changes nothing until this is on. It turns on three game settings and names each one in chat.",
                        DisabledUnless("arenaNameplates.showMinions")),
                    tabHeader = Header("Tab targeting", 50),
                    tabTarget = Toggle("Tab targets enemy players only during a match", "tabTarget.enabled", 51,
                        "Points whatever key currently targets the nearest enemy at the action that only ever picks enemy players, for as long as an arena is running, so Tab stops catching totems and pets. Your saved key layout is never written to: the swap lives in this session and the previous binding is put back afterwards. A key you had unbound stays unbound."),
                    shadowHeader = Header("Shadowsight", 50),
                    shadowsight = Toggle("Enable Shadowsight timer", "shadowsight.enabled", 51),
                    spawn = Range("Initial spawn", "shadowsight.spawnTime", 52, 60, 120, 1, nil, DisabledUnless("shadowsight.enabled")),
                    respawn = Range("Respawn", "shadowsight.resetTime", 53, 90, 150, 1, nil, DisabledUnless("shadowsight.enabled")),
                    lockoutHeader = Header("Interrupt lockout", 60),
                    lockoutNote = Description("Shows the interrupt spell and its remaining lockout when an opponent is kicked. It uses the class-icon slot above and therefore needs aura highlights enabled; crowd control still takes precedence. It reads the combat log, which the client withholds from addons while a match restricts them; detection resumes by itself once the restriction lifts.", 61),
                    lockout = Toggle("Show interrupt lockouts", "interruptLockout.enabled", 62, nil, DisabledUnless("auraOverlay.enabled")),
                },
            },
            announce = {
                type = "group", name = "Announcements", order = 75,
                args = {
                    intro = Description("Gladius chat announcements for important enemy actions during arena matches.", 0),
                    toggles = Header("Announcement types", 1),
                    enemies = Toggle("New enemies", "announcements.enemies", 2, "Announces when new enemies are discovered."),
                    spec = Toggle("Spec detection", "announcements.spec", 3, "Announces when the spec of an enemy was detected."),
                    drinks = Toggle("Drinking", "announcements.drinks", 4, "Announces when enemies sit down to drink."),
                    health = Toggle("Low health", "announcements.health", 5, "Announces when an enemy drops below the health threshold."),
                    resurrect = Toggle("Resurrection", "announcements.resurrect", 6, "Announces when an enemy tries to resurrect a teammate."),
                    healthThreshold = Range("Low health threshold", "announcements.healthThreshold", 7, 1, 100, 1, nil, DisabledUnless("announcements.health")),
                    output = Header("Output", 10),
                    dest = Select("Destination", "announcements.dest", 11, ANNOUNCE_DESTINATIONS,
                        "Choose where announcements are sent. Skirmishes and unrated arenas automatically use instance chat.",
                        function() return not GC.API:Has("chatMessages") end),
                    blocked = {
                        type = "description", order = 12, width = "full", fontSize = "medium",
                        name = "This client protects chat messages for addons, so announcements are printed to your own chat frame instead of being sent to a channel.",
                        hidden = function() return GC.API:Has("chatMessages") end,
                    },
                },
            },
            fonts = {
                type = "group", name = "Fonts", order = 80,
                args = {
                    intro = Description("Typography shared by arena frames and combat widgets.", 0),
                    fontHeader = Header("Typography", 1),
                    fontSize = Range("Global font size", "fonts.size", 2, 8, 24, 1),
                    fontShadow = Toggle("Font shadow", "fonts.shadow", 3),
                    fontFace = Select("Font", "fonts.face", 4, {
                        ["Fonts\\FRIZQT__.TTF"] = "Friz Quadrata",
                        ["Fonts\\ARIALN.TTF"] = "Arial Narrow",
                        ["Fonts\\MORPHEUS.TTF"] = "Morpheus",
                        ["Fonts\\SKURRI.TTF"] = "Skurri",
                    }),
                    outline = Select("Outline", "fonts.outline", 5, { [""] = "None", OUTLINE = "Outline", THICKOUTLINE = "Thick outline" }),
                },
            },
            colors = {
                type = "group", name = "Colors", order = 85,
                args = {
                    intro = Description("Global frame, text and target-state colors.", 0),
                    colorHeader = Header("Original Gladius colors", 1),
                    background = Color("Background", "colors.background", 2),
                    border = Color("Border", "colors.border", 3),
                    health = Color("Health without class color", "colors.health", 4),
                    target = Color("Target indicator", "colors.target", 5),
                    focus = Color("Focus indicator", "colors.focus", 6),
                    text = Color("Text", "colors.text", 7),
                },
            },
            profiles = profileOptions,
            advanced = {
                type = "group", name = "Advanced", order = 100,
                args = advancedArgs,
            },
        },
    }

    for key, icon in pairs(PAGE_ICONS) do
        if options.args[key] then options.args[key].icon = icon end
    end
    GC.L:LocalizeTree(options)
    -- Every control is built from the settings window's own widget types, which
    -- live in a pool no other addon draws from; see OptionsTheme.
    if GC.OptionsTheme and GC.OptionsTheme.RegisterControls then
        GC.OptionsTheme:RegisterControls()
        GC.OptionsTheme:AssignControls(options)
    end
    return options
end

local CATEGORY_ALIASES = {
    General = "general", Frames = "frames", Castbar = "castbar",
    Trinkets = "trinkets", Buffs = "buffs", Debuffs = "debuffs",
    DR = "dr", CombatTools = "combat", Fonts = "fonts",
    Colors = "colors", Profiles = "profiles", Advanced = "advanced",
}

-- The categories in the order the window lists them.
function Options:GetNavigation()
    local entries = {}
    for key, group in pairs(self.options.args) do
        if type(group) == "table" and group.type == "group" then
            local name = group.name
            if type(name) == "function" then name = name() end
            entries[#entries + 1] = {
                key = key, name = tostring(name or key),
                order = tonumber(group.order) or 100, icon = group.icon,
            }
        end
    end
    table.sort(entries, function(left, right)
        if left.order == right.order then return left.name < right.name end
        return left.order < right.order
    end)
    return entries
end

-- Opens one category at a time. The window lists the categories itself, and
-- AceConfigDialog is only asked to build the chosen one into it; that is what
-- keeps the navigation out of AceGUI's shared tree widget. AceConfigDialog
-- remembers the category as the window's base path, so its refresh after every
-- change rebuilds the same page without any help from here.
function Options:Open(category)
    if InCombatLockdown() then
        GC:Print(GC.L["Configuration cannot be opened during combat."])
        return
    end
    local dialog = LibStub("AceConfigDialog-3.0")
    GC.OptionsTheme:RegisterContainer()
    local key = CATEGORY_ALIASES[category] or category or self.currentCategory
    if type(key) ~= "string" or not self.options.args[key] then key = "general" end
    local window = dialog.OpenFrames[APP_NAME]
    if not window then
        window = LibStub("AceGUI-3.0"):Create(GC.OptionsTheme.widgetType)
        dialog.OpenFrames[APP_NAME] = window
    end
    window:SetNavigation(self:GetNavigation(), function(selected) self:Open(selected) end)
    dialog:Open(APP_NAME, key)
    window = dialog.OpenFrames[APP_NAME] or window
    window:SelectNavigation(key)
    self.currentCategory = key
    GC.OptionsTheme:SkinWidget(window)
end

function Options:Toggle()
    local dialog = LibStub("AceConfigDialog-3.0")
    if dialog.OpenFrames and dialog.OpenFrames[APP_NAME] then dialog:Close(APP_NAME) else self:Open("General") end
end

function Options:OnEnable()
    self.registry = LibStub("AceConfigRegistry-3.0")
    self.dialog = LibStub("AceConfigDialog-3.0")
    self.options = self:BuildOptions()
    self.registry:RegisterOptionsTable(APP_NAME, self.options)
    GC.OptionsTheme:RegisterContainer()
    self.dialog:SetDefaultSize(APP_NAME, 1180, 800)
    GC.Events:Register("GLADIUSRELOADED_CONFIG_CHANGED", self, self.OnConfigChanged)
    GC.Events:Register("GLADIUSRELOADED_PROFILE_CHANGED", self, self.OnProfileChanged)
end

function Options:OnConfigChanged()
    if self.registry then self.registry:NotifyChange(APP_NAME) end
    local window = self.dialog and self.dialog.OpenFrames[APP_NAME]
    if window then GC.OptionsTheme:SkinWidget(window) end
end

function Options:OnProfileChanged()
    if self.registry then self.registry:NotifyChange(APP_NAME) end
    local window = self.dialog and self.dialog.OpenFrames[APP_NAME]
    if window then GC.OptionsTheme:SkinWidget(window) end
end

function Options:OnDisable()
    GC.Events:UnregisterOwner(self)
    if self.dialog then self.dialog:Close(APP_NAME) end
end

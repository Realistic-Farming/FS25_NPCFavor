# NPC Favor Roadmap

**Current version:** 1.2.7.102
**Last updated:** 2026-09-15

> *"These NPCs notice me. They remember what I do. I'm part of this world, not just passing through it."*

---

## Recently merged

- **2026-12-10** A neighbour no longer works, flips or treats a field that holds a contract (NPC-T2): the land rule refuses an unowned parcel while a contract that the game can still delete or fail (offered, preparing or running) sits on it, so the offered contract is not deleted by the borrow and a contracted field is not ploughed or harvested. The refusal lasts only while the contract exists; the neighbour keeps the parcel and works it again after. In-game check: one probe on a real contract field, see the PR.
- **2026-12-12** A favor owns a copy of its reward (NPC-E1): the 15 percent bonus for offering help was written into the reward table shared by every favor of that type, so each offer made every later favor of the type, for every neighbour, pay 15 percent more again (a transport favor offered four times paid 75 percent more, compounding). A favor now holds its own copy, also when restored from a save. In-game check pending.
- **2026-11-15** Favor pop-ups reach the players they belong to (multiplayer): "New: ... needs help", "Step N done", "Done", "Failed", "Cancelled", "Perfect" and "Favor accepted" were raised on the host's own screen only, so a joined player on a dedicated server saw none of them. The host now sends each pop-up to the connected players of the farm that owns the favor, worded in the receiving player's own language; an offer nobody owns yet goes to every player who has a farm, and companion work goes to its owning and its addressed farm. The host's own screen follows the same audience, so it no longer shows another farm's pop-ups. In-game check pending.
- **2026-11-15** Favor accept binds to the offer shown (RSF-F357 follow-up): the host now accepts the exact pending offer the player selected. Before this, every accept was refused with "That offer changed. Let me look again." whenever a neighbour held two pending offers, which the random generator makes once its cooldown has run, so neither offer could be taken. Offers a neighbour holds one at a time are unchanged. In-game check pending.
- **2026-11-15** Favor step progress counts the players of the farm that owns the favor (multiplayer correction): the host now measures a favor's steps from every connected player of the owning farm, read from the engine's player list. Before this, a dedicated server, which has no local player and so reads no position of its own, could not see a joined player walk up to a step: no step completed, the progress bar stayed at zero and the arrow never moved on. Single player is unchanged. A listen host's own walking now counts only for a favor of the host's own farm. Not in this change: the favor pop-ups ("Step done", completed, failed) are raised on the host's own screen only, so a joined player still sees none of them. In-game check pending.
- **2026-08-15** Esc framework table freeze (NPC Favor guest, #87): the shared 4-bay column grid is restated on every show so the guest does not inherit the previous module's geometry in the shared Esc door; the table title reset is corrected to the current 10/-8 XML baseline and the empty-hint box is restored before text is set. Merged; 1.2.7.66.

---

## What works today

Confirmed working as of v1.2.7.0 (verified against the source checklists):

**Core lifecycle and AI**
- NPC spawn, update, save/load, delete; persistence across sessions via uniqueId/name matching
- 8-state AI with a needs system (energy, social, hunger, workSatisfaction)
- 5 personality types plus a "loner" variant driving behavior and schedules
- Road spline pathfinding with an LRU path cache
- Weather-aware scheduling with a schedule-aware commute speed boost
- Building-based spawning and role assignment (farmer, shopkeeper, worker) at shops, garages, and farms
- NPC farm ownership: farmland assignment, farm naming, field assignment

**Relationships**
- 7-tier system (Hostile to Best Friend), color coded, with an NPC-to-NPC social graph
- Grudge mechanic (memory of past slights), temporary moods with expiry, passive decay for inactive NPCs
- Per-tier benefits are defined and displayed (discounts, equipment borrowing, gifts) but see Known Issues for enforcement
- NPC-initiated gift giving at the best-friend tier
- Relationship change floating text ("+5 with John")

**Favors**
- 10 favor types with time limits, progress tracking, difficulty-scaled rewards and penalties
- Multi-step progression with location checkpoints; all stuck-favor conditions resolved
- Step-completion crash fixed in v1.2.7.0 (issue #62)
- Player-offered favors ("Offer help") with personality-aware decline and a 15% reward bonus
- Personality- and role-weighted generation
- Weather-emergency contextual favors (farmers first, one per in-game day)
- Seasonal favors (snow clearing in winter, irrigation in summer)
- NPC encounter memory feeding generation weights, NPC selection, and dialog tone

**Field work (v1.2.7.0)**
- Farmer NPCs spawn their own equipment on demand at the field edge and run a genuine base-game AIJobFieldWork: till, sow, or harvest, matched to the field's current state
- Crop safety (never plow or cut a standing crop), with GoTo pathfinding and kinematic visual fallbacks
- FieldSentry integration masks NPC favor fields from the soil sim (issue #56)

**UI and dialog**
- E-key interaction dialog, F6 Favor Management, F7 NPC List (paginated), F5 custom settings panel (3 categories)
- Dialog shows relationship level and benefits, favor progress, backstory/bio, mood face (happy/neutral/angry), decay warnings, and a schedule board ("Ask about work" shows the current activity plus the next slots)
- Gift selection UI: 3-tier panel ($200 / $500 / $1,000) with correct money deduction
- Admin GUI: NPCAdminListDialog and NPCAdminEditDialog for host management
- HUD: resizable favor overlay, compass direction arrows, flash notifications, right-click edit mode
- Map hotspots via the PlaceableHotspot API; markers can be toggled with showMapMarkers
- NPC name tags and relationship level projected above heads
- 1-on-1 socializing and group gatherings both produce staggered speech bubbles

**Multiplayer (implemented in code, not yet live-tested)**
- State sync (collectSyncData / applyNetworkState) broadcast every 5 seconds and on join
- Interaction routing with distance and ownership checks
- Settings sync through a master-rights-gated event pipeline

**Persistence and settings**
- 42 settings persisted per savegame; separate settings XML
- Auto-save NPC data every 5 real minutes on the server
- Save schema versioning with a migrate function and legacy detection

**Localization**
- 10 languages for all core UI, settings, relationship labels, HUD notifications, and personality backstories

**Integration**
- ContractorModBridge Phases 1 to 3 (worker detection, relationship layer, job-complete triggers)
- Companion-mod detection adds context-aware conversation topics
- Ecosystem bedrock migration BUILT (2026-07-11, folded into v1.2.7.1): all four core-API bridges delegate-when-present (StateLedger `NPCFavor_State`, NetworkSync `NPCFavor_Sync`, MasterHUD `NPCFavor_HUD`, SettingsHub `FS25_NPCFavor` selfPersisted). Each no-ops when its core API is absent.
- Farm-attributed money authority BUILT: favor money is server-authoritative through the mod's own NPCInteractionEvent, stamped with `favor.ownerFarmId` at accept, with idempotency flags on reward/repayment/loan. Correct on host/SP; the double-pay exploit is closed. See TODO.md for the test-owed items.
- Companion read API BUILT (9bdfdde): a relationship + favor read surface for DairyCore / ProStaff consumers.

---

## Known issues (partially working)

### Ambient vehicles
Farmer NPCs now drive real spawned equipment for field work. What remains missing is *ambient* travel: NPCs still commute on foot between home, town, and social events, and do not drive cars or tractors around the map for non-work movement. The `driving` AI state and the hybrid/realistic/visual vehicle-mode setting have no effect on commuting. The tractor/commute visual props are still blocked because i3d models will not load from game pak archives at runtime.

### Reputation benefits are shown but not enforced
Per-tier discounts, equipment borrowing, and shared resources are defined in NPCRelationshipManager and displayed in the dialog, but there is no hook into actual shop or buy prices. High relationship shows a "20% discount" label that does not yet change what the player pays.

### Group and emergent social content
Speech bubbles now fire for pairs and gatherings, but the emergent events (Friday party, harvest gathering, morning market, Sunday rest) exist in NPCScheduler and position NPCs without much unique content, and are largely untested in a full playthrough.

### Borrow tractor favor
The step-completion crash is fixed (v1.2.7.0), so the favor now progresses and completes. Steps 1 to 3 are still proximity-to-farm rather than a true hand-over-the-keys vehicle interaction, so it works but feels thin.

### Multiplayer never live-tested
The sync infrastructure is complete and wired, but has not been exercised in a real two-player session. There are no per-player interaction cooldowns and no conflict resolution when two players interact with the same NPC at once.

### Flavor text localization
Personality backstories and farm/age snippets are translated across all 10 languages. Mood prefixes, some personality-flavored dialog, and birthday messages remain English-only.

---

## Short-term

*Things that can ship in the next patch or two.*

**Multiplayer 2-player live test.** The single highest-value item. Infrastructure and wiring are done; it needs a real session with sync logging to shake out edge cases.

**Custom map hotspot icon.** icon.dds still fails to load from the ZIP at runtime. The fix is to preload the texture during loadMission00Finished while the ZIP context is active. Marker show/hide already works.

**TV / 4K settings-panel readability.** A player reported the F5 panel text is tiny and low-contrast at distance. favorHudScale sizes the HUD but not the panel. Add a `favorPanelScale` setting (independent of HUD scale, range 0.8-2.0) and a high-contrast toggle for the panel. Both persist through SettingsHub and ship in 26 languages. See ecosystem ledger 2026-07-26. Wizard ready to build once Arissani approves (toggle vs fixed default contrast).

**Reputation discount enforcement.** The tier benefits are already computed and displayed. Hook the discount into shop or buy prices so the number actually means something.

---

## Medium-term

*Deeper features that close the gap between what exists in code and what the vision describes.*

**Ambient vehicles.** Field-work equipment spawning works. The remaining gap is travel: NPCs driving to town, home, and events instead of walking. The vision endorses the "illusion of travel" so off-screen teleport and despawn are acceptable; perfect driving AI is not required.

**Richer group conversation content.** Deepen speech-bubble topics for pairs and gatherings, and validate the emergent events. Positioning and staggered bubbles already work; only richer content is missing.

**Contextual favor triggers (remaining legs).** Weather emergencies are wired. triggerContextualFavor also supports missed_delivery and equipment_failure and just needs world-state callbacks to fire them.

**NPCs refusing help.** The grudge mechanic exists but does not yet gate favor offers. An NPC with a grudge or a pattern of ignored favors should decline or offer worse rewards.

**Location-based schedule enforcement.** Roles drive schedule templates and favor weights already. Still missing: a shopkeeper physically staying near their building, and an NPC not "working" unless near a field.

**Dynamic schedule adjustments.** Field harvested triggers a switch to a maintenance activity. Not started.

**Dialog improvements.** Favor acceptance/rejection when multiple favors are offered; context-aware buttons such as "Return equipment"; an NPC portrait in the conversation dialog (map detail card already has partial portrait support via getPortraitImagePath).

**Flavor text localization (remaining).** Cover the remaining mood dialog and personality responses in all 10 languages. Backstories are done.

---

## Long-term

*Aspirational items from the vision document and source TODOs. Sequencing depends on what the engine allows.*

**NPCs approaching the player proactively.** Best-friend NPCs already initiate gifts. Extend this so high-relationship NPCs walk toward the player to start a request, a thank-you, or a greeting rather than always waiting for E.

**Word of mouth.** When two NPCs socialize they occasionally exchange opinions about the player, nudging the listener's relationship value.

**Home interactions.** Visiting an NPC at home: knock, wait, NPC answers if home and awake. isAtHome exists; the interaction does not.

**Global town reputation.** A town-wide opinion that affects all NPCs, layered on top of the per-NPC values.

**Dynamic population and lifecycle.** New NPCs arrive over time, existing ones age and eventually leave. Population density per area.

**Economy tie-ins.** NPC farm output nudges local market prices; NPC-owned fields compete with the player. NPC field work now produces real crop-state changes, which makes this more reachable.

**Hiring NPCs as farmhands.** Permanent workers with wages, skill progression, task assignment, and the ability to quit if mistreated.

**Mod API hooks.** A public g_NPCFavorAPI with registerNPCType and registerFavorType so other mods can extend the system without patching source.

**Southern hemisphere season support.** A single boolean in NPCSettings to invert the calendar. TimeHelper.getSeason is the only place that changes.

**Relative time formatting.** "2 hours ago", "yesterday" in favor timers and timestamps. TimeHelper has a TODO stub for this.

---

## Out of scope

These will not be built:

- Full life simulation (eating, sleeping animations)
- Enterable NPC homes with interiors
- Branching dialogue trees or heavy narrative scripting
- Romance or dating mechanics

---

## Guiding principle

Every item here should make NPCs feel **noticed**, **persistent**, and **socially meaningful**, without overwhelming the farming experience.

## 2026-10-04 (Fred): the shared RF Esc door at the suite's STOCK page set (Wizard, #127)

- [x] The four shared Esc door files (`xml/gui/RfPdaMenuPage.xml`, `src/gui/RfPdaMenuPage.lua`, `src/gui/RfEscModules.lua`, `xml/gui/rfEscProfiles.xml`) are at the set every door mod carries, byte-same in all ten (Wizard's STOCK page chain build, #127, merged at c0df15ae): wider sheet cells, the explanation band at up to four lines, the ids and callbacks StockGuard's STOCK page uses (inert without StockGuard), the hidden ids and profiles of DairyCore's herd-advisory panel, ProStaff in the closed-module list, and Soil Fertilizer's AUTO target card kept.
- The door's in-game check is TESTING row 416. Docs by Fred's catch-up, on Tyson's word of 2026-10-04.

## 2026-10-05 (Fred): the Esc side panel's info box clear of the selected tab (Wizard, #129)

- [x] The shared Esc door file `xml/gui/RfPdaMenuPage.xml`, byte-same in all ten door mods (Wizard, #129, merged at b9da4ab7): the side info boxes (`rfSideInfoShell`, `wcSideInfoShell`, `mdSideInfoShell`, `csSideInfoShell`) take an explicit position and size, 16 px further right and 16 px narrower (384 to 368 px), so the dark box starts clear of the selected tab's lime edge and its right edge stays where it was. The side text bodies narrow by the same 16 px, to 352 px (the main side text, from 368) and 348 px (the Worker Costs and Market Dynamics side help, from 364), so the text starts 16 px further right and each line ends where it did.
- The change's in-game check is TESTING row 445. Docs by Fred's catch-up, on Tyson's word of 2026-10-05.

## 2026-10-06 (Fred): the mod's title and description readable again in every language (MAINTENANCE row 224)

- [x] `modDesc.xml`: 14 title and description lines (Czech, Portuguese, Ukrainian, Russian, German, French, Polish, Spanish, Danish) had been saved through two wrong code pages, so the mod manager showed garbled text such as "Przys├àÔÇÜuga". Each is decoded back (the DOS cp850 layer, then the Windows cp1252 one) to the exact text the file held before the damage (it matches the file at the parent of b965982, 2026-08-10, line for line). No other line changes.

## 2026-10-14 (Fred (via Desk)): keyboard defaults (Wizard, #132)

- [x] Favor Menu moves from Right Shift + 9 to Right Shift + 6, and NPC Interact from E to Right Ctrl + N. Toggle NPC HUD's default is respelled from KEY_grave, which is not an engine key define and so never bound, to KEY_backquote, the same physical key. The world interaction hint fills '[E]' with the live Interact key when one is bound, and otherwise shows the action's name and its status (`src/utils/NpcLiveKeyLabel.lua`); no locale sentence is edited. (Wizard's #132, merged at f15cddd4 on 2026-10-11, one PR of his keyboard-defaults wave.)
- The in-game check is TESTING row 536. Docs by Fred's catch-up (R-51), on Tyson's word of 2026-10-14.

## 2026-10-14 (Fred (via Desk)): the build script packs only the mod (MAINTENANCE row 311)

- [x] `build.py` keeps `.git`, `.github/`, `docs/`, the Markdown files and the Python helpers under `translations/` out of the zip. Every build shipped the repo's docs and tooling to players; nothing in the mod loads any of them.
- Build tooling only, no in-game check (TESTING row 573). Found by a fleet sweep that built every mod once from development in a throwaway worktree, on Tyson's word of 2026-10-14.

## 2026-12-11: a save during a neighbour's field job keeps the borrowed owner out of farmland.xml (#146)

- [x] A save written while a neighbour works a field with the real AI job used to write the player's farm as that parcel's owner into `farmland.xml` (the restore ran after the base game wrote the file). The file is now written with the original owner, and the running job keeps its borrowed farm until it ends.
- [x] In game on latest development against this branch: the written file holds the original owner (development: the borrowed one), and the owner in memory after the save is the borrowed farm while the job runs.
- [~] Not proved: a full job with a tractor, multiplayer, a reload of the saved file, and saves already written with a leaked owner.

## 2026-12-13: a resumed favour needs its steps, and a loan never lent is not repaid (#153)

- [x] A favour paused because its person went waiting (for example after `npcReset`) and then resumed by its owner could be completed at once from the F6 dialog with no step done, and a loan favour paid back the 5,000 it never lent. Resume now keeps ordinary work ordinary, Complete from the recovery path needs the same step check as the dialog, and the loan principal is repaid only when it was lent.
- [~] In game: owed until the A/B on latest development is posted on the pull request.

## 2026-12-15: daily caps follow the game day (#150)

- [x] Daily interaction and gift caps now key on the game day (TimeHelper.getGameDay and environment.currentDay) instead of session runtime, so a cap resets at the game-day boundary. The TODO line rode in PR #150; this roadmap line is the catch-up.
- [~] In game: owed. Give a gift until refused, sleep to the next day, gift again and it is accepted.

## 2026-12-19: the loan favour is a loan (#149, R-178 and R-179)

- [x] The "Loan me some money" favour has a 7 game day term counted from the handover, stored as a due time, and the repayment cannot be collected before it (the dialog, the F6 recovery Complete and the step loop all go through `completeFavor`). The money reward is interest at 5.625 percent a year (principal x rate x periods / 12, the term measured in periods of the running calendar), and the perfect bonus and the offer-help bonus never apply to it. The balance is checked again at the handover.
- [x] One open loan per farm, and one period of game time before the same farm can take another from the same neighbour. A loan that expires after the handover repays the principal with no interest and no trust penalty; abandoning it after the handover forgives the debt; a loan that ends before the handover moves no money and costs no trust. Pay for field work stays flat.
- [x] The handover time, the due time and the cooldowns are saved (XML and StateLedger). A save from before this change takes a due time one term after the load. The dialog shows the due day.
- [~] Gaps: the due day is not added to the recovery (F6 management) list rows; the interest is rounded to whole money units; one period has no source (the decision names it); the four new texts are English in every language file.
- [~] In game: the loan A/B is posted on the pull request. A save and reload run is owed until it is posted there.

## 2026-12-19: the relationship switches work (#149, R-178 and R-179)

- [x] "Enable Relationship System" off means trust is inert: no gains, no losses (favours, the daily talk, gifts), no decay of player trust or neighbour pairs, and a neighbour's own gift does nothing. A gift that is refused is not charged.
- [x] "Relationship Decay" is wired as labelled: off stops the two decays, on keeps them. The default is on, which is what the game always did. Settings files from before schema 1.2.5 saved the switch as off while it did nothing, so that saved value resets to on once.
- [~] Gaps: the admin direct trust edit is not a gameplay path and is left alone; the settings panel texts are unchanged.

## 2026-12-22: a skipped save keeps npc_favor.xml (#155)

- [x] When the person roster or the favour snapshot did not load (WAITING or FAILED), `NPCSystem:saveToXMLFile` returned before writing and logged that `npc_favor.xml` was "left untouched". The engine writes each save into a new folder that holds only what the mods wrote in that save, and that folder replaces the old one, so the file that was not written was gone after the save. Without StateLedger the neighbours, relationships and open favours went with it; with StateLedger the XML safety copy did.
- [x] The mod now remembers where the file lives in the folder the game was loaded from (`runPersonLoad`, on its first call, whether or not the file is read: a StateLedger that has not delivered never reads it) and, on a skipped save, copies it as it is into the folder being saved (`NPCSystem:_keepSavedXml`: `copyFile`, then `fileExists` to check it landed). The log line says what happened. A save into the folder the file was read from copies nothing, and a copy that fails never raises out of the save. A save that writes its own file is unchanged.
- [x] Tests: `NPC-155-skipped_save_keeps_xml_test.lua` (38 rows, from `saveToXMLFile` on a server booted from a file the engine left in the old folder, with the engine's folder rule modelled; 17 fail with the `development` sources); mutation battery `tools/test/mutate_npc_155_skipped_save_keeps_xml.py`, 11 of 11 killed. The seven benches that reach the touched save and load paths pass (1059 rows); the whole suite was not rerun.
- [~] Not proved: in game. The folder rule is the issue's in-game observation, and the native part of the save (which folder, what it keeps) is not in the scripts, so a real save that is skipped on purpose and then reloaded is still owed. Multiplayer is not covered.
- [ ] A save before the system is initialised also returns without writing (`not self.isInitialized`); no file has been read by then, so there is nothing to carry. Not part of this change.

## 2026-12-22: npcDeleteVehicle deletes only the mod's own vehicles (#154)

- [x] The console command `npcDeleteVehicle` is the cleanup tool for stranded NPC tractors and implements, but it deleted the nearest vehicle combination of any owner within its radius (default 30 m, clamped to 1 to 200 m). On a listen server the host could delete another farm's vehicles, and in single player a mistyped radius deleted the player's own, with no refund and no way back.
- [x] It now considers only combinations the mod spawned: the root and every part must carry `isNPCVehicle`, the tag every NPC spawn site sets (the tractor, its implement and the car, all since v1.2.0). A player's implement hitched to a stranded NPC tractor makes the combination not the mod's, so it is left alone. The radius rules, the rule that the vehicle the player sits in is never deleted, and the host-only rule are unchanged; the answer for nothing found now says "No NPC vehicle found". The two console texts that describe the command say "NPC vehicle".
- [x] No confirmation argument was added: with only the mod's own vehicles in reach, a mistyped radius can no longer cost the player a vehicle.
- [x] Tests: `NPC-154-delete_vehicle_npc_only_test.lua` (17 rows, from the console's own door on a booted server; 11 fail with the `development` source); mutation battery `tools/test/mutate_npc_154_delete_vehicle_npc_only.py`, 10 of 10 killed. The command and its helper are called by no other bench; the neighbouring `NPC-155` and `NPC-204` host core benches pass (183 rows with the new bar); the whole suite was not rerun.
- [~] Not proved: in game, with real vehicle objects. The bar uses plain tables shaped like the engine's (the root listed among `childVehicles`, `rootVehicle`, `delete`).

## 2026-12-22: the NPC-204 save and load bench loads again (follow-up to #154)

- [x] #154 added a file-level `local function isNPCCombo` to `src/NPCSystem.lua`. The offline bench harness joins every file a bench declares into one chunk, and Lua allows 200 locals in a chunk, so `NPC-204-save_load_entry_point_test.lua`, which was at the limit, stopped loading on `development` ("too many local variables (limit is 200)"). The game was never affected: each mod file is its own chunk there, and `NPCSystem.lua` has only 12 file-level locals.
- [x] The helper is now `NPCSystem.isNPCCombo`, a function on the class, with the same body and the same one caller. No behaviour change. The battery `mutate_npc_154_delete_vehicle_npc_only.py` follows the new name.
- [x] Checked: every bench that loads `NPCSystem.lua` (19 files, 1999 rows) passes, and the #154 battery is still 10 of 10. #161 was checked against two neighbouring benches only, which is how this was missed.
- [~] The harness could give each declared file its own block, as Soil's runner now does; left as it is, because that changes how every bench loads.

## 2026-12-22: the release gate is removed, the companion work surface is always open (NPC-204)

- [x] `NPCReleaseGate` (the file and its `source()` line in `main.lua`) and the `experimentalSystems` setting (default, load, save and validation in `NPCSettings.lua`) are gone. The one system the gate held back, the companion work surface (a companion mod's people offering a farm one simple two-step job), is always open: `NPCFavorSystem:isCompanionSurfaceOpen` answers true. A settings file written by an older version that still carries `experimentalSystems` is read and ignored, and the next save no longer writes it. There was no toggle in the settings panel and no translation text for it.
- [x] What changes for a player today: nothing reachable. No other mod on `development` calls the companion API (`registerCompanionProvider`, `requestFavorOffer`), so the surface has no caller yet. When one does, its work is no longer behind an opt-in the player had to find. The surface moves money and trust, as the gate's own comment said.
- [~] The LOCKED branches (`readCompanionSurface`, the `WORK_OFF` hold, the `surface_locked` refusals and the text for them) stay in `NPCCompanionContribution.lua` and nothing reaches them. Removing them would change the refusal reasons a companion mod can read, so it is left as its own decision. The benches still drive them by overriding `isCompanionSurfaceOpen` on the favour system.
- [x] Tests: the four `NPC-204` benches and the two newest bars no longer load the removed file; their `open` and `lock` helpers drive the surface directly; the host core bar's registration row (P6) and its settings group (S1 to S6) are rewritten for the new rule. The 20 benches that load `NPCSystem.lua` or `NPCSettings.lua` pass (2043 rows). New battery `tools/test/mutate_npc_release_gate_removed.py`, 5 of 5 killed. `mutate_npc204.py` lost its one mutant whose target is gone, and was not re-run: it runs the whole suite once per mutant.
- [~] Not proved: in game. With no caller there is nothing to see in game.

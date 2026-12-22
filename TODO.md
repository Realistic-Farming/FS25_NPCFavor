# NPC Favor -- TODO / Roadmap

**Current version:** 1.2.7.66
**Last updated:** 2026-08-15

This TODO reflects the **honest current state** of the mod. The "Done" block below is the original v1.2.2.4 baseline and still holds; the fuller current-state picture (field work, player-offered favors, the bedrock migration) lives in ROADMAP.md and the section below. Items are grouped by status: what works, what's partially working, what's broken, and what's planned.

---

## Recently merged

- **2026-12-12** The Enable Gifts setting is honoured: with it off the host refuses every gift and charges nothing (NPC-E6, first of the unwired settings). In-game owed: turn Enable Gifts off in the settings, offer a gift to a neighbour; the reply says it could not be given and the farm balance does not move.
- **2026-12-12** Max Active Favors and Allow Multiple Favors are enforced on the host when a favor is accepted (NPC-E6). The default is 20 (the setting's top), so play does not change until a player lowers it. In-game owed: set Max Active Favors to 1, accept one favor, then try to accept a second from another neighbour; the host refuses with "You already have as many active favors as the settings allow."

- **2026-12-12** Daily interaction and gift caps follow the game day, not 24 real hours of session runtime (NPC-T7). In-game owed: give a gift to a neighbour until refused, sleep to the next day, gift again and it is accepted; before this it stayed refused until a reload.
- **2026-12-10** Neighbours skip fields with a contract (NPC-T2). Not done, by design (next steps): the flip itself still takes the parcel for farm 1 (NPC-T1), helper slots (NPC-E4), trust per farm (NPC-E5), the billing marker (NPC-E7), favour durations (NPC-A3).
- **2026-12-12** A favor owns a copy of its reward (NPC-E1). In-game owed: offer help to two neighbours for the same favor type; each favor shows one 15 percent bonus, and an ordinary favor of that type afterwards pays the base reward.
- **2026-11-15** Favor pop-ups reach the owning farm's players. In-game owed: on a dedicated server, one player accepts a favor; that player and a second player of the same farm both see "Favor accepted", then the green "Step N done" when the first walks to a spot and "Done" at the end; a player of another farm sees none of these.
- **2026-11-15** Favor accept binds to the offer shown (RSF-F357 follow-up): a neighbour who holds two pending offers no longer refuses both. In-game owed: with one neighbour holding two pending offers, accept the second one listed, then the first; each accepts without "That offer changed".
- **2026-11-15** Favor step progress counts the players of the owning farm: on a dedicated server a joined player walking to a favor's spot now completes the step and the arrow moves on. In-game owed: on a dedicated server, accept a favor that has map spots (for example a harvest favor), walk to the first spot; the favor's progress rises and its arrow moves to the next spot. Still owed, separate: the favor pop-ups do not reach a joined player.
- **2026-08-15** Esc framework table freeze (NPC Favor guest, #87): shared grid restated per show; 1.2.7.66. In-game owed: the table keeps its columns after visiting another Esc guest in the same session.

---

## Done (Working in v1.2.2.4)

### Core Systems
- [x] NPC system initialization and lifecycle (spawn, update, save, load, delete)
- [x] Needs-based AI with 4 internal needs (energy, social, hunger, workSatisfaction)
- [x] 8-state AI state machine (idle, walking, working, driving, resting, socializing, traveling, gathering)
- [x] 5 personality types (hardworking, lazy, social, grumpy, generous) affecting behavior
- [x] Road spline pathfinding with cached paths (NPCPathfinder)
- [x] NPCFieldWork module with boustrophedon row traversal
- [x] Personality-specific daily schedules with weekend variation and seasonal adjustment
- [x] Weather awareness (rain/storm interrupts field work, weather-aware dialog)

### Relationships
- [x] 7-tier player-NPC relationship system (Hostile through Best Friend, 0-100 scale)
- [x] NPC-NPC social graph with personality compatibility matrix
- [x] Relationship decay for inactive relationships (configurable)
- [x] Grudge system for persistent negative feelings
- [x] NPC-initiated gifts at high relationship levels

### Favors
- [x] 7 favor types with time limits, progress tracking, and rewards
- [x] Favor Management Dialog (F6) with view, cancel, goto, complete actions
- [x] Favor frequency and difficulty settings
- [x] Configurable max active favors and multiple favor toggle

### Dialog & UI
- [x] E-key interaction dialog with 5 action buttons (Talk, Work, Favor, Gift, Relationship Info)
- [x] NPC List dialog (F7) with roster table and teleport-to-NPC buttons
- [x] World-space speech bubbles for NPC-NPC socializing
- [x] Floating name tags with dynamic Y-scaling by distance
- [x] Floating relationship change text (+1, -2 popups)
- [x] Active favor list HUD overlay
- [x] Map hotspots using PlaceableHotspot (built-in exclamation mark icon)
- [x] HUD suppression during pause, map, ESC menu, and dialogs

### Settings & Persistence
- [x] 42 settings persisted to XML per-savegame
- [x] 13 settings exposed in ESC menu under "NPC Favor System" header
- [x] Settings save via FSCareerMissionInfo.saveToXMLFile hook (UsedPlus pattern)
- [x] Settings load via XMLFile.loadIfExists
- [x] Multiplayer settings sync (NPCSettingsSyncEvent)
- [x] NPC data save/load (positions, relationships, AI state, needs, favors)

### Infrastructure
- [x] 10-language localization (1,500+ i18n strings inline in modDesc.xml)
- [x] Multiplayer event system (state sync, interaction routing, settings sync)
- [x] Eager dialog loading from ZIP (works reliably from mod archives)
- [x] Cross-platform build script with --deploy flag
- [x] Console commands (npcHelp, npcStatus, npcList, npcGoto, npcDebug, npcFavors, npcProbe)
- [x] Gender system with male/female name pools and clothing
- [x] Animated character models via FS25 HumanGraphicsComponent

---

## Partially Working / Known Issues

### NPC Vehicles
- [ ] Vehicle prop code exists but no vehicles spawn or render
- [ ] `spawnNPCTractor`, `seatNPCInVehicle`, `unseatNPCFromVehicle` are implemented but i3d models can't be loaded from game pak archives at runtime
- [ ] NPCs walk everywhere; driving state exists but is non-functional
- [ ] Vehicle mode setting exists (hybrid/realistic/visual) but has no visible effect

### Social Behaviors
- [ ] Group gatherings position NPCs correctly but generate no conversation content
- [ ] Walking pairs form but produce no speech bubbles (only 1-on-1 socializing works)
- [ ] Friday party, harvest gathering, morning market, Sunday rest events exist in code but are untested

### Localization
- [ ] Mood prefixes, backstories, and personality-flavored dialog are English-only
- [ ] Core UI, settings, and relationship labels are fully localized in all 10 languages

### Favors
- [ ] "Borrow tractor" favor has no interaction menu option (issue #14)
- [ ] Favor progress tracking is implemented but some favor types lack completion detection

### Multiplayer
- [ ] Multiplayer sync infrastructure is complete but multiplayer is untested
- [ ] State sync, interaction routing, and settings sync events all implemented

### TV / 4K readability (issue #63 sub-issue #2)
- [ ] F5 settings panel has no independent scale and uses light-gray-on-white text, unreadable on TV at distance. Design: add `favorPanelScale` (independent of HUD scale, range 0.8-2.0) + high-contrast toggle. See ecosystem ledger 2026-07-26. Wizard ready to build once Arissani approves (toggle vs fixed default contrast).

### Ecosystem bedrock migration + money authority (BUILT 2026-07-11, pending in-game + two-machine MP test)
Built as one coherent pass per the farm-attribution cert (NPCFAVOR-FARM-ATTRIBUTION-CERT.md) + the bedrock playbook. All four bridges are delegate-when-present (no bedrock dependency; each no-ops when its core API is absent). Money is server-authoritative through the mod's OWN NPCInteractionEvent, so money correctness does not depend on bedrock being installed.
- [x] Bedrock migration built: StateLedger (`NPCFavor_State`, serializeState/deserializeState, npc_favor.xml kept as safety copy), NetworkSync (`NPCFavor_Sync`, full-snapshot state sync via collectSyncData/applyNetworkState, own NPCStateSyncEvent kept as fallback), MasterHUD (`NPCFavor_HUD` subscribe of NPCSystem:draw, own draw hook stands down when active), SettingsHub (`FS25_NPCFavor`, selfPersisted mirror of the panel's settings + admin/player split). Bridge files in src/integrations/, registered at loadMission00Finished.
- [x] Money authority: all six sites now pay `favor.ownerFarmId` server-side (NPCFavorSystem 883 loan disburse, 1112 loan repayment, 1119 reward, 1154 bonus; NPCDialog gift deduct via serverGiveGift; loan-repay dialog paths now send intent). Client dialogs send intent through NPCInteractionEvent; no client-side addMoney remains.
- [x] Farm attribution: `favor.ownerFarmId` stamped at accept (acceptFavorForNPC(npcId, farmId), validated by NPCInteractionEvent:run), persisted, with a host-farm migration default (resolveOwnerFarmId, logged) for legacy in-flight favors.
- [x] Idempotency: `rewardPaid` (reward + perfect bonus) and `repaymentCollected` (loan principal) added alongside the existing `loanAmountDeducted`, all persisted in both the XML and StateLedger round-trips.
- [x] Dead dispatch rewired: serverAcceptFavor -> acceptFavorForNPC(npc.id, farmId); serverCompleteFavor / serverAbandonFavor resolve the favor by npc then call the real favorId signatures. completeFavor is now server-gated (`g_server == nil` early return) so it is the single authoritative completion path.
- [x] BUG fixed: NPCFavorManagementDialog:376 inline addMoney double-pay removed (completeFavor is the single pay path); that button now sends a server-authoritative completion intent.
- [x] Companion read API (9bdfdde): a relationship + favor read surface for companions (the DairyCore / ProStaff ask), so consumers read the relationship state without touching internals.
- [x] Save hardening (#63, 1db1a8b): XML strings escaped on save and the load path hardened against corruption.
- [x] Released folded into v1.2.7.1 (money authority + core-service bridges + companion read API rolled into the hotfix line rather than a separate 1.2.8.0).
- [ ] TEST OWED: in-game host/SP smoke test (accept, complete, loan lifecycle, gift, perfect bonus, reload). The live two-machine MP test is hardware-blocked (ledger reframe 2026-07-15); the operative gate for the wave is the network self-test harness + a single-host smoke. Money is server-authoritative and correct on host/SP regardless. Verify a client's favor money lands on the correct farm.
- [ ] ARCHITECTURE NOTE (flagged, not changed): favor GENERATION + state are effectively per-client in the current MP design (favor sim runs server-only, but dialogs create/manage favors on whichever machine opens them; collectSyncData carries NPC state, not favors). The money fix closes the client-authoritative-money exploit and is fully correct on host/SP. A full server-authoritative favor lifecycle (server owns generation + favor-state sync to clients) is a larger follow-up in K's deep-audit territory, not part of this money pass.

---

## Planned / Not Started

### Short-Term
- [ ] Custom map hotspot icon (current: built-in exclamation mark; custom icon.dds fails from ZIP)
- [ ] Close GitHub issues that are fixed (#2, #12 fixed but still Open on GitHub)
- [ ] Test multiplayer functionality end-to-end

### Medium-Term
- [ ] Make NPC vehicles functional (major engine limitation to solve)
- [ ] Vehicle parking logic near destinations (VISION: vehicles park at work/shop/home)
- [ ] Group conversation content for gatherings and walking pairs
- [ ] Localize flavor text (backstories, mood dialog, personality responses) in all 10 languages
- [ ] Favor completion detection for all 7 favor types
- [ ] NPC memory system driving behavior (10 records per NPC exist but don't influence decisions yet)
- [ ] Contextual favor triggers (NPC vehicle breaks down, missed delivery, weather emergency)
- [ ] Player-offered favors (currently only NPCs can request; VISION: player can offer help too)
- [ ] NPC role differentiation (farmer, shop owner, contractor, resident affect schedules and favor types)
- [ ] Personality-preferred favor types (generous NPCs ask different favors than grumpy ones)

### Long-Term / Aspirational
- [ ] NPCs requesting favors proactively (approaching the player)
- [ ] NPCs refusing help based on past behavior patterns
- [ ] Reputation-based unlocks (discounts at shops, access to special tasks)
- [ ] Visiting NPCs at home (knock on door, home-based interactions)
- [ ] Home-based mood modifiers (distance from home, home condition affecting NPC mood)
- [ ] Word of mouth (NPCs share opinions about the player with each other, indirect consequences)
- [ ] Economy tie-ins (NPC farm output affects local market prices)
- [ ] Hooks for other mods to register custom NPCs or favor types
- [ ] Southern hemisphere season support
- [ ] Relative time formatting in UI ("2 hours ago", "yesterday")

---

## Explicitly Out of Scope

- Full NPC life simulation (eating, sleeping animations, interior homes)
- Interior NPC homes (homes are logical anchors, not enterable buildings)
- Heavy dialogue trees or branching narratives
- Romance / dating mechanics

---

## Guiding Principle

> Every item on this list should support the core goal: making NPCs feel *noticed*, *persistent*, and *socially meaningful* without overwhelming the farming experience.

This list is expected to evolve as FS25 modding constraints and design ideas change.

## 2026-10-04 (Fred): the shared RF Esc door (Wizard, #127)

- [x] The four shared door files at the suite's STOCK page set, byte-same in all ten door mods; StockGuard's STOCK page chrome inert without StockGuard; the herd-advisory panel hidden.
- [~] In game (owed): TESTING row 416.

## 2026-10-05 (Fred): the Esc side panel's info box (Wizard, #129)

- [x] The side info boxes start clear of the selected tab; text bodies 352 and 348 px wide, so line length and the right edge are unchanged; byte-same in all ten door mods.
- [~] In game (owed): TESTING row 445.

## 2026-10-06 (Fred): modDesc.xml encoding repair (MAINTENANCE row 224)

- [x] 14 garbled title and description lines decoded back to the text already decided; nothing else touched.
- [~] In game (owed): TESTING row 480.

## 2026-10-14: keyboard defaults (Wizard, #132)

- [x] `modDesc.xml`: FAVOR_MENU on Right Shift + 6, NPC_INTERACT on Right Ctrl + N, NPC_TOGGLE_HUD on KEY_backquote; `src/scripts/NPCInteractionUI.lua` reads the live key through `src/utils/NpcLiveKeyLabel.lua` (new, sourced in `main.lua`); the 26 translation files.
- [~] In game (owed): TESTING row 536.

## 2026-10-14: build packaging (MAINTENANCE row 311)

- [x] `build.py`: keeps `.git`, `.github/`, `docs/`, the Markdown files and the Python helpers under `translations/` out of the zip. Every build shipped the repo's docs and tooling to players; nothing in the mod loads any of them.
- [x] Built from a worktree before and after this change: development's zip had 114 entries, 23 of them `.git`, `.github/`, `docs/`, the Markdown files and `translations/*.py`; this branch's has 91, with exactly those 23 removed, every other entry byte-identical (CRC), nothing added.
- Build tooling only, no in-game check (TESTING row 573).

## 2026-12-11: save during a field job (#146)

- [x] `NPCSystem:writeFarmlandWithOriginalOwners`, hooked on `FarmlandManager.saveToXMLFile` in `main.lua`; `NPCSystem:saveToXMLFile` no longer restores the flips after the base write. 1841 offline assertions pass, a 14 mutant battery is all killed, one in-game A/B.
- [~] Owed: a full tractor job through a save, multiplayer, and a reload of the written file.
- [ ] Known gap: a save already written with a leaked owner stays wrong; nothing repairs it on load.

## 2026-12-13: resume then complete with no step done (#153)

- [x] `NPCFavorRecovery.lua`: a resumed row with a step list is no longer stamped legacy; recovery Complete checks `completionEligible`; `NPCFavorSystem.lua`: the loan principal is repaid only when `loanAmountDeducted` is true. Bar `NPC-TR1-resume_complete_entry_point_test.lua`, battery `mutate_npc_tr1_resume_complete.py`.
- [~] In game (owed): single player, accept a loan favour, `npcReset`, Resume then Complete.

## 2026-12-19: the loan favour is a loan (#149)

- [x] `NPCFavorSystem.lua`: loan terms (7 game days from the handover, interest 5.625 percent a year, no perfect bonus), the due-time gate in `completeFavor`, the balance check at the handover, expiry repays and abandon forgives with no trust penalty, one open loan per farm and a one-period cooldown per farm and neighbour. `NPCPersonDialog.lua`, `NPCPersonDialogEvents.lua`, `NPCDialog.lua`: the due day. `NPCSystem.lua`, `NPCFavorRecovery.lua`: the due time and the cooldowns in the save. Bar `NPC-149-loan_terms_entry_point_test.lua`, battery `mutate_npc_149_loan_terms.py`.
- [~] In game: save and reload with a loan out and a cooldown running.
- [ ] Known gap: the F6 recovery list rows do not show the due day.
- [ ] Known gap: the four new texts are English in every language file.

## 2026-12-19: the relationship switches work (#149)

- [x] `NPCRelationshipManager.lua`: `isRelationshipSystemOn` and `isRelationshipDecayOn`, gates in `updateRelationship`, both decays and `checkNPCGiftGiving`. `NPCSettings.lua`: decay default on, schema 1.2.5, reset of an older saved off. Bar `NPC-149-relationship_switches_entry_point_test.lua`, battery `mutate_npc_149_relationship_switches.py`.
- [ ] Known gap: the admin direct trust edit (`setRelationshipDirect`) is not gated.

## 2026-12-22: a skipped save keeps npc_favor.xml (#155)

- [x] `src/NPCSystem.lua`: `runPersonLoad` remembers the path of `npc_favor.xml` in the load folder; `_keepSavedXml` copies it into the save folder when the save is skipped (person or favour load WAITING or FAILED); the skipped-save log lines say what happened.
- [x] Bar `tools/test/lua/NPC-155-skipped_save_keeps_xml_test.lua` (38 rows); battery `tools/test/mutate_npc_155_skipped_save_keeps_xml.py` (11 of 11).
- [~] In game and multiplayer not tested.
- [ ] A save before the system is initialised returns without writing; nothing was read, so nothing to carry. Not part of this change.

## 2026-12-22: npcDeleteVehicle deletes only the mod's own vehicles (#154)

- [x] `src/NPCSystem.lua`: `isNPCCombo` (root and every part carry `isNPCVehicle`) gates the nearest-vehicle search of `consoleCommandDeleteNearestVehicle`; the answer for nothing found says "No NPC vehicle". `src/settings/NPCFavorGUI.lua`: the command's two descriptions say "NPC vehicle".
- [x] Bar `tools/test/lua/NPC-154-delete_vehicle_npc_only_test.lua` (17 rows); battery `tools/test/mutate_npc_154_delete_vehicle_npc_only.py` (10 of 10).
- [~] In game not tested.

## 2026-12-22: the NPC-204 save and load bench loads again (follow-up to #154)

- [x] `src/NPCSystem.lua`: `isNPCCombo` is `NPCSystem.isNPCCombo`, not a file-level local (the bench harness chunk was over Lua's 200 locals). `tools/test/mutate_npc_154_delete_vehicle_npc_only.py` follows the new name.
- [x] The 19 benches that load `NPCSystem.lua` pass (1999 rows).
- [ ] Optional: scope each declared file in the harness, as Soil's runner does. Not part of this change.

## 2026-12-22: the release gate is removed, the companion work surface is always open (NPC-204)

- [x] `src/utils/NPCReleaseGate.lua` deleted, its line in `main.lua` removed, `experimentalSystems` removed from `src/settings/NPCSettings.lua`; `NPCFavorSystem:isCompanionSurfaceOpen` answers true. An old settings file's stored toggle is read and ignored.
- [x] Benches and battery: the `NPC-204` benches, `tools/test/mutate_npc_release_gate_removed.py` (5 of 5); `mutate_npc204.py` lost its gate mutant.
- [~] In game not tested (no companion mod calls the API yet).
- [ ] The LOCKED branches in `NPCCompanionContribution.lua` are unreachable; removing them changes the refusal reasons a companion can read. Not part of this change.

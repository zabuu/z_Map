# Changelog

## 1.13.1 — November 9, 2026

- In battlegrounds the game's own minimap now stays visible instead of the zMap minimap, so hunter tracking (Track Humanoids and the like) and party/raid dots are no longer covered. zMap draws the objective icons and flags on a see-through layer on top of it, sized to the minimap's zoom and clipped to its round edge. Clicking an icon still pings the minimap.
- Opening zMap now centers on you every time, instead of the last view you left it on. In a battleground it always opens on the whole BG map. Existing settings switch to this once; `/zmap last` brings back the old behavior.
- This also works when the zMap minimap option is off. `/zmap bg minimap` switches back to the zMap minimap in battlegrounds. Outside battlegrounds nothing changes.

## 1.13.0 — November 8, 2026

- Battleground objectives now show like on the stock map: Alterac Valley towers, bunkers, graveyards and mines, Arathi Basin nodes, and any other objectives the client lists, using the client's own POI icons. Icons switch when an objective is assaulted or captured.
- Warsong Gulch flags show where they are, carried or dropped, with the stock flag icons. Hovering a flag names the carrier when it is you or someone in your raid; hovering an objective shows its name and who controls it.
- Shown on the large map, the zMap minimap and the HUD. Icons do not block dragging or zooming. Nothing is read or drawn outside battlegrounds.
- Uses only native 1.12 calls (map landmarks, battlefield flag positions). Landmarks are reread once a second and immediately on world-state updates; flags follow every position sample.
- New module `Battleground.lua`: **restart WoW once** so the client loads it.

## 1.12.0 — November 8, 2026

- Added a corpse marker. While you are dead or a ghost, a tombstone shows where your body lies on the large map, the zMap minimap and the HUD. It disappears when you are resurrected.
- The body's position is recorded the moment you die, even with every map closed. As a ghost, the client's own corpse report takes over whenever it covers the current zone, so a graveyard in a neighbouring zone still keeps the recorded spot. The location is saved per character and survives `/reload` and relogging while dead.
- On the zMap minimap a distant corpse stays pinned to the rim in its direction, like the stock corpse arrow. The large-map tombstone shows its distance in yards on hover and does not block dragging or zooming. `/zmap corpse` opens the map centered on it.
- New file `Media/Corpse.tga` and module `Corpse.lua`: **restart WoW once** so the client picks them up.

## 1.11.0 — November 5, 2026

- Added a Track menu (atlas header, or `/zmap track`) with pfQuest's sixteen tracking categories: town services, rares, chests, herbs, mines and fishing pools. Icons, tooltips, faction filtering and per-node herb/ore/chest icons match pfQuest, so pfQuest, pfQuest-turtle and pfExtend no longer need to be loaded for map icons.
- Tracking data is a 0.3 MB generated file (`TrackingData.lua`) of compact strings. Only enabled categories are decoded, in time slices, into a 1024-yard grid with numeric keys; minimap queries reuse their scratch arrays and allocate nothing.
- First run imports pfQuest's tracked categories when pfQuest is still loaded; otherwise starts with auctioneer, banker, flight master, mailbox, spirit healer and stable master. Icons show on the atlas and zMap minimap (toggle in the menu) and optionally on the HUD.
- The HUD's 9.6 MB wall database moved to the load-on-demand addon `z_Map_HUD`. It is loaded the first time the HUD needs walls and is never loaded while the HUD stays off.
- HUD wall queries reuse their task and result tables (about 9x less garbage per query while moving). Party/raid HUD dots are sampled at the 20 Hz refresh and reprojected every frame, instead of up to 40 position queries per frame.
- The existing pfQuest bridge is unchanged and still works when pfQuest is loaded.

## 1.10.2 — November 4, 2026

- Fixed world gathering icons applying UI scaling twice to normalized zAPI screen coordinates. Their anchors now use UIParent's dimensions once, including at 0.9 UI scale.
- Existing node data and user settings are retained. `/reload` loads the correction.

## 1.10.1 — November 2, 2026

- Fixed pooled native-map backgrounds covering reveal overlays, most visibly leaving Alterac Valley blank except for rectangular fragments. Backgrounds retain a lower draw layer even after texture reuse; unchanged renders add no draw-layer setters or texture binds.
- Checked AV, Warsong Gulch, Arathi Basin and Thorn Gorge against client artwork, all 103 referenced terrain tiles and native coordinate rectangles. Added map switching, zoom, minimap, load-budget and pixel-comparison regressions.
- PvP/arena minimaps now reject retained outdoor or different-instance coordinates. Unsupported plans retain the game's native minimap and recover automatically when a supported map is selected. Dungeon plans and BG terrain zoom remain enabled.
- `/reload` applies this update. No assets, map coordinates or native extensions changed.

## 1.10.0 — October 30, 2026

- Added **Nodes → Transfer** and `/zmap transfer` for bulk node-log sharing with a chosen party/raid member. Both players must update, and the recipient must accept the offer.
- Paced group addon messages, progress, cumulative acknowledgments, bounded retries and whole-snapshot validation transfer large logs without using normal chat. Background sharing and its chat budget are unchanged.
- Merges and deduplicates locations instead of replacing data. Existing live state, timers and settings stay intact; new sites are gray and may retain learned duration samples. No live availability, GUIDs or active cooldown clocks are copied.
- Added bounded processing, cancel/loading/group cleanup and 17 offline transfer/codec regressions, including loss, corruption, persistence and the 20,000-location cap. Live OctoWoW delivery still needs an in-game check. Restart WoW once to load the new modules.

## 1.5.0 — October 17, 2026

- Added animated positions outside local detection range using native transport geometry and known dock/leg timing. Muted `~` vehicle pins identify estimates; loading transitions are skipped and unknown timing never gets an assumed half-cycle flight.
- Added bounded, realm-scoped recordings of actual time/progress along each direction: 64 samples per leg / 128 per service, retained for 14 days and checked against native geometry. Fresh sightings correct model phase; model output never teaches itself.
- Added optional transport sharing over `zMapTransit15`: actual sightings, timestamped dock events and recorded speed profiles. Blue `+` pins distinguish shared sightings from local detection and predictions. Server uptime handles different PC clocks; repeated observations from different clients can learn an unseeded cycle together.
- Added independent Predict, Record and Share controls. Sharing batches up to three records, limits packets to 230 bytes / one per second, suppresses duplicate broadcasters and backs off 30 seconds after send errors. Fresh local readings win; peers' reports are not rebroadcast as firsthand observations.
- Animated marker updates run at most 20Hz while the map is visible, without repainting tiles/route dots; native scans remain 2Hz. Existing map/resource artwork and OctoBus/native binaries are unchanged.
- Added 27 prediction/protocol regressions, including independent Lua clients, different PC clocks and the installed pfUI chat wrapper. All 115 offline checks pass. Live server prediction and sharing still need in-game validation. Restart WoW to load the new Lua modules.

## 1.4.0 — October 17, 2026

- Added experimental Transit controls, actual berth/pier markers, arrival/departure estimates, hover details and a scrolling service list. Native client data covers 13 routes / 26 terminals; three uncached classic services are explicitly unconfirmed.
- Added optional actual moving zeppelin/boat positions through the already installed ZepSense `ZepTransports()` reader. Scans run twice per second; out-of-range vehicles disappear instead of becoming predicted live positions. No DLL update or OctoBus changes.
- Added seven measured schedule seeds, read-only OctoBus schedule integration, server-uptime restart estimates and local arrival/dwell/cycle learning. Unknown terminal offsets and unmeasured cycles stay unsynchronized. Every numeric countdown is marked as an estimate.
- Added clipped, pooled route dots capped at 384. Wide views use schematic connections; close views follow native paths and omit teleport edges. Static routes are cached across timer refreshes.
- Added 18 transport regressions; all 88 offline checks pass. Live server timing and client performance still require in-game validation. Restart WoW to discover the new transport glyphs.

## 1.3.3 — October 17, 2026

- Added a thin gold circular rim only to locally detected resource markers.
- Added smooth 17px-to-3px icon scaling, category-colored live dots and gray logged dots at zone zoom. Markers fade away before continent/world view; hidden overviews skip history traversal.
- Added number-free circular respawn swipes using local learned estimates. A spot needs at least three consistent nearby, continuously observed cycles. Range loss, scan errors, map hiding/loading and gaps do not teach a respawn. Estimates are labeled on hover, survive relogs, clear on actual detection and never turn a predicted node live.
- Used a transparent 64-frame ring atlas rather than native cooldown frames, preventing third-party cooldown numbers. Swipes hide at dot zoom and update only on displayed markers.
- Preserved the 1.3.2 chat-escape fix and visibility-recovery command. Added eight presentation/timing regressions; all 70 offline checks pass. Fully restart WoW to discover the new ring textures.

## 1.3.2 — October 17, 2026

- Fixed repeated Invalid escape code in chat message errors: gathering sharing packets now use plain colon separators instead of raw pipes. The error surfaced through pfUI's forwarding wrapper; pfUI itself is unchanged.
- Failed sharing sends back off for 30 seconds and retry queued observations without hiding markers or erasing history. Sharing status reports the retry state.
- Added `/zmap nodes reset` to restore Live, Logged and resource visibility while preserving the location log and Share preference. The panel explains when display switches or filters hide everything.
- Reproduced the failure with a chat escape validator, then verified corrected summary/data messages through the installed pfUI wrapper. Added visibility-recovery and transport-failure coverage; all 62 offline regressions pass.

## 1.3.1 — October 17, 2026

- Cropped every gathering category icon to an antialiased circle. Current detections retain native full color; saved locations use matching grayscale textures.
- Added a persistent per-realm observation log. Resource identity and physical XYZ match respawns to their saved marker, including a new GUID, while keeping different cave heights separate. Missing or unverified nodes stay gray with an Availability unknown tooltip.
- Added a Logged toggle. Resource/category filters apply to current and logged nodes; stopping Live scans leaves history visible. History uses viewport spatial indices, a 20,000-location cap and the existing 512-icon cap, with live detections first.
- Added automatic location sharing with other updated users through a dedicated background channel, plus a Share toggle. Shared records are gray until locally detected. Batches, pacing, summaries, duplicate suppression and validation bound transfer work; sharing continues with the map closed.
- Added 14 history/icon/multi-client sharing regressions; all 60 offline tests pass. The map workload remains unchanged and zAPI stays at 2.4. Fully restart WoW for the new icon textures.

## 1.3.0 — October 17, 2026

- Added live herb, ore, fishing-pool and treasure markers through zAPI 2.4, with a Nodes panel, individual resource toggles, category switches, name filtering and saved preferences.
- Added 285 bundled resource identities representing 198 names. Positions come exclusively from current native snapshots. No saved or predicted spawn database is drawn.
- Live markers update at 0.5-second intervals while the window and feature are enabled. Despawns, map transitions and failures clear old state. Hover shows name, distance and height difference; map input still passes through.
- Reused native/Lua buffers, node records, icon frames and stable anchors. The panel adapts to the minimum window height; at most 512 resource icons are shown.
- The standalone atlas remains available without zAPI. Existing map geometry, city/cave artwork and party markers are unchanged. Fully restart WoW after the native update.

## 1.2.1 — October 16, 2026

- Replaced rectangular underground-plan fades with shaped city/corridor footprints, wider falloffs and full 8-bit alpha. Empty parchment and corner ornaments now fade into the exterior.
- Added 284 placed cave, mine, crypt and tunnel interiors from native WMO minimaps, including classic and custom assets. Native MODF placement controls alignment; transparent padding is cropped and cave edges soften inward.
- Added searchable cave names and a Layer control for auto/surface/underground. It becomes a Floor selector for areas with multiple native plans. Selected interior plans remain above exterior terrain at maximum zoom; Follow selects the player's native floor.
- Shared the existing four-new-texture budget, hid incomplete cave plans and limited participating cave tiles to 64. The four-tile World view is unchanged.
- Excluded tilted or unavailable cave minimaps; see README/SOURCE for coverage limits. All 37 offline regressions pass.

Fully restart WoW. `/zmap status` reports 1.2.1 and separate interior/cave texture counts.

## 1.2.0 — October 16, 2026

- Added an automatic underground-plan layer above exterior geometry. Ironforge and Undercity remain visible at deep zoom, including when browsing from the surrounding zone.
- Included 11 other georeferenced cave, tunnel and entrance plans from the installed client. Open-air cities retain their existing terrain rendering; isolated instance spaces keep their existing map context.
- Interior art fades in as its projected size grows, has smooth full-alpha edges, and waits for all visible pieces before appearing. Player/group markers and pins remain above it in the same coordinates.
- Retained viewport culling, stable texture reuse and the four-new-texture budget. Existing world, water, terrain, settings and pins are unchanged.

Fully restart WoW after updating. `/zmap status` reports 1.2.0 and an interior texture count.

## 1.1.2 — October 16, 2026

- All party/raid classes now use antialiased circular markers with a dark rim. The neutral white texture preserves class colors and hover behavior.
- Darkened the continuous ocean material by approximately 20%.
- Added coastline-based fading to painted sea areas. Land, snow and small islands remain visible; offshore frames, sea labels and decorations fade away before the map rectangle ends.
- New painting paths avoid cached old water. The overview, physical projection, native geometry paths, pins and texture-loading budgets are unchanged.

Fully restart WoW after updating. `/zmap status` reports 1.1.2.

## 1.1.1 — October 16, 2026

- Party and raid markers use class colors and show the member's name and class on hover. Roster changes refresh an open tooltip; hidden or removed members clear it. Raid markers omit the player to retain the distinct mint player marker.
- Marker hover targets pass map dragging, wheel zoom and pin placement through to the viewport.
- Replaced the small mirrored ocean swatch with a continuous blue-grey texture with subtle variation across the full atlas. New painting paths avoid cached old water. World art, projection and native geometry paths remain unchanged.

Fully restart WoW after updating. `/zmap status` reports 1.1.1.

## 1.1.0 — October 16, 2026

- Replaced the full-world zone patchwork with the native Azeroth overview, without added continent labels or zone/level overlays.
- Registered both continents using the installed client's WorldMapContinent projection; migrated existing main-world pins and reset the obsolete camera.
- Blended neighbouring zone paintings before export and switched opaque art to native-format DXT1, removing the DXT3 border-alpha bands.
- Added four painted resolutions, spatial culling, stable texture bindings, coarse fallbacks, a four-map-texture loading budget per render, and a 64-native-tile cap. Rechecked current OpenMap source for these rendering techniques.
- Added projection, migration, culling and loading regressions plus an actual Lua workload comparison against 1.0.1. The world overview now draws four textures instead of 177.

Fully restart WoW to load the new texture paths. `/zmap status` reports 1.1.0 and recent texture counts.

## 1.0.1 — October 16, 2026

Fixed corrupt striped textures at world and medium zoom by regenerating the painted atlas and terrain overview as DXT3 BLP2, matching native client map overlays. The initial palette encoder wrote an incompatible alpha selector that the offline decoder did not reject. New texture paths avoid reusing the old texture cache keys. Map coordinates, zoom, and original close-up geometry tiles are unchanged.

Added checks against a real client texture header and independent BLP/DDS decoders. Fully restart WoW after updating.

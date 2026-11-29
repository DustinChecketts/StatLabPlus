# StatLabPlus — research prototype

## Agreed design
Passive account-wide research at every level. One persistent recording toggle; party or raid membership is the only automatic eligibility exclusion. Solo instances are eligible. No separate PvP or zone filter. Solo PvE is the research focus. Levels 1–10 provide cleaner observations, not a collection limit.

Target: raw native character sheet and tooltip parity, five primary attributes, resources, regeneration, melee/ranged/spell damage, hit, crit, armor, defense, avoidance, resistances, base/effective attack speeds, weapon skills, equipment bonuses, pets, conventional talents, auras. Record raw combat outcomes and enemy metadata where accessible, with configuration/state references. Never assume post-combat stats equal combat-time stats. Document caps and formulas separately from observations. Offline analysis only.

## Current implementation (0.2.2-prototype)
Group roster events suspend/resume collection; pending callbacks invalidated and collection events unregistered while suspended. Persistent /slp pause toggle. No permanent OnUpdate. Coalesced delayed scans after equipment, level, talent, skill, form, pet and combat-end events; no scans during combat lockdown. Missing global APIs cached. Existing schema 1 sessions retained; consecutive identical snapshots suppressed (manual snapshots excepted). Limit 2000 snapshots per session, no automatic pruning. Existing raw API probes remain provisional.

## Test
Download prototype ZIP, extract and rename folder StatLabPlus, install in Interface/AddOns. Log in solo, wait a second, /slp; change equipment; kill a creature; join a party and confirm status and snapshot count stop; leave and confirm resumption. Test /slp pause across reload. Solo instances should remain eligible. /slp snap or scan requests an out-of-combat solo snapshot; /slp new starts a session; /slp export prints instructions. Reload or log out and upload WTF/Account/<account>/SavedVariables/StatLabPlus.lua privately. Back up existing data first.

## Pending
Research native Forever UI and maintained addons before expanding API coverage. Verify group API, timer, combat lockdown and event behavior in client. Modern talent APIs, item stat definitions, pet stats, combat result access/native logging, performance counters and StormCore validation are not implemented. Current scans still read equipment and modern player auras; post-combat scans are not kill-confirmed. No in-game testing or CI validation claimed.

### Aura snapshots
Version 0.2.1 records player HELPFUL and HARMFUL auras using C_UnitAuras.GetAuraDataByIndex, with spell ID, name, applications, source unit, dispel type, player/pet source flag and charges where readable. Each filter has a status; missing, restricted, error or bounded results are not evidence of no auras. Stable sorting and omission of expiration times reduce duplicate snapshots. No UNIT_AURA subscription or combat scans added. Player auras only; pet/target auras remain pending. Existing schema 1 snapshots retained; new aura payload identified by auraAPI. API reference: https://warcraft.wiki.gg/wiki/API_C_UnitAuras.GetAuraDataByIndex . Player aura collection verified in uploaded 0.2.1 observations.

## Schema 2 baseline
Legacy allocations are out of scope. New sessions identify addon version and snapshotSchema=2. New snapshots retain raw stats, talent and skill payloads, timestamps and reasons, but reference account-wide definitions.equipment and definitions.auras via one-based equipmentRef and auraRef. Definitions are complete immutable payloads, not individual item or spell records. Existing inline snapshots remain unchanged; readers must support both layouts. No historical migration or pruning. Indexes are rebuilt at login. Collection transitions record timestamp and recording/disabled/group suspended status, not combat or instance details. No new stat APIs or collection events. Existing provisional probes retained until API research.

Final baseline test: back up SavedVariables, install 0.2.2, log in solo, check /slp version, take two manual snapshots with unchanged gear and auras, swap gear, restore gear, join and leave a group, reload, and upload the SavedVariables file. Verify references resolve, old sessions remain intact, and transitions match group changes. No automated or in-game validation claimed for this revision.

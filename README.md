# StatLabPlus — research prototype

## Agreed design
Passive account-wide research at every level. One persistent recording toggle; party or raid membership is the only automatic eligibility exclusion. Solo instances are eligible. No separate PvP or zone filter. Solo PvE is the research focus. Levels 1–10 provide cleaner observations, not a collection limit; Legacy allocations can begin at level 5.

Target: raw native character sheet and tooltip parity, five primary attributes, resources, regeneration, melee/ranged/spell damage, hit, crit, armor, defense, avoidance, resistances, base/effective attack speeds, weapon skills, equipment bonuses, pets, Legacy and conventional talents, auras. Record raw combat outcomes and enemy metadata where accessible, with configuration/state references. Never assume post-combat stats equal combat-time stats. Document caps and formulas separately from observations. Offline analysis only.

## Current implementation (0.2.0-prototype)
Group roster events suspend/resume collection; pending callbacks invalidated and collection events unregistered while suspended. Persistent /slp pause toggle. No permanent OnUpdate. Coalesced delayed scans after equipment, level, talent, skill, form, pet and combat-end events; no scans during combat lockdown. Missing global APIs cached. Existing schema 1 sessions retained; consecutive identical snapshots suppressed (manual snapshots excepted). Limit 2000 snapshots per session, no automatic pruning. Existing raw API probes remain provisional.

## Test
Download prototype ZIP, extract and rename folder StatLabPlus, install in Interface/AddOns. Log in solo, wait a second, /slp; change equipment; kill a creature; join a party and confirm status and snapshot count stop; leave and confirm resumption. Test /slp pause across reload. Solo instances should remain eligible. /slp snap or scan requests an out-of-combat solo snapshot; /slp new starts a session; /slp export prints instructions. Reload or log out and upload WTF/Account/<account>/SavedVariables/StatLabPlus.lua privately. Back up existing data first.

## Pending
Research native Forever UI and maintained addons before expanding API coverage. Verify group API, timer, combat lockdown and event behavior in client. Legacy allocations, modern aura/talent APIs, item cache, pet stats, combat result access/native logging, normalized configuration/state storage, performance counters and StormCore validation are not implemented. Current scans still read equipment and available legacy auras; post-combat scans are not kill-confirmed. No in-game testing or CI validation claimed.

# StatLabPlus — 0.3.1-prototype

Passive account-wide character power research. Group membership suspends collection; solo instances remain eligible. No full scans during combat lockdown, no polling. /slp pause persists across logins.

## Schema 3
Historical sessions and definition pools are retained without migration or pruning. New snapshots reference equipment, auras, talents, skills, passives and pets through one-based references into definitions. Equipment includes raw item info/stat API returns; these do not establish complete item effects or base weapon properties. Configuration caches are invalidated on relevant events, resume and manual scans. Skill and pet observations are provisional. Missing global stat APIs are recorded in session capabilities; modern collectors retain their own status markers. Session metrics count attempted scans, duplicate suppression, equipment/configuration refreshes and approximate collection time (excluding final interning and persistence).

## Test
Back up SavedVariables. Install prototype ZIP as StatLabPlus. Log in solo, /slp, play normally. Change equipment, allocate a talent, summon/dismiss pet, join/leave group. /slp snap forces configuration refresh out of combat. Reload or log out and upload WTF/Account/<account>/SavedVariables/StatLabPlus.lua privately. Do not reset historical data.

## Limitations
Modern API collectors require client verification. Collapsed weapon skill headers may hide entries; no UI mutation. Legacy allocations excluded. Item effects, base weapon damage/speed, ammunition, complete character sheet parity, numerical aura effects and pet abilities remain incomplete. Combat outcomes not collected. No automated validation claimed.

## 0.3.1 collection refinement

First stored snapshot is explicitly identified as the session baseline. Stable cached configuration tables reuse their interned references; duplicate comparison uses normalized references. Item information events unrelated to equipped item IDs are ignored. Removed unavailable UnitRangedAttack probe. Collection timing now includes final definition interning but excludes persistence. Spellbooks remain once per session per player/pet GUID. No formula-based suppression until independent validation. Existing schema and historical data retained.

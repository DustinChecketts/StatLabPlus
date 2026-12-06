# Research register

Record client build, observation timestamp, class, race, level, configuration and source for every finding. Distinguish reported, documented, empirical and independently validated mechanics.

## Initial hypotheses
Hunter base melee AP = 2L + Strength + Agility - 20; ranged AP = 2L + 2Agility - 20. Prior analysis reported strong agreement; reproduce against raw exports before marking validated. Intellect marginal mana coefficient 15 above 20 is a candidate. Stamina marginal health coefficient changed from 10 to 15 in prior observations.

## Hotfix history
User reported a live Stamina adjustment during the week ending 2026-12-06. Exact effective date and official wording require verification. Do not infer a character-level threshold from chronological leveling data. Preserve pre/post observations.

## Technical sources
WeaponSkillsForever: https://github.com/Dyres-Addons/WeaponSkillsForever/blob/main/Skills.lua — C_SkillInfo, weapon category 6, UnitDefenseSkill, collapsed header limitations. Independent implementation; no source copied.
API reference: https://warcraft.wiki.gg/wiki/World_of_Warcraft_API
Native Forever character sheet parity and talent configuration discovery require further verification.

Raw personal exports remain private, not committed.

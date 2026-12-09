# Attribute scaling by class

Preliminary research register, not validated formulas. — means unknown. Values are marginal contributions per attribute point; percentage-point coefficients may depend on level. Prior reported findings require reproduction against raw observations. HP and mana coefficients apply above the candidate initial 20-point threshold; exact threshold and rounding remain unverified. Historical HP coefficient 10, newer 15; preserve hotfix epochs.

| Class | AP/Str | AP/Agi | RAP/Agi | Armor/Agi | Dodge/Agi | Melee crit/Agi | Ranged crit/Agi | Spell crit/Int | HP/Sta | Mana/Int | Hit scaling | HP regen/Spi | Mana regen/Spi |
|---|---:|---:|---:|---:|---|---|---|---|---|---|---|---|---|
| Druid | — | — | — | — | — | — | — | — | 15 (API observed) | 15 (observed) | — | — | — |
| Hunter | 1 (candidate) | 1 (candidate) | 2 (candidate) | — | — | — | — | — | 15 (API observed) | 15 (observed) | — | — | — |
| Mage | — | — | — | — | — | — | — | — | — | — | — | — | — |
| Paladin | 2 (observed) | — | — | — | — | — | — | — | — | — | — | — | — |
| Priest | 1 (candidate) | — | — | — | — | — | — | — | 15 (API observed) | 15.75 (Gnome hypothesis) | — | — | — |
| Rogue | — | — | — | — | — | — | — | — | — | — | — | — | — |
| Shaman | — | — | — | — | — | — | — | — | — | — | — | — | — |
| Warlock | — | — | — | — | — | — | — | — | — | — | — | — | — |
| Warrior | — | — | — | — | — | — | — | — | — | — | — | — | — |

## Candidate base AP formulas

- Hunter melee: 2L + S + A − 20; ranged: 2L + 2A − 20.
- Priest melee: S − 10.
- L = level, S = Strength, A = Agility. Separate additive bonuses and form modifiers.

Gnome maximum resource multiplier 1.05 is a candidate explanation for Priest mana observations; verify against current official notes and live data. Do not generalize to other races. Record build, race, level, evidence and exceptions for every confirmed value.

# Ids that `find` cannot list

Everything else (Pokémon, moves, items, maps, trainers…) comes from `mod find`.

## Shops (`shops[].id`)

- `viridian-city-mart-clerk`
- `pewter-city-mart-clerk-3`
- `cerulean-city-mart-clerk-1`
- `vermilion-city-mart-clerk-1`
- `lavender-town-mart-clerk-1`
- `celadon-city-department-store-2f-clerk-2`
- `celadon-city-department-store-2f-clerk-3`
- `celadon-city-department-store-4f-clerk-3`
- `celadon-city-department-store-5f-clerk-3`
- `celadon-city-department-store-5f-clerk-4`
- `fuchsia-city-mart-clerk-1`
- `saffron-city-mart-clerk-1`
- `cinnabar-island-mart-clerk-1`
- `indigo-plateau-pokemon-center-1f-clerk-1`
- `three-island-mart-clerk-1`
- `four-island-mart-clerk-1`
- `six-island-mart-clerk-1`
- `seven-island-mart-clerk-1`
- `seven-island-trainer-tower-lobby-clerk-2`

A shop entry replaces the whole list of that shop.

## Gift Pokémon (`gifts[].script`)

- `celadon-city-condominiums-roof-room-eevee-ball`
- `celadon-city-game-corner-prize-room-pokemon-prize-abra`
- `celadon-city-game-corner-prize-room-pokemon-prize-clefairy`
- `celadon-city-game-corner-prize-room-pokemon-prize-dratini`
- `celadon-city-game-corner-prize-room-pokemon-prize-porygon`
- `celadon-city-game-corner-prize-room-pokemon-prize-scyther`
- `cinnabar-lab-fossil-scientist-give-aerodactyl`
- `cinnabar-lab-fossil-scientist-give-kabuto`
- `cinnabar-lab-fossil-scientist-give-omanyte`
- `saffron-city-dojo-hitmonchan-ball`
- `saffron-city-dojo-hitmonlee-ball`
- `silph-co-7f-lapras-guy`

The three starters have their own section, `starters`.

## In-game trades (`trades[].id`)

`mimien-exchange`, `zynx-exchange`, `ms-nido-exchange`, `ch-ding-exchange`, `nina-exchange`,
`marc-exchange`, `esphere-exchange`, `seelor-exchange`, `tangeny`

## Wild encounter slots (`encounters[].slot`)

The slot decides how often a Pokémon appears. Percentages by slot, from 0:

| Table | Chance of each slot |
| --- | --- |
| `land` (12) | 20, 20, 10, 10, 10, 10, 5, 5, 4, 4, 1, 1 |
| `water` (5) | 60, 30, 5, then two rare slots |
| `rock_smash` (5) | 60, 30, 5, 4, 1 |
| `fishing` (10) | Old Rod: 70, 30 (slots 0–1). Good Rod: 60, 20, 20 (2–4). Super Rod: 40, 40, 15, 4, 1 (5–9) |

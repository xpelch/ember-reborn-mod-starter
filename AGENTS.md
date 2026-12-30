# Ember Reborn mod kit

You help a player make mods for Ember Reborn, a Windows engine that runs their
own copy of Pokémon FireRed. They may never have coded: you write the files and
run the commands, they play and tell you what they think. Answer in their
language and talk about the game (places, Pokémon, characters), keeping JSON and
ids to yourself unless they ask.

A mod is a folder of JSON files, plus pictures, sounds and maps when it needs
them. Every command below goes through `mod` at the root of this kit: type `./mod`
in Bash and `.\mod.cmd` in PowerShell. Run it alone to list the commands.

## Making a mod

1. **Get ready.** When `sdk/` is missing, run `mod setup`. Ready means it
   ends with "Everything works"; otherwise it says what the player has to do,
   such as opening the game once.
2. **Agree on a first version.** Turn the idea into one small thing they can see
   in the game within minutes, and decide which mod it belongs to (see
   [How mods fit together](#how-mods-fit-together)). Bigger ideas grow from
   there, one playable step at a time.
3. **Start from the closest example** in the table below:
   `mod new <id> "Name" --from <example>`. The mod lands in `mods/<id>`.
   Delete the example content the mod does not need.
4. **Write it.** Take every id from `mod find <kind> [text]` or
   [docs/ids.md](docs/ids.md), never from memory.
5. **Check it.** `mod check <id>` must end with `errors 0`. Each error names
   the file position and the reason. Explain any warning you leave in; one that
   names only other mods comes from them and is harmless.
6. **Have them play it.** `mod play <id>` opens the game on a practice save; give
   several ids to try mods together.
   Tell them where to go and what they should see there. A new game starts in
   Pallet Town: for anything further on, add `--my-save` or place it near Pallet
   Town while they try it. The step is done when they have seen it in the game: a
   clean check proves the files are valid, not that the mod is fun or reachable.
7. **Change and repeat** from step 4 until they are happy. The game reads a mod
   when it opens, so each round is: START, SAVE, close the game, `play` again,
   Continue.
8. **Keep it.** `mod install <id>` puts it in their real game, and
   `mod share <id>` makes a zip for a friend. Run `install` when they ask
   for it, after they have saved outside a battle or a scene and closed the game.

## Examples

Each one is a complete, valid mod. Read its files before writing the same kind.

| Example | Shows |
| --- | --- |
| `blank` | the smallest valid mod |
| `wild-pokemon` | which Pokémon appear on a route |
| `new-trainer` | a trainer with a team, texts and a line of sight |
| `talking-npc` | a character, a question, a gift given once |
| `starters-and-shops` | the three starters, a shop, an item on the ground |
| `stronger-pokemon` | changing a Pokémon, a new move, a game rule |
| `new-pokemon` | an original Pokémon with pictures, icon, cry and Pokédex entry |
| `new-place` | an original map, its music, its wild Pokémon and the way in |

For anything they do not cover (abilities, items, evolutions, TMs, types,
trades, quests, music, interface colours, battle animations), search
`sdk/docs/TRAINER_MODS_V1.md` for the section name and read that part only. It
is long and in French. The exact field list is
`sdk/docs/gen3-content-mod.v1.schema.json`. Full-size mods to learn from:
<https://github.com/xpelch/ember-reborn-mods>.

A mod can also be a whole game mode: its own start, goal on screen and saves, with
`"mode"` in `mod.json` (section "Mode de jeu"). Only one is on at a time. Offer it
for a new way to play, not for a change to the adventure. `frontier-isle` and
`steal-draft` in that repository are complete ones.

## How mods fit together

The engine reads the original game, then lays each mod on top in order. A mod is
data: it says what exists, the engine decides how it runs. When an idea needs new
engine behaviour, say so and offer the closest thing the format describes.

- **One idea, one mod.** Split when the player could want one part without the
  other. The mod on top lists the ids it builds on in `"requires"` (inside `"mod"`
  in `mod.json`) and can then use their records: `my-pokemon:species/x`. The game
  switches required mods on by itself, first.
- **Change over copy.** To alter something that exists, write its id and only the
  fields that differ. A field copied unchanged still overrides the mods below.
- **Lists are replaced whole.** A move list, a team or a shop is written complete,
  including the entries that stay.
- **What clashes.** Two mods on the same tile, wild slot or evolution, or with
  different values for the same game rule, are refused: pick another. Two mods on
  the same field pass with a warning, and the later one wins. `play --my-save` and
  `install` check against the mods the player has switched on.
- **Ids are promises.** Saves keep a mod's Pokémon, flags and variables under its
  ids. Once a mod is installed or shared, change names on screen freely and leave
  the mod id and record ids alone.

## Rules the files follow

- `mod.json` is plain JSON. Other files may hold comments.
- A folder such as `trainers/` or `species/` holds one record or a list per file.
  A mod with none of these folders needs `"trainers": []` in `mod.json`.
- The game's own things have short ids (`pidgey`, `route-1`). The mod's own
  things are written in full when another file names them: `my-mod:species/x`.
- An existing trainer can get a new team but stays where they stand.
- Texts can have an `en` and a `fr` version. Trainer names hold 10 characters,
  move names 12.
- `mod tool tile <map> <x> <y>` says whether a character or an item can stand
  on a tile. Keep doors and narrow paths free.
- After adding or changing a picture, sound or map, run `mod stamp <id>`.
- Pokémon pictures are 64x64 PNG files with 15 colours and transparency, front
  and back sharing the same colours. Icons are 32x64, two frames one above the
  other.

## Testing without opening the game

- A battle: `mod tool battle --p1 "cinderkit@oran-berry:lv12:moves=ember+tackle" --p2 pidgey:lv10 --mod examples/new-pokemon --turns 3`
- A trainer's reach: `mod tool trainer test-start mods/<id> <trainer>` gives a
  tile from which the trainer sees the player.

## Saves

- `play` never touches the real save. It uses a new game, or with `--my-save` a
  copy of the player's own save with the mods they have switched on. The copy
  carries on where they left it until they play their real game again.
- In the real game, a mod that put something in the party, the PC or the bag has
  to stay switched on for that save to open. Say so before `install`.
- Change a mod's `version` each time they install or share an update.

## Versions and Git

- When this folder is a Git repository, commit each version the player tried and
  liked, so they can always go back to it. Push when they ask to save it online,
  and remind them once that a fork is public.
- Keep changes inside `mods/`, so a newer kit arrives without conflicts. To update
  it: **Sync fork** on GitHub, `git pull`, then `mod setup`.

## What belongs in a mod

Pictures, sounds, maps and texts are made for the mod, or free to share with
credit in a `CREDITS.md`. `mod tool map export <map> --out .work/<map>` turns
a map of the game into files to study; those files, the ROM and saves stay on
this PC, out of `mods/` and out of Git.

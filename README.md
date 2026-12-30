# Ember Reborn mod starter

Make your own mods for [Ember Reborn](https://github.com/xpelch/ember-reborn-releases)
by talking to Claude. You describe what you want, Claude writes the files, you
play. No coding needed.

- [First setup](#first-setup)
- [Your first mod](#your-first-mod)
- [How mods work](#how-mods-work)
- [How to make a good mod](#how-to-make-a-good-mod)
- [Share it](#share-it)
- [Update the kit](#update-the-kit)

## First setup

You do this once.

1. **Install the game.** Get [Ember Reborn 35](https://github.com/xpelch/ember-reborn-releases/releases/latest)
   on your Windows PC, open it, choose your own FireRed ROM and wait for the title
   screen. The kit reads the names and places it needs from there.
2. **Install [Claude Code](https://claude.com/claude-code).**
3. **Get your own copy of this kit.** Click **Fork** at the top of this page (you
   need a free GitHub account). On your copy, click the green **Code** button, then
   **Open with GitHub Desktop**. Without Git, choose **Download ZIP** and unzip it.
4. **Open Claude Code in the kit's folder.** When it asks if you trust this folder,
   say yes: the kit's own commands then run without asking each time. Then say:

   > Set up the kit and show me a first mod in the game.

Claude gets the mod tools, checks every example and opens the game. The setup is
done when it says **"Everything works"**.

| If it says | Do this |
| --- | --- |
| Ember Reborn is not installed | Do step 1, then ask again |
| The game has not loaded a ROM on this PC yet | Open the game once and choose your ROM |
| The download failed | Check your connection. If someone gave you `ember-mod-sdk-v35.zip`, put it in this folder and ask again |

## Your first mod

Say what you want, in your own words:

- "I want Growlithe and Ralts on Route 1."
- "Put a trainer in Viridian Forest who only uses Bug types, and make him funny."
- "Add a woman in Pallet Town who gives me a gift if I answer her question."
- "Make Butterfree good enough to keep until the end."
- "I drew a Pokémon. Here is the picture, put it in the game."

Then it goes round in a loop:

1. Claude writes the mod and checks it.
2. The game opens on a **practice save**. Your real save is never touched.
3. You try it and say what to change: "too strong", "move her left", "funnier".
4. Save from the START menu, close the game, and Claude opens it again with the
   change. Choose **Continue**.

To try something far into the adventure, ask Claude to use a copy of your own save.

When you like it, say "install it in my real game". Save outside any battle and
close the game first.

## How mods work

The game is built in layers. Each one sits on top of the one below and leaves it
as it was:

```
Mod B             uses what mod A added
Mod A             what you add or change
Ember Reborn      the engine: battles, maps, menus, sound
Your FireRed ROM  the original game, only read
```

A mod is a folder of small files that **describe** things: this Pokémon lives here,
this trainer has that team, this woman says that. The engine does the rest. Switch
the mod off and the original game is back.

```
mods/bug-trainer/
  mod.json       its name, its version, the mods it needs
  trainers/      trainers and their teams
  species/       Pokémon, new or changed
  encounters/    which wild Pokémon live where
  npcs/          characters
  scripts/       what they say and do
  maps/          places
  assets/        pictures and sounds
```

A mod has only the folders it needs. It can do two things:

- **Add** something new, which belongs to your mod: a trainer, a Pokémon, a place.
- **Change** something in the game, by giving only what is different: Butterfree's
  speed, a shop's list.

It cannot add new code, so a new menu or a brand new kind of battle is out of reach.
Claude tells you when an idea needs that, and offers the closest thing that works.

## How to make a good mod

**Start tiny.** One trainer on Route 1 that you can meet in two minutes beats a new
region on paper. Get it in the game, then grow it.

**One idea, one mod.** Small mods can be switched on and off, fixed and shared one
by one. When one needs another, it says so, and the game switches both on in the
right order. [FireRed Deluxe](https://github.com/xpelch/ember-reborn-mods) is made
this way: battle rules, evolutions, move lists and the campaign are separate mods,
stacked.

**Change only what you need.** If your mod only makes Butterfree faster, it only
says its speed. It then gets along with a mod that changes Butterfree's moves.

**Know what clashes.** When two mods change the same detail, the last one wins and
Claude sees a warning. When two mods want the same tile or the same wild Pokémon
slot, the game refuses the pair: move one of them.

**Keep names once people play.** A save remembers your Pokémon and your characters'
gifts by their internal name. Change the name on screen whenever you like, and ask
Claude to leave the internal one alone.

**Keep it needed, or keep it off.** If a mod put a Pokémon or an item in your party,
PC or bag, your save needs that mod switched on.

**Stay close to FireRed's look.** Pokémon pictures are 64x64 pixels with 15 colours.
Short lines read best in the text box.

**Play it.** Claude can prove that a mod is valid. Only you can tell if it is fun.

## Share it

Ask Claude for "a zip for my friend", or to save the mod in your fork. Everyone can
see a fork, so put in only pictures, sounds and texts that you made or that are free
to share, with credit.

You may copy and change this kit, and share the mods you make with it for free. The
mod tools have their own license, `sdk/LICENSE-SDK`.

## Update the kit

After a game update, click **Sync fork** on your copy, get the changes, then ask
Claude to set up the kit again. Your mods are in `mods/` and stay as they are.

---

Claude reads [AGENTS.md](AGENTS.md) by itself. Other coding assistants that read
`AGENTS.md` can use the kit too.

This is an unofficial fan project, not affiliated with or endorsed by Nintendo,
Creatures Inc. or GAME FREAK inc. It contains no ROM and no game files.

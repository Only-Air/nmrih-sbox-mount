# No More Room in Hell — s&box mount

Mounts **No More Room in Hell** (Steam app **224260**) into [s&box](https://sbox.game) on top of
Facepunch's [sbox-mounts](https://github.com/Facepunch/sbox-mounts) `SourceEngine` mount project, and
re-implements the gameplay that lives in NMRiH's C++ in C# on s&box's own components.

![The mounted Sako 85 through its scope](shots/10-scope-round-sako.png)

Nothing of the game is included or redistributed: the mount reads the files of the copy of NMRiH you already
own, at runtime, from its Steam install. All this repository contains is code.

## What it does

| Piece | What you get |
| --- | --- |
| **Infected** | 62 prefabs: every one of NMRiH's 22 infected models as a shambler, a runner and a crawler (the two kid models are runner-only). They use the game's own models, materials and animation activities. |
| **The shuffle and the brake** | The shambler walks at its model's own `walk1` ground speed (21.8 u/s measured in engine), never runs, commits to a charge at the enemy's last known point, and stops dead when the target moves past `sv_zombie_charge_reset_tol` (60 units), idles, then re-rolls. Health 500, damage 15, reach 44 — the game's cvars. |
| **Weapons** | 48 prefabs generated from `scripts/weapons/*.ctx` (decrypted with NMRiH's own VICE key), so damage, headshot damage, clip size, ammo type, fire rate and weight are the game's numbers, not retyped. |
| **Aiming** | Iron sights for every gun (`ACT_VM_IDLE_TO_IRON` → `ACT_VM_IRON_IDLE` → `ACT_VM_IRON_FIRE` → `ACT_VM_IRON_TO_IDLE`), and a real scope for the weapons that carry glass: `Sako 85 (Scoped)`, `JAE-700` and `M16A4` zoom to NMRiH's `sv_sniper_zoom` (30°) behind a round lens mask with the viewmodel hidden. |
| **Melee** | NMRiH's swing chain: a tap plays `ACT_VM_ATTACK_QUICK`; holding draws the weapon back (`ACT_VM_ATTACK_CHARGE_BEGIN` → `_IDLE`) and releasing swings `_END` for double damage. Cooldown is the swing's own length (the scripts say `CycleTime -1`). |
| **Medical items** | Bandages, first aid, pills and gene therapy are weapons in the melee slot, used with attack and consumed: one sixth and one third of health, exactly as the game's own hints describe. |
| **Maps** | NMRiH's 34 maps mount as `mount://nmrih/maps/*.bsp.scene` (campaign `nmo_*`, survival `nms_*`), with entities, players starts, props and lighting. |

## Requirements

- **s&box**, tested on `26.12.08a` (`sbox-dev` editor and the game client).
- **No More Room in Hell** installed through Steam (app 224260). Windows.
- A checkout of [Facepunch/sbox-mounts](https://github.com/Facepunch/sbox-mounts) — this mount is code that lives
  inside its `SourceEngine` mount project and uses its converters, base classes and mount loader.

## Install

Two routes, both written up in [INSTALL.md](INSTALL.md):

1. **Into a sbox-mounts checkout** (for development and for the editor): copy `SourceEngine/Code/**` over the
   checkout's `SourceEngine/Code/`, open `SourceEngine/SourceEngine.sbproj`, and the mount appears as
   *No More Room in Hell*.
2. **Into an installed s&box** (to play a normal game session): build the mount project and drop the built
   `package.local.source1.dll` into `<s&box>/mounts/SourceEngine/`. Every project that has the `source1` mount
   then has NMRiH's content — no editor needed.

## Status

Working and verified in the running game: infected kinds and their pacing, charge/brake/dawdle, weapon
generation, fire/reload/dry animations, iron sights, scopes, melee quick and charged swings, medical items, and
the world pickup path. Not done yet: melee stamina, aim spread, the flashlight and maglite, the gun bash
(`ACT_VM_SHOVE`), zombie barricade bashing and grabs, infection, and the hold poses. Every round of work and
its evidence is in [MODLOG.md](MODLOG.md); [MODDING_PLAN.md](MODDING_PLAN.md) and
[RE_FINDINGS.md](RE_FINDINGS.md) hold the recon and the reverse-engineering notes.

## Licensing

- The code in this repository is **MIT** (see [LICENSE](LICENSE)).
- [Facepunch/sbox-mounts](https://github.com/Facepunch/sbox-mounts) is a separate project; its code is not
  included here and is not covered by this licence.
- No More Room in Hell and its content belong to its authors. This repository ships **no** game files, models,
  textures, sounds or maps: they are read from the user's own installation at runtime.

You need to own No More Room in Hell to use the mount.

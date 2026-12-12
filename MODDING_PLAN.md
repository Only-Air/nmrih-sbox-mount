# MODDING_PLAN — No More Room in Hell → s&box

## Intake

- Game: **No More Room in Hell** (Steam 224260), Source 2013, TF2-derived branch. Owned, installed at
  `C:\Program Files (x86)\Steam\steamapps\common\nmrih`, 7.86 GB. Single-player / private servers only, no
  anti-cheat.
- Host: **s&box** (Steam 590830, engine `26.12.08a`), which ships a Source 1 mount that converts VPK, MDL,
  VMT/VTF, BSP and sound.
- Idea, in the user's words: mount NMRiH's **weapons and zombies**, and make the zombie logic match the
  original — "the slow shuffle walk and the sudden brake".
- Done means: content mounts, prefabs exist and work, behaviour is the game's own logic where it could be
  read, and the whole thing is verified in the running s&box editor, not in a stub.

## Recon

- `um scan` / editor facts: NMRiH install present, engine Source (1), no anti-cheat, no loader. Modding
  routes on offer are "custom/addons, VScript, Source SDK mods" (game side) and "proxy-DLL + native hooks"
  (engine side). Neither is wanted here: the target is **importing content into s&box**.
- `sbox-mounts` (Facepunch's mount repo) is the supported route: a mount is a C# project that detects a
  game via Steam, scans its files and converts assets at runtime.
- NMRiH is not in `sbox-mounts` upstream (44 supported games, no NMRiH). `um kb search` had no field note
  for NMRiH or s&box, so this is new ground.

## Route

| Option | Why not |
| --- | --- |
| Source SDK mod for NMRiH itself | Does not put the content in s&box, which is what was asked. |
| VScript addon for NMRiH | Same: stays inside NMRiH. |
| Proxy DLL + hooks into NMRiH | Only needed for behaviour inside NMRiH; heavy and unnecessary. |
| **New Source 1 mount in `sbox-mounts`** | Reuses the existing `SourceGameMount` (VPK/MDL/VMT/VTF/BSP/sound), adds NMRiH's ident, weapon-script key, weapon prefabs and zombie prefabs. Chosen. |

## Safety

- No game files are copied into the repo; the mount reads the user's own install at runtime.
- Decompiled code (if Ghidra is used) stays outside the repo.
- The editor is driven with `sbox-cli` MCP calls only; no input injection into the game window.
- Backups: no save files are touched by a mount project. Nothing is written to `common\nmrih`.

## Building blocks in place

1. `Mounts/NoMoreRoomInHell/Mount.cs` — ident `nmrih`, appid, content dir `nmrih`, weapon scripts under
   `scripts/weapons/*.ctx`, VICE key, ammo defaults.
2. `Gameplay/NoMoreRoomInHell/Prefabs/Zombies.cs` — 22 infected prefabs from `models/nmr_zombie/*.mdl`,
   health/damage/reach from the game's cvars.
3. `Gameplay/NoMoreRoomInHell/NmrihShambler.cs` — `CreatureBehaviour` port of the chase/charge/dawdle.
4. `Gameplay/NoMoreRoomInHell/{Firearm.cs,Prefabs/Weapons.cs,Prefabs/Weapons.Entries.cs}` — 48 weapon
   prefabs, values supplied by the game's own decrypted scripts at runtime.

## Verification plan

- Compile with the engine's own `ProjectBuild.exe` (same compiler the editor uses).
- Editor as oracle: `sbox-cli` → `MountHost` state, resource counts, prefab paths, live component values in
  play mode, viewport screenshots.
- Evidence goes in `MODLOG.md`; the finished write-up becomes a knowledge-base field note.

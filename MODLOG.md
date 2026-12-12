# MODLOG 闂備胶鍋ㄩ崕鏌ュ箺椤ф彍iH game mount for s&box

Journal for the No More Room in Hell 闂?s&box mount, continued from DSH session
`session-b13b09e1-067d-4f1f-93ce-a289dc52d5e9` on 2026-12-11. Newest entries at the bottom of each section.

## What this is

The user owns No More Room in Hell (Steam app **224260**, Source 2013 / modified TF2 branch). The goal is to
mount its content in **s&box** (Source 1 mount project in `sbox-mounts`) so that its infected and its
weapons can be used, with the zombie behaviour reproduced from the real game 闂備胶鍋ㄩ崕鏌ュ绩閳虹棷ecially the slow shamble
and the hard brake when a charge fails.

Two deliverables in the workspace:

| Path | What |
| --- | --- |
| `sbox-mounts/` | Shallow clone of `https://github.com/Facepunch/sbox-mounts` at `4a670da` (2026-12-11). This is the build tree; the mod lives in `SourceEngine/Code/{Mounts,Gameplay}/NoMoreRoomInHell/`. |
| `nmrih-mount/` | Working folder: this journal, `MODDING_PLAN.md`, `RE_FINDINGS.md`, `README.md`, and `tools/gen-weapons.mjs`. |

## Environment (proven)

- s&box **26.12.08a** at `C:\Program Files (x86)\Steam\steamapps\common\sbox`, editor `sbox-dev.exe`.
- NMRiH **7.86 GB, 2,163 files**, `appmanifest_224260.acf` `StateFlags 4`, content in
  `common\nmrih\{nmrih,hl2,platform}`, VPKs under `common\nmrih\nmrih\nmrih_0*.vpk` + `nmrih_dir.vpk`.
- `sbox-cli.exe` in `sbox/bin/managed` drives the running editor over MCP (`--project`, `--call`,
  `run_csharp`, `read_console`, scene tools). **This is the oracle for this project.**
- Offline compile: `sbox/bin/managed/ProjectBuild.exe --project <dir> --output <dir>` compiles exactly what
  the editor compiles, without the GUI. Exit 0 + `SourceEngine/.bin/package.local.source1.dll`.

## Route chosen and why

Game mount, not a game DLL hook and not a native patch. NMRiH's assets are stock Source (VPK/MDL/VMDL,
VMT/VTF, BSP, sound scripts) and the existing `Source1` mount already converts all of it; only NMRiH's
gameplay code is C++ and has to be re-implemented on s&box's own NPC/weapon components. No anti-cheat on
NMRiH, nothing online, no ownership checks touched.

## Verified so far

1. **Compiles**: `ProjectBuild.exe` builds `SourceEngine/.bin/package.local.source1.dll` (5.1 MB) with the
   NMRiH mount, 22 zombie prefabs, 48 weapon prefabs and the shambler behaviour. Editor
   `editor_status` 闂?`LastCompileSucceeded: true`.
2. **Detects the install**: after the editor loads the mount project, `Sandbox.Mounting.MountHost.All`
   contains `Mount ident=nmrih title="No More Room in Hell" installed=true` (appid 224260 box checked).
3. **Mounts 80,000+ resources**: `MountHost.Mount("nmrih")` 闂?`resources=80360`:
   22,847 Texture, 22,541 Material, 19,672 GameResource, 9,443 Sound, 4,731 Model, 1,001 PrefabFile,
   68 Scene, 57 Text.
4. **Zombie prefabs register**: `mount://nmrih/entities/npcs/zombie_{berny,casual,herby,jogger,julie,maxx,office,tammy,bateman,butcher,jive,lisa,roje,toby,wally,badass,molotov,national_guard,kid_boy,kid_girl,runner,hunter}.prefab`
   闂?2 of 22.
5. **The zombie model renders** in the editor viewport with NMRiH's own materials
   (screenshot: `nmrih_berny` at the origin, 56 bones / 72 meshes / 72-unit tall bounds).
6. **Weapon scripts decrypt**: key **`lREeeapA`** decrypts every `scripts/weapons/*.ctx` (55 of 57 files
   decode to keyvalues; the other 2 are `ammodef/ammoboxes.ctx` and `shells/shell_eject.ctx`, different
   block names). Proven independently by a standalone Thin-ICE harness against the installed files.
7. **Weapon resources mount**: 55 `scripts/weapons/<name>.ctx.json` + 51 `.ctx.icon.vtex` = 106 resources;
   46 `entities/weapons/*.prefab` registered by our `Weapons.cs`.
8. **Scripts drive the prefabs at runtime** (play mode, cloned `fa_1911.prefab`):
   `Damage 75`, `ClipMaxSize 7`, `PrimaryDelay 0.2`, `PrimaryAutomatic false` 闂備胶鍋ㄩ崕鏌ュ极閸掔尃 game's own numbers from
   the script, not hand-copied. Zombie prefab: `Health 500`, `AttackDamage 15`, `MoveSpeed 45`,
   `NmrihShambler` present.

## Gotchas found the hard way

1. `Sandbox.Mounting.MountHost` is **internal**; reflection by name is the only way in from `run_csharp`.
   `MountHost` instance lives on `Sandbox.Mounting.Directory._system` (static field).
2. Mounted resources are keyed with the **converted** extension: models are `...mdl.vmdl`, sounds are
   `...wav.vsnd`. A probe for `mount://nmrih/models/nmr_zombie/berny.mdl` fails; add `.vmdl`.
3. `create_game_object`/`asset_search` do **not** see `mount://` prefabs. Instantiate them in C# with
   `GameObject.GetPrefab("mount://...").Clone(new CloneConfig{...})`.
4. `run_csharp` has no `using` for the project's namespaces: qualify types (`Source1.CreatureNpc`,
   `Source1.NoMoreRoomInHell.Firearm`) and `System.Collections.Generic.List` by hand.
5. `CreatureNpc` is **project** code (`Source1.CreatureNpc`), not `Sandbox.Npcs`.
6. `Firearm`/`ShotgunWeapon` are per-game types in this repo (CSS, BGT, CSGO each own one). NMRiH needs its
   own `Firearm : BulletWeapon`; reusing the CSS one is impossible (it is tied to `Source1.Css`).
7. `WeaponScriptClass()` uses `Path.GetFileName(WeaponScriptPrefix)`; with `scripts/weapons/` it yields the
   bogus prefix `weapons`. Harmless here because script lookup falls back to matching the view/world model
   paths, which the prefab supplies exactly.
8. Prefabs are built **at mount time**, so after changing prefab code in a live editor you must unmount and
   remount (or restart the editor) before the change is visible.
9. NMRiH has **no `cfg/skill.cfg`** and keeps reserve ammo limits in C++ (`inv_ammoweight`), so the base
   mount's ammo-resource path produced nothing. `Mount.AmmoDefaults` now maps each NMRiH ammo type to a
   resource using the game's own ammobox pickup sizes; the carry multiple is a documented stand-in.

## Correction from the user (same day, after the first pass)

> "闂備浇宕垫慨鐑藉磿閵堝鍨傞柛顐ｆ处閺佸棝鏌ｉ幇顒備粵闁哥喎鎼湁闁挎繂娲﹀▍鏇㈡煟濞戞瑦宕岄柟顔筋焾缁犳盯骞橀弶鎴炴畼濠电姭鎷冮崨顓夛綁鎮楅悽闈涘付妞ゎ偅绻堝畷婊嗩槾妞わ富鍣ｅ娲传閸曨剙顎涢梺闈╃秶缂嶄線宕洪埀顒併亜閹哄秶鍔嶉柣銊﹀灦缁绘盯宕奸悢椋庝桓缂備礁顑呴ˇ顖烆敇婵傜绀嬫い鎾跺Х瀹曞爼姊绘担鐟邦嚋缂佸鍨块幆灞剧瑹閳ь剟宕洪埀顒併亜閹哄棗浜炬繝闈涘€瑰鑽ゅ垝椤撱垹鍐€妞ゆ挾鍠庢禍顖氼渻閵堝棗绗掗柛鐘冲哺瀵劍绂掔€ｎ偆鍘介梺闈涱焾閸庨亶顢旇缁辨挸顓奸崱鈺冨姺缂備浇椴搁幐璇差焽椤忓牆绠ユい鏂垮悑濞呮捇姊绘担鐟邦嚋缂佸鍨垮鐢割敆閸曨剙鍓ㄩ梺鏂ユ櫅閸熶即鍩㈤弮鈧妵鍕疀閹炬潙鍓︽繛鎾村焹閸嬫挾鈧娲栧﹢閬嶅焵椤掑﹦绉靛ù婊呭仧閳ь剛鎳撻ˇ鐢稿箖瑜版帒鐐婇柕澶堝劚婵酣姊洪幖鐐插闂佸府绲介锝夊蓟閵夘喗鏅梺閫炲苯澧撮柛鈹惧亾濡炪倖甯婂鎺撶閵忋垻纾奸柟閭﹀墯瀹告繂霉濠婂嫭鍊愮€规洦鍋婃俊鐑藉Ψ瑜嶆慨娲⒑鐠囪尙绠扮紒缁橈耿瀵煡鎳犻鍌滅暥婵炶揪缍€濞咃綁鎯?

Translated: only runners run 闂備胶鍋ㄩ崕鏌ュ绩缁卞儰inary zombies never do; crawlers were missing altogether; and every model
should come in all three kinds (ordinary / runner / crawler). The first pass had:

- a single `zombie_<model>` prefab that added the charge behaviour and allowed `ACT_RUN` **while charging** 闂? wrong, a shambler must never run;
- two "runners" (`runner.mdl`, `hunter_infected.mdl`) that were simply non-shambling NPCs 闂備胶鍋ㄩ崕鏌ュ绩缁ㄥ嵓 the runner
  kind of every model;
- no crawler at all.

### What was changed

1. `Prefabs/Zombies.cs` now emits **three prefabs per model** (22 models 闂?3 = **66**):
   `zombie_<key>_shambler`, `zombie_<key>_runner`, `zombie_<key>_crawler`.
2. `NmrihShambler.AllowsRun` is now **false unconditionally**. The charge is a faster shamble: the walk clip
   played at `ChargePace` (1.55闂? tuned), since only runners may use `ACT_RUN`.
3. New `NmrihCrawler : CreatureNpc` overrides `LocomotionClips` to resolve **`ACT_CRAWL_IDLE`** and
   **`ACT_CRAWL`** (both proven present in `nmr_shared.mdl`, sequence names `crawlidle` / `crawl`) and uses
   the crawl clip for the run slot too, so a crawler can never stand or run.
4. Runner prefabs use the plain `CreatureNpc` (default `AllowsRun` true) with `AttackDamage` 20
   (`sv_runner_dmg_onehand`); crawlers get 50 health (`sv_zombie_crawler_health`), eye height 22 and a
   32-unit hull.
5. Cvars checked for this: `sv_runner_dmg_onehand` 20, `sv_runner_dmg_twohand` 40,
   `sv_runner_health_fraction` 0 (scaling disabled 闂?runners keep 500), `sv_zombie_crawler_health` 50,
   `sv_zombie_crawler_attack_barricade` 0, `sv_zombie_crawler_open_doors` 0, `sv_zombie_crawler_swat_items` 0,
   `sv_zombie_shambler_crawler_chance` 0, `sv_max_runner_chance` 0, `ov_runner_chance` 0.

### Verified after the change (editor `26.12.08a`, mount `nmrih`)

- Prefab registration: **66** zombie prefabs 闂?2 shambler, 22 runner, 22 crawler.
- Live instances (play mode, 3 s after spawn) resolved these clips and paces:

  | Kind | NPC type | idle / walk / run clips | pace when chasing |
  | --- | --- | --- | --- |
  | shambler | `CreatureNpc` + `NmrihShambler` | `Idle01` / `walk1` / `Run` | **21.8 u/s** (never runs) |
  | runner | `CreatureNpc` | `Idle01` / `walk1` / `Run` | **211.3 u/s** (runs) |
  | crawler | `NmrihCrawler` | `crawlidle` / `crawl` / `crawl` | **35.1 u/s** (crawls, never runs) |

  The paces are the clips' own ground speeds, measured through the engine's `PaceFor` 闂備胶鍋ㄩ崕鏌ュ极閸?the shamble pace
  is the model's, not a constant.
- Schedule behaviour driven against the real components: charge starts (probabilistic commit), a target that
  moves 5 units keeps it, a target that moves 125 units (> `sv_zombie_charge_reset_tol` 60) makes it
  **brake** (`AllowsRun` false, animation `Idle01`), and 1.2 s later the brake is over. With no target, after
  the 20 s dawdle timer the shambler stops and plays `Idle01` for 1.5闂?s.
- In-game screenshot of all three kinds at once: `shots/03-three-kinds-in-game.png` (crawler on its belly,
  runner and shambler standing).

### Still open from the correction

- Crawler grabs (`ACT_CRAWL_GRAB`, `ACT_CRAWL_GRAB_LOOP`, `ACT_CRAWL_GRAB_SHOVE`, `ACT_CRAWL_GRAB_MISS` are in
  the model but unused) and `sv_player_duck_on_crawler_grab`.
- Runners' `sv_runner_randomize_collision_group` "grease" behaviour.
- No spawn-roll logic that decides a kind from the cvars; each kind is a prefab.

## Round three (user feedback after playing)

User's report: zombies are basically right; kid zombies should be **runners only** (delete their other two
kinds); weapon animations do not play; the healing items are not mounted; remember the maps.

### Kids are runners only

`Zombies.All()` now skips every kind but `Runner` for `kid_boy` / `kid_girl` (NMRiH picks child models only
for runner spawns, `ov_runner_kid_chance`). Counts in the editor after remount: **62** zombie prefabs 闂?0 shambler, 22 runner, 20 crawler; only `zombie_kid_boy_runner` and `zombie_kid_girl_runner`.

### Healing items mounted

New `Gameplay/NoMoreRoomInHell/Prefabs/Items.cs`, four `EntityKind.Pickup` prefabs built from the game's own
`item_*.ctx` models (`models/items/bandages/item_bandages.mdl`, `firstaid/item_firstaid.mdl`,
`phalanx/item_phalanx.mdl`, `genetherapy/item_genetherapy.mdl`):

| Ident | NMRiH amount (source: its own hints) |
| --- | --- |
| `item_bandages` | one sixth of health (`Hint_Advanced_Bandages`) 闂?17 on a 100 HP player, plus bleeding, which s&box does not model |
| `item_first_aid` | one third (`Hint_Advanced_Medkit`) 闂?33 |
| `item_pills` | infection delay only; mounted as a 10 HP stand-in because there is no infection system |
| `item_gene_therapy` | infection cure only; mounted as a 25 HP stand-in |

Editor check after remount: 4 item prefabs registered.

### Maps

The Source mount already converts every BSP; the check is that they are real. **34 maps** mounted
(`nmo_anxiety`, `nmo_asylum`, `nmo_broadway`, `nmo_chinatown`, 闂?plus `nms_*` survival maps), each with a
`_skybox` twin. `mount://nmrih/maps/nmo_asylum.bsp.scene` loads at runtime: **11,364 objects**, bounds
`mins -3895,-5485,-804 / maxs 2145,5051,804`. The editor's `open_scene` tool refuses `mount://` paths (it
requires an `asset_search` hit), so maps are loaded through `SceneFile.Load` + `Scene.Load` instead.


### Weapon animations: what the pipeline already says

Checked on live prefabs: NMRiH viewmodels convert with animation intact 闂?`v_fa_1911.mdl.vmdl` has **73
clips / 73 activities**, including `ACT_VM_IDLE`, `ACT_VM_DRAW`, `ACT_VM_FIRE`, `ACT_VM_FIRE_LAST`,
`ACT_VM_RELOAD_*`; clip durations are real (`Idle` 2.867 s, `Fire` 0.438 s, `Draw` 0.867 s). A cloned
`fa_1911` viewmodel resolves `choices=7`, `idleClip=Idle`, `fireClip=fire01`, `animReady=True`,
`current=Idle`. So the clips are there and the idles play; what is not yet confirmed is the fire/reload
transition in the player's hands, which needs a repeatable "give the player this weapon and fire it" test
rather than a prefab inspection.

## Reverse-engineering run on `server.dll`

Goal: replace the tuned charge/dawdle constants with the game's own code. Working directory:
`C:\Users\Administrator\nmrih-decomp\` (outside the repo; decompiled output is never committed).

- Binary: `nmrih/bin/x64/server.dll`, 10,058,240 bytes, ImageBase `0x180000000`.
- Tooling: **Ghidra 12.2** (headless, Java scripts in `nmrih-decomp/scripts`) plus a small capstone/PE
  script (`re/pe_scan.py`) for fast string/xref/immediate scans while Ghidra analyses. Downloads go through
  the user's local proxy `127.0.0.1:7897` (GitHub direct was 40 KB/s, proxied 3 MB/s).
- `.pdata` gives 29,468 functions; 42,243 printable strings. Ghidra's MSVC RTTI analysis labels the class
  vtables (`CNMRiH_BaseZombie::vftable` at `0x180724e38`, `CNMRiH_ZombieRunner::vftable`, 闂?.

Facts located (static):

| What | Address / id | How |
| --- | --- | --- |
| `sv_zombie_charge_reset_tol` string | `0x180723248` | string scan |
| its ConVar object | `0x180997a10` | `lea rcx` in the registering function `0x180040700` |
| cvar default | string `0x18065ce5c` = `"60"`, flags `0x6000` | same function |
| task `TASK_ZOMBIE_CHARGE_ENEMY` | task id **0xa9** (169) | registration table in `0x1803d61b0` |
| schedule `SCHED_ZOMBIE_CHARGE_ENEMY` | schedule id **0x6f** (111) | same table |
| `SCHED_ZOMBIE_FAIL` / `RISE` / `SHOVE_REACT` | 0x70 / 0x71 / 0x5a | same |
| zombie task dispatcher (`RunTask`) | `0x1803dbd50` (BaseZombie vtable slot 367) | vtable dump + decompile |
| `TASK_ZOMBIE_CHARGE_ENEMY` body | case `0xa9` in `0x1803dbd50` | decompiled |

### The real schedule tables

The schedule definitions in `0x1803d61b0` are passed as **plain text** to a container, which makes them
readable verbatim (all 29 saved to `nmrih-decomp/out/schedule-definitions.txt`):

```
SCHED_ZOMBIE_CHARGE_ENEMY
  Tasks:      TASK_ZOMBIE_CHARGE_ENEMY 0, TASK_WALK_PATH 0, TASK_WAIT_FOR_MOVEMENT 0
  Interrupts: COND_ENEMY_DEAD_DELAYED, COND_NEW_ENEMY, COND_DOOR_OPENED, COND_BETTER_SOUND,
              COND_ZOMBIE_CHARGE_TARGET_MOVED, COND_RISING, COND_SHOVED

SCHED_ZOMBIE_CHASE_ENEMY
  Tasks:      TASK_SET_FAIL_SCHEDULE SCHED_CHASE_ENEMY_FAILED, TASK_SET_TOLERANCE_DISTANCE 24,
              TASK_GET_CHASE_PATH_TO_ENEMY 600, TASK_RUN_PATH, TASK_WAIT_FOR_MOVEMENT, TASK_FACE_ENEMY
  Interrupts: COND_NEW_ENEMY, COND_ENEMY_DEAD_DELAYED, COND_ENEMY_UNREACHABLE, COND_CAN_MELEE_ATTACK1,
              COND_CAN_MELEE_ATTACK2, COND_TOO_CLOSE_TO_ATTACK, COND_TASK_FAILED,
              COND_ZOMBIE_CAN_SWAT_ATTACK, COND_HEAVY_DAMAGE, COND_SHOVED, COND_RISING
```

So the charge is a **walk** to a committed point (`TASK_WALK_PATH`, no `TASK_RUN_PATH`), which confirms the
port's shape: the shambler never runs, and the charge is a faster shamble.

### What the charge task really does (case 0xa9)

```c
case 0xa9:                                    // TASK_ZOMBIE_CHARGE_ENEMY
  if (m_hEnemy valid) {
      if (CanReach(enemy->m_vecOrigin)) {     // reachability check
          this->m_vecChargePoint = enemy->m_vecOrigin;   // commit to the point
          TaskComplete();
          return;
      }
      TaskFail(0xb);                          // "Cannot reach enemy!"
  }
  TaskFail(6);
```

The committed point is what `COND_ZOMBIE_CHARGE_TARGET_MOVED` later compares the enemy against, with
`sv_zombie_charge_reset_tol` (60 units) 闂?exactly the behaviour the port was written from.

### Still to read from the binary

- `SelectSchedule`'s charge trigger (distance and chance): candidate `FUN_1803d55d0` (BaseZombie vtable slot
  211) compares many schedule-id globals; not yet decoded to the charge branch.
- The condition evaluation for `COND_ZOMBIE_CHARGE_TARGET_MOVED` (where the 60 units are applied).
- Which global holds `SCHED_ZOMBIE_CHARGE_ENEMY` (the ids are written into globals by the registration
  function, not used as literals).


## Round four (user feedback after playing, with the fix verified in game)

Reported: melee weapons have no animation at all; the medical items cannot be used; pickups cannot be picked
up; the weapon state/HUD is missing; in first person the hands are hidden while holding these weapons; guns
are otherwise fine apart from the hands and the reload animation; zombies are fine.

### Root causes, each proven against the mounted data

1. **NMRiH tags its sequences with its own activities.** The shared viewmodel code asks for the Half-Life 2
   names and NMRiH has none of them, so every lookup fell through to the prefab's clip-name fallback
   (`fire01`, `reload`, `dryfire`) 闂?and those clips do not exist either. `AnimationPlayer.Play` returns
   without playing anything when the clip is missing (`AnimationPlayer.cs:527`), which is exactly the
   "no animation at all" the report describes, and why the idle still worked (it is tagged `ACT_VM_IDLE`).
   The real activity table of `v_fa_1911`: `ACT_VM_FIRE`, `ACT_VM_FIRE_LAST`, `ACT_VM_FIRE_DRY`,
   `ACT_VM_RELOAD_NE`, `ACT_VM_RELOAD_EMPTY`, `ACT_VM_IDLE_DRY`, `ACT_VM_DRAW_DRY`, `ACT_VM_SHOVE`,
   `ACT_VM_SPRINT`, `ACT_VM_WALK`, the `ACT_VM_*_IRON_*` set and the `ACT_VM_FLASHLIGHT_*` copies. The melee
   models tag `ACT_VM_ATTACK_QUICK` and `ACT_VM_ATTACK_CHARGE_BEGIN/IDLE/END`; the items `ACT_VM_MEDICAL`.
   Clip names differ per weapon (the 1911's shot is `Fire`, the 870's is `fire1`), so the clip is resolved
   from the model's activity table, not named.

2. **The hands.** NMRiH's `v_` weapon models are weapon-only: `v_fa_1911.mdl` has 61 bones, no
   `ValveBiped` hand bones and only weapon materials. The arms are their own model, one per character
   (`models/arms/c_<character>_arms.mdl`, 53 bones, sleeves + hands materials), authored on the same
   `NMRiH_FPS_Arms_Control` skeleton the viewmodels animate, which the retail game draws alongside the gun.
   The mount already has that path (`SourceModelWeaponData.SeparateHandsModel`, bone-merged onto the
   viewmodel), but `ViewModel.ReplaceHands` was still true and the `source1_viewmodel_hands` convar is set to
   sandbox citizen arms in this editor, so the viewmodel took the citizen-arms retarget path instead and
   drew a "Sandbox hands" renderer with `weapons/shared/first_person/v_first_person_arms_human.vmdl` on
   NMRiH's rig. The prefabs now set `ReplaceHands = false` and `Mount.CreateWeaponData` supplies
   `models/arms/c_default_arms.mdl` (or the arms of whichever NMRiH character the holder is dressed as).

3. **The items were `Hl2.Pickup` entities and never fired.** The engine's world pickup is touch-based and
   routes through `PlayerInventory.PickupWorldItem` for a `BaseInventoryItem`; an `Hl2.Pickup` component
   listening for its own collider's collision with a `PlayerController` is not that path, so nothing ever
   happened. NMRiH itself keeps these items in the weapon slot (`MeleeWeapon 1`, `clip_size -1`,
   `autoswitchto 0`), so they are now mounted as weapons with an `ACT_VM_MEDICAL` use, consumed on use.

4. **Weapon slots.** NMRiH's bucket numbers are not the sandbox weapon bar's: its 0/1 are the melee slot,
   2 the sidearms, 3 the shotguns, 4 the rifles, 5 the throwables, while `WeaponBucket` numbers melee,
   sidearm, primary, shotgun, explosive. Casting the script number straight across put every rifle in the
   explosive slot (bucket 4 闂?`Explosive`) and every pistol in the primary slot.

### Changed

| file | what |
| --- | --- |
| `Gameplay/NoMoreRoomInHell/NmrihActivities.cs` (new) | resolve a clip from the model's activity table, weighted variants included |
| `Gameplay/NoMoreRoomInHell/MeleeWeapon.cs` (new) | `NmrihMelee`: swing clip from `ACT_VM_ATTACK_QUICK`, swing cooldown = the swing's own length (`CycleTime -1`) |
| `Gameplay/NoMoreRoomInHell/Item.cs` (new) | `NmrihItem`: held medical item, `ACT_VM_MEDICAL` use, heals at the end of the animation, consumed |
| `Gameplay/NoMoreRoomInHell/Firearm.cs` | fire (last round 闂?`ACT_VM_FIRE_LAST`), spent draw, empty idle, magazine reload (`ACT_VM_RELOAD_NE`, the bow's `ACT_VM_RELOAD`), shell-by-shell reloads left to the shared code |
| `Gameplay/NoMoreRoomInHell/Prefabs/Weapons.cs` | `NmrihMelee` for swung weapons, the NMRiH clip names as fallbacks, `UseEmptyReload`, no `ACT_VM_RECOIL*`, `ReplaceHands = false`, NMRiH bucket 闂?sandbox slot mapping, holster sequence |
| `Gameplay/NoMoreRoomInHell/Prefabs/Items.cs` | the four medical items as `NmrihItem` weapons instead of pickups |
| `Mounts/NoMoreRoomInHell/Mount.cs` | `CreateWeaponData` supplies the character's first-person arms |

### Verified in the running game (play mode, 23:11闂?3:20)

Held a mounted weapon and sampled the viewmodel's `AnimationPlayer` every 40闂?0 ms, then screenshotted the
game view:

- **1911 fire**: `Fire:0.06 闂?Fire:0.37` then `Idle` 闂?the shot animation plays.
- **1911 reload with rounds left**: `Reload:0.06 闂?1.50` (1.5 s clip), clip filled from the reserve.
- **1911 reload from empty**: `Reload_Dry` (the script's `ACT_VM_RELOAD_EMPTY`, `Reload_Dry` clip), clip 7/7.
- **Crowbar**: `Attack_Quick_2`, 1.33 s long, and the swing is visible in `shots/05-crowbar-swing.png`.
- **Bandages**: `Bandage` plays, health 40 闂?57 (one sixth of 100), item consumed and the crowbar comes back.
- **Arms**: every weapon now has a `Mounted first-person hands` renderer bound to `c_default_arms.mdl`
  next to the `Viewmodel` renderer, `ReplaceHands = False`; visible in `shots/04-1911-arms-and-hud.png`
  together with the crosshair and the HUD's AMMO 7/18 readout.
- **World pickup**: a spawned `item_first_aid.prefab` was taken by walking into it
  (`items 7 -> 8`, `item_first_aid(NmrihItem, slot 0)`), so the touch pickup path works for the new items.
- **870 shotgun**: `fire1` on the shot, `reload2ne` 闂?`reload_end` on a shell-by-shell reload.

### Gotchas from this round

- `Game.Random.Int( a, b )` is **inclusive** of `b`; indexing an array with `Int( 0, length )` threw
  `IndexOutOfRangeException` on the first crowbar swing. Use `length - 1`.
- The prefab `ViewModel` fields are only rebuilt at mount time: after changing `Prefabs/*.cs` the nmrih mount
  has to be unmounted and remounted before the change shows up in game, even though the code hotloads.
- `camera_screenshot` renders the 3D view without the HUD; use `ui_screenshot` for the HUD (health, ammo,
  crosshair) and `camera_screenshot` for the world.
- The sandbox gamemode spawns the client ~10 s after `play_start`, and `MapInstance` finishes loading the map
  after that: the player spawns at the world origin with "No SpawnPoint components in the scene" even though
  the loaded map has 158 `SpawnPoint`s.


## Round five (user feedback the next morning)

Reported: rifle aiming is completely unusable, and the melee attack animation has no transition at all.

### Root cause: the animation graph did not contain the clips

The viewmodel's animation graph is built from `_choices`, and `_choices` only holds the Half-Life 2 activity
names plus whatever the weapon's own hooks add. `AnimationPlayer.Play` accepts any clip the model has, but the
graph can only select a clip it was built with: for every other name it sets an id the graph does not know,
which the engine reports as

```
AnimGraph2 ID selector: failed to select a valid option for ID '<unknown>' (0x035d9dc5)
```

and nothing moves. The editor console had that warning in bursts every time the user swung a melee weapon or
fired an empty gun, which is exactly the reported "no transition at all".

The fix is the mount's own extension point: `ViewModel.AdditionalActivityPrefix`. Setting it to `ACT_VM_` for
NMRiH's weapon and item viewmodels puts every `ACT_VM_*` sequence into the graph with its authored looping
flag (Jabroni Brawl does the same). The 1911's viewmodel now builds a graph of **74 choices**, and the
`<unknown>` warnings stop.

### Iron sights (new)

24 of the 48 weapons carry `ACT_VM_IDLE_TO_IRON`, `ACT_VM_IRON_IDLE`, `ACT_VM_IRON_FIRE(_LAST)` and
`ACT_VM_IRON_TO_IDLE` 闁?every gun, no melee weapon, no grenade, and the bow has the raise/fire/lower but holds
`ACT_VM_IRON_IDLE_STRETCH_RELAXED` instead of a plain iron idle. NMRiH aims by posing the viewmodel, not by
zooming the camera, so `Firearm` now:

- raises on the aim button press (`ACT_VM_IDLE_TO_IRON`) and lowers on release (`ACT_VM_IRON_TO_IDLE`), as a
  press/release pair rather than a poll, so a deploy or reload frame cannot cancel the raise;
- holds `ACT_VM_IRON_IDLE` (`_DRY` when the magazine is spent) as the idle and fires `ACT_VM_IRON_FIRE` /
  `ACT_VM_IRON_FIRE_LAST` while the sights are up;
- cancels the sights when reloading, deploying or holstering, and hides the crosshair while they are up.

### Melee chain (new)

`NmrihMelee` now follows NMRiH's own swing chain instead of the flat quick attack: tapping swings
`ACT_VM_ATTACK_QUICK` at once; holding for 0.25 s draws the weapon back through `ACT_VM_ATTACK_CHARGE_BEGIN`
into the looping `ACT_VM_ATTACK_CHARGE_IDLE`; releasing plays `ACT_VM_ATTACK_CHARGE_END`, which hits for
`ChargedDamageScale` (2閼? **tuned** 闁?NMRiH's multiplier is in its C++ weapon code) and lands after
`ChargedContactDelay`. The hit itself is traced `ContactDelay` after the swing starts so the impact matches the
animation, and the swipe sound is the script's `single_shot` role (NMRiH's melee `melee_hit` /
`melee_hit_world` roles play on impact). No stamina cost is modelled.

### Verified in the running game (play mode, 07:52闁?7:56)

Sampled the viewmodel's `AnimationPlayer` through the weapon's own calls, and screenshotted the game view:

| call | sequence that played |
| --- | --- |
| crowbar tap (`PrimaryAttack`) | `Attack_Quick_2` 0.00 闁?1.16 s (clip 1.33 s, the cooldown is the clip's own length) |
| crowbar charge hold | `Attack_Charge_Begin` 闁?`Attack_Charge_Idle` |
| crowbar charge release | `Attack_Charge_End` |
| 1911 raise (`SetAiming(true)`) | `Idle_to_Iron` 闁?`Idle_Iron`, `Aiming = True` |
| 1911 aimed shot | `Fire_Iron_1` 闁?back to `Idle_Iron` |
| 1911 lower (`SetAiming(false)`) | `Iron_to_Idle` 闁?`Idle`, `Aiming = False` |

Screenshots: `shots/06-iron-sights.png` (sights up, centred, crosshair gone, AMMO 6/21),
`shots/07-crowbar-charge.png` (drawn back overhead), `shots/08-crowbar-swing.png` (mid swing, arm and sleeve
visible). No `<unknown>` selector warnings after the change.

### Gotchas from this round

- `Input.SetAction( name, bool )` does not survive to the next frame 闁?injected actions cannot drive `Input.Down`
  in a scripted test. Aiming is therefore driven by `SetAiming(bool)` (the same call `OnControl` makes) and the
  tests call that directly; the real path is a one-line `Input.Pressed/Released("attack2")` pair.
- A code hotload during play mode clears the player's active item and viewmodels: restart the play session after
  a compile, or the inventory looks empty.
- `MeleeWeapon`'s stock `PrimaryAttack` path calls the viewmodel's own attack; a weapon that plays a specific
  swing clip should call `MeleeSwingEffects( ..., clip: name )` instead, or the clip never reaches the viewmodel.


## Round six (scoped rifles, the morning after)

Reported: aiming a weapon with a scope is "just blocked and unusable", and the bow does not need fixing.

### The scoped rifle is the Sako 85, and only it

The game's own localisation says which one it is: `Weapon_fa_sako85` = "Sako 85 (Scoped)" beside
`Weapon_fa_sako85_ironsights` = "Sako 85 (Ironsights)" (`nmrih/resource/nmrih_english.txt`), and the wiki
describes the same pair. So the prefab marks a weapon scoped when the game's own title says `Scoped`; no other
weapon in the 48 is, and the JAE-700 only *shares* the Sako's texture (it has no scope of its own).

Aiming a scoped rifle by posing the viewmodel (what the last round did for every gun) puts the scope tube
straight into the camera, which is exactly the "blocked" screenshot. So a scoped weapon now aims differently:

- the camera zooms to **30鎺?* 閳?NMRiH's own `sv_sniper_zoom` cvar ("FoV zoom for sniper rifles"), read from
  the game's `console.log` cvar list, not guessed;
- the viewmodel **and its hands** are hidden through the mount's existing `sniper_scoped` tag (the same tag
  Counter-Strike, Left 4 Dead, DoD:S and Jabroni Brawl use);
- the screen gets a black surround around a centred lens with a plain cross reticle, drawn in `DrawHud`.

### The overlay texture

NMRiH ships `materials/overlays/scope{,normal,dx8,dudv}`. They are Source scope-shader inputs: the `.vtex`
loads (1024鑴?024) but painting it with `Painter.Texture` draws nothing at all, even into a 240鑴?40 test
rectangle, so the scope shader, not the 2D painter, is what turns the mask into the circular overlay. The
surround is therefore drawn from rectangles; the lens is square rather than round until a mask texture that a
UI painter can show is available.

### The bow

Dropped, as asked: it has `ACT_VM_IRON_IDLE_STRETCH_RELAXED`/`_TENSE` but no plain iron idle, so the fallback
that aimed it is gone and the bow simply does not aim (it still fires, with `ACT_VM_IRON_FIRE`).

### Verified in the running game

With `nmrih_debug_aim 1` (a new ConVar that holds the aim without touching the mouse, for pose checks and
screenshots):

| state | result |
| --- | --- |
| scoped, aiming | `aiming=True`, zoom level 1, `sniper_scoped` tag set, viewmodel and arms renderers off, 30鎺?view, black surround + reticle (`shots/09-scope.png`) |
| released | `aiming=False`, zoom 0, viewmodel visible, tag cleared |

The input is polled with `Input.Down("attack2")` again: the press/release pair tried earlier did not reach the
weapon in play, while polling is what the first aiming build used when the user saw the scope engage.

### Gotchas from this round

- The scoped weapon's iron-sight clips pose the **scope tube** to the eye. Any game that draws a scope overlay
  must hide the viewmodel, or the model itself is the "block".
- `Painter.Texture` accepts the loaded scope `.vtex` and silently draws nothing: Source's `overlays/scope`
  textures are shader masks, not UI art.
- `--call console_command` with a command containing a space gets split by PowerShell's argument handling; set
  the value from `run_csharp` instead.
- My local VPK extraction helper (`re-tools/NmrihVpk`) crashed with a Windows "unknown software exception"
  dialog while pulling the scope `.vmt` out of the game files. That dialog was the tool, not the mount, and the
  files it needed are not needed any more.


## Round seven (round lens, every optic weapon)

Asked for: a proper lens mask, and the scope treatment on every weapon that has glass.

### The round mask

NMRiH's `materials/overlays/scope` textures are Source scope-shader inputs: the `.vtex` loads (1024脳1024) but
nothing in it draws through a 2D painter, so the last round's surround was rectangular. The mask is now built at
runtime instead:

- a 512脳512 RGBA byte buffer, opaque black **outside** a circle of radius `half - 8`, clear **inside**, with the
  alpha feathered over two pixels (anti-aliasing), alpha only;
- uploaded once through `Texture.Create( size, size, ImageFormat.RGBA8888 ).WithData( pixels ).Finish()` 鈥?  `Texture.Create` returns a `Texture2DBuilder`, not a texture, so `WithData`/`Finish` are the steps;
- painted into a centred square of the screen (side = the smaller screen dimension), with the leftover bars
  blacked out with painter rectangles, so the lens stays a circle on any aspect ratio;
- a plain white cross reticle on top.

### Every weapon with glass

Data decides, not a hand list of one:

- the game's own localisation calls `fa_sako85` "Sako 85 (Scoped)" and its sibling "Sako 85 (Ironsights)";
- `fa_m16a4` is the only other weapon whose viewmodel materials carry a lens 鈥?  `materials/models/weapons/fa_m16a4/scope_rt` (plus `scope_lens_d`) 鈥?the render-target glass of its optic;
- every other weapon, `fa_m16a4_carryhandle` included, has no lens material and keeps its iron sights.

So `Weapons.OpticWeapons` holds `fa_m16a4` and the prefab also marks a weapon scoped when its own title says
`Scoped`: `fa_sako85` and `fa_m16a4` scope, everything else aims over its iron sights.

### Verified in the running game

With `nmrih_debug_aim 1`:

| weapon | prefab | aiming |
| --- | --- | --- |
| Sako 85 (Scoped) | `Scoped=True`, `ZoomLevels=[30]` | round lens, 30掳 view, viewmodel hidden (`shots/10-scope-round-sako.png`) |
| M16A4 | `Scoped=True`, `ZoomLevels=[30]` | round lens, 30掳 view, viewmodel hidden (`shots/11-scope-round-m16a4.png`) |
| Sako 85 (Ironsights) | `Scoped=False` | iron-sight clips, no zoom |
| M16A4 w/ Carry Handle | `Scoped=False` | iron-sight clips, no zoom |
| Colt 1911 | `Scoped=False` | iron-sight clips, no zoom |

Releasing the aim restores the viewmodel, the camera FOV and clears the `sniper_scoped` tag
(`aiming=False zoom=0 renderer=True`).


## Round eight (the JAE-700's scope)

Reported: the JAE-700 was not covered by the optic aiming.

It should be. The game ships one JAE-700 and that one is the scoped sniper rifle — there is no un-scoped
variant (the wiki notes the JAE has no iron-sight version, unlike the Sako 85 pair) — and its viewmodel reuses
the Sako 85's scope texture, `materials/models/weapons/fa_sako85/v_fa_sako85_d`. It only slipped through the
last round's check because that check looked for a whole-lens material, and the JAE's glass is painted into the
shared Sako texture instead of getting a `scope_rt` of its own.

Added to `Weapons.OpticWeapons` beside the M16A4, with the reason written down next to it, so the optic set is
now:

| weapon | why it is an optic weapon | aiming |
| --- | --- | --- |
| `fa_sako85` | the game's own name says "Sako 85 (Scoped)" | round scope, 30°, viewmodel hidden |
| `fa_jae700` | ships scoped only, reuses the Sako's scope texture | round scope, 30°, viewmodel hidden (`shots/12-scope-round-jae700.png`) |
| `fa_m16a4` | its materials carry the optic lens (`scope_rt`) | round scope, 30°, viewmodel hidden |

Everything else keeps iron sights: `fa_sako85_ironsights`, `fa_m16a4_carryhandle`, `fa_fnfal` (the .308 rifle
with iron sights) and the rest.

### Verified

`fa_jae700` prefab: `Scoped=True`, `ZoomLevels=[30]`. In play mode, with `nmrih_debug_aim 1`, the JAE-700 shows
the round lens, the 30° view and the hidden viewmodel; the HUD reads its 10-round magazine. Releasing restores
everything (`aiming=False zoom=0 renderer=True`).

Note for re-testing: a weapon picked up before a remount keeps the old prefab values. The JAE-700 in the test
inventory still reported `scoped=False` until it was removed and picked up again from the rebuilt prefabs.

## Open / next

- **Optic zoom per weapon**: every optic uses NMRiH's `sv_sniper_zoom` (30°); an ACOG-style optic would
  plausibly use a different magnification, which the game keeps in C++.
- **Aim spread**: aiming does not tighten the bullet spread yet (NMRiH applies it in C++).
- **Flashlight**: `ACT_VM_FLASHLIGHT_*` and the `*_flashlight` clips are in the graph now but nothing drives
  them, and `item_maglite` is not mounted.
- **Melee stamina**: `QuickAttackStaminaCost` is in the scripts; there is no stamina model to spend it on.
- **Bash**: every gun has `ACT_VM_SHOVE` and `bash_hit`/`bash_miss` sounds; secondary attack does nothing yet.
- **Charge distance/chance**: finish `SelectSchedule` (`FUN_1803d55d0`) and the condition evaluator, then
  replace the tuned 600 / 0.35 / 1.55 values.
- **Reserve ammo caps**: the weight rules are C++; the ammo carry multiple is still a documented stand-in.
- Zombie behaviours missing: barricade bashing, swatting physics props, grab/eat, ambush/standoff, infection.
- Weapon hold poses (`WeaponHoldPoseBuilder`) for NMRiH do not exist yet; weapons use the default hold.
- **Map play**: the mounted map scenes load, but the sandbox test scene loads its map through `MapInstance`
  after the client joins, so the player spawns at the origin. Playing a map scene directly would spawn at the
  map's own `info_player_start`.

## 2026-12-12　地图导航网格（圆 9）

现象：挂载的地图进游戏后 `Scene.NavMesh` 是空的，僵尸站着不动，导航网格"全没了"。

根因：`SceneLoader.Load` 的流程是 **新建临时 Scene → BuildScene() → ToSceneFile() → 销毁临时 Scene →
加载场景文件**。所以挂载生成的地图场景没有编辑器烘焙的 `navmesh/baked.navdata`，
`Scene.NavMesh` 里没有任何 tile；`NavMeshGameSystem` 只在编辑器侧做 bake，运行时不自动补。

修法：新增 `SourceEngine/Code/Resource/Map/Map.Navigation.cs` 里的组件 `SourceMapNavigation`，
在 `BuildMapScene` 建 `worldspawn` 时挂上（会随场景文件序列化、在真正载入时跑 `OnStart`）：
- `navmesh.AgentRadius = 16`、`AgentHeight = 72`、`AgentStepSize = 18`、`AgentMaxSlope = 45`（Source 人形 hull）；
- `navmesh.SetDirty()` 后 `await navmesh.Generate( Scene.PhysicsWorld )`，从世界碰撞体生成；
- 日志：`[nmrih] navmesh generated=... bounds=... agent=16x72`。

验证：重启 s&box → 载入任一地狱已满地图 → 控制台/日志应出现上面那行，僵尸能绕障碍走。
若日志是 `navmesh generated=False` 或报 `already generating`，再看世界碰撞是否建好（`Map.Physics.cs` 的 `PhysicsCollider`）。

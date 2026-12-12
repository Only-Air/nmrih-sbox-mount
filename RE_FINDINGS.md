# NMRiH AI reverse-engineering notes

Evidence gathered from the installed game (`C:\Program Files (x86)\Steam\steamapps\common\nmrih`) on
2026-12-11, following the reverse-engineering skill: read the real thing, write down what is proven, keep
guesses marked. No decompiler was available, so this is string/RTTI/console analysis plus model metadata,
not decompiled code. Everything below is real game data unless marked **inferred**.

## Where the code is

- Game code: `nmrih/bin/x64/server.dll` (9.59 MB) and `client.dll`. Source 2013, TF2-derived branch.
- Engine: `bin/x64/engine.dll`; Steam app **224260**.
- Shipped source paths in assert strings, e.g. `C:\nmrih\src\game\server\nmrih\func_zombie_spawn.cpp` —
  the install was built from an internal `nmrih\src` tree; that tree is not public (the GitHub org only has
  `nmrih-fgd`, `nmrih-scripts`, `nmrih-mapbase-vscript`, localization and issue repos).

## Zombie classes (MSVC RTTI in server.dll)

`CNMRiH_BaseNPC` → `CNMRiH_BaseZombie` → `CNMRiH_Zombie`, `CNMRiH_ZombieRunner`, `CNMRiH_ZombieKid`,
`CNMRiH_ZombieTurned`. Helpers: `CZombieNavigator`, `CZombiePathfinder`, `CNMRiH_ZombieModelManager`,
`CZombieMaintenanceSystem`, `CZombieTemplateMaker`, `CNMRiH_ZombieKid`, `CNMRiH_BarricadeProp`.
Entity classes: `npc_nmrih_shamblerzombie`, `npc_nmrih_runnerzombie`, `npc_nmrih_kidzombie`,
`npc_zombie_template_maker`, `func_zombie_spawn`, `func_no_zombie_spawn`.

## Schedules and tasks (dumped from the binary's schedule table)

- `SCHED_ZOMBIE_CHARGE_ENEMY`: `TASK_ZOMBIE_CHARGE_ENEMY`, `TASK_WALK_PATH`, `TASK_WAIT_FOR_MOVEMENT`.
  Interrupts include `COND_ZOMBIE_CHARGE_TARGET_MOVED`, `COND_DOOR_OPENED`, `COND_BETTER_SOUND`,
  `COND_NEW_ENEMY`, `COND_RISING`, `COND_SHOVED`.
- `SCHED_ZOMBIE_DAWDLE`: `TASK_STOP_MOVING`, `TASK_FACE_REASONABLE`, `TASK_SET_ACTIVITY` (`ACT_IDLE`),
  `TASK_WAIT`, `TASK_SUGGEST_STATE` (`IDLE`). Interrupts on new enemy, see enemy, damage, sound, shove.
- `SCHED_ZOMBIE_MOVE_TO_AMBUSH` → `SCHED_ZOMBIE_WAIT_AMBUSH` (`TASK_WAIT_FACE_ENEMY 99999`).
- Also `SCHED_ZOMBIE_FACE_BESTSOUND`, `SCHED_ZOMBIE_CHASE_SOUND`, `SCHED_ZOMBIE_CHASE_INTEREST_SPOT`,
  `SCHED_ZOMBIE_FAIL`, `SCHED_ZOMBIE_RISE`, `SCHED_SHOVE_REACT`, `SCHED_ZOMBIE_WANDER_ANGRILY`,
  `SCHED_ZOMBIE_WANDER_STANDOFF`, `SCHED_ZOMBIE_TAKE_COVER`, `SCHED_ZOMBIE_BASH_BARRICADE`.
- Tasks: charge, dawdle-stop, `TASK_ZOMBIE_SWAT_ITEM`, `TASK_ZOMBIE_GET_PATH_TO_PHYSOBJ`,
  `TASK_ZOMBIE_YAW_TO_BARRICADE`, `TASK_ZOMBIE_ATTACK_BARRICADE`, `TASK_ZOMBIE_GREASE` (repath by
  switching collision group), `TASK_ZOMBIE_WAIT_POST_MELEE`, `TASK_ZOMBIE_EXPRESS_ANGER`,
  `TASK_ZOMBIE_DIE`.
- Conditions: `COND_ZOMBIE_CHARGE_TARGET_MOVED`, `COND_ZOMBIE_CAN_SWAT_ATTACK`,
  `COND_ZOMBIE_LOCAL_MELEE_OBSTRUCTION`, `COND_CAN_GRAB_ENEMY`.

**Inferred**: the perceived "slow walk then dead stop" is the charge schedule failing (target moved 60+
units from the charge's point) followed by the brake/idle beat; `SCHED_ZOMBIE_DAWDLE` is the idle-cycle
stop used after losing an enemy. The task code itself is native and was not disassembled.

## Cvar defaults (dumped from the game via `srcds_win64.exe +cvarlist`, 2026-12-11)

| Cvar | Default | Meaning |
| --- | --- | --- |
| `sv_zombie_health` | 500 | zombie max health |
| `sv_zombie_crawler_health` | 50 | crawler health |
| `sv_zombie_dmg_onehand` / `_twohand` | 15 / 15 | zombie melee damage |
| `sv_zombie_reach` | 44 | attack range / reach |
| `sv_zombie_charge_reset_tol` | 60 | player movement from LKP that fails a charge |
| `sv_zombie_ambush_dist` | 16000 | distance to consider an ambush |
| `sv_zombie_sound_decay_time` | 20 | zombies forget sounds after 20 s |
| `sv_zombie_grab_cooldown` | 10 | grab attempt cooldown |
| `sv_zombie_flinch_delay` | 3 | damage ignored after a flinch |
| `sv_zombie_heavy_dmg_threshold` | 250 | "heavy" damage |
| `sv_zombie_unreachable_time` | 6 | treat enemy as unreachable |
| `sv_zombie_take_cover_from_enemy` | 1 | cover behaviour on unreachable enemies |
| `sv_zombie_cornerblock_method` | 2 | 0 freeze, 1 repath, 2 direct hit trace |
| `sv_zombie_nav_radius` | 150 | targeting radius (anti-conga) |
| `sv_zombie_fix_dawdle` | 1 | lose-enemy wait becomes idle cycle |
| `sv_zombie_shuffle_models` | 1 | shuffle model pool |
| `sv_zombie_models` | (hardcoded list) | `berny,casual_02,herby,jogger,julie,maxx,officezom,tammy` |
| `sv_runner_dmg_onehand` / `_twohand` | 20 / 40 | runner damage |

## Model activities (from `nmr_shared.mdl`, extracted out of `nmrih_dir.vpk`)

Source `IDST` v48; the per-character MDLs (`berny.mdl`, ...) have no local sequences and include the shared
model. Activities present:

`ACT_IDLE`, `ACT_WALK` (walk1), `ACT_WALK_2` … `ACT_WALK_10` (walk2-10), `ACT_RUN`,
`ACT_MELEE_ATTACK1` (attackA/B/C with `AE_ZOMBIE_ATTACK_RIGHT/LEFT/BOTH`), `ACT_ZOMBIE_GRAB`,
`ACT_ZOMBIE_GRAB_MISS`, `ACT_ZOMBIE_GRAB_LOOP`, `ACT_ZOMBIE_EAT_ENEMY`, `ACT_ZOMBIE_WALLPOUND`,
`ACT_ZOMBIE_SLUMPRISE`, `ACT_INFECTIONRISE`, `ACT_SHOVE_REACT*`, per-bodypart flinch gestures,
crawl variants (`ACT_CRAWL*`), `ACT_CLIMB_UP`, `ACT_DIERAGDOLL`.

Notes:
- The ten walk clips are why shamblers look varied. s&box's `CreatureNpc` resolves a single `ACT_WALK`
  clip, so the port walks on walk1 only; the variety would need an engine-side change.
- `ACT_RUN` exists in the shared model, but **only runners use it**. Ordinary shamblers never run: their
  charge (`SCHED_ZOMBIE_CHARGE_ENEMY`) is a faster shamble, and the port therefore plays the walk clip
  faster instead of switching to `ACT_RUN`.
- Crawl activities are present and are what the port's crawler uses: `ACT_CRAWL_IDLE` (sequence
  `crawlidle`), `ACT_CRAWL` (`crawl`), `ACT_CRAWL_GRAB`, `ACT_CRAWL_GRAB_LOOP`, `ACT_CRAWL_GRAB_SHOVE`,
  `ACT_CRAWL_GRAB_MISS`. A crawler resolves the crawl clip for both its walk and run slot, so it can never
  stand up.
- Clip ground speeds measured through the engine (`CreatureNpc.PaceFor`, which reads the clip's own
  movement): `walk1` **21.8 u/s**, `Run` **211.3 u/s**, `crawl` **35.1 u/s**. These are the real paces the
  port moves at; no speed constant was invented for walking.


## What the C# port takes from this

- `NmrihShambler`: walk pace from the `walk1` clip (21.8 u/s); **never runs** (`AllowsRun` false) — the
  charge is the walk clip played at 1.55× to a committed point, brakes when the target is more than 60
  units from that point, holds `ACT_IDLE` for 0.4–1 s, then re-rolls. Dawdle stop after 20 s without an
  enemy (`ACT_IDLE` for 1.5–3 s).
- Runners: plain creature behaviour with the run clip (211.3 u/s) and `sv_runner_dmg_onehand` 20;
  `sv_runner_health_fraction` is 0, i.e. no health scaling, so they keep 500.
- Crawlers: `NmrihCrawler` resolves `ACT_CRAWL_IDLE`/`ACT_CRAWL` (35.1 u/s), health
  `sv_zombie_crawler_health` 50, eye height 22, 32-unit hull; `sv_zombie_crawler_*` cvars leave barricade
  attacks, doors and item swatting off, which the port simply does not implement.
- `Zombies`: every model ships all three kinds (shambler / runner / crawler) as separate prefabs, 66 in
  total.
- Open, marked in code as tuned rather than proven: the distance at which a shambler commits to a charge,
  the charge chance per second and the charge pace multiplier. Those are not cvars; the values live in
  `TASK_ZOMBIE_CHARGE_ENEMY` code, which was not disassembled.

## Tools used

- `re-tools/NmrihVpk`: VPK v2 tree/extract tool (C#, net10) used to pull `models/nmr_zombie/*.mdl`.
- ASCII string + RTTI extraction from `server.dll`.
- `srcds_win64.exe -console -condebug +cvarlist +quit` for live defaults (`nmrih/console.log`).

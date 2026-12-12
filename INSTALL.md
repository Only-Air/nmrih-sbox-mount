# Install

## Route 1 — into a sbox-mounts checkout (editor and development)

This mount is code that extends Facepunch's `SourceEngine` mount project, so it is applied onto a checkout of
[sbox-mounts](https://github.com/Facepunch/sbox-mounts), tested at commit `4a670da`.

1. Clone the mount repo:

   ```
   git clone https://github.com/Facepunch/sbox-mounts
   ```

2. Copy this repository's `SourceEngine/Code` over it, keeping the folder names:

   ```
   robocopy SourceEngine\Code ..\sbox-mounts\SourceEngine\Code /E
   ```

   That adds `Code/Mounts/NoMoreRoomInHell/Mount.cs` and `Code/Gameplay/NoMoreRoomInHell/**`; nothing existing is
   replaced.

3. Open `sbox-mounts/SourceEngine/SourceEngine.sbproj` in the s&box editor (`sbox-dev.exe`, or
   `sbox-cli --project <path>`).

4. The mount lists as **No More Room in Hell** in the mount list, and its content is at
   `mount://nmrih/...` while the project is open:

   - `mount://nmrih/entities/npcs/zombie_<model>_<shambler|runner|crawler>.prefab`
   - `mount://nmrih/entities/weapons/<weapon>.prefab`
   - `mount://nmrih/entities/weapons/item_<bandages|first_aid|pills|gene_therapy>.prefab`
   - `mount://nmrih/maps/<map>.bsp.scene`

Prefabs are built when the mount is loaded: after changing anything under `Code/.../NoMoreRoomInHell/Prefabs`,
unmount and remount the game (or restart the editor) before the change shows up.

## Route 2 — into an installed s&box (normal game sessions)

An installed mount is a compiled package plus its generated folders under `<s&box>/mounts/<project>/`. The
engine loads that at startup, for the editor and for game clients alike, so replacing the package is what a
normal session runs.

1. Build the mount project with the engine's own compiler (the same one the editor uses):

   ```
   "<s&box>\bin\managed\ProjectBuild.exe" --project "<checkout>\sbox-mounts\SourceEngine" --output "<checkout>\sbox-mounts\SourceEngine\.bin"
   ```

   Exit code 0 and `SourceEngine/.bin/package.local.source1.dll` mean it compiled.

2. Back up the installed package, then replace it:

   ```
   copy "<s&box>\mounts\SourceEngine\package.local.source1.dll" "<s&box>\mounts\SourceEngine\package.local.source1.dll.official.bak"
   copy "<checkout>\sbox-mounts\SourceEngine\.bin\package.local.source1.dll" "<s&box>\mounts\SourceEngine\package.local.source1.dll"
   ```

   `<s&box>` is the folder holding `sbox.exe`, by default
   `C:\Program Files (x86)\Steam\steamapps\common\sbox`.

3. Create the per-game folder the other mounts have, so the mount has somewhere to cache its previews:

   ```
   mkdir "<s&box>\mounts\SourceEngine\Mounts\nmrih\thumbs"
   ```

4. Start a game session from any project that has the `source1` mount enabled. `mount://nmrih/...` is now
   available there; the content itself still comes from your own NMRiH install, so the game has to be installed
   through Steam.

To undo, copy `package.local.source1.dll.official.bak` back over the package.

## Verifying it is really mounted

In the editor, with the mount loaded:

```csharp
// run through sbox-cli --call run_csharp, in the mount project
var mount = Sandbox.Mounting.Directory.Get( "nmrih" );
return new { Mounted = mount?.IsMounted, Ident = mount?.Ident, Title = mount?.Title };
```

`Mounted = true` and `Title = "No More Room in Hell"` mean the game files were found and converted.

## Troubleshooting

- **The mount does not appear**: the game has to be installed through Steam (app 224260) and the Windows
  registry entry for it has to be intact — the mount finds the install through Steam and reads
  `nmrih/*.vpk` from there.
- **Old behaviour after a code change**: prefabs are built at mount time. Unmount/remount or restart the
  editor; an installed package only picks up changes after it is rebuilt and replaced as in route 2.
- **A weapon still behaves like before after replacing the package**: items already spawned carry the old
  prefab values. Drop them and pick them up again, or restart the session.

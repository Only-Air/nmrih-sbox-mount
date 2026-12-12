# 安全导入第三方挂载（本机实践）

调研结论（官方文档 + 本机实测，2026-12-12）：

## 1. 官方支持的三种方式

1. **提交 PR 给 Facepunch**
   `sbox-mounts` 是官方仓库，文档原文：
   "The mount system is extensible - anyone can write a mount to add support for a new game or engine,
   and contribute it to s&box via a pull request to the sbox-mounts repo."
   （<https://github.com/facepunch/sbox-docs/blob/master/docs/game-mounts/creating-mounts.md>）
   新增引擎 = 仓库根目录加一个 `<Engine>/` 目录（`.sbproj` + `Code/`），构建脚本 `BuildMounts.bat`
   会对每个 `.sbproj` 跑 `SboxBuild build-mount`。
2. **本地开发挂载**：自己写 `.sbproj`（`Type: mount`），用 `ProjectBuild.exe`（游戏自带，
   `sbox\bin\managed\`）编译出 `package.local.<ident>.dll`，放进
   `<s&box>\mounts\<Engine>\`（同目录还会有 `Assets/`、`Mounts\<game>\`）。
3. **运行时 API**：`Sandbox.Mounting.Directory.Get/Mount`、`Editor.EditorUtility.Mounting.SetMounted`，
   项目里保存"需要哪个挂载"。

## 2. 两种落盘形态（决定"安全"与否）

| 形态 | 做法 | 优点 | 代价 |
|---|---|---|---|
| **A. 覆盖同引擎 DLL** | 修改/重建 `mounts\SourceEngine\package.local.source1.dll` | 能用该引擎 assembly 内部的 `internal` 类型（`MdlFile`、`SourceModel`…） | 每次 s&box 更新都会被 Steam 覆盖；必须重新编译安装 |
| **B. 独立 sidecar 挂载** | 新建 `mounts\<Name>\package.local.<ident>.dll`，继承 `SourceGameMount` / `BaseGameMount` | 不碰官方文件，更新不受影响 | 只能用 `public` API |

本机实测：`SourceGameMount`、`SourceModelWeaponData`、`SourceModelSequenceData`、`ModelSequences`、
`Weapon`、`MeleeWeapon`、`CreatureNpc`、`Pickup`、`ViewModel` 都是 `public`；
但 `MdlFile`、`SourceModel`、`SourceAnimations`、`SourceMaterialOverrides` 是 `internal`。
NMRIH 挂载要复用这些内部类型 → 只能走 **A**；OW 挂载是全新引擎 → 走 **B**（和官方 Doom/Quake 一样）。

## 3. A 形态的安全做法（NMRIH）

1. Steam 更新会覆盖 `package.local.source1.dll`，所以**每次更新后重跑一次构建安装**；
2. 安装前把官方 DLL 备份成 `package.local.source1.dll.official-<时间戳>.bak`；
3. 用脚本而不是手抄文件：`tools\build-and-install.ps1` / `tools\restore-official.ps1`；
4. 验证：DLL 里应含 `Nmrih` 字样；进编辑器 Mounts 列表能看到 `No More Room in Hell`；
5. 不把任何游戏资源放进仓库（NMRIH 资产都由挂载运行时从用户自己的安装里读）。

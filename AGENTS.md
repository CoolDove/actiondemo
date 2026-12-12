# AGENTS.md — actiondemo

Godot 4.7 3D action-game exploration project. Early-stage; editor-driven workflow, no CI or automated tests.

## Project stack

- **Engine:** Godot 4.7 (GL Compatibility renderer, D3D12 on Windows)
- **Physics:** Jolt Physics (`project.godot` `[physics]`)
- **Language:** GDScript only — no C#, no GDExtension

## Project layout

| Path | Purpose |
|------|---------|
| `action.tscn` | Main scene (root: `Node3D`). Entrypoint set in `project.godot`. |
| `scripts/` | GDScript: `hero.gd` (玩家基类), `hero_brucelee.gd` (双截棍主角), `enemy.gd` (敌人, 300 HP), `camera.gd`. |
| `objects/` | 可实例化角色场景：`hero.tscn` (BruceLee 主角), `enemy_joker.tscn`. |
| `animation/` | FBX models + animations (Mixamo imports). `.fbx.import` files contain Godot import settings. |
| `.godot/` | Editor cache. Git-ignored. Never commit. |

## Conventions

- Line endings: LF (`.gitattributes` enforces `* text=auto eol=lf`)
- `.editorconfig`: UTF-8 only, root = true
- `.gitignore` excludes `.godot/` and `/android/`
- GDScript files must have a companion `.uid` file (Godot generates these)

## Code style

- **Minimize scope.** Keep changes to the smallest set of files necessary. If a task feels too large to complete within a controlled change surface, pause and discuss splitting it with the user before proceeding.
- **Never use `:=` for variable type inference.** Write `var foo = bar()` instead of `var foo := bar()`. However, if existing code already uses `:=`, treat it as intentional — do not rewrite it to `=`.
- **Bind nodes to logic with Unique Name.** Mark every node a script references with `unique_name_in_owner` and access it with `%NodeName` in GDScript, not `$` relative paths. Unique names survive node renames/reparenting. For reusable sub-scenes, `%` resolves per-instance inside the sub-scene's own script (no cross-instance name conflicts); only the instanced root is exposed to the parent via `%`.

## Running the project

Open the project in the Godot 4.7 editor and press F5, or:

```
godot --path D:\workspc\actiondemo
```

No command-line build or test commands exist yet.

## Key scene structure (`action.tscn`)

- `ActionScene` (Node3D root)
  - `CSGCombiner3D` — floor/platform
  - `Hero` (CharacterBody3D, `objects/hero.tscn`, script: `scripts/hero_brucelee.gd`)
    - `Model` — BruceLee 模型 (`models/character/brucelee.tscn`)
    - `CollisionShape3D` — CapsuleShape3D
    - `CameraAnchor` / `AnimationTree`
  - `Enemy` (CharacterBody3D, `objects/enemy_joker.tscn`, script: `scripts/enemy.gd`)
    - `Model` — Joker 模型, `HealthLabel` — 头顶血量
  - `CameraPivot` → `Camera3D`
  - `DirectionalLight3D`

## Combat (temporary)

- `Hero.attack()` 播放攻击动画并在 `attack_hit_window` 窗口内做一次球形查询（`attack_radius`/`attack_reach`），对带 `take_damage()` 的节点造成 `attack_damage` 伤害，每次攻击每个目标只结算一次。
- BruceLee：100 伤害 / 0.55s 攻击片段（`anim_shuangjiegun/combo1 atk1`）。
- `Enemy`：默认 `max_health = 300`，生命归零后 1s 消失；攻击判定通过碰撞层 2（`attack_collision_mask`）找到敌人。

## Notes

- This is an experimental/learning project.
- The GL Compatibility renderer is intentional — it maximizes platform reach at the cost of advanced rendering features.
- Jolt Physics is enabled globally; assume all physics interactions use Jolt.

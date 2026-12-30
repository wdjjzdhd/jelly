# AGENTS.md

本项目为参加 **AI Browser Game Jam 6（主题：Shape Up）** 的 Godot 4.8 真 2.5D 纸片立体风潜行进化游戏《Jelly: Shape Up!》。
遵循“玩法交互白盒优先、双态验真（无头逻辑 + 真实渲染）、手感归玩家”的工程纪律。

## 1. 引擎栈与分级验证矩阵
> 所有命令必须在**当前工作区 / Worktree 根目录**执行并锁定 `--path "."`，严禁硬编码绝对路径；无头命令必须带退出条件防挂死。

- 引擎与版本：`Godot 4.8-stable`
- 引擎 CLI 路径：`D:\develop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe`
- 渲染后端与目标平台：`GL Compatibility`（兼容 HTML5 / WebGL2 浏览器直玩）
- 画面与基准规格：`1280×720` / 真 2.5D 纸片立体风（3D 透视拥挤哥特工坊 + 2D 立牌/着色器角色）

| 改动类型 | 必跑验证命令（交付前真实执行） | 验收标准 |
| --- | --- | --- |
| 冷树 / 新增脚本 / 改动资产 | `& 'D:\develop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe' --headless --path "." --import` | 退出码 `0` |
| 核心玩法 / 进化树 / 色差 / 状态机 | `& 'D:\develop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe' --headless --path "." --script res://tests/test_core_logic.gd` | 全部断言通过，零 `ERROR` / `SCRIPT ERROR` |
| 地图 / 物理 / 偷吃 / 法师追查 E2E | `& 'D:\develop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe' --headless --path "." res://tests/test_gameplay_e2e.tscn` | 出生/移动/吞咽/证据/追查/闪冲反制/进化全链路通过 |
| UI / HUD / 2.5D 渲染 / Shader | `& 'D:\develop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe' --path "." res://tests/capture_visuals.tscn` | 退出码 `0`，实看 `.scratch/` 截图无重叠/裁切/穿帮 |
| Web 导出发布（条件门禁） | 检查 `%APPDATA%\Godot\export_templates` 并导出 HTML5 在浏览器实玩 | 缺导出模板时汇报须显式标注 **目标端未验** |

## 2. 项目地图（低频稳定契约）
- **统一配置与公共数据入口**：`scripts/core/`（平衡数值、色板与色差公式、4 系进化树、中英双语表、`GameState`）
- **核心实体目录**：`scripts/entities/`（果冻主角、搞笑法师 AI、可偷吃物品、犯罪证据与泡泡/粘液）
- **世界与镜头目录**：`scripts/world/`（2.5D 拥挤邪恶法师工坊、分级钻缝躲藏区、相机控制）
- **UI 与主编排目录**：`scripts/ui/` 与 `scenes/`（HUD、夜晚 Shape Up 进化台、多结局画面、主场景）
- **美术与 Shader 资产目录**：`assets/`（Shaders、后续 2D 纸片立绘与音频）
- **受管测试目录**：`tests/`（纳入 Git 随 Worktree 共享）
- **临时草稿与截图区**：`.scratch/`（已 `.gitignore`，仅放抓图与草稿）
- **高冲突热文件清单**：`project.godot`、`scripts/core/game_config.gd`、`scripts/core/game_state.gd`、`scenes/main.tscn`
- **依赖方向**：`ui / main → world / entities → core`；`core` 严禁依赖场景节点与渲染层。

## 3. 安全与工程红线
1. 写改删仅限当前工作区/Worktree 内；Worktree 管理走 Orca，禁裸 `git worktree`；禁破坏性 Git 命令。
2. 进程清理必须先查 PID 与归属工作目录，严禁按进程名强杀（防误杀编辑器）。
3. 高频键位（闪冲/吞咽/吸色/技能）禁止仅绑定 `Shift` 等易被中文 IME 吞掉的键，必须保留字母键或鼠标按键。
4. 开发期 UI 默认中文，内置 `L` 键及配置一键切英文以便 Web 打包；改旧必删旧，严禁在仓库根目录堆积过程报告 `.md`。
5. 双态验收与诚实门禁：未亲眼看到测试通过和真实渲染截图，不得宣称完成；手感与好玩度由玩家实机试玩拍板。

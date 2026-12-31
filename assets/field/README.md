# 《余烬远征》战场美术

2027-01-01 · [GDD v1.6 §16](../../GDD.md#s16) · 02 战棋像素

棋盘保留高度与正交相机。格心和命中判定来自模拟。角色、地表、景物、战斗特效、物品与职业徽记有项目内的原稿或绘制代码，以及游戏直接使用的像素图集。运行游戏无需 Node.js。未使用外部游戏的角色、截图、贴图或动作数据。

## 资源与运行时

| 图集 | 原始绘制文件 | 规格与读取 |
|---|---|---|
| [棋子](../pixels/company.png) | [原画](../../tools/pixels/masters)、[轮廓提取](../../tools/pixels/atlas.mjs)、[步态](../../tools/pixels/stride.mjs)、[动作编排](../../tools/pixels/choreo.mjs) | 4080×6240，34 列、60 行，单格 120×104。35 个主体、24 个分支、破甲石像各占一行。脚底坐标 (59,92)，武器端点逐帧登记在 [folio.gd](../../src/art/folio.gd) |
| [命中与飞行](../pixels/sparks.png) | [原画](../../tools/pixels/战斗特效.md) 与 [effects.mjs](../../tools/pixels/effects.mjs) | 384×1664，26 行，每行 6 帧，每格 64×64。行号匹配 [BoardFX.Spark](../../src/art/board_fx.gd)，同一批次独立选择变换、帧、敌我提示和透明度 |
| [主动技能](../pixels/skills.png) | [原画采样](../../tools/pixels/spellwork.mjs) 与 [skills.mjs](../../tools/pixels/skills.mjs) | 1152×3936，41 行，每行 12 帧，单格 96×96。24 种技能主体、5 种聚能、5 种弹体、5 种脚下特效、尾流与次要落点。战场与界面按 [技能索引](../../src/art/skills.gd) 取样 |
| [地表](../pixels/tiles.png) | [country.mjs](../../tools/pixels/country.mjs) | 32×32 地块，草地、泥路、石板、铆接铁板、玄武岩、桥板和草丛。额外保留墙顶与水面的试样。游戏中水波、墙顶、高地与符阵有单独的立体结构 |
| [地区景物](../pixels/scenery.png) | 同上 | 20 行，每行 4 个 64×64 单元。树木、旗帜、岩石、油桶、火盆、风车、钟楼、炉膛、砌墙、花草、税牌、风箱、雾带和熔岩。动态景物按 5 Hz 取帧，静态景物重复原画，低细节可停帧 |
| [物品与通用图标](../pixels/icons.png) | [icons.mjs](../../tools/pixels/icons.mjs) | 单格 32×32，依次为 I01～I20、R01～R25 和九个界面符号。装备、遗物按编号取图，无关商店抽取顺序 |
| [职业徽记](../pixels/seals.png) | 同上 | 15×15 单色形状，按 [roles.gd](../../src/art/roles.gd) 取样后独立着色。炮匠继续显示斗士职业 |
| [路线与操作](../pixels/waymarks.png) | [waymarks.mjs](../../tools/pixels/waymarks.mjs) | 6 列 2 行，每格 24×24。七站、队伍、锁店、解锁、刷新与战利品共 12 种，按 [Mark 枚举](../../src/ui/ink.gd) 取样 |
| [棋盘外围地表](../pixels/verge.png) | [原画与生成说明](../art/dispatch-prompts.md) | 2 列 2 行，每块 768×512。M01 和 M02 错位采样林地，M03～M05 分别用石院、铁板和火山岩。[地面着色器](verge.gdshader) 依世界坐标取样，位于河水下方 |
| [沿途景物](../pixels/landmarks.png) | 同上 | 3 列 3 行，透明背景。树木、岩石、钟楼、锅炉、熔炉、残墙和路标按脚底对齐。[景物着色器](diorama.gdshader) 保留原图集 0～19 号，20～28 号取用新图 |

## 角色原画与动作

[选型图](../../tools/pixels/masters/reference.png) 由本项目先前的美术选型保留。构建时仅读取第二排盾卫、林哨、炮匠、霜巫、猎刃的中立姿态。原画分为 t1～t5 五组，各 12 个角色或特殊形态。中立、蓄力、发力、全伸依次以空后缀、wind、drive、cut 标识。前次 15 张和本轮 5 张原画均由 OpenAI ImageGen 根据项目角色生成，见 [本轮原图与提示](../../tools/pixels/击发姿势.md)。原画目录通过 .gdignore 排除导入。运行时不需要原图或在线服务。

构建器按透明轮廓归属保留越界的长弓、龙翼和浮晶，按脚底、躯干和装备校准四套主要姿势。每行有 34 个帧位，部分专用动作可复用姿态。动作阶段仍由 `frame_index` 表示，显示图和发射点共同读取 `drawing`。巨龙翼击去掉口前火焰，石像破甲换整套帧，双钟停摆各有暗帧。

| 动作 | 播放顺序与取样 |
|---|---|
| 待机 | 0、1、21、1、0、2、22、2，重甲与轻装呼吸速度不同 |
| 行进 | 3、23、4、24、5、25、6、26。按跨格进度选帧，左右腿交错。追魂犬与鹿灵交替抬蹄，霜巫浮行，弩车转轮 |
| 普攻与主动技能 | 普攻从 7 到 8、9，接 10。技能从 7 到 19、27，接 20、28。远程按飞行起点提前释放。11、12、29 收势，弩手放低弩臂装填 |
| 反馈 | 13 受击与控制，14 格挡，15 胜利，16 腾跃，18 停钟或展翼，33 三星开场及胜利。17、30、31、32 在原有九步退场期内散为余烬 |

[图鉴动作窗](../../src/ui/journal.gd) 在 [独立肖像](../../src/art/portrait.gd) 内复用同一棋子、材质、底座和姿势时钟。每步 50 毫秒，展示采用统一节奏，实际战斗以模拟下发的前摇、释放与目标为准。对照与复现见 [棋子美术与动作](../../tests/棋子美术与动作.md)。

[像素笔刷与 PNG 编码](../../tools/pixels/ink.mjs) 使用整数坐标、分区色阶和透明背景。图集在 [field_kit.gd](../../src/art/field_kit.gd) 共用缓存。新检出直接解码源 PNG，导入资源可经 Godot 加载。主角使用 [不透明裁切](sprite.gdshader) 与[阵营底座](token.gdshader)。[动作](../../src/art/attack_pose.gd) 从模拟时间与已有事件静态求值，暂停、倒带和跳转均不另开动画计时器。底座、身体和弹道一起翻转或转向。受击闪光保护暗边。景物由 [backdrop.gd](../../src/art/backdrop.gd) 按四边分批，关卡的逻辑格和障碍不依赖它。

战场与图鉴共用 [武器与技能演出](../../src/art/cast_fx.gd)。普攻使用短促的武器命中与弹体。技能由脚下光效和武器端聚能起手，沿抛物线或直线采样弹体尾流。技能图标取对应动画第 5 帧。两套图集在 [同一实例批次](impacts.gdshader) 绘制。前 26 行归通用图集，后 41 行归技能图集。同一波范围技能只画一次主特效，其他命中用碎光提示。龙息按实际受击行展示。持续伤害不触发新的起手。图鉴使用独立镜头和演示落点，实战时刻和目标来自模拟。详见 [对照记录](../../tests/技能与普攻特效.md)。

地面 [预警](warnings.gdshader) 与 [选中](selection.gdshader) 直接按格内像素坐标计算。保留连片合并、边界符号、方向、危险优先级和深度。过场与场景插画见 [插画来源](../art/README.md)。

## 重建

在项目根目录使用 Node.js 22.2 或更高版本与 PATH 中的 ffmpeg 重建。Node.js 使用内置 zlib.crc32，实测版本为 24.16.0。ffmpeg 只负责将原始 PNG 解码为 RGBA。

```powershell
node tools/pixels/build.mjs
& 'E:\Godot_v471\Godot_v4.7.1-stable_win64_console.exe' --headless --path . --script res://tests/pixel_assets.gd
& 'E:\Godot_v471\Godot_v4.7.1-stable_win64_console.exe' --headless --path . --script res://tests/skill_timing.gd
```

版本管理需保留原画、八张脚本输出 PNG、对应导入说明、绘制代码与生成的索引。可单独运行 `node tools/pixels/waymarks.mjs` 重建路线与操作图标。委托、外围地表和沿途景物直接使用原画，构建器不会覆盖这三张 PNG。生成器在棋子触及单元边界时中止。变更图集布局时须同步检查取样器、帧号和索引。实机复现见 [像素重制](../../tests/战棋像素重制.md)、[技能演出与界面](../../tests/技能演出与界面.md) 和 [委托与战场美术](../../tests/委托与战场美术.md)。

旧版的 sculpts.res、ground.png、impacts.png 与雕模工具作为 v1.4 历史素材保留。v1.5 的角色与地面、命中特效均已改用本页图集。

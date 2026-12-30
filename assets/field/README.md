# 《余烬远征》战场素材清单

2026-12-30 · GDD v1.4 正式战场雕模与动作 · 对应 [GDD §16](../../GDD.md#s16)

本轮采用涂装微缩兵、磨砂地砖与金属镶边。棋子靠帽盔、武器、披肩和底座识别。地块用纹理和嵌线区分材质，透视下仍可见整格边界。强光留给短促命中，范围持续时间由地面的符号和界面读条表达。

| 源文件 | 创作与来源 | 工程内使用 | 运行时资源 |
|---|---|---|---|
| [雕模](../../tools/sculpt_miniatures.gd)、[武器](../../tools/armoury.gd)、[造型与涂装](../../tools/enamel_shapes.gd) | 为本项目原创的截面、护板、头饰、披肩、兵器、兽形与机械组件。网格保留法线与顶点色 | 35 个主体、24 组进阶配件、51 组主副手和 21 个底座及其他部件。共 182 个网格、93,486 个三角面 | [sculpts.res](sculpts.res) 为压缩 Godot MeshLibrary。由 [field_kit.gd](../../src/art/field_kit.gd) 挂接到 [piece.gd](../../src/art/piece.gd) 的动作节点，肖像与棋盘共用 |
| [地表图集](ground.png) | 沿用前一轮由 OpenAI 图像生成工具为本项目制作的 PNG | 1536 × 1024，三列两行。按行排列草坡、泥路、冷石、旧铁、玄武岩、木板 | [pigments.gd](../../src/art/pigments.gd) 依地图、路径和格子类型分配材质。[terrain.gdshader](terrain.gdshader) 镜像取样并给地砖留缝 |
| [命中图集](impacts.png) | 沿用前一轮由 OpenAI 图像生成工具为本项目制作的 PNG | 1536 × 1024，三列两行。按行排列撞击、斩弧、冰晶、火苗、治疗、护盾。黑底适配加法混合 | [board_fx.gd](../../src/art/board_fx.gd) 复用实例批次。[impacts.gdshader](impacts.gdshader) 保留治疗与护盾取样，新增原创七类命中、五类飞行体及反伤碎屑。编号与 Spark 一致 |
| [涂装](enamel.gdshader)、[轮廓](edge.gdshader)、[远景](scenery.gdshader) | Codex 为本项目编写 Godot 空间着色器 | 棋子盔甲的边缘亮面与深色外沿，压低棋盘外树木、塔楼和炉壁的亮度 | Godot 4.7.1 直接加载源码 |
| [预警](warnings.gdshader)、[选中环](selection.gdshader)、[职业图形](../../src/ui/battlefield.gd) | Codex 为本项目设计程序化纹样和矢量路径 | 预警、瞬时波纹和选中环按深度绘制。九类小图形覆盖六种团员职业、火炮、首领及衍生单位 | 材质读取地格类型、相邻关系、方向和强度。招募、血条、详情直接绘制同一套路径 |

两张 PNG 为项目保留的原始图像。源码直接启动时读取 PNG 并生成多级纹理，导入设置也开启了 mipmaps。未导入第三方角色、商用素材包或外部游戏贴图。本轮重制的武器与躯干独立挂接，[棋子骨架](../../src/art/piece.gd)与[出手动作](../../src/art/attack_pose.gd)按模拟时间控制双手、腿、颈颌、翼、钟摆、炮管等部件。图集来源记录用于发行核对，尚未进行平台合规或法律审核。

## 重建模型

在项目根目录运行以下命令会重新生成 `assets/field/sculpts.res`。正常游玩直接加载现有资源。

```powershell
& 'E:\Godot_v471\Godot_v4.7.1-stable_win64_console.exe' --headless --path . --script res://tools/sculpt_miniatures.gd
```

改动时保留网格键名及图集排列。重建后运行[造型与动作核对](../../tests/field_motion.gd)、[特效核对](../../tests/field_signals.gd)和[图鉴](../../tests/p6_catalog.gd)。调整标记顺序时同步检查 [BoardFX.Ground](../../src/art/board_fx.gd)、[预警着色器](warnings.gdshader) 和 [分层回归](../../tests/field_art.gd)。玩法中的职业仍由团员数据决定，例如炮匠使用炮筒模型和斗士标记。

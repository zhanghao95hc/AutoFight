# 《余烬远征》委托与战场原画

本轮使用内置 OpenAI ImageGen 生成下列三张 PNG。仓库保留完整原图，由 Godot 在绘制时按区域采样。按钮、坐标、文字、战斗效果与人物棋子均由游戏绘制。另有一张[路线与操作图标](../pixels/waymarks.png)，由[像素脚本](../../tools/pixels/waymarks.mjs)直接生成。

## 三份委托

[contracts.png](contracts.png) 共 1254 × 1254 像素。三条横幅从上到下对应守桥人、林间信使与炉边夜班。参考输入依次为项目角色原画 [t1.png](../../tools/pixels/masters/t1.png)、[t2.png](../../tools/pixels/masters/t2.png) 和 [t3.png](../../tools/pixels/masters/t3.png)。

```text
Use case: style-transfer. Adapt the supplied original AutoFight character art sheets into one finished opaque full-bleed SQUARE pixel-art atlas of exactly THREE separate panoramic illustrations STACKED VERTICALLY. One column, three equal-height horizontal bands touching edge-to-edge. Each strip has a 3:1 aspect ratio and is independently cropped by a game engine. No border, no gaps, no lettering, no UI, no white, no transparency. Retain the outfits, colors, weapons and distinctive silhouettes of the specified FIRST-ROW characters, redraw as dramatic waist-up heroes in a world. NO OTHER CHARACTERS.
COMPOSITION identical across the three bands: keep the LEFT 45% entirely quiet moody environment scenery receding toward the horizon, for later text. Only on the RIGHT 55% are exactly three closely grouped adult adventurers, bold expressive faces in 3/4 view looking toward the left, in overlapping heroic triangle composition. Three faces fully inside each strip around x=54%, 70%, 86%, leave headroom including hats. Crop at hips / waist. Large readable subjects, tall strong lead in the middle, companions set slightly behind. Windblown fabric, metal rim light.
TOP THIRD, dusk on a stone arch bridge over blue river, castle in distant pink/gold clouds. From image 1 top row use the first three figures: a bearded crossbowman in a wide teal hat, the leading knight in full silver helmet with blue plume and blue rectangular gold star shield, a black ponytailed adult swordsman in a flowing red scarf holding a single sword.
MIDDLE THIRD, luminous emerald forest path with sunlit mist shafts, drifting leaves. From image 2 top row use the masked black-haired red scarf female rogue with twin knives and the auburn deer druid woman in leafy antler crown with a green crystal branch staff. Between them and leading them is image 1 top right archer, a green hood with a large white feather, chestnut hair and golden longbow.
BOTTOM THIRD, great night foundry, furnace arches and orange embers against indigo shadows. From image 2 top row use red-bearded short stocky goggles engineer with a huge brass cannon and the leading long dark-haired adult mage woman in a red pointed hat and red-gold cloak holding a bright lantern. Third hero from image 3 top row second column: silver full-helmet knight with blue plume holding ROUND BRASS GONG shield and mallet.
Art direction: highly crafted cinematic 16-bit tactical RPG pixel art splash illustrations. Crisp stair-stepped pixel clusters like the input art, ink-blue shadows, bright highlights, restrained palette, very intentional graphic shapes and silhouettes. Beautiful atmospheric depth through discrete color bands. No smooth digital painting, no 3D, no chibi, no photo, absolutely no text or symbols outside costumes. Keep each trio physically in its own third.
```

## 棋盘外围地表

[verge.png](../pixels/verge.png) 共 1536 × 1024 像素。四块地表按行排列。风口驿道和灰栈桥共用林地，双钟庭、旧炼油场和铸炉之巅各用一块。

```text
Use case: stylized-concept. Production game asset, original handcrafted pixel art orthographic top-down GROUND TEXTURE atlas for a fantasy tactical RPG. Generate a single 3:2 landscape image consisting of FOUR illustrated overhead environments tiled exactly in a regular TWO by TWO sheet. Each of four equal sized panels occupies exactly half the width and half the height. Four edge-to-edge seamless cuts, NO borders, NO gutters, NO text or UI. NO perspective or horizon. Texture space, camera looking vertically DOWN onto flat terrain like an SNES action RPG. It is the surrounding ground visible OUTSIDE a rectangular battle board, not the board. Render each as a continuous natural environment covering its entire panel. Medium-small pixel clusters, excellent material readability, dark outlines, rich depth through contact shadows, dappled highlights, controlled detail. Mid to dark values, luminous warm highlights limited to small accents. NO characters, structures, monsters, stairways, trees, objects that stand tall, paths, frame, central focal point or grid anywhere.
UPPER LEFT: lush woodland floor in afternoon shadow, clusters of ferns and moss, wild grass, scattered rocks and tiny gold and cream wildflowers amongst patches of dark blue-green lawn, dappled golden light spots.
UPPER RIGHT: ruined alpine cloister courtyard; cracked worn blue slate flagstones of varied sizes, a few tarnished bronze ornamental inlays, tufts of cool turquoise moss in fractures, fallen brown leaves, scattered stone rubble, cool nocturnal blue shadows.
LOWER LEFT: old industrial refinery yard in dusk; rust-brown and indigo iron plates interspersed with charcoal ballast gravel, sparse riveted seams, occasional discarded copper cogs and short segments of chain on the ground, amber pinpricks of ember.
LOWER RIGHT: ash volcanic forge basin, broken jagged slabs of dark purple basalt floating in a network of VERY THIN warm orange molten fissures; clinker fragments, sparse amber hot ash, dark plum shadows. Keep almost all of the stone dark and massive, limit glowing edges.
Each panel should have its own distinct palette. The scene of each panel would be about 20 meters wide. Make the pixels crisp and deliberate, with old-school square pixel edges. No soft photo textures. Uniform level of natural details covering the entirety of each panel from center to edges, without a vignette.
```

## 沿途景物

[landmarks.png](../pixels/landmarks.png) 共 1254 × 1254 像素，透明背景，九宫格。各景物的落脚点和大小由[场景布置脚本](../../src/art/backdrop.gd)控制。

```text
Use case: stylized-concept. Final in-game environment sprites for an original tactical RPG. A TRANSPARENT square 3 by 3 game sprite sheet containing exactly nine ISOLATED illustrated objects. Three columns, three rows, equal square cells, one centered object per cell. No overlap. Each object has its own generous transparent margin on all four sides including top and base, fully visible and uncropped. Each respective foot near the bottom center of its own cell. Transparent alpha outside the silhouettes, no scenery, no tiles under them, no drop shadow, no contact shadow. No text or borders.
Render like carefully handcrafted 16-bit pixel art JRPG objects, three-quarter bird's eye front view, intricate but readable at 70 px. Strong indigo outlines, crisp stair-steps, deliberate square pixel clusters, rim-lit from upper left, shaded bases. Cohesive slightly muted colors, high contrast details, not vector. No antialiasing. Not 3D.
Top row from left to right: (1) tall, full, tiered deep emerald alpine evergreen fir tree with mossy roots, (2) bushy autumn golden-orange deciduous tree with gnarly trunk and clusters of ochre and rust leaves, (3) short outcrop of broken gray rocks, with bright moss and ferns.
Middle row left to right: (4) handsome medieval fantasy belfry tower in blue-gray stone with a prominent golden bronze bell suspended in a dark open arch, weathered verdigris teal pointed copper roof and brass trim; (5) industrial fantasy rusted iron refinery boiler with brass pipes, chunky copper gear wheel, squat chimney and narrow orange glowing grate, (6) tall black basalt fantasy forge tower with a fiery orange furnace port in a stone arch and bronze decoration, magmatic core, no smoke.
Bottom row left to right: (7) tiny ruined medieval blue-gray stone crenellated wall overgrown with ivy and small white flowers; (8) low crag of hefty broken dark volcanic rocks with a few orange ember fissures; (9) a single weathered wooden roadside signpost with two wood direction arrows and a small amber hanging lantern, NO letters.
All nine objects complete within their own distinct cell, equal spacing. No people. No ground plane. No backdrop, true transparent background.
```

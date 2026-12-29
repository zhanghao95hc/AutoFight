# 《余烬远征》音频清单

本项目原创音频，由 Codex 按 GDD §16.3 编排并使用 OpenAI Sound 生成。没有引用第三方歌曲、游戏录音或采样库。使用范围为本项目的游戏内播放、演示与测试。以下各文件共用这组来源与用途。运行时文件采用 48 kHz 双声道 Ogg Vorbis，位于本目录，Godot 导入配置和音频一起保留。

原始录音位于本机忽略目录 `qa-output/sound-originals/`。[构建脚本](../../tools/build_audio.py) 记录每段的起点、长度、相对音量、变速、叠加和循环接缝。重新处理原始录音时使用 Python 3、NumPy 与 FFmpeg。运行游戏只需要已生成的 Ogg 文件。

| 运行时文件 | 源录音和起点，单位秒 | 游戏用途 |
|---|---|---|
| route.ogg | embers.wav 0 | 标题、路线、委托、营地、总结 |
| prepare.ogg | embers.wav 24 | 备战及整备 |
| battle.ogg | embers.wav 48 | 普通交战及回放 |
| boss.ogg | embers.wav 72 | 首领战及回放 |
| river.ogg | places.wav 0 | 第一幕的水面、风和桥索 |
| clock.ogg | places.wav 16 | 第二幕的钟声和回响 |
| forge.ogg | places.wav 32 | 第三幕的炉鸣和风箱 |
| deal.ogg | foley.wav 0 | 开店及刷新契约 |
| upgrade.ogg | foley.wav 26.07、2 | 合成扣合 |
| guard.ogg | foley.wav 1.995、6 | 护卫拦截 |
| wings.ogg | foley.wav 24 | 刃鸦起跳，三层变速擦声 |
| inhale.ogg | foley.wav 10.10 | 龙息锁行 |
| breath.ogg | foley.wav 10.77、6 | 喷吐命中和油桶爆炸 |
| strike.ogg | foley.wav 21.99、24.22 | 近战命中 |
| arrow.ogg | foley.wav 24 | 远程命中 |
| tap.ogg | foley.wav 13.977 | 按钮确认 |
| heal.ogg | foley.wav 16.10 | 治疗 |
| bell.ogg | foley.wav 19.97 | 砸地和西钟预警 |
| smash.ogg | foley.wav 6、21.99 | 石像砸地 |
| coin.ogg | foley.wav 26.045 | 购买契约 |
| ice.ogg | foley.wav 26.23、16.4 | 寒冰攻击及法术 |

音乐每段使用 24 秒，环境每段使用 15 秒，首尾以 0.25 秒等功率交叉淡化。[混音控制](../../src/art/mix.gd) 按局面交叉淡入，暂停与战报降低循环层音量。所有技能声均为短音。读取回放时跳过已发生的事件，仅在继续播放后处理新的事件。

**源文件边界**　配乐及音效的原始 WAV 分别为 96 秒和 28 秒。环境录音最后约 0.3 秒未能完整取回，保留为 `places.wav.partial`。脚本校验该文件至少包含前 47 秒。三段环境循环分别取 0～15、16～31、32～47 秒，不使用截断部分。全部 21 个运行时文件均可直接播放。

# 第一人称垂钓：从「白圈」到触水（K24）

## 现在看哪儿

走到水车旁的钓点，切到第一人称，抛一竿浮漂。**先看漂吃水、回弹，再看它附近的水色。** 原先那两道亮白弧已经移除。钓组触水时，现在是原来那片水的反光发生短暂偏转；拍在暗处可以是暗纹，并不保证每一边都发亮。抛竿前原有的瞄准和鱼群位置提示仍是游戏标记，不要把它们认作水花。

[![水车浅溪：旧版亮白双弧、新版同投点暗纹，以及恢复平静的水面](screenshots/k24-fishing-water/01-creek.webp)](screenshots/k24-fishing-water/01-creek.webp)

| [木台池塘 · 放大看波前](screenshots/k24-fishing-water/02-pond.webp) | [北湖船钓 · 正常视距](screenshots/k24-fishing-water/03-lake.webp) |
| --- | --- |
| [![池塘中的亮暗波面扩散后退场](screenshots/k24-fishing-water/02-pond.webp)](screenshots/k24-fishing-water/02-pond.webp) | [![北湖船头前方浮漂和很淡的接触纹](screenshots/k24-fishing-water/03-lake.webp)](screenshots/k24-fishing-water/03-lake.webp) |
| 静池反差最容易看清。入水约 0.283 秒，同一条波的亮、暗两面不同；静候时不再重复。 | 船头离落点较远，局部暗弧比湖面原有的风浪轻得多。正常视距下优先读浮漂和钓线，不为了让截图醒目而硬画白边。 |

- **白线去哪了？** [水车静候：同一暂停帧只切换水材质](screenshots/k24-creek-surface/quiet-stream-comparison.jpg)。原来穿过轮影和黄鱼的长白线消失，鱼、石、水草和投影依旧可见。浅滩有急水时保留局部白沫，不把整条溪压暗。这张图只核对空间形态，不证明流速。
- **咬钩怎么认？** [旧、新溪岸鱼讯实拍](screenshots/k24-fishing-water/04-creek-bite.webp)。漂身没入、鱼线和原有提竿提示是主要信号；不再在水下钓组头顶凭空喷一串白球。两次独立钓程的构图不同，这张不是逐像素消融。真正跃出的鱼回落时才可能产生小水珠，不是每次拉线都有水花。

**实现边界。** 旧版悬空的触水平面已移除。[触水控制](../scripts/fishing_cast_wake.gd)只保留一份落点、活动时间、力度和湿区半径，把它写给对应的水材质；[水纹函数](../shaders/fishing_contact.gdshaderinc)返回倾斜方向。溪流沿所在河段的方向略微带走波前，池塘没有这股横推。一次触水最长 1.05 秒；主动拨动、贴近水面的鱼讯、跃鱼真正回落是新的独立事件。浮漂白肚作为显示模型下移 3.4 厘米，橙色漂头仍露出；没有移动投点来假装吃水，也没有把整个钓组改为刚体浮力。北湖本来的风浪仍在，水下的起伏不是逐滴求解的流体模拟。

## 先看清楚：谁弄出的波纹？

把 K23 的两张原图依次打开，先看橙白浮漂，再看右边水轮的影子。它们不是同一个问题：

| 同一竿，触水后约 0.37 秒 | 同一竿，触水后约 1.17 秒 |
| --- | --- |
| [![旧版溪流落点，浮漂下有厚亮双弧](screenshots/k23-cast-contact/01-cast-contact.png)](screenshots/k23-cast-contact/01-cast-contact.png) | [![旧版静候，双弧已消失，但水轮影中仍有长白线](screenshots/k23-cast-contact/02-quiet-float.png)](screenshots/k23-cast-contact/02-quiet-float.png) |

两张原图均为 **2560 × 1600**，取自同一次实机抛竿，不是两张同姿势的静物图。左图浮漂下的两道浅色弧是**浮漂触水**，不是旁边的鱼。它们宽度接近，弧身连续；下缘甚至比浮漂白色部分更抢眼。右图双弧已散，水轮暗影和浅石床上的曲线却还在，那是**溪流自身的材质**。鱼群标记、轻拨和咬钩则是第三类游戏信号，不能混成一次落水。

### 代码与画面对上了什么

以 `601466e` 为基线：`scripts/fishing.gd::_advance` 仅在 `CAST → WAIT` 拿实际落点、水面高度、距岸净空；K23 这条归属是对的。`scripts/fishing_cast_wake.gdshader` 却在独立平面上以固定青白色、无光照绘制两道弧，靠透明度变淡。水轮投影和观察方向影响不了这支“画笔”。独立的 `shaders/water.gdshader` 又把流向纹理的窄等值线混入溪水的底色、自发光和透明度。把圈画细，或给整条溪降亮度，都不能同时解决两者。北湖使用另一份 `shaders/lake_water.gdshader`，不能把溪水结论直接套过去。

## 为什么这样改

| 一手参考 | 项目采用的判断 |
| --- | --- |
| [《Call of the Wild: The Angler》开发组补丁 1.1.3](https://cotwtheangler.com/news/patch-notes-1-1-3/) | 开发组专门降低风浪强度，让人能看清漂的动作；入水惊鱼与咬钩提示分开处理。本项目也让浮漂先说话，不能让水面做出额外的咬钩提示。 |
| [《Fishing Planet》开发组的 Steam 游戏介绍](https://store.steampowered.com/app/380600/Fishing_Planet/) | 该游戏把水面变化与风、流、水深相联系。本项目借鉴的是按水域区分反应：窄溪有流向，池塘的落点不应凭空被横推走；不照搬画风、资产或整套模拟。 |
| [《GPU Gems》第一章，Mark Finch / Cyan Worlds](https://developer.nvidia.com/gpugems/gpugems/part-i-natural-effects/chapter-1-effective-water-simulation-physical-models)；[Godot 官方 Spatial shaders](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/spatial_shader.html) | 小尺度水纹可以用表面朝向改变反光。Godot 的 fragment NORMAL 通常在观察空间；世界空间坡度不能原样赋给它。这里追求落点处明暗偏移，不把视觉近似叫作液体物理模拟。 |

## 分轮验收清单

| 轮次 | 一次只解决什么 | 怎么看出失败 |
| --- | --- | --- |
| 1 · 触水来源 | 水纹由这一竿真正触水的一刻发出；波前先在落点出现，扩散、衰减，不黏着浮漂。 | 未投竿就出现；静候或暂停不断重新起圈；离开钓位还能看见上一竿。 |
| 2 · 水面的形态 | 对同一落点，底色和倒影应在小范围变形，而不是被两道同色线覆盖；没有鱼漂时仍能读懂溪流方向。 | 遮住浮漂后还剩一枚圈形图标；阴影中自亮；为消白纹把溪流整面涂闷、丢了相对静水的区别。 |
| 3 · 独立复测 | 同一相机、同一钓位、同尺寸，截触水前、早期波峰、消散。另用同一模拟时刻仅开/关触水的 A/B 排除水流自然移动，分别检查溪、池、湖；记录具体采样时刻、天气和哪些组合未测。 | 用两张不同天气/距离的截图宣称波形改善；只展示放大裁切或着色器预览；只证明没有报错却未能看见实际水面。 |

本轮不以增加圈数、白线密度或鱼口概率作为“真实”的指标。没有改变水量，也不要求改造岸线、改变水深、移动钓位或改存档。参考链接仅用于比对设计，没有导入第三方画面、纹理或模型。

### 实际验收条件

[实景测试](../tests/fishing_water_optics.gd)从第一人称溪岸、木台池塘和实际划停后的北湖船上，以同一测试种子用 E 抛竿。原始 1920 × 1080 采样覆盖空中、触水约 0.283 秒、平复；上面的三组前后图各保留未裁切视野和落点近景。要区分“没看见”和“没渲染”，测试另在每个波峰冻结时钟，保持鱼、浮漂、相机不动，仅关／开／再关这一次触水，并读取材质是否已清场。[像素比对脚本](../tests/fishing_water_optics_metrics.py)投影实际湿区，并排除鱼线和漂身；像素差不是美术打分。[同一竿按时间看：触水前、波峰、退场](screenshots/k24-fishing-water/05-time-sequence.webp)；[晴天与雨中：三水域同投点](screenshots/k24-fishing-water/06-weather.webp)。雨中平复后仍能有雨点击水，不是这一竿反复生纹。

晴天 Vulkan 166/166；另一次真正施加雨天（风系数 1.4、云量 1.0、湿度 0.468、雨粒子发射开启）167/167，晴雨溪流波峰的整帧并不相同。OpenGL Compatibility 的晴天实机 166/166；该路径原有 TAA、SSIL 等降级提示，不能据此宣称与 Vulkan 画质一致。未对每一块显卡、天气或每个视角作画质/帧率承诺。

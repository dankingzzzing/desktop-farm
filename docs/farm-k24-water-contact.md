# 第一人称垂钓：从「白圈」到触水（K24）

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

# 门廊花角

从 **G → 图纸 → 门廊花角** 试摆。六块错缝石绕出一个可停下看花的转角，矮木花槽朝小径开，蕨叶留在低处，前面的庭灯晚上仍和庭院工坊原机制一起亮。想分开摆，可以在 **摆设 → 矮木花槽** 放置、转向、搬移或收起。

整套按原有看图、验地、提交流程结算：6 格错缝石 12、花槽 34、蕨丛 12、庭灯 32，共 90 金币。找空地可用原选址器，不自动改造农舍或给旧档强塞摆设。花槽是观赏摆件，不产花束，不改花房解锁和出货。仍可框住花角存成自己的图纸，复建时依原有价格和碰撞规则校验。

## 设计与资产

- [Garden Galaxy 的 Steam 官方页](https://store.steampowered.com/app/1970460/Garden_Galaxy/)提供组合小庭院的思路；[Garden Life 的发行方官网](https://www.nacongaming.com/en-US/garden-life)提供沿路径留出植物与观察空间的思路。仅借鉴设计，不使用它们的模型或图片。
- **assets/environment/porch_flower_trough_cc0.glb** 改编自 3DAssets.dev 的 [Window Box With Flowers](https://3dassets.dev/assets/canal-town-and-windmill-window-box-with-flowers-db87b3e4)，许可 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)。[原下载](https://cdn.3dassets.dev/assets/36687/v1/model.glb)。原文件 94,080 字节，4 网格、3,204 三角形、无动画；约 1.15 × 0.594 × 0.30 米（宽 × 高 × 深）。SHA-256：74d22bc03fb0c1f3fac675588b0b199849bf42d0d48f362b18574be48d2b969d。源模型对坐标和法线使用量化扩展，Godot 4.7.2 无法导入这一扩展。入库版无损解码成标准浮点顶点，WebP 调色贴图转换为同像素 PNG，保留所有三角形与材质。入库文件 392,700 字节，SHA-256：e3ca5d58cf36a885f8b7cd7658f54290992b584130f75cca87a1895a8455e7ff。摆设使用原脚点，预设中转过 90° 面向石径，使用庭院已有的占地校验与材质适配。
- 比过 3DAssets.dev 的[风信子盆](https://3dassets.dev/assets/almanac-gardens-hyacinth-planter-fca485c9)（186,656 字节、3,816 三角形，单盆高 .743 米）和 Quaternius 的 [Flower Group](https://poly.pizza/m/LqTljN6Wg2)（1,282,616 字节、1,690 三角形，高约 2.49 米、无盆），两件均为 CC0，未导入。旧蕨丛和庭灯沿用仓库的模型与规则，不另声明既有文件的授权。

## Windows 实机：落地、近看与复制

同一午前机位先拍空地，再从 **G → 图纸** 真确认施工。首笔用新档自带的 100 金币，建完还剩 10 金币。

![花角建造前的留空侧径](screenshots/yard-porch-01-before.jpg)
![同一机位的花槽、蕨和转角石径](screenshots/yard-porch-02-after.jpg)

从真实芽芽漫步视角走到转角，能看见花槽的厚木缘、叶片和花。旧围栏、塘边和作物不做移动。

![实际第一人称眼高下的矮木花槽](screenshots/yard-porch-03-near.jpg)

用已有框选存图保存三件摆设和六格路，在另一处找空地后按 **R**。预览不扣款，确认后仍按 90 金币结算。此复制截图来自独立验收档；第二笔测试预算仅为验证复建。

![框选保存后旋转 90 度的真实施工预览](screenshots/yard-porch-04-rotating.jpg)
![确认后保留转向的第二个花角](screenshots/yard-porch-05-copy.jpg)

模型内嵌贴图由 Godot 导入器提取为同目录的 porch_flower_trough_cc0_wood.png、porch_flower_trough_cc0_painted.png，便于下次导入解析；同属上述 CC0 来源。

回归用例： [yard_porch_court.gd](../tests/yard_porch_court.gd)。用新建空存档目录、`--test` 和 `--save-dir`；仅给真实渲染传 `--yard-porch-photos` 时才输出图片。

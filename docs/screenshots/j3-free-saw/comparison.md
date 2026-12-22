# J3 · 同一块原石的三次几何切割

所有工作台画面都来自独立测试存档的实机键鼠路线，从农场步行到工坊，买下一枚溪露石。除特别标明的网格诊断近景，图中没有测试相机代替玩家交互。

## 同一角度看原有工位

J2 和 J3 的原有工位维持原路线。下列两组 1280×800 对照采用相同晴天、游戏时刻 670、绝对机位和 FOV。J2 没有 J3 新切割台，不制作虚构的前状态。

| 旧工作流步骤 | J2 | J3 |
| --- | --- | --- |
| 对线 | ![旧对线 J2](common-before-02-guide.webp) | ![旧对线 J3](common-after-02-guide.webp) |
| 验矿灯下近看 | ![旧近看 J2](common-before-05-inspect.webp) | ![旧近看 J3](common-after-05-inspect.webp) |

## 第一人称连续操作

1. [在原有看料台选料](01-old-angle-selection.webp) → [入自由切割台](02-free-saw-entered.webp)。
2. [调第一刀的位置和角度](03-cut1-set-dials.webp) → [中途松手，存盘进度](04-cut1-released.webp) → [重建整个农场后读回同一进度](05-cut1-resumed.webp)。后两帧的工位机位和 FOV 完全相同。
3. [第一刀露出真实切面](06-cut1-real-section.webp) → [对第一个子件改变角度和偏移再切](07-cut2-angular-section.webp)。
4. [用物理按钮换到第一刀的另一子件](08-selected-other-child.webp) → [调倾角完成第三刀，得到四个独立子件](09-cut3-continued.webp)。
5. [Q 侧看](10-inspect-left.webp) · [R 侧看](11-inspect-right.webp)。改变的是视角，工件、账面和进度没有改变。
6. [真实切完网格的光照诊断近景](12-diagnostic-same-mesh.webp)：相同 Mesh 资源，另一个只用于验收的相机与灯光。不是游戏自带的额外镜头。

本轮的平面位置与旋转实实在在改变了子件网格，在两侧生成切口；三刀保留了之前的切面和 1 mm 锯缝损耗。当前每块最多六刀；交互提供 15° 旋转、15° 倾角（至 ±30°）和 10 mm 偏移。打磨、抛光、出售与定价不在本轮内。

## 900×600 小窗口

[Vulkan 原生工作台](compact-02-free-saw-entered.webp) · [第三刀后、四个子件](compact-09-cut3-continued.webp)。实际九枚按钮文字有可见像素，不只通过射线几何检查。

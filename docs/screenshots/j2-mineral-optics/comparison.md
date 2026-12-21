# J2 · 六种参照矿样的同机位灯光验收

[第一人称抵达观察台、瞄准左侧换样按钮](first-person-workshop.webp) · [实际按 E 点亮右侧背光、相机不接管](first-person-backlit.webp)

下列原图来自游戏内观察台；近看由验收相机拍摄，不是新增的玩家镜头功能。始终相同位置、36° FOV、晴天和农场时刻，只切换真实、限域的背光灯。六种矿样均为**不扣金币、不改变存档的工坊参照**，不是可购买的石料。

| 矿样 | 关灯 | 开灯 |
| --- | --- | --- |
| 翡翠 | ![翡翠 关灯](01-jade-off.webp) | ![翡翠 开灯](01-jade-on.webp) |
| 紫水晶 | ![紫水晶 关灯](02-amethyst-off.webp) | ![紫水晶 开灯](02-amethyst-on.webp) |
| 玛瑙 | ![玛瑙 关灯](03-agate-off.webp) | ![玛瑙 开灯](03-agate-on.webp) |
| 石英 | ![石英 关灯](04-quartz-off.webp) | ![石英 开灯](04-quartz-on.webp) |
| 蜜蜡 | ![蜜蜡 关灯](05-amber-off.webp) | ![蜜蜡 开灯](05-amber-on.webp) |
| 绿松石 | ![绿松石 关灯](06-turquoise-off.webp) | ![绿松石 开灯](06-turquoise-on.webp) |

## 诊断夹具（不是游戏内新增操作）

- 同一真实后灯、同一平面位置，物理厚度 12 毫米和 60 毫米：[翡翠 12 毫米](lab-jade-12mm-on.webp) / [60 毫米](lab-jade-60mm-on.webp)，[蜜蜡 12 毫米](lab-amber-12mm-on.webp) / [60 毫米](lab-amber-60mm-on.webp)。后光拾取随厚度下降；绿松石的诊断薄厚两组均不产生透光。
- [透明石英窗口](lab-quartz-clear.webp) / [同网格不透明回退](lab-quartz-matte.webp)。两张图里的独立内标记没有被移动或隐藏；只切换透明材质。它验证透明层/包体分离，不代表真实折射或体积光传输。

## 兼容渲染器

Godot OpenGL Compatibility，900×600：[第一人称触达两枚按钮](gl-compact-first-person.webp) · [石英近景](gl-compact-quartz.webp)。


## 原有切割工位：J1 / J2 共用流程前后对照

新增观察台在原有加工案台以外，不存在 J1 的同一台观察台，不制作虚构的“改前”照片。下列是**保留的加工案台**：同路线买料、镜头位姿和 FOV 精确一致，晴天，游戏时刻 670。

| 原有步骤 | J1 | J2 |
| --- | --- | --- |
| 对线 | ![J1 对线](common-before-02-guide.webp) | ![J2 对线](common-after-02-guide.webp) |
| 原有鉴定近看 | ![J1 近看](common-before-05-inspect.webp) | ![J2 近看](common-after-05-inspect.webp) |

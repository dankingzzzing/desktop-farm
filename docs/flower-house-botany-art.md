# 花房 · 三种花的四个姿态

花盆、花房等级、种子、成熟时间、币价、每批收益和存档格式沿用原规则。空盆什么也不画，后三个姿态由花房现有的「生长期前半／后半／可收花」驱动。摆设花车和喷泉仍是独立装饰，不会被误认成待收成熟花。

| 花种 | 展叶 | 花苞 | 开花 |
| --- | --- | --- | --- |
| 雏菊 | 矮而摊开的匙形叶座 | 短花梗，紧实圆苞 | 有黄色花盘，11 枚浅色花瓣贴近平展 |
| 虞美人 | 高细梗和交错的裂叶 | 花梗弯下，花苞垂挂 | 四枚有折线的杯形花瓣，深色花心 |
| 鸢尾 | 基部剑叶组成一把扇子 | 从叶扇抽出的尖长包苞 | 三片竖立花瓣、三片下垂花瓣和细金纹 |

公开素材先核对了 Grab3D 的 [Daisy Patch（CC0）](https://grab3d.com/models/nature/daisy-patch/) 和 [Poppy Cluster（CC0）](https://grab3d.com/models/nature/poppy/)，实际读取官方 GLB 的网格确认它们是草地整簇（2,220,912／1,204,128 字节；11,778／13,820 面），混合花态并自带底面，不直接放入逐盆换态的花房。Mint 的 [Purple Iris Flower（CC0）](https://mint.gg/free-3d-models/purple-iris-flower) 是写实成熟单株，可作轮廓参考但没有早期阶段。三种都没有作为外部模型入库。

采用 [NC State Extension 雏菊](https://plants.ces.ncsu.edu/plants/bellis-perennis/)、[虞美人](https://plants.ces.ncsu.edu/plants/papaver-rhoeas/) 和 [鸢尾](https://plants.ces.ncsu.edu/plants/iris/) 的公开形态资料做原创简化，参考 [Garden Galaxy](https://store.steampowered.com/app/1970460/Garden_Galaxy/) 用可辨别的小比例轮廓营造庭院氛围，而不借用它的游戏资产。

可用隔离存档运行 `tests/flower_house_botany_review.gd`。该用例打开原有 G 工坊，从真实花房按钮播种、开花和收花，并检查四种状态每一步的可见网格与账目。只有传入 `--flower-house-photos` 且使用真实渲染时，才将 12 个同镜头截图写入隔离目录。 加上 `--flower-house-closeup` 则用室内走道相机。

## 同机位实拍

前三张图在 Windows RTX 4060 的游戏场景中，等距离对照同一花房和实物盆架。摄影机从真门口移入走道，玻璃、花架和灯光没有移除，也没有另做模型。最后一张保留从花房外侧看成熟鸢尾的样子。

![雏菊：空盆、匙形叶座、圆苞和平展花瓣](screenshots/flower-house-botany-daisy.jpg)

![虞美人：空盆、裂叶、垂苞和杯形花瓣](screenshots/flower-house-botany-poppy.jpg)

![鸢尾：空盆、剑叶、包苞和上下错层的花瓣](screenshots/flower-house-botany-iris.jpg)

![真实花房外侧的成熟鸢尾](screenshots/flower-house-botany-exterior.jpg)

成熟状态整排八盆共用一个渲染表面，雏菊 3,808、虞美人 4,256、鸢尾 3,072 个三角面。隔离存档验收：四态与真实播种、收花 49/49，Windows Vulkan 加 12 个截图步骤 61/61，原花房经济和保存测试 43/43。

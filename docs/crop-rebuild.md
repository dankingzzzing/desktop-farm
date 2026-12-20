# 14 种作物 · 四阶段建模重修

本轮改的是植物的轮廓和连接方式，不重新摆田。普通作物尽量让枝、叶、花和果能跟着根部一路看懂；幻想作物在同一套田地里保持不同的株高、叶形和结果方式。概率、种植方式、巨果规则、收成和存档没有改动。

## 使用资源的原则

1. 先核对下载权、改编权和是否适合真实入田。下载查看了 [Quaternius Ultimate Crops Pack](https://quaternius.com/packs/ultimatecrops.html) 的作者发布文件，官方标注 CC0。它有可用的阶段参照，但成熟南瓜宽约 1.29 米，与本作三冠布置冲突；番茄只有红绿两类材质且无适配本作的支架和果序；成熟小麦只用一个黄材质，不能保留青穗、旗叶与着色契约。没有把下载包整套搬进游戏。
2. 再参考器官的真实形态和生长照片。普通作物以农业推广资料为形态参照；[《Sun Haven》](https://store.steampowered.com/app/1432860/Sun_Haven/)和[《Moonstone Island》](https://store.steampowered.com/app/1658150/Moonstone_Island/)只作为幻想种植的设计对照，不使用其模型、截图或贴图做项目资产。
3. 没有合适的完整阶段资源，才在项目尺度内重建。胡萝卜成熟根与卷心菜成熟内芯复用项目已存在的 GLB 子网格，并重修周围造型。两份旧文件历史作者/许可未独立确认，本轮既没有改变原文件，也不把它们写成 Quaternius 或 CC0。

## 同机位实机图

[![14 种成熟作物总览](screenshots/crop-rebuild-crop-index.jpg)](screenshots/crop-rebuild-crop-index.jpg)

每种作物的四格以相同镜头拍摄 **12% → 38% → 63% → 100%**，分别展示破土、营养生长或开花、幼果或闭苞、成熟。这是取景用的生长采样，不是新的游戏概率或成熟时间。

| 俯看田垄 | 走到田边 |
| --- | --- |
| [![作物重修后的田区](screenshots/crop-rebuild-01-rows-overview.jpg)](screenshots/crop-rebuild-01-rows-overview.jpg) | [![田垄近景](screenshots/crop-rebuild-02-rows-edge.jpg)](screenshots/crop-rebuild-02-rows-edge.jpg) |

| 作物实机四格 | 这次建模改了什么 | 仅供形态参考 |
| --- | --- | --- |
| [胡萝卜](screenshots/crop-rebuild-crop-carrot.jpg) | 两枚细子叶，接细羽状叶冠；成熟沿用原肩位，只露一小段根肩。 | [明尼苏达大学：细子叶到羽状叶](https://extension.umn.edu/garden-and-home/yard-and-garden/gardening-in-minnesota/growing-carrots-and-parsnips) |
| [南瓜](screenshots/crop-rebuild-crop-pumpkin.jpg) | 贴土走茎先开花，青果长在蔓上；成熟果沿真正凸起的果棱、藤梗和卷须识别。 | [NC State：南瓜属的匍匐茎、花和果](https://plants.ces.ncsu.edu/plants/cucurbita-pepo/) |
| [小麦](screenshots/crop-rebuild-crop-wheat.jpg) | 叶鞘上拔，先见青穗，再分出成列籽粒和细芒。 | [K-State：小麦生长阶段图](https://bookstore.ksre.ksu.edu/pubs/wheat-growth-and-development-poster-20x30_MF3300.pdf#page=1) |
| [玉米](screenshots/crop-rebuild-crop-corn.jpg) | 叶鞘和贴地支根支起高秆，青苞吐丝；成熟从半掀的苞里看到玉米粒。 | [明尼苏达大学：玉米从出土到结穗](https://extension.umn.edu/agriculture/crop-production/corn/growth-and-development) |
| [番茄](screenshots/crop-rebuild-crop-tomato.jpg) | 支架和绑绳看得见；黄星花、小青果、下垂红果簇各自贴在枝梗上。 | [NC State：番茄的羽状叶、花、果](https://plants.ces.ncsu.edu/plants/solanum-lycopersicum/) |
| [卷心菜](screenshots/crop-rebuild-crop-cabbage.jpg) | 外叶摊成莲座，再向内包合成叶球；成熟芯沿用本项目已有网格，外层重新建叶面。 | [明尼苏达大学：卷心菜的生长与叶球](https://extension.umn.edu/garden-and-home/yard-and-garden/gardening-in-minnesota/growing-cabbage) |
| [草莓](screenshots/crop-rebuild-crop-strawberry.jpg) | 矮冠伸出带锯齿的三小叶，白花长成带果萼和籽点的浆果。 | [明尼苏达大学：草莓冠、匍匐茎和果](https://extension.umn.edu/agriculture/specialty-crops/commercial-fruit-production/strawberry-farming/how-strawberry-plants-grow) |
| [奶茶树](screenshots/crop-rebuild-crop-milk_tea_tree.jpg) | 树冠收窄向上分层，枝下小杯芽变成有杯沿、有内壁的幻想果。 | 茶叶的窄叶轮廓；杯形属于本作幻想设定。 |
| [面包树](screenshots/crop-rebuild-crop-bread_tree.jpg) | 压低主干、四侧分枝，宽裂叶下挂长椭圆果，成熟才出现烘裂纹。 | [NC State：面包果的宽裂叶和果](https://plants.ces.ncsu.edu/plants/artocarpus-altilis/)；烘裂纹为幻想设定。 |
| [星灯莓](screenshots/crop-rebuild-crop-starberry.jpg) | 低冠下长出独立弯梗，灯苞打开后能看到果实的五芒截面。 | 垂灯形先作参照，五芒几何是本作原创。 |
| [月牙南瓜](screenshots/crop-rebuild-crop-moonpumpkin.jpg) | 新月果形由连续曲面构成，成熟内弧留下负空间，不再靠几团浅紫球堆出形状。 | 以普通南瓜走蔓姿态为参照，月牙形原创。 |
| [炽焰椒](screenshots/crop-rebuild-crop-ember_pepper.jpg) | 先分枝开白星花，绿色尖果拉长后形成略带弯钩的暖色椒。 | [NC State：辣椒的花与果](https://plants.ces.ncsu.edu/plants/capsicum-annuum-longum-group/)；火焰寓意为幻想设定。 |
| [露滴薄荷](screenshots/crop-rebuild-crop-dew_mint.jpg) | 四棱茎长对生锯齿杯叶，凝露落在叶杯里，不是随机散在地上。 | [NC State：薄荷的对生叶和四棱茎](https://plants.ces.ncsu.edu/plants/mentha-spicata/)；露滴形原创。 |
| [风铃花](screenshots/crop-rebuild-crop-wind_bell.jpg) | 细枝弯曲托住闭苞，成熟三朵铃向下开；钟口有内外壁，铃舌藏在口内。 | [Burke Herbarium：圆叶风铃草](https://www.burkeherbarium.org/imagecollection/taxon.php?Taxon=Campanula+rotundifolia)；铃舌造型原创。 |

[上一版同一片田的 14 种成熟总览](screenshots/field-art-crop-index.jpg) · [原异色概率、施肥和育成说明](farm-grow-cycle.md)

## 同机位前后对照

[![六种作物的实机改前改后](screenshots/crop-rebuild-03-before-after.jpg)](screenshots/crop-rebuild-03-before-after.jpg)

## 验收

- Windows RTX 4060 的生产场景 **231/231**，无窗口 **215/215**。证据有 14 张四阶段条图、2 张田景、1 张成熟索引及 1 张改前/改后对照。索引和前后对照由实际画面排版，不是概念图。
- 通用几何 **512/512**；阶段、铃口和早期巨果隔离 **449/449**。每种作物的正常体型通过分阶段预算检查：远景最多 3,000 三角面，近景最多 11,000。是网格预算检查，不是整机帧率测试。
- 田垄真网格、卷心菜贴土与近远景摆放 **176/176**；原育成、巨果、旧存档边界 **690/690**；从游戏面板到收粪、施肥、除虫以及自动巡护的旧操作 **56/56**。不同测试可能覆盖同一处逻辑。

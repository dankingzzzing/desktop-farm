# 石臼里看得见手艺

厨房 → 自由下锅 → 创意练习，选择**研磨石臼**。选择星灯莓和月牙南瓜，点 **开始练习 · 不扣库存**，再按 **A** 下料，再按 **空格** 捣压。不需要额外技能，也不需要为练习买材料。完成后按回车进入摆盘，将两份食材分别拖进浅碗，再确认品评。

| 下料：0 下 | 粗碎：3 下 |
| --- | --- |
| ![石臼内的整颗星灯莓与月牙南瓜](screenshots/k22-mortar/mortar-01-whole.jpg) | ![按下石杵三次后，两份果肉都保有不规则颗粒](screenshots/k22-mortar/mortar-02-coarse.jpg) |
| **捣细：6 下** | **实际摆盘** |
| ![有籽的莓酱与带脊的南瓜泥](screenshots/k22-mortar/mortar-03-ground.jpg) | ![玩家分别摆放莓酱、瓜泥与香叶后的品评镜头](screenshots/k22-mortar/mortar-04-served.jpg) |

- 草莓、星灯莓变成带籽果酱；番茄变成更薄更宽、留有果皮的碎番茄；胡萝卜、南瓜、月牙南瓜变成三道不等宽的泥脊。**根据入臼时间逐份计数**：前一份已经磨细，后一份刚投入仍是整料。蜂蜜等没有这种研磨外形的材料不会凭空变出一勺酱。
- 第三下出现粗粒，第五下出现细泥；第六下仍计入原有的完整烹调评价。碎粒和酱泥直接传入摆盘，保留原有每份拖放、旋转、落点与评分。只改石臼操作机位，调味罐、石杵和备料板仍可正常点选。
- 沿用项目已导入的 [Pixor CC0 石臼与石杵](https://pixor.art/library/)。新食物轮廓用本项目自己的单批次顶点着色网格，换阶段才重建；不抽取第三方游戏素材。对照 [Chef Life 官方玩法介绍](https://store.steampowered.com/app/1122340/Chef_Life_A_Restaurant_Simulator/) 与 [Cyanide 项目经理及主设计师的制作复盘](https://www.gamedeveloper.com/design/deep-dive-balancing-the-authentic-culinary-experience-with-chef-life-a-restaurant-simulator)：保留一道可感知的手上工序，让成品反映玩家的选择，而非另加进度条。

验收脚本：tests/k22_mortar_art.gd。上述四帧来自同一次真实厨房练习，前三帧同机位，不是生成图；用独立存档，不读写玩家进度。

最终俯看机位：Godot 4.7.2 无头 **51/51**、RTX 4060 Vulkan **55/55**（多四项截图）；原十种烹法 **212/212**、既有火候与摆盘 **35/35**。

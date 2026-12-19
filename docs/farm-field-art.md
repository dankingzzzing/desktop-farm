# 田垄构图与堆肥箱复验

这轮先处理两个看得见的问题：同一排作物不该像复制粘贴，堆肥也不该浮在木箱半空。看远处，田垄与走道仍然清楚；走近，靠枝叶、果穗和株形认出作物。

## 两个新参照

- [《Dinkum》官方田园实机图](https://clan.fastly.steamstatic.com/images/35352186/06bdf2f5ae5ab9be2bd99e993972e33fa3044346.png)用高矮不同的作物分畦，裸土和通行空间仍可辨。[开发者的种植介绍](https://steamcommunity.com/games/1062520/announcements/detail/3316350753625878815)也把小田手浇和大田喷头分开。这里借的是“先看清田，再看见植株的变化”。
- [《Farm Together 2》开发日志](https://www.milkstonestudios.com/2024/08/farm-together-2-early-access-update-37/)把耕地与喷头视为不同层，自动设备也按间距铺设设施。这里借的是设备、通道和作物各自可辨，不复制三格一喷头、加速或自动化规则。

以上只作设计参考。Steam 游戏的模型、材质、声音和代码没有导入本项目。

## 看田、看箱、看实际工作

- 本轮的田垄调整只改变植株外观。原有田畦格、点击、灌溉和小蜜蜂的目标不动；不会因为在画面里多一株或少一株而改变收成。
- 异色与巨果继续独立判定；施肥只在新一茬外观定型前提高异色概率。一次巡护照常和浇水、收获、补种共用调度，不会自动施肥。[上一轮的 14 种概率与操作流程](farm-grow-cycle.md)。

### 一眼看懂田里的活

| 俯视：同一田区的垄、路与管线 | 低机位：番茄和玉米双行、小麦成带 |
| --- | --- |
| [![真实田区的俯视图](screenshots/field-art-01-rows-overview.jpg)](screenshots/field-art-01-rows-overview.jpg) | [![站在田边看到的植株和通道](screenshots/field-art-02-rows-edge.jpg)](screenshots/field-art-02-rows-edge.jpg) |

### 堆肥箱的三种真实状态

复用已核对授权的 [CC0 条板木箱](../assets/farm_compost/CREDITS.md)。把突出前侧的底脚收进箱底，让箱盖落在口沿；打开时能看到后铰链，熟土接到箱底而不是悬在板缝间。三张图来自同一个箱子和同一个取景方向。

| 空箱 | 发酵中 | 成熟待收 |
| --- | --- | --- |
| [![空箱打开](screenshots/field-art-03-bin-empty.jpg)](screenshots/field-art-03-bin-empty.jpg) | [![实际投料后合盖](screenshots/field-art-04-bin-working.jpg)](screenshots/field-art-04-bin-working.jpg) | [![成熟后看见箱内熟土](screenshots/field-art-05-bin-ready.jpg)](screenshots/field-art-05-bin-ready.jpg) |

[从上方看真实铰链与熟土](screenshots/field-art-06-bin-top.jpg)。收粪、投料、收肥仍在 **播种 → 田区管理 → 有机堆肥**；箱体不额外产生物资。

### 工位 II：哪一畦需要照顾，实际做了什么

打开 **田区管理 → 自动照料 → 自动巡护**。待办写明田畦编号和草、虫类型；作业完成后，回执只列真正清掉的对象。单次仍然只照顾一个田畦。

| 巡护前 | 实际回执 |
| --- | --- |
| [![待办提示哪些田畦有草或有虫](screenshots/field-art-07-care-queue.jpg)](screenshots/field-art-07-care-queue.jpg) | [![巡护回执写出畦号及除草除虫结果](screenshots/field-art-08-care-receipt.jpg)](screenshots/field-art-08-care-receipt.jpg) |

### 14 种作物的实机图册

[![14 种成熟作物速览，由实机片段合成](screenshots/field-art-crop-index.jpg)](screenshots/field-art-crop-index.jpg)

每条实机图把同一地块、同一镜头的 **38% / 63% / 100%** 生长画面并排。10 种程序化作物新增了生长期形态；玉米和番茄保留原分期，胡萝卜和卷心菜保留原授权模型。

| 作物图册 | 看哪里 |
| --- | --- |
| [胡萝卜三阶段](screenshots/field-art-crop-carrot.jpg) | 保留原授权模型；胡萝卜顶叶整行对齐，成熟根肩仍埋在土里。 |
| [南瓜三阶段](screenshots/field-art-crop-pumpkin.jpg) | 主蔓配两侧小蔓，先花、后青果、再长出成熟棱纹；巨果保留主蔓位置。 |
| [小麦三阶段](screenshots/field-art-crop-wheat.jpg) | 三道双列麦带，叶苗、闭合青穗、金色麦芒逐步长成。 |
| [玉米三阶段](screenshots/field-art-crop-corn.jpg) | 高秆双行留出中沟，保留原分期。 |
| [番茄三阶段](screenshots/field-art-crop-tomato.jpg) | 支杆双行，留出果簇之间的空隙；保留黄花、青果、红果的分期。 |
| [卷心菜三阶段](screenshots/field-art-crop-cabbage.jpg) | 原授权叶球沿三垄错开排，叶座贴土，不复制整齐九宫格。 |
| [草莓三阶段](screenshots/field-art-crop-strawberry.jpg) | 低矮匍匐，白花转为青果、再转成熟莓。 |
| [奶茶树三阶段](screenshots/field-art-crop-milk_tea_tree.jpg) | 单株树冠，先见小花、再见杯芽，最后长出成熟果。 |
| [面包树三阶段](screenshots/field-art-crop-bread_tree.jpg) | 单株分枝独立成形，花、小果坯、成熟圆果可区分。 |
| [星灯莓三阶段](screenshots/field-art-crop-starberry.jpg) | 四冠布局留空，花、未开的灯芽、成熟灯果各有轮廓。 |
| [月牙南瓜三阶段](screenshots/field-art-crop-moonpumpkin.jpg) | 先见花、再见幼弧，成熟后能辨月牙；巨果保留主蔓位置。 |
| [炽焰椒三阶段](screenshots/field-art-crop-ember_pepper.jpg) | 高秆双列，花转细幼椒，再长成成熟椒体。 |
| [露滴薄荷三阶段](screenshots/field-art-crop-dew_mint.jpg) | 矮叶错列，先有叶丛，再结小凝露，最后长成完整露滴。 |
| [风铃花三阶段](screenshots/field-art-crop-wind_bell.jpg) | 短花带错列，枝条、闭蕾和真正有开口的铃形花依次出现。 |

## 验收

- Windows RTX 4060 通过正式场景复拍，完整流程 **90/90**；无窗口复验 **68/68**。拍摄相机使用玩家相机的显示层，排除仅供水面反射的替身。画面使用隔离测试档。最终箱体三态另用更宽的同机位复拍，方便完整看到盖板和箱脚。
- 田垄、叶片占宽、近远景和卷心菜贴土专项 **176/176**；生长阶段与远近模型 **445/445**。
- 育成规则覆盖 14 种作物、播种路线、施肥、旧档与工蜂播种，**690/690**；巡护事务和回执 **25/25**；实际入口的收粪、发酵、施肥、手动除虫与巡护 **56/56**。不同测试可能覆盖同一功能。

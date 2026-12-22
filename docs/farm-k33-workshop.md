# 原石切割工坊：现场与切面核对

## 在哪里玩

F7 进入实地。从皮卡旁边的路向南走出农场，向右（西南）找青绿色瓦顶下的开放工作台。新农场与本轮的已建设测试农场中，工坊中心是 **(-4,19)**，进门一侧的站点是 **(-4,17.52)**。面朝台面按 **E**。第一人称同样需要看向实体台面，不是隔墙按键。Esc 或 E 离开并恢复先前的视角。

若旧档在这里放了房子、自铺道路或装饰，先保留玩家的布置，再逐个检查备用候选。**怎么玩 → 原石切割工坊** 写的是当前档所选地点。所有位置都被占用时不出现工坊，不会挪家、拆路或扣金币；手册会说明空地问题。

| 旧版：南门草地 | 本版：同一机位、时段与天气 |
|---|---|
| ![K32 南门外未开发的原始草坡](screenshots/k33-farm-buildings/01-baseline-south-meadow.webp) | ![K33 新建瓦顶工坊：左边切石，右边是有放大镜的鉴定台](screenshots/k33-farm-buildings/02-workshop-facade.webp) |

## 一块原石的去向

![溪露石上台：手记可选择切法，模型上出现切线](screenshots/k33-farm-buildings/03-workshop-rough.webp)
![横切过的溪露石在独立的鉴定垫上露出环状水眼](screenshots/k33-farm-buildings/04-workshop-cut.webp)
![鉴定完成，标本转入后部藏架；不重复扣费](screenshots/k33-farm-buildings/05-workshop-appraised.webp)

左侧为青釉机座、带弧形罩的磨轮和原料架；右侧为绒面、可读的黄铜环镜片、样本搁板。屋顶是分层排布的小青瓦，木作柜台立于石基上，两端配浅花盆。轮盘只在真正保存了从原石到成品的转换后短暂转动，不会用预演冒充完成；检查旧档或打开手记不会自动切石。

每种料有顺切和横切，**选择预览不等于购买或确认**。切面上的纹理随实际标本改变，不只替换面板图标或材质颜色。下图均来自隔离新存档里实际花农场金币、选切法并切开的原石。标本只供收藏，不兑换金币。

| 溪露石 | 杏砂石 | 暮紫岩 |
|---|---|---|
| [顺切：长纹](screenshots/k33-farm-buildings/specimen-dew-along.webp) · [横切：水眼](screenshots/k33-farm-buildings/04-workshop-cut.webp) | [顺切：层纹](screenshots/k33-farm-buildings/specimen-apricot-along.webp) · [横切：星点](screenshots/k33-farm-buildings/specimen-apricot-across.webp) | [顺切：羽纹](screenshots/k33-farm-buildings/specimen-violet-along.webp) · [横切：双瓣](screenshots/k33-farm-buildings/specimen-violet-across.webp) |

## 参照与实测

- [Gemporium（开发者 Steam 页）](https://store.steampowered.com/app/2836100/)：把原料、加工、店内陈列组织成相邻但不同的环节。本版本取其空间分工，不仿造店面，也没有复制任何贴图。
- [LAPIDARY: Jewel Craft Simulator（开发者 Steam 页）](https://store.steampowered.com/app/2539820/)：参考安静工位上观察原石、切面有所不同的手作目标；没有搬运游戏模型或配方。
- [CoffeeBotGames 的 Low Poly Gems（作者 / CC0）](https://coffebotgames.itch.io/low-poly-gems)：已核对作者页面、免费领取入口和包名。原包提供 25 cm 宽的粗石与低面数琢型，适合一般拾取物展示；单色无纹理的通用成品不能直接表达本玩法六种具体包体纹理，也不带与台垫齐平的斜切面。**本轮未导入此包**。工坊、标本和切面纹理由本项目原创建模，无新外部资产依赖。
- 同机位旧版基准：在 K32 工作树运行 [baseline](../tests/lapidary_k32_baseline.gd)，1/1。新版 RTX 实机：运行 [workshop review](../tests/lapidary_workshop_review.gd)，终版 33/33，包含六个切向产物、柜台与镜片节点、选址防占、E 进入/退出、镜头还原和标本位置。此份专项验收不代替所有界面的全量回归。

# K35 · 原石工坊：看料、标线、手动推刀、鉴定

基线为 K34（c253c5d）。只重整观察、亲手操作和结果呈现，不改原石价格、六种标本规则、经济与存档。

## 参考与取舍

| 环节 | 现实/游戏参照 | 游戏里的实现 |
| --- | --- | --- |
| 选料 | [GIA 的公盘现场记录](https://www.gia.edu/gia-news-research/witnessing-the-56th-myanma-gems-emporium)展示对皮壳、局部露点与光下表现的观察；[GIA 玉石原料研究](https://www.gia.edu/doc/Burmese-Jade-The-Inscrutable-Gem.pdf#page=17)说明局部只给线索，不代表内部 | 对照三种原石各自表层纹路，预看不用买，原料标价清楚，不提前显示切开后的评级 |
| 定线和切料 | [《LAPIDARY》开发者页](https://store.steampowered.com/app/2539820/LAPIDARY_Jewel_Craft_Simulator/) 的切割目标可见；[大都会博物馆](https://www.metmuseum.org/essays/chinese-hardstone-carvings)区分粗成形、精修和抛光 | 先选顺切或横切，按住推刀推进实体刀座；未到底松手收刀。切开后仍能看到石皮与新剖面，不把它当抛光成品 |
| 观察和鉴定 | [《Gemporium》开发者页](https://store.steampowered.com/app/2836100/Gemporium_A_Cute_Mining_Sim/)将原料、加工、陈列分开；[GIA 的玉石品质因素](https://www.gia.edu/jade-quality-factor)区分颜色、透明度和质地 | 可近看同一块实际三维剖面，鉴定后才明确标本名和游戏内评级，随后收进陈列架 |

场景和程序造型是游戏化表达，不是现实操作规程、真伪认证或估价。本轮未引入第三方资产，也没有随机改石、转卖奖励或倒计时。

## 怎么玩

F7 进入实地，从南门出农场，右转找青瓦工作台，面朝台面按 E。旧档若挪了设施，使用「怎么玩 → 原石切割工坊」查实际地点。预看并选原石，确定购买后选顺切或横切。**按住推刀**，也可聚焦推刀后长按键盘右方向键、空格或 Enter；未切完松手会退回。切开后可以从鉴定垫近看剖面；鉴定免费，结果入标本册。

## 实机验收

![从一块原石到一枚标本，六帧真实游戏画面](screenshots/k35-lapidary/01-workshop-sequence.webp)

[900×600 同原石、同机位手记对照](screenshots/k35-lapidary/02-compact-before-after.webp) · [紫石切面近看](screenshots/k35-lapidary/03b-inspection-violet-across.webp) · [签证后陈列架](screenshots/k35-lapidary/04a-shelf-close-read.webp)

- 两种窗口从出生点实走 12.21 米，实际鼠标或键盘操作，各 57/57；切台 96 个投影边角未被界面挡住。900×600 正文实测约 8→15.5 像素。
- 最终切割专项 63/63、六种剖面近看及陈列 84/84、界面 82/82、事务边界 130/130、旧事务 100/100、旧农舍与工坊通路 48/48。
- 32 个 Godot 测试/导入进程全部清理，30 个自行结束，两次早期编译失败的隔离测试确认身份后关闭；未切换前台，未触碰正式存档。

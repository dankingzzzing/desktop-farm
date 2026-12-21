# K36 · 原石选料、矿物切面与工坊采光

基线 K35（9122fd6）。本轮在同一间农场工坊上迭代，保留固定金币价格、现有六种标本、亲手推刀、原有鉴定与存档规则。

| 轮次 | 参考 | 从实机看到的问题 | 改动与验收原则 |
| --- | --- | --- | --- |
| 矿物 | [《地渊珠宝匠》](https://store.steampowered.com/app/3797790/Abyssal_Lapidary/) 的选料、加工与同一石头的过程；[GIA 翡翠品质](https://www.gia.edu/jade-quality-factor)、[紫水晶品质](https://www.gia.edu/amethyst-quality-factor) | 旧石像光滑塑料片，横切像印花，首版新纹又出现方格与重复亮晶 | 石皮、矿带、矿肉连贯，保留不规则分区。不把轮廓做成钻石；六种都在渲染器里看，照度与材质分别对照 |
| 选料流程 | [《地渊珠宝匠》](https://store.steampowered.com/app/3797790/Abyssal_Lapidary/) | 价格要点开才看全，证书后多一页，初版近景挡住样本 | 同屏比较三种价签，切前只给线索，取消冗余翻页，镜头实测无遮挡；购买仍单独确认 |
| 建筑 | [《宝石工坊》](https://store.steampowered.com/app/2836100/Gemporium_A_Cute_Mining_Sim/) | 一整片平屋顶从远处看不出哪一侧做鉴定 | 瓦面、采光窗和工作台对应，保留现有位置与入口；实际跑同机位，而非概念图 |
| 局部照明 | [GIA 宝石观察/微距照明](https://www.gia.edu/gems-gemology/summer-2015-digital-photomicrography-gemologists) | 放大不意味着更好看，局部材质需要可控光线 | 已切样本近看时才开局部侧灯，专门对照开关；不是探伤、透射鉴定或真实折射率模拟 |

模型参考没有作为资产引入。矿物效果是游戏化材质，不承诺物理精确，也不是估价或真实宝石鉴定。

## 实机验收

![三种母岩，六种切面，同机位前后](screenshots/k36-gem-materials/six-cut-material-comparison.webp)

[选料到证书的六步实拍](screenshots/k36-gem-materials/02-player-workflow.webp) · [工坊立面与台面对照](screenshots/k36-gem-materials/architecture-review.webp) · [侧光开关实拍](screenshots/k36-gem-materials/inspection-raking-light.webp) · [900×600 选料](screenshots/k36-gem-materials/03-compact-selection.webp)

- 独立实机从出生点走 12.21 米到工作台；1280×800 和 900×600 各 57/57，立面/标本 33/33。同一块 8 金币料预看免费、购买只扣一次；提前松手不切，证书可重读，Esc 恢复镜头。
- 六种切面与材质合同 84/84（实机）和 109/109（无窗口）；实体选料 122/122，三种料实际轮廓采样 98.82%–99.98% 可见。近看灯 19/19（实机），窗路几何 30/30，两条真实无遮挡光路，不声称做了实时全局光照。
- 37 次测试启动全部清理：36 次自行退出，1 个早期编译失败后挂起的隔离进程核对身份后终止。无遗留、未切前台、未动正式存档；不把隔离设备音频告警当作已验音。

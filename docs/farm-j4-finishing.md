# 珠宝工坊 J4 · 同件磨抛与鉴定

基线为 J3 `5ac3efea845885cdd295187d23e67293f3ebf3c8`。玩家把真实切下的一个凸形子件带到磨台，粗磨和细磨扣除实际体积，抛光只改相应表面的质量；再按实测体积、质量和加工录入游戏内鉴定。不要把已切片换成另一块宝石。免费矿物观察、旧固定切面、原有锯台和经济继续保留。

## 参照与取舍

- [《地渊珠宝匠》Steam 开发者页](https://store.steampowered.com/app/3797790/Abyssal_Lapidary/)用于对照精细加工前后的材料差异；[《宝石工坊》Steam 开发者页](https://store.steampowered.com/app/2836100/Gemporium/)用于对照治愈式操作与空间组织。不搬用游戏资产，也不推断其底层网格实现。
- [Gearloose 的磨盘阶段资料](https://gearloose.com/pages/product-charts)与 [CabKing 的工序介绍](https://cabking.com/pages/how-to-cab)支持粗砂成形、预抛去痕、最后磨亮的区分。游戏工具不模拟工业参数，也不是实际加工手册。
- 先筛 [Innerscene CC0 台式砂轮](https://www.innerscene.com/tools/library/3d-parts/twin-grind-bench-grinder-5f39891c)与 [Mint CC0 砂轮](https://mint.gg/free-3d-models/bench-grinder?download=glb)。这些是左右双直立轮，7k 与 18,642 三角面，轮罩和构造与本游戏需要的三种横卧盘不适配，未导入。原创台具参考 [Diamond Pacific 横盘](https://diamondpacific.com/store/lapping-machines/8rl-rotary-lap/)与[毡面磨抛装置](https://diamondpacific.com/store/lapping-machines/27-vi-bro-lap/)。
- [Godot ArrayMesh 文档](https://docs.godotengine.org/en/stable/classes/class_arraymesh.html)和 [Spatial Shader 文档](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/spatial_shader.html)：真实轮廓通过几何改变，抛光通过对应真实表面的粗糙度和法线细节改变；同一矿物源坐标不变。

## 怎么玩

第一次先在自由锯台切出一个真实工件并离台。第一人称靠近工坊，瞄准「磨抛鉴定」按 E；用「上件／下件」「上面／下面」选择当前件与实有锯面。点「换盘」准备，按住「按磨」让石面贴盘；松手、移开鼠标或失焦会停。粗磨、细磨、抛光依序完成后，点「掠光」可侧看，点「鉴定」把测量证卡存档。三道处理不扣款，也不奖励金币。

从尚未磨的状态可改选工件。仅定位、没有达到进给刻度时再取消，不锁死旧切割；真正开始加工后，本轮只锁一块工件和切面，其他子件保留但不可另行处理，不能通过旧面板覆盖进度。每步八个持久化刻度，未到下个刻度的短按不算完成。

## 实现与验证

- 粗磨 2.0 mm、细磨 0.5 mm，以单侧求交真实去料；将差额记录为磨耗，不生可卖碎片。抛光保留相同顶点和索引，只在选中面收窄反光及减弱磨痕，矿物取样仍用原石坐标。磨耗完成时更新网格，不逐帧重建磨屑。关键代码是 `lapidary_finish_geometry.gd`、`lapidary_finish_receipt.gd`、`lapidary_finish_session.gd` 与 `lapidary_finish_v1.gdshaderinc`。
- 厚盘、细砂盘、毡盘分别有独立造型；进给接触与掠光灯在同一实物台具。台灯以实际光照层限制到样材，未用自发光冒充抛光。证卡显示成品体积、按游戏设定密度换算的质量和磨耗，不鉴真、不给售价。
- [14 张实机对照与连帧](screenshots/j4-finishing/comparison.md)。Vulkan 1280×800 和 900×600 各 **161/161**，九枚实体钮皆确认有可见文字。J3 在 J4 构建中实机再跑 **137/137**；旧存档边界 **130/130** 与交易 **121/121**。
- 实机实际切出带两切面的同一溪露石子件，换到第 2 面；25% 暂停后重建农场并续磨。体积 **3,663.72 → 3,592.68 → 3,574.94 cm³**，抛光仍为 **3,574.94 cm³**；共磨耗 **88.78 cm³**，证卡 **11.26 kg**（虚构密度换算）。兄弟件没动，余额为购石后的 112。接着再次读档，证卡与磨好的真实网格一致。
- 细磨与抛光同几何、灯位和摄影机位，固定石面 ROI 归一化平均绝对亮度差 **0.05118**；素面反光宽且有细纹，抛后收成更窄平滑高光。特写为同游戏物体原生画面的同位窄视场测试，不是玩家突然能用的镜头；最亮处仍有局部过曝。
- 几何 **522/522**、J3 几何 **926/926**、材质 **144/144**、J3 渲染 **226/226**、台具 **66/66**、写盘与恢复 **37/37**。几何纯 CPU P95 1.931ms。实机固定机位工序前后墙钟 P95 16.686/16.736ms，视口 GPU P95 1.751/1.750ms；按住进给的细磨/抛光墙钟 P95 23.73/23.38ms，最大 37.04/38.66ms，含正常流程与检查点保存，不能据此推论全农场帧率。
- 清理：本轮共 19 次隔离 Godot 启动（含导入、语法检查和早期测试问题），均自然退出，强制结束 0；个别早期只记录启动包装进程和退出码。最后无本轮测试残留，没有切换前台和写入真实存档。

未做：多件同时磨抛、自由调整每档去料量、加工后收藏出售与农场结算、真实物性鉴定；继续由后续轮次负责。

[下一轮已验收：J5 五级建筑与工具](farm-j5-workshop.md)。

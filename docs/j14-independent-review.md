# J14 道路、农田与角色交互独立交付审查

## 范围与工程状态

本轮基于本机 J13 `e4293352743c848c230b66c4bdb70e0f5992ed88`。在原有农场、铺设经济和自动化的基础上整改视觉与第一人称交互，不新建地图，不恢复已退役的会馆/原石工坊。本轮没有修改存档协议、价格、水利供水业务、场地根坐标、车辆宽度、公共道路通行合同或队友的铸剑/厨房/收藏玩法。

整合审查开始时原 3 个已跟踪改动（牛与工蜂的纹理导入、project.godot）与原 286 个未跟踪文件保留，本轮另有 16 个跟踪修改和 14 个新文件；暂存区为空。下列新增审查文档是第 31 个 J14 文件。本次审查只读实际源码并运行隔离测试，不把历史资产或团队的在途更改纳入 J14。

## 对标与建模依据

- [Tiny Glade 官方 Steam](https://store.steampowered.com/app/2198150/Tiny_Glade/) 的程序化建筑细节、路径与轮廓衔接；[Farm Together 2 官方 Steam](https://store.steampowered.com/app/2418520/Farm_Together_2/) 与 [Milkstone 道路及装饰说明](https://www.milkstonestudios.com/2024/04/a-new-you-customization-and-decoration/) 支持分区清楚、操作减少重复的设计方向。对应本轮自然路肩、交汇处可读性、农田升级和固定确认区，不复制商业游戏资产或增加未经测试的功能。
- [Farmer's Dynasty 开发者更新说明](https://store.steampowered.com/news/posts/?appids=678900&enddate=1571157129&feed=steam_community_announcements) 记录农务手部动画与工作特效的优化。对应本作真实操作中独立可读的手势、工具和实际落点，借鉴方向而非照搬模型。
- 既有合法 CC0 资源继续保留，见 [J13 审查](j13-independent-review.md)、[门前铺石来源](farm-courtyard-paver-provenance.md)、[农具来源](../assets/farm_automation/CREDITS.md)。道路组另查 [KernelCAD Stone Slab](https://kernelcad.com/catalog/nature/stone-slab/) 与 [Poly Haven slate driveway](https://polyhaven.com/a/slate_driveway) 的轮廓、材料参考；手作组参考 [Quaternius 环境道具](https://quaternius.com/packs/fantasypropsmegakit)。未导入参考游戏的原资源，也未另行下载竞争游戏贴图、音频或模型。
- 工程审查使用 [Godot Skeleton3D](https://docs.godotengine.org/en/stable/classes/class_skeleton3d.html)、[透明渲染限制](https://docs.godotengine.org/en/stable/tutorials/3d/3d_rendering_limitations.html) 与 [RenderingServer](https://docs.godotengine.org/en/stable/classes/class_renderingserver.html) 理解骨骼替身及渲染成本边界。

## 独立代码审查结论

|模块|实际行为和边界|
|---|---|
|自铺道路|仍由原 G 编辑器报价、整体校验和存档。青石直路降低侧面层叠，浅倒角与破边，原窄路交汇保持专门形体。道路宽度、碰撞、地块ID和建设费不改；雨夜依原天气湿度调整反射，不用自发光伪造灯光。|
|路基与渲染|路基每格原72个三角形位置、颜色及外缘渐隐仍然相同，按顶点alpha分出真正不透明内部和需透明混合的外缘，两个shader共用材质公式。内部分支不写 ALPHA，预期使用正常深度；没有新增道路碰撞或水利状态。|
|田畦及作物|精品取样架改为薄立架及三个陶瓷分样，保持田块原边界；育种架仍保持区别。卷心菜叶片以连续曲面法线改善阴影，实际顶点与原接地点不改变。土壤根据已存在的真实植株锚点绘制小范围根部色泽，每畦至多9个采样；密集48株小麦沿用原垄纹。根部表现不改真实水分、碰撞、成长、滴灌位置或种植收益。|
|播种与窄屏|选项置于可滚动内容，确认与种子账本固定为同面板下方的兄弟节点。依据显示宽度动态列数，北/南排按钮与对应三畦同列。仍使用既有 Farm.plant_batch 事务，草稿不扣种、不覆盖已种植或已有计划，资金/种子不足不能提交。键盘焦点在补满一排后转移至下一排或确认按钮，关闭返回原面板与滚动方式。|
|角色形体|保留原梨形身体、叶冠、手套、挎包及所有根骨/动作目标，重做贴身围裙与布袖轮廓，二骨骼连续伸缩沿原关节姿态。新增眼睛、眉和叶冠的滞后反馈；行走控制器位移算法、碰撞和取物根点不变。Boat/Fishing 视角改用从同源袖管提取的无蒙皮权重 Mesh 替身，避免旧的手臂 child0 假设。|
|第一人称工作|播种、施肥、拔草、捉虫均在原成功业务返回后才播放相应工具；浇水沿用旧真实湿度和原水壶。播种仅观察已有作物时，不伪造新播种和散落粒子。收获可在已发起动作中先看到空篮，但成品仅在实际入库回执后显示真实品种、变种、巨大状态的代表样品。手作工具仅负责绘制与时序，没有库存、存档、物理碰撞和额外收获回调。|
|去重与取消|同步 `with_hand_work(effect,index,Callable)` 保存之前状态，且只在第一人称活动时登记真实目标田号；返回后立即还原，不使用整场景或长时间的屏蔽。仅同动作同田号的旧通用粒子/整畦升起被替代；蜂工、其他田号、第三人称和非玩家生产保留原反馈。离开眼视角和暂停清理近景手作，待接触的收获继续遵守既有距离与结算守卫。不能把篮中一个代表样品理解为逐株真实物理搬运。|

## 本机独立回归（非实现者）

实际 Windows Godot 4.7.2；原工程场景、独立 APPDATA/LOCALAPPDATA，显式 `--test --save-dir=<绝对空目录>`，所有测试无前台窗口。以下断言独立合计，不混入作者此前重复运行的数量。

|脚本|结果|
|---|---:|
|`j14_field_work` 六项农务、真实物资、准星、取消、视角切换|62/62|
|`j14_character_motion` 身体、手套、骨骼、真实运动|15/15|
|`j14_sowing_layout` 三档窗口、键鼠、跨区及确认|53/53|
|`j14_crop_contact` 常规及迁移的作物根位置|43/43|
|`j14_field_fixture_clearance` 取样架真实形体与交叉判定|2/2（5,472组几何组合，0穿越）|
|`j14_crop_gallery` 14种真实作物三生长阶段|57/57|
|`j13_paving_quality` 真实规划、冲突、原子扣款、回录|18/18|
|`j13_field_review` 旧田埂、计划原子事务|26/26|
|`farm_row_composition` 原14作物行列与接地阈值|179/179|
|`farm_pipe_network` 真管网铺设、断管、费用、写失败|116/116|
|`farm_irrigation_world` 实际供水|50/50|
|`farm_automation_bee` 原自动劳作|37/37|
|`first_person_walk` 第一人称走位及入口|39/39|
|`field_gestures` 既有手势行为|130/130|
|`field_watering` 既有实际浇水|28/28|
|`k25_fishing_interface` 真实键盘钓鱼和存读档|71/71|
|`first_person_water` 水上与舟/岸袖口、镜头、UI|78/78|
|`j12_road_clearance` 通行与真实走位|26/26|
|`yard_road_width` G模式原三档宽度|23/23|
|`j12_no_workshop` 退役及其他系统保留|15/15|
|独立合计|1,068/1,068|

20组均为 exit 0，各日志 0 条 ERROR，20 个本轮 Godot 进程自然退出，无强制结束、无遗留进程。正式档及单档标志前后 SHA256 完全一致；该轮未启动正式可见游戏窗口。测试中的货币、物资、道具状态是隔离样本，不写入用户档。独立测试无需放宽任何旧夹具标准。

## 原生实机证据、性能和视觉门

道路专项测时细节及实机验收见 [J14 道路专项](j14-road-render.md)；第一人称实现组的实机动作、连续录制、根业务接口和测试结果见 [J14 手作](j14-field-handwork.md)。本独立回归没有重复运行需要 GPU 图形窗口的 `j14_road_render`，以下原生结果属于作者真实私有桌面复验及独立美术审查，不冒充本轮20个headless测试。

- 作者 Vulkan Forward+、RTX4060 Laptop 的384格合法压力场：真实付费铺设和读取；第385格拒绝。道路新旧均27,648个路基三角，全透明的J13变为25,452个不透明、2,196个需要透明混合（透明三角数减少92.1%）；青石直条模板168→120个三角。满额一次购买/重建/保存245.97→313.135ms，反而增加；采样帧间隔中位16.66ms（60 FPS 封顶），全场GPU测值有波动，不能归因整体速度提升。参见原生作者报告的分组 GPU p50/p95、实际性能取样854×534与最终截图1280×800的区别。
- 角色作者原生23/23，24个可见绘制表面不变；网格14,960→15,660三角，本独立运动测试保持5.583m真实路程。袖管长期极端弯折尚非全动作无穿模证明。
- 播种作者原生57/57（正常、紧凑、900×600）；角色作者3秒90帧；手作作者正常视口68/68并录制6种真实动作。农田作者以14种作物三阶段同机位比对及取样架独立几何判定核查，未宣称所有未来变种的每个动画帧均已美术认证。

独立美术门在实际11幅图和两份录像的30个时间采样帧上进行，不以静态假图或模型数量代替游戏结果：

|审查项|分数/100|
|---|---:|
|晴天青石道路|88|
|雨夜道路可读性|85|
|精品田建模|86|
|14种作物生长外观|87|
|900×600播种界面|92|
|角色模型与移动|85|
|六项第一人称农务动作|87|
|等权平均|87.14|

最低单项85，独立功能与美术门均通过。尚待重点优化：极端姿态及长期布袖形变、更多光源角度下雨夜反射/路缘深度排序、满额反复编辑的CPU成本、逐株收获真实细节（目前只呈现同源代表样品），不把本轮等同于整个游戏全资产完工。

## 本轮精确文件清单

**生产代码与Shader（20）**：

- 道路：`scripts/yard_paving.gd`、`scripts/yard_paving_art.gd`、`shaders/j13_roadbed.gdshader`、`shaders/yard_paving.gdshader`、`shaders/j14_roadbed_common.gdshaderinc`、`shaders/j14_roadbed_core.gdshader`。
- 农田：`scripts/crop_classic_art.gd`、`scripts/field_trim.gd`、`scripts/garden.gd`、`shaders/cultivated_soil.gdshader`。
- 播种：`scripts/field_planner.gd`。
- 角色：`scripts/field_avatar.gd`、`scripts/field_wardrobe.gd`、`scripts/water_sleeves.gd`、`scripts/field_sprout_sleeve.gd`。
- 手作：`scripts/farm_action_feedback.gd`、`scripts/field_control.gd`、`scripts/field_gestures.gd`、`scripts/field_walk_camera.gd`、`scripts/field_work_props.gd`。

**新增专项测试（8）**：`tests/j14_road_render.gd`、`tests/j14_crop_contact.gd`、`tests/j14_crop_gallery.gd`、`tests/j14_field_fixture_clearance.gd`、`tests/j14_sowing_layout.gd`、`tests/j14_character_benchmark.gd`、`tests/j14_character_motion.gd`、`tests/j14_field_work.gd`。

**说明文档（3）**：`docs/j14-road-render.md`、`docs/j14-field-handwork.md`、`docs/j14-independent-review.md`。

经独立功能审查及独立视觉门通过，可作为本地候选提交的确切文件集。仅按31文件范围选择性提交，严禁全量暂存、覆盖或清理用户既有文件。本审查未执行提交或推送。

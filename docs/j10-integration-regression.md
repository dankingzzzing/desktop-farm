# J10 整合回归：实际结果与未通过项

环境：Godot 4.7.2，隔离测试工程，每项一份从未使用的测试目录。以下为团队版本合入后的实跑结果；分阶段修复的项目保留失败记录。无窗口回归不证明美术通过。

## 跨系统冻结测试：39/40

原版 40 项程序及断言未删除、未降级。唯一未通过的 forge_interior 专门依赖旧铸剑工坊的 WorkshopJoinery 单网格/三机位室内参观。团队新工坊使用分件 GLB、实际行走和工作镜头，不再提供同名节点和原来的三种参观视角。旧程序访问不到节点，随后被看门狗停止。新工坊的铸剑或其他测试不能拿来计作此项通过；若需恢复旧参观方式，属于额外的产品决定。

| 测试入口（tests/*.gd） | 判定 | 实际引擎输出 |
|---|---|---|
| save_recovery | PASS | SAVE_RECOVERY 41/41 status signals=35 |
| organic_road | PASS | ORGANIC_ROAD 106/106 stones=47 pockets=14 garden=15 main=9 occupied_lanes=7 outside_shoulder=0 |
| farm_pipe_grid | PASS | GRID_RESULT 858/858 |
| first_person_water | PASS | WATER_VIEW 78/78 |
| building_moves | PASS | BUILDING MOVES checks=42 failures=0 |
| ranch_roundtrip | PASS | RANCH_ROUNDTRIP 55/55 |
| farm_field_harvest_bee | PASS | FARM_HARVEST_BEE_RESULT 65/65 PID 27852 |
| farm_field_care_bee | PASS | FARM_CARE_BEE_RESULT 80/80 PID 11532 |
| farm_pipe_editor_input | PASS | FARM_PIPE_EDITOR_RESULT 57/57 |
| field_watering | PASS | WATER checks=28 failures=0 |
| free_farm_economy | PASS | FREE_FARM_RESULT 45/45 |
| yard_economy | PASS | YARD_ECONOMY 147/147 |
| k25_fishing_interface | PASS | K25_FISHING_INTERFACE 71/71 real input key events=164 |
| k22_mortar_art | PASS | K22_MORTAR 51/51 |
| lapidary_j7_jade_field | PASS | RESULT J7_JADE_FIELD 37/37 actual shell sites 2532 wall_ms 290.157 |
| lapidary_j6_custody | PASS | J6_CUSTODY_RESULT 160/160 |
| kitchen_shell_tiers | PASS | KITCHEN_SHELL_RESULT 172/172 |
| forge_interior | FAIL | 没有通过摘要；缺少 WorkshopJoinery，退出 90。 |
| warehouse_supplies | PASS | WAREHOUSE_SUPPLIES 102/102 |
| field_friends | PASS | FIELD_FRIENDS 65/65 |
| k34_shelter_entry | PASS | K34_ENTRY_RESULT 266/266 PID 16984 |
| homestead_route | PASS | UPGRADE ROUTE checks=108 failures=0 |
| k33_integrated_visit | PASS | K33_INTEGRATION_RESULT 50/50 |
| j8_service_roads | PASS | RESULT J82_ROADS 43/43 photos=1 |
| j8_entrance_access_review | PASS | RESULT J82_ACCESS 6/6 |
| j8_pickup_clearance_review | PASS | RESULT J82_SWEEP 13/13 probes=29484 (geometric envelope; not player driving) |
| pickup_contact | PASS | PICKUP_CONTACT 94/94 |
| lapidary_street_native | PASS | RESULT J8_STREET 73/73 stages=4 old=false size=(1280, 800) |
| j8_pump_route | PASS | J84_WATER_RESULT 61/61 |
| j8_water_balance | PASS | J84_WATER_BALANCE_RESULT 20576/20576 PID 30424 |
| j8_pump_atomic_review | PASS | J84_ATOMIC_RESULT 21/21 |
| farm_pipe_network | PASS | FARM_PIPE_NETWORK_RESULT 116/116 |
| j8_roof_receiver_review | PASS | RESULT J85_RUNOFF 23/23 |
| j8_compact_yard_review | PASS | PICKUP_CONTACT 106/106 |
| lapidary_craft_hall_art | PASS | J8_HALL_MODEL_RESULT 26/26 |
| lapidary_j87_jade | PASS | J7_JADE_RESULT 126/126 |
| lapidary_j7_jade_geometry | PASS | J7_JADE_RESULT 145/145 |
| lapidary_j3_free_cut | PASS | J3_CUT_RESULT 926/926 cap_cases=71 split_cpu_p50_ms=0.735 p95_ms=0.898 max_ms=1.016 |
| lapidary_j4_finish_transactions | PASS | J4_FINISH_LEDGER_RESULT 37/37 |
| lapidary_j6_exchange_transactions | PASS | J6_EXCHANGE_LEDGER_RESULT 28/28 |

## 兼容性及团队新增测试

8 个兼容入口中天气最初仅 22/23（未接新铸剑瓦屋的檐口），修复后以相同增强参数单独复跑 23/23。未加增强参数的 3/3 不计。铸剑节奏另有一次日志含丢失资源错误，尽管程序自行显示 78/78、退出 0，仍判失败；资源完整后重跑无引擎诊断。下表列有效运行。

| 测试入口 | 精确输出 | 执行 PID |
|---|---|---|
| first_person_walk | FIRST_PERSON_WALK 39/39 | 26288 |
| farm_k17_yard_rest | YARD_REST_RESULT 29/29 | 31464 |
| j9_landscape_walk | RESULT J9_LANDSCAPE_WALK 25/25 | 14312 |
| j9_workshop_joinery | RESULT J9_JOINERY 43/43 | 16592 |
| j9_jade_custody | J7_JADE_RESULT 125/125 | 2736 |
| j8_weather_native | J8_WEATHER 23/23 gpu=false upgraded=true | 32464 |
| j9_art_direction | RESULT J9_ART_DIRECTION 131/131 | 11932 |
| j9_cinematic | J9_CINEMATIC 83/83 PID=24192 | 24192 |
| forge_guild_sword_rules | GUILD_SWORD_RULES checks=5631 failed=0 generated: ["ordinary", "series", "form", "rare"] | 10956 |
| forge_guild_transactions | GUILD_TRANSACTION_CHECKS=32 FAILED=0 | 34732 |
| forge_rhythm | FORGE RHYTHM checks=78 failures=0 | 10368 |
| kitchen_practice | KITCHEN_PRACTICE 498/498 | 22748 |

## 旧档及石料保管

旧调试档只取隔离参考副本再作副本。独立 PID 35104 从空隔离系统数据目录运行了两次载入、中间一次主动保存；37/37，退出 0，无引擎错误。额外逐值比较全部非铸剑顶级字段及非铸剑 progress_data，均不变（技术字段 schema 14→15、saved_at 另列）。旧铸剑、公会记录均完整保存在精确历史快照；已下架的星莓剑原 8 项属性保留，但不是新系统赠送的可装备实物。未新增凭空库存、未重发金币。旧按当前路径比较的程序初测 33/35，不隐藏其失败；新判据专门检查迁移前后语义守恒和再次载入的幂等性。

另用变更前 J9 的独立运行作基准，在当前版本上按原顺序重建 V1–V4 × 3 个样本的原石、两次切割、损耗与矿物场等完整指纹，12/12 完全相同（PID 15580，退出 0，无引擎错误）。这不能替代对新 V5 石料的实机外观验收。

## 如何复查

运行 tests/j8_regression.py 的完整 40 项；使用 tests/j10_compatibility.py --with-team 复跑 8 项兼容和 4 项新团队用例。两者均须指定已导入的隔离检出和新的独立输出目录。硬件视觉、交互影片及性能由独立美术报告另列。

## 合并后实机回查：不是把通过次数换算成美术分

- **水利 F：86/100（设备与接头 87，喷滴与湿润表达 85）。** 同一机位的泵站和正常眼高维修视角确认了水池、过滤器、泵、落地立栓和控制阀的具体关系；235 个双向步行样点都可通行，最近间隔 0.338 米、人体半径 0.245 米。前版滴管只对准格心，碰巧适合胡萝卜；最终版取各作物的实际种植变换。14 种的目标位置分别以自动化测试核对（62/62），**不是拍了 14 种演示**。同一根喷滴管的真实土壤事务没有按呈现的株数重复计量。F 正常 HUD 影片完整解码 434 帧、1280×720、30fps、14.47 秒（本机 PID 31308、55/55）：4.77 秒喷，7.23 秒测试触发真实天气状态而停止喷灌，11.23 秒观察软管弯往偏离格心 0.487 米的番茄株根。泵开关、实际雨停喷和晴天转换可见。缺水以真实剂量/压力及扣减量确证，不宣称肉眼能辨所有水压；晴天下喷雾、浅湿痕对比较微弱。见 [泵站前后](screenshots/j10-quality/water/headworks-before-after.webp)、[根部对照](screenshots/j10-quality/water/root-study.webp)、[番茄第一人称](screenshots/j10-quality/water/tomato-drip-normal.webp)、[真实雨天](screenshots/j10-quality/water/rain-field-normal.webp)、[影片与原始测量](screenshots/j10-quality/water/cultivar-measurements.json)。
- **翡翠 F：85.75/100。** 不规则壳裂口、矿窗与暗色围岩 87，切面连续及承托关系 90，粗磨/细磨/抛光差异 86，矿物光感 80。拒绝了 B 和 D 的模糊接触、粗细磨难辨与大白光斑。F 在同镜位及玩家右键转动时均能辨别承托、斜向磨痕和穿过两个切件的矿带；高光没有抹掉矿纹，但质感仍偏绸面哑光，不宣称实验室光学效果。1176 帧、1920×1080、30fps、39.20 秒完整解码，实际选料、两次切割并留件、暂停、三段打磨、鉴定和读取，正常操作 221/221、机位/模型 215/215、当前五代几何和支承 199/199。见 [原石同机位](screenshots/j10-quality/jade/same-camera.webp)、[承托侧视](screenshots/j10-quality/jade/split-side.webp)、[抛光](screenshots/j10-quality/jade/polish.webp)。新购买的 V5 和老存档 V1–V4 分开验收。
- **屋面实际材质与排水**：修复前 22/23，修复后重跑 J9 全天气 23/23。但宽口径通过仍可能产生假阳性，进一步检查在独立藏剑廊/铸剑楼顶测试中发现第一版有最大 0.746 米的实际檐口偏移、跨过空门廊。改为六段真实低檐后，最终 74/74，其中 54 个檐点到实际屋面三角形的最大距离是 0.0091 米以内。雨时只改七个相应材质，八个非目标保持不变，干燥后归还粗糙度。以上是功能/几何测量，不是美术打分。

### 第一人称座椅与局部环境

- **溪桥坐姿 87.9/100。** 旧镜头中心 36/36 个采样命中椅板、按 E 首步跃迁 1.046 米；修复后中心 0/36、首次移动约 0.009 米，镜头高于实际椅面 0.445 米。正常交互恢复原站姿、朝向和移动碰撞，不为坐姿筛除椅子的渲染。机位射线内核对三种画幅共 2079 条；无窗 18/18，加原休息区 29/29。在团队最新场景合并后，H 实机从世界里的准星找到座椅，真按 E，仍是向溪桥、岸边和水车的景观；[当前合并版坐姿](screenshots/j10-landscape/08-creek-seated.webp)和[同坐姿改桥前后](screenshots/j10-landscape/seat-verge-before-after.webp)。原座椅镜头修复前后的[四个同进度实机帧](screenshots/j10-quality/seat/seat-before-after.webp)与167帧的坐下/起身原片是单独一次录制，不与 H 的环境图混称一次。
- **局部景观 H：86.0/100。** 溪桥桥面、岸缘与留出的视线评 87；道路与庭院过渡 86；远景林带及材质层次 85。[J9/J10 同机位三组](screenshots/j10-landscape/fixed-j9-j10.webp)分别是入口、工坊街、溪桥；工坊街上最明显的建筑轮廓变化来自队友铸剑工坊，不归到道路贴花名下。真正改善在于桥板上没有再长出野花和石头，木水车、岸边花石及对岸动物仍在。入口和工坊边缘的改动克制，远景树群只是冠幅/明暗微调，未重建地形或重做整张地图。H 实机 30/30（PID 12400），实际 W 行走穿过桥和街道，E 坐下，未改变测试钱包/存读；[正常第一人称实机过桥](screenshots/j10-landscape/creek-first-person.mp4)是连续165帧、5.50秒、无声，不是相机动画。

### 原石工坊 C

**87.0/100**：工位与商品身份可辨性 89、设备与第一人称观看 86、环境和材质 86。教学样与已购石之前都在锯台中央；C 版右侧毡垫能单独看紫晶教学样，正中玩家自己的翡翠才进入机器。普通准星可分别观察和加工，教学石不是额外可出售库存。站在 A 透过玻璃读原石和未鉴定价格，走到 B 的工位不再被导轨脚挡住；实际锯完收刀向后和左侧，两个切面连支承都能看清。C 的标签下移至桌沿，磨盘、鉴定灯和成品台各自可见；部分设备金属在远处仍偏暗。四个台面以真实三角形量得约 0.815 米。两个 J9/J10 原图机位、光照、时刻及 1280×800 画幅一致。最终 C 完整 164/164，PID 30928 自然退出；正常输入、购料、暂停、分件/打磨、鉴定/存读。最终正常实录完整解码 792 帧（原帧 427–1218）、1920×1080、约 26.4 秒；实录未加入旁白，不能验收主观音质。详见[工坊交互与证据报告](j10-workshop.md)。

### 同设备性能对照：第一人称有小幅额外开销

Godot 4.7.2 / Forward+ Vulkan / RTX 4060 Laptop，1280×800、最高60fps；同一脚本，固定场景/姿态，48 帧预热、120 帧采样。下列每个值是毫秒 p50/p95，而非平均帧率；前两站是工程量测用俯视镜头，第三站才是实际玩家第一人称。J10 PID 25136 自然退出 0，11/11，无引擎报错。

| 姿态 | J9 墙钟 | J10 墙钟 | J9 CPU → J10 CPU | J9 GPU → J10 GPU | J9 → J10 中位绘制调用 |
|---|---|---|---|---|---|
| 全图 | 16.666/16.783 | 16.665/16.747 | 4.610/5.793 → 4.208/5.409 | 5.603/5.992 → 5.329/6.224 | 3847 → 3981 |
| 农场核心 | 16.665/16.681 | 16.665/16.704 | 4.152/4.889 → 3.963/4.946 | 5.960/6.390 → 5.899/6.139 | 3813 → 3937 |
| 玩家第一人称 | 16.666/16.682 | 16.665/16.693 | 1.956/2.267 → 2.134/2.503 | 5.719/5.742 → 5.802/6.291 | 1599 → 1610 |

第一人称 GPU p95 在这次测量比 J9 高约 0.55ms，而非帧率提升；锁帧下帧墙钟接近并不能证明提速。上述是短时 RTX 4060 Laptop 实测，不能外推到每一种显卡、长时间游玩或每个工位。工坊的导览电影以固定帧录制，不将其编码速度当实机性能。

**最终实际渲染天气回归：51/51。** 合并后的最终源码使用 Godot Forward+ / RTX 4060 Laptop，在与用户桌面独立的原生窗口中运行 j8_weather_native.gd 的升级模式；PID 31172 自然退出 0，无引擎/脚本错误。这与前面的无窗 23/23 分开。检查街区、湖区、东界、西界、高空的左/中/右降雨覆盖，雨滴层、屋面湿润/干燥和真实檐线；另含桌面小岛与完整地图切换。工程相机五个雨区原片用来核对渲染覆盖，不冒充正常第一人称录像。最终测时和天气两个已登记的 Godot 进程均已退出。

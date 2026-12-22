# J9 视觉专项 · 综合验收

本报告分开列美术评分、功能回归和原生渲染性能。功能成功不代表视觉通过。冻结基线：`4c5e0a7`；Godot 4.7.2 stable，Windows RTX 4060 Laptop，所有修改先在独立 J9 工作树完成，正式目录只在全项验收通过后快进更新（见末尾）。供水及视觉资源的设计见各专项文档；最新独立美术结果见 [j9-art-verdict.md](j9-art-verdict.md)。

## 用户正式档保护

- 两次在仅本机的副本中读取、保存、重载现有调试档，35/35，27 只动物、36 块田、68 类库存，保留购买原石、经济与收藏数据；禁用离线奖励以核对精确数据。正式 `farm.json` 及单槽标志的散列和更新时间均保持原值。
- 真实正常主入口使用 `--path`、无测试脚本与隔离存档，headless 600 帧 exit0 且未见错误。该项不等于对最终完整声画的验收。
- 只对存在实际原生截图的内容判视觉：未能在本任务附件权限内打开另一会话的五个截图原附件；依据仓库 J8 原生图、J9 新同机位采集和实际需求，未声称看过受限附件。

## 继承回归 40 套

19组保留玩法 + 21组交叉回归。第一次工坊预算仅22/26，严格保留原≤22网格、＜7800三角面要求，木材/石材/灰泥同类合并后满级7392面、21网格，原测试复跑26/26。40组已逐项通过，阶段迭代中的警告或失败不算作过关。

| 测试 | 引擎输出 | 结果 |
|---|---|---|
| building_moves | BUILDING MOVES checks=42 failures=0 | PASS |
| farm_field_care_bee | FARM_CARE_BEE_RESULT 80/80 PID 32976 | PASS |
| farm_field_harvest_bee | FARM_HARVEST_BEE_RESULT 65/65 PID 26548 | PASS |
| farm_pipe_editor_input | FARM_PIPE_EDITOR_RESULT 57/57 | PASS |
| farm_pipe_grid | GRID_RESULT 858/858 | PASS |
| farm_pipe_network | FARM_PIPE_NETWORK_RESULT 116/116 | PASS |
| field_friends | FIELD_FRIENDS 65/65 | PASS |
| field_watering | WATER checks=28 failures=0 | PASS |
| first_person_water | WATER_VIEW 78/78 | PASS |
| forge_interior | FORGE_INTERIOR 35/35 | PASS |
| free_farm_economy | FREE_FARM_RESULT 45/45 | PASS |
| homestead_route | UPGRADE ROUTE checks=108 failures=0 | PASS |
| j8_compact_yard_review | PICKUP_CONTACT 106/106 | PASS |
| j8_entrance_access_review | RESULT J82_ACCESS 6/6 | PASS |
| j8_pickup_clearance_review | RESULT J82_SWEEP 13/13 probes=29484 (geometric envelope; not player driving) | PASS |
| j8_pump_atomic_review | J84_ATOMIC_RESULT 21/21 | PASS |
| j8_pump_route | J84_WATER_RESULT 61/61 | PASS |
| j8_roof_receiver_review | RESULT J85_RUNOFF 23/23 | PASS |
| j8_service_roads | RESULT J82_ROADS 43/43 photos=1 | PASS |
| j8_water_balance | J84_WATER_BALANCE_RESULT 20576/20576 PID 36408 | PASS |
| k22_mortar_art | K22_MORTAR 51/51 | PASS |
| k25_fishing_interface | K25_FISHING_INTERFACE 71/71 real input key events=164 | PASS |
| k33_integrated_visit | K33_INTEGRATION_RESULT 50/50 | PASS |
| k34_shelter_entry | K34_ENTRY_RESULT 266/266 PID 29352 | PASS |
| kitchen_shell_tiers | KITCHEN_SHELL_RESULT 172/172 | PASS |
| lapidary_craft_hall_art | J8_HALL_MODEL_RESULT 26/26 | PASS |
| lapidary_j3_free_cut | J3_CUT_RESULT 926/926 cap_cases=71 split_cpu_p50_ms=0.754 p95_ms=0.967 max_ms=1.149 | PASS |
| lapidary_j4_finish_transactions | J4_FINISH_LEDGER_RESULT 37/37 | PASS |
| lapidary_j6_custody | J6_CUSTODY_RESULT 160/160 | PASS |
| lapidary_j6_exchange_transactions | J6_EXCHANGE_LEDGER_RESULT 28/28 | PASS |
| lapidary_j7_jade_field | RESULT J7_JADE_FIELD 37/37 actual shell sites 2532 wall_ms 374.062 | PASS |
| lapidary_j7_jade_geometry | J7_JADE_RESULT 145/145 | PASS |
| lapidary_j87_jade | J7_JADE_RESULT 126/126 | PASS |
| lapidary_street_native | RESULT J8_STREET 73/73 stages=4 old=false size=(1280, 800) | PASS |
| organic_road | ORGANIC_ROAD 106/106 stones=47 pockets=14 garden=15 main=9 occupied_lanes=7 outside_shoulder=0 | PASS |
| pickup_contact | PICKUP_CONTACT 94/94 | PASS |
| ranch_roundtrip | RANCH_ROUNDTRIP 55/55 | PASS |
| save_recovery | SAVE_RECOVERY 41/41 status signals=35 | PASS |
| warehouse_supplies | WAREHOUSE_SUPPLIES 102/102 | PASS |
| yard_economy | YARD_ECONOMY 147/147 | PASS |

## 其他专项实机证据

- [统一材质与光照](j9-engine-art.md)：131/131、天空最终16/16。整体性能及原生天气已复验，湖面最终回归见下。
- [景观](j9-landscape.md)：独立美术85.6–86.2，9个原生画面，真实桥/坐凳、路面和车身几何。
- [水利](j9-irrigation.md)：独立美术85.7–86.0，R5 109/109，两种真实供水落土连续帧，保留原经济与剂量。
- [工坊](j9-lapidary-workshop.md)：独立美术86.3–86.5，完整258/258及短轮95/95，台面实测0.815m，旧模型预算仍过。
- [翡翠](j9-jade.md)：独立美术85.5/86.0/86.5；D完整213/213、E最后斜光34/34，旧版本档案保真；薄切件同源8mm/47mm原生对照证实厚度响应，不声称实验级真实光学模拟。
- [电影](j9-cinematic.md)：原生3D分镜与首访/跳过实测，首剪退回遮挡/片尾/声音；B的第三镜动物滑行退回。C使用原生四蹄固定、真正低头采食的独立奶牛动作，短片独审已通过，完整完整最终影片 C 已通过独立视觉审查：86.2、85.8、87.0、86.2、86.3；22.000s/1080p/30fps/660帧/AAC双声道，实际音量均−23.7dBFS、峰−9.5dBFS。首访、跳过、后续直达与实际接管83/83。

**独立美术已放行：**20项全部≥85，分项均≥70。无视觉阻断项；已知局限参见独立审查。未推送 GitHub。

## 独占 GPU 性能与实际天气

RTX 4060 Laptop，Forward+，1280×800；固定同样的相机、时间、质量和种子，独占图形测试，预热48帧再测120帧，60fps帧帽。J8.9冻结记录→J9定版实测：

|机位|GPU中位 / P95（ms）|绘制调用中位|墙钟 P95（ms）|
|---|---:|---:|---:|
|全场俯视|5.29 / 5.91 → 5.60 / 5.99|3755 → 3847|16.69 → 16.78|
|经营核心俯视|5.56 / 6.14 → 5.96 / 6.39|3717 → 3813|16.73 → 16.68|
|第一人称|5.72 / 5.83 → 5.72 / 5.74|1550 → 1599|16.68 → 16.68|

独立原生三机位11/11；新增景观远景、桥、果庭、真实装潢带来少量绘制调用和中位GPU耗时增加，不宣称提速。首次镜头性能测量不代表所有设备、设置与复杂经营存档的效果；湖面最终实机见下一节。全场分层降雨/晴雨转换原生51/51，5 机位的每区左中右均有真实雨滴变化，先前无窗口23/23。F8仍通过已有回归。实际可操作区之外的美术山林为风景延伸，不是假开放探索区域。

## 湖泊与天气原生回归收尾

- 原生真实泳姿/涉水测试 J8→J9 各23/23，实际眼位 `(−10.56574,2.99,−27.88084)`、水位2.72m、FOV63°保持相同。相同绝对时钟晴雨亮度差 J9 0.002221；两次连续降雨波纹画面差0.008761、0.008229，超过原有可见运动门槛。实际水面坐标、游泳和鱼线接触机制未改变。不是物理级海浪模型。
- [J8 同角度晴天](screenshots/j9-visual/environment/j8-final-sun.jpg) → [J9 同角度晴天](screenshots/j9-visual/environment/j9-final-sun.jpg)；[J9 雨中](screenshots/j9-visual/environment/j9-final-rain.jpg)、[实际涉水](screenshots/j9-visual/environment/j9-lake-wade.jpg)。本轮额外的水波美术减少等距白条，保留真实连续相位。
- GPU 全景/天气/湖面三个独占运行 PID12416、11296、16848 均自然退出0，实际引擎日志无script/shader错误。第一次 J9 湖面因并行源文件临时编译失败，已仅停止对应 PID24112，最终23/23重新过关。不把首跑计为成功。

## 本轮测试进程清理与交付状态

- 审计 J9 私有证据目录共134个引擎日志、72条私有桌面PID收据（71个不同数字，Windows PID存在复用），另5个J8基线运行目录及2次隔离资源导入。不把日志目录数冒充已逐个确认的正常退出数。13个开发过程日志含诊断（并行研发时临时解析错误、历史资源缺项、一次Vulkan设备丢失等），均保留在本机隔离证据，不计正式验收。明确回收过 J9 湖面失败PID24112、早期片头解析错误PID7208以及已完成日志但卡清理的工坊PID14252，未终止用户实例。翡翠首次GPU设备丢失保留原日志，唯一后端重试34/34正常exit0。最终有效电影、各项原生回归、40套有效继承回归均得到成功结果；历史每个单独的进程退出码未全部持久化，不能把早期异常隐去。
- 2026-12-23 北京时间最终检查，Godot进程0、遗留DEBUG窗口0，没有切换用户桌面。原正式调试档与单档标志文件保持原散列和时间戳；影片使用隔离测试档，动画中的水利、车辆不产生实际经营收益。已验证文件只含源码、测试、报告和原生画面；不提交用户存档、不提交付费或不可再分发模型、不提交原片/临时日志。最终已通过的22秒MP4另行作为聊天附件交付。
- 视觉限制：风格化田园卡通，不是所有资产达到照片级；远景只是连续视觉背景；住宅右侧立面相对简单；滴灌远景细小；玉石材质非真实宝石实验室光学；音轨已测非静音、淡变与电平，未作逐声源主观试听。独立评分20项均达阈值不等于凭一台机测试了所有功能和硬件。

## 本地最终同步

视觉、功能、性能全部复验后，原目录 `D:\cute_pet_famer\桌面农场` 从4c5e0a7快进到J9。第一遍同步主入口烟测发现源码白名单遗漏自制的 `assets/farm_irrigation/soil_absorption.gdshader`，导致预加载错误；马上以独立提交4ca5c61补齐，未放行失败入口、未修改正式存档。随后使用原目录正常主入口（非测试脚本），用隔离新档无窗口600次迭代与真实Forward+私有窗口150次迭代分别自然退出0；未见脚本/资源/着色器错误或警告。原档与单档标志哈希/更新时间不变、其他既有本地修改保留。上述三次同步烟测新增3个日志目录；此前134加3共137个J9记录日志，另5个冻结J8基线运行及2次测试资源导入。同步后所有Godot测试程序均退出；实际使用仍双击原启动器。独立本地提交未推送GitHub。

# J8.9 独立整体验收

正式入口、玩法与画面的验证分开记录。这里不是把数百个测试文件一概标成通过。所有回归仅在隔离副本运行；实机窗口不切换玩家桌面。

## 验收环境与结果

- Godot 4.7.2 stable、Windows、RTX 4060 Laptop，Forward+。40 套无窗口回归通过（28 套既有矩阵 + 12 套本次专项）。下表另列实际渲染、档案副本复验。正常入口使用原启动器调用的项目主场景，无测试脚本替换，无 `--test`。
- 真实调试存档仅做本地副本，禁用离线奖励后核对经济、库存、动物、田地、管网、原石账本和收藏，再写入并重读副本。真实主档、备档和单档标志的内容摘要与修改时间未变；不上传档案、截图序列、临时日志。

| 额外独立运行 | 实际结果 |
|---|---|
| 已有调试档副本 | RESULT J89_PROFILE_COPY 35/35 |
| 普通游戏入口 / 启动录屏 | 按正常配置启动 80 帧录制后自然退出 |
| 物流庭院实机：运单、避让、降雨、保护原自定义位置 | RESULT J88_COURT 55/55 captures=5 |
| F8 收拢 / 返回：锻坊拾取、碰撞、导航、皮卡装货 | PICKUP_CONTACT 107/107 |
| 5 个天气机位、干湿时序、屋檐、F8 | J8_WEATHER 51/51 gpu=true upgraded=true |
| 泵路、喷灌、滴灌、维修、重载 | J84_WATER_RESULT 70/70 |
| 1280×800 六工位真实两刀三件、加工、收藏 | RESULT J7_E2E 230/230 size=(1280, 800) stages=21 before=false renderer=forward_plus |
| 900×600 同路线与验收 | RESULT J7_E2E 230/230 size=(900, 600) stages=21 before=false renderer=forward_plus |

**设备诊断：**庭院第一次 55/55 期间，Windows WASAPI 报输出设备失效。保留原诊断；在其他游戏测试进程退出后，以相同原生音频路径重新跑庭院 55/55，未再出现。没有修改或注册用户的音频设备，也不据此声称扬声器音质经过试听。

**首次未执行的两套：** J4 磨抛和 J6 交易保护真实存档，要求各自独立的新命名目录；统一目录名首次返回 2，不计通过。测试运行器改用规定的前缀后分别通过 37/37、28/28；未删除或放宽原断言。

**启动诊断：**正常入口另做一次无录屏、无 verbose 的启动。普通配置实测进入世界且控制台没有警告或错误，原档摘要、修改时间不变。80 帧录屏时，verbose Vulkan 日志给出 14 条 RGB8 → RGBA8、7 条 RGBFloat → RGBAFloat 硬件兼容转换，以及 1 条可选显式图层注册表清单提示。记录入口自然退出，实机输出了 1920×1080 画面；没有把这一遍写成零警告。

![未替换启动入口实际渲染帧](screenshots/j8-global/final/normal-launch.webp)

## 同机位性能：J8.7 → J8.8/9 冻结版

固定同一 1280×800 视口、同场景/天气与镜头。每机位先预热 48 帧，再测 120 帧。给出 GPU 中位 / P95 帧耗时及绘制调用中位；60 fps 帧帽不等于已证明所有机器在所有场景都能跑满。

|机位|GPU ms 基线 → 本版|绘制调用 基线 → 本版|墙钟 P95 ms 基线 → 本版|
|---|---|---:|---:|
|全场俯视|5.25 / 6.21 → 5.29 / 5.91|3676 → 3755|16.69 → 16.70|
|经营核心俯视|5.85 / 6.52 → 5.56 / 6.14|3638 → 3717|16.69 → 16.73|
|第一人称|5.76 / 6.08 → 5.72 / 5.83|1550 → 1550|16.68 → 16.68|

**进程核对：**最终实测共启动 53 个不同的 Godot 进程（含上述两次安全拒跑、原设备音频复测、真实启动及独占性能采样），结束时本任务遗留的 Godot 进程数为 0。F8 画面自然刷新后，另对 17,861 个具一定横向尺寸的可见几何实例抽查其投影包围，未发现整个采样包围落在无岛面区域的实例；不把它解释成逐像素证明。

## 回归清单

| Godot 测试入口（tests/） | 引擎返回的核验计数 |
|---|---|
| save_recovery | 41/41 |
| organic_road | 106/106 |
| farm_pipe_grid | 858/858 |
| first_person_water | 78/78 |
| building_moves | 42 项 / 0 失败 |
| ranch_roundtrip | 55/55 |
| farm_field_harvest_bee | 65/65 |
| farm_field_care_bee | 80/80 |
| farm_pipe_editor_input | 57/57 |
| field_watering | 28 项 / 0 失败 |
| free_farm_economy | 45/45 |
| yard_economy | 147/147 |
| k25_fishing_interface | 71/71 |
| k22_mortar_art | 51/51 |
| lapidary_j7_jade_field | 37/37 |
| lapidary_j6_custody | 160/160 |
| kitchen_shell_tiers | 172/172 |
| forge_interior | 35/35 |
| warehouse_supplies | 102/102 |
| field_friends | 65/65 |
| k34_shelter_entry | 266/266 |
| homestead_route | 108 项 / 0 失败 |
| k33_integrated_visit | 50/50 |
| j8_service_roads | 43/43 |
| j8_entrance_access_review | 6/6 |
| j8_pickup_clearance_review | 13/13 |
| pickup_contact | 94/94 |
| lapidary_street_native | 73/73 |
| j8_pump_route | 61/61 |
| j8_water_balance | 20576/20576 |
| j8_pump_atomic_review | 21/21 |
| farm_pipe_network | 116/116 |
| j8_roof_receiver_review | 23/23 |
| j8_compact_yard_review | 106/106 |
| lapidary_craft_hall_art | 26/26 |
| lapidary_j87_jade | 126/126 |
| lapidary_j7_jade_geometry | 145/145 |
| lapidary_j3_free_cut | 926/926 |
| lapidary_j4_finish_transactions | 37/37 |
| lapidary_j6_exchange_transactions | 28/28 |

## 复现与边界

- 无窗口：`python tests/j8_regression.py --godot <Godot可执行文件> --evidence <不存在的项目外目录>`；每组独立进程、独立存档、检查控制台错误及警告。普通入口按项目启动器的 `--path` 路径进入而非 `--script`，仅使用复制的用户档和隔离目录、静音录制。
- 第一人称加工、庭院、天气不使用静态渲染替代；见[独立台面/库存/相机验收](j8-workshop-independent-qa.md)、[水利验收](j8-water-independent-qa.md)、[车道验收](j8-road-independent-qa.md)。
- 车身净空为已知货运轨迹的几何扫掠，并非自由驾驶。33 个登记入口的测试验证行走可达，不等于所有房间的每个按钮均已遍历；雨况沙盘也不保证地图的每个像素、任意设备/帧率都等同。仅验证本机与所列宽/窄尺寸，未覆盖其他 GPU、系统、长时间浸泡测试。

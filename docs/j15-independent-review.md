# J15 农场空间、道路及设施重组 — 独立审查

> 基线本地提交 `327e31b1a8e6421eb6d5ed04c011753b92960864`。本报告区分生产代码、独立实机证据、静态推断、未通过事项。审查者没有启动游戏、争夺前台、修改正式存档或推送仓库；实机由独立 QA 在获准的私有桌面串行执行。

## 一、目标与实现边界

| 模块 | 实际措施 | 边界 |
|---|---|---|
| 空间 | 溪西集中牧场，住宅、厨房和铸剑工坊组成相邻生活轴，东边保留菜园、四组扩建田 | 不重制农田种植、经济、配方、动物生产逻辑 |
| 道路 | 牧场步行主线约 1.45m、支线约 1.10m；门朝向与新路一致，移除无实际目的的旧东南牧场分支 | 保留原货运环路与连接主街，不把步行细路称为汽车路 |
| 庭院 | 旧厨房空地中的低矮香草畦、附着住宅的花槽 | 是景观而非虚构产出；玩家铺路、付费建筑/装饰优先 |
| 厨房 | (4.35,-3.25)，朝北；台基从 9.4875㎡ 到 18㎡（不是净通行面积），入口、台面、坡道与 E 拾取统一变换 | 原配方与付费流程不变，料理动作不以展示模型代替 |
| 铸剑 | (-10.65,-8.30)，朝东；保留原六个实际收藏挂架及工位，路/坡/工位入口一致 | 不恢复已退役的赌场、赌石工坊 |
| 车位 | 原皮卡在 (10.08,21.58)，可选单侧修理棚；东边支撑与工具板纳入实体边界 | 保留现有备用停车位置、避让付费布置，不复制车辆 |
| 基础系统 | 牧区的进食/饮水/收蛋、粪肥与雨檐位置、鸭的本地坐标与世界坐标随建筑、桌面地形与视角边界 | 不增加新动物产出或自动收益；需真实行走与水利回归确认 |

参考方向：[My Time at Sandrock（Steam 官方商品页）](https://store.steampowered.com/app/1084600/My_Time_at_Sandrock/)、[Fae Farm（Steam 官方商品页）](https://store.steampowered.com/app/2230110/Fae_Farm/)。前者用于生活轴连接生产工位，后者用于住宅、厨房、庭院与自然农场的组合；不复制参考游戏的模型、代码、纹理或相机画面。使用项目既有授权资源与程序化几何。来源与具体设计由 `docs/j15-home-workshops.md` 另行说明；截图是自身 Godot 实机，不是 Steam 截图或 AI 效果图。

## 二、两轮安全整改后的存档策略

原方案的风险是把旧玩家自移建筑直接平移回原位置，却同时迁走周边入口方向、门、道路与地形，而且固定新厨房/铸剑会抢占旧用户布置。这不是兼容迁移。最终采用**保守前置拒绝**，而非假称支持任意旧布局或内置旧版地图回退。

- `j15_layout_migration.gd` 在旧档原始进度进入 `_restore_save` 前进行只读预检。默认合法旧档、已测的原菜园水平向东 +0.5m（旧 Z=0）属于允许范围；旧 Y 不重复叠加，按实际 F9 规则重新测地。旧铺路须合法整数格、已知 ID、容量内且无重复格，旧装饰须可识别并避开新固定设施和通路，超界、重复花房、未知对象不擅自删除。
- 不支持其他旧手动非零建筑偏移和手动旋转。遇到冲突立即中文明确告警并退出，可使用上一个游戏版本保留原布局、调整后再次升级。**没有完整旧版场景 profile 在 J15 内自动运行，不能宣传所有旧档直接升级可玩。**
- SaveSlot 在正常旧档加载前设临时持久化 hold，且 Farm API 再守卫一次。拒绝及窗口提前关闭都锁住主档与备份写入，不创建新档替代原档。无位移旧档也不得提早完成迁移；只有 Main 的真实场景、控制、HUD 完成后才写入内存布局 epoch 15 并开放正常保存。恢复中不把 epoch 提前落磁盘。
- 当前用户正式档的相关布局形状：向东 +0.5m 菜园，24 块鹅卵石，无自建装饰、无其他偏移/旋转。经静态审查未发现与新固定设施的直接交集。QA 使用同形合成存档，并未复制个人资产与经济数据，实际加载、存档测试证据见下一节。正式档、同槽备份、单档标记始终留在原位。

## 三、已读取的运行证据（阶段检查点最终复验）

| 证据 | 结果 | 含义 |
|---|---|---|
| 作者轻量布局合同 | 129/129，stderr 空 | 地理坐标/尺寸/接口合同，非实际行走 |
| 原作者迁移预检 | 28/28，stderr 空 | 早版 guard；新增严格字段及持久化 hold 未计入此数字 |
| 真实动态 Main 烟雾测试 | PID 34104，装配完成，stderr 0 字节 | 先从动态 scene load 到实例、入树、ready；宠屋与进食设施仍有效；属于后续安全加固之前的成功 |
| 独立 Windows Forward+ C 版 | 138/140，24 幅真实截图 | NVIDIA RTX 4060 Laptop，正常画面 1280×800、桌面陪伴 960×600；存在两项未通过，不能写成 140/140 |
| C 版失败 1 | paced 启动采样 frames=0 | 测试未把 --paced-test 置于用户参数，真实读档前、完整就绪后的保存断言通过；未覆盖加载中间时刻 |
| C 版失败 2 | 真实启阀后 0、2 号田得到水，1 号断路田无水；合取的即时喷灌表现断言未过 | 不等于灌溉逻辑失败；仍须补足表现同步时刻及实际可见喷灌验证 |
| 最终独立轻量合同与存档测试 | 129/129、45/45、27/27，三组日志无 ERROR、SCRIPT ERROR 或 WARNING | 新增严校验和存储 hold 已执行：合成主备档字节不变，pending、显式取消、旧自定义冲突、底层写接口禁止、当前版正常存档 |
| 原全场景合同启动 | 超时 120s，未通过 | 早期顶层预加载 Main/World 的测试不是场景实测；静态依赖图未发现显式 preload/extends 环，不能断言超时根因。后续动态 smoke 和实际私有桌面实测证明可启动 |
| 独立 Windows Forward+ D 版定向复验 | 46/46，7 幅真实截图；日志 ERROR/SCRIPT ERROR/WARNING 为 0 | PID 34112，实际 paced 加载中 24 帧均保持原旧合成存档、禁止保存、尚无 epoch；真实装配完成后才允许写入，另验证喷灌、草畦、车辆与保存重载 |
| 独立缓存回归 | QA 报告 retention 90/90，冷/热 89 文件完全复用 | 原 Godot 日志所在 QA 自有缓存目录已按边界回收；本审查据执行代理回报，未将其伪称为新增独立重跑或本审查读取日志 |

C 版通过的具体反馈包括：九处西牧区实际生活动物与供水/供料节点，E 打开牛栅栏及穿门，喂养扣料，真实收蛋增加库存；北向厨房进门及横向 1.60m 行走，E 打开正式料理界面并启动实际汤品实验；铸剑坡道和 6 个实际挂架；外部皮卡唯一 actor 与停放碰撞，货运环路 35/35 路点、四处 4.20m 通道宽；旧道路 24 块和全部 36 个田块在合成存档读写后保留。上述 C 版结果不冒称 140/140。D 版定向运行补齐两项红灯，且真实场景日志验证：
- 加载中间 24 帧，原始合成存档一直受保护，完整场景与 HUD 就绪后才能写入；旧 +0.5m 菜园和 24 格铺路均保留。
- E 开启真实灌溉阀，作物任务成功，水分分布 0/1/2 号田分别 25.8636 / 0 / 33.5244，供水连接标记为 [0,2]，真实水流 flow=true、plays=true，关闭同一阀门成功。
- F8 桌面陪伴的真实 67.5 视野，在 1440×900 基准投影下六个极端布局点均入视口（6/6）。
- 两块香草畦真实可见，Shader 排草矩形与真实模型吻合，玩家占满候选区时畦及排草遮罩 2→0，临时占位移除后 0→2，恢复原测量位置；不增加不可见碰撞。
- 真实 Tier 2 的皮卡底盘为 20 个可见 Mesh，外部单车位/单 actor 与真实碰撞通过，从两个正常第一人称机位拍摄。C 版的车位画面为当时选中的 Tier 0 自行车，不能据其判定皮卡模型丢失。
- C → D 同机位香草场景对照及 D 实机接触表已独立导出；这是本轮内部修正的对照，而非声称与 J14 在完全相同机位比较。D 包含真实草畦、两处外车位方向、仓库外部、灌溉操作及正在运作的水流。可随本报告交付两份验收图片。
- 本批明确保留 C 版 138/140 结果和 D 版 46/46 定向结果，不能将它们拼成虚构的一次 140/140，全流程其他部分未在 D 重跑。

正式存档独立核对：`farm.json` 293287 字节 SHA-256 `671E7FEEFF61378D3B01813B7E93D35870A380A7497B06A444B3DD88471948D6`；`farm.backup.json` 293300 字节 SHA-256 `3E5212A1A96498ED987518ACD8C6B391360ACD0EC1164161E5214D8227C97B2C`；`single-debug-slot` 7 字节 SHA-256 `FB9CF75606B4070DD6A9705810906BBA28D0E2EA74FF301B999A91DBB68C7D98`。作者 smoke 的 D 盘隔离路径探针 verified=true，QA 正式档前后证据一致；最终复验结束还要复查。D 版实机正式档前后护栏文件逐字节一致；提交前再核主档、备份、单档标记字节数、mtime 与 SHA-256。已核 PID 22788、34112、34104 均退出；独立 QA 其余自有 Godot 也报告退出。测试中不使用 C 盘全局 TEMP 和正式档。

## 四、独立静态复核

- 新牧道和外部围栏入口使用一致的 `Layout.gate_x/gate_east`；地表 shader 路线与近景路缘改用同路线距离（旧纹理只采有效坐标），避免把西岸夹取到原纹理边缘。29 条线段在 32 个 shader 固定槽内。旧东南 ACCESS/GATE 已删除，主货运环线保留。
- 原背景池把移到西部的活体节点当远景合批处理，确有两版烟雾日志出现 `!is_inside_tree` 错误。最终背景扫描和已登记池同时排除活体、F9 资产及 shelter，食水道具不再批处理；雨檐校验真实锚点并扩大覆盖 AABB。后续 PID 34104 日志无此错误。
- 为桌面陪伴模式裁切真实地形三角形，独立西岸地皮仅在 mini 模式显示，避免全场景重复绘制。桌面初始视野更大，最大缩放 96；这并不是重新造一块不存在的地图。
- 新固定设施的保守包围盒、原菜园附属件及路径包围与旧付费布置预检分离；移动农田重算真实基础 Y 而非沿用错误累加值。
- 当前未做可比较新旧 GPU 帧时间、峰值内存或 draw-call A/B。HEAD 版以前的 smoke 阶段耗时仅为 `_terrain` 1692ms、`ranch_details` 5426ms、`_grass` 1700ms、`Wilds.build` 733ms 等 CPU 装配日志，不等于帧率提升。视觉新图、低配机器、长时运行性能不可据此推断。

## 五、阶段检查点与剩余限制

- C 版两个夹具红灯已由 D 版定向真实复验通过。27/27 独立文件级测试证明冲突拒迁、默认旧档 pending、直接存储接口禁止、取消启动后的合成主备档保持原字节；45/45 严格字段和迁移合同也通过。
- 美术审查发现的草畦穿草、车棚照片未显真实车型均已针对性修正，见 D 版。**用户已看图并明确要求进一步紧凑化（农田道路、车库、整体功能分区尺度）。当前仅为稳定的工程检查点，不是用户最终认可的总体美术。** 下一轮应重新依据真实行走、田间有效面积、优先道路等级及物流安全压缩比例，不能把这次证据当作其最新视觉要求已经完成。
- 旧档保守拒绝并非通用迁移；使用上一版调整需保留旧版启动能力。所有本轮代码仅本地提交候选，未授权 GitHub 推送。

## 六、精确 Git 交付清单（最终封板时复查）

阶段封板候选工作树 45 个 tracked 修改（本轮生产/测试 42 个 + 用户原有三项），311 个 untracked（旧 301 个 + 本轮 10 个，含本报告）。仅精确提交以下 52 个文件；索引其余内容不动，不 `git add -A`，不 reset、clean、强推或同步远端。

**不得纳入既有用户改动：** `assets/animals/cow_Cow_A.png.import`、`assets/farm_worker/sowing_bee_Cards_Atlas.png.import`、`project.godot`；既有 301 个未跟踪文件（以及后来自动生成的非本轮代码资产）均保留。

生产 tracked（40）：
```
scripts/animal_mood.gd
scripts/compact_land.gd
scripts/compost_yard_model.gd
scripts/duck_waterways.gd
scripts/farm_foreground.gd
scripts/farm_service_roads.gd
scripts/farm_state.gd
scripts/farm_storage.gd
scripts/field_control.gd
scripts/field_pen_litter.gd
scripts/field_walk_target.gd
scripts/forest_navigation.gd
scripts/forge_workshop.gd
scripts/garden_kitchen.gd
scripts/harvest_fx.gd
scripts/homestead_sites.gd
scripts/homestead_warehouse_art.gd
scripts/homestead_workstations.gd
scripts/kitchen_joinery.gd
scripts/kitchen_shell_art.gd
scripts/main.gd
scripts/meadow_footfalls.gd
scripts/nest_harvest.gd
scripts/outpost_view.gd
scripts/rain_shelters.gd
scripts/ranch_additions.gd
scripts/ranch_buildings.gd
scripts/ranch_details.gd
scripts/ranch_gates.gd
scripts/ranch_layout.gd
scripts/ranch_polish.gd
scripts/river_turtles.gd
scripts/road_clearance.gd
scripts/roof_drips.gd
scripts/wilds_terrain.gd
scripts/world_builder.gd
scripts/yard_trim.gd
shaders/grass.gdshader
shaders/meadow_common.gdshaderinc
shaders/water.gdshader
```
tracked 测试（2）：`tests/kitchen_joinery.gd`、`tests/kitchen_shell_tiers.gd`。原行为断言保留，更新此次真实模型尺寸、朝向及机位，新增实际台基地板/行走验收。

新文件（10）：
```
scripts/home_pickup_shelter.gd
scripts/homestead_living_courts.gd
scripts/j15_layout_migration.gd
tests/j15_layout_contract.gd
tests/j15_layout_full.gd
tests/j15_migration_guard.gd
tests/j15_migration_storage_guard.gd
tests/j15_scene_smoke.gd
docs/j15-home-workshops.md
docs/j15-independent-review.md
```

**检查点结论：关键安全与运行整改通过独立复验，允许精确本地提交作为下一轮紧凑化改造的稳定基线。不宣称整个项目最终美术合格、全量旧档兼容、每个旧测试重跑或推送远端。**

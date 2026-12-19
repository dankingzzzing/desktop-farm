# R4 · 溪流浅滩与北湖岸线

这一轮只给岸和水面增加材质、构造与动态层次。游戏继续使用同一套河道/湖岸形状、真实底床与表水采样。没搬码头、没改变钓点、没加碰撞，也没增加游泳、鱼群或龟逻辑。

- **溪流**有三处真实坡段。用薄卵石扇压在现有浅滩的底下，留出中间水路。水纹沿曲线的下游米数推进；浅段压缩其距离坐标，让浪纹掠过更快，不靠一条固定速度横穿弯道。薄的亮纹只在浅段留下，不绕进池塘。
- **北湖**以跨风向的长纹回应开阔水面，到了近岸浅带就减弱。水下仍能透到底，岸上的石头从湿暗脚到干亮顶逐渐过渡；砾滩只留低矮稀疏草根，与一团团的芦苇带交错。水的顶点位移及蜻蜓计算不变，新增风纹只画在现有水面。
- **码头与溪口**沿用原留白，不挪动泊位、上下岸口、鱼行空间及边界。本轮不声称已做完整的水中人物或鱼类反应。

## 模型来源

卵石用 KernelCAD [Pebble cluster，Default 原版](https://kernelcad.com/catalog/nature/pebble-cluster/)（[CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)）。[作者 GLB](https://mesh.kernelcad.com/catalog-downloads/556dbd0f147d4f2932f7c8853df2acc706d91b49601e8b9ca8f5aecf0d947931/nature/pebble-cluster/pebble-cluster.glb) 35,740 B、256 个三角形、8 个网格；SHA-256 为 556dbd0f147d4f2932f7c8853df2acc706d91b49601e8b9ca8f5aecf0d947931。仓库保留原 GLB，运行时保持作者几何，合批后换成灰绿到赭灰的湿石色，按底床和坡面定位，作为一个无碰撞批次显示。

场景观察参照 [《A Short Hike》开发者的 Steam 页面](https://store.steampowered.com/app/1055540/A_Short_Hike/) 所述的河岸垂钓与湖边游泳布局，以及[官方资料](https://www.ashorthike.com/press/index.html#features) 的可达岸线、[USGS 浅滩与缓水段对比](https://pubs.usgs.gov/sir/2004/5092/pdf/sir_2004_5092.pdf#page=13) 和 [CIGLR 联合密歇根大学对湖面风程的解释](https://ciglr.seas.umich.edu/listening-storm-waves-beneath-lake-ontario-blog-7/)。只借观察角度，不复制游戏或参考图，脚本不声称模拟真实水流。




## 实拍验收

同一台 RTX 4060、同一生产场景和镜头坐标，晴天／雨天各取一帧。每张图左为基线 `6f3b320`，右为本轮；同镜头不代表动态水和鱼固定在同一瞬间。这里只切换隔离临时存档中的天气，不用正式存档，也不切到用户桌面。

- 溪流：左岸步行视高看湿石错列，以及浅段与缓水纹的分工。

  ![溪流晴雨固定镜头前后对照](screenshots/shore-r4-creek.jpg)
- 北湖：近岸浅水仍看得见底，较长的风浪线留在开阔水面；对岸码头与泊位不变。

  ![北湖近岸晴雨固定镜头前后对照](screenshots/shore-r4-lake.jpg)
- 湖口：对着原溪口观察两张透明水面的衔接；只柔化重叠边，不挪湖床，也不把这条坡开放给游泳。个别俯角仍可认出旧重叠边，不把它宣称为几何无缝。

  ![溪口衔接晴雨固定镜头前后对照](screenshots/shore-r4-outlet.jpg)

### 核对结果

- `farm_r4_shore_review.gd`：无窗口 **33/33**，私有 RTX **39/39**（多六帧），21 簇分布在三个浅滩，每簇保留源 256 面；统一表面、无碰撞、无投影。旧尺寸原样在本地变换中保留，实测 0.417449 × 0.060686 × 0.509058 m；每簇再按实际床高和坡面缩放。
- 旧套件：`stream_detail.gd` **24/24**；`lake_margins.gd` **8/8**，岸线 16 个关键点，最深根误差 0.14 mm，码头通路净距约 4.96 m、汇口净距约 5.98 m；`aquatic_sampling.gd` **2475/2475**；`first_person_water.gd` **78/78**。湖岸新增色调与删减密度均满足现有几何保护。
- 此隔离基线仍有 `lake_darter.gd` 的旧相机断言：基线与本轮均为 **30/31**，同一失败文案，两个点水接触坐标及轨迹度量逐项相同。本轮不更改角色镜头，也不把它计为通过；含新版眼高的回归应在集成分支复跑。

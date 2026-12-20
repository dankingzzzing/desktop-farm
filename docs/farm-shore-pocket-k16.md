# 溪边浅台与北湖碎石湾

这两处动的是玩家看见的岸线，不是河道的通行边界。

## 水车上游：把原有浅台显出来

水车上游东岸的旧浅台本来就在网格里，但透明度衰减后，从眼高看像是在干地之前就没了。只在河道沿程约 16.08–17.09 米的一段拉出这一层浅水色，仍能透出埋在底床上的碎石。西岸、主槽亮纹、水车、缓池、钓点、野生动物饮水和原有浅溪涉水入口不改。

读取固定版本的水域距离图得到，这段的物理水宽约 **1.50–1.65 米**；东岸浅染色只出现在原来的湿网格内，不能把它当成拓宽物理河道。没有修改 `stream_field.png`、`valley_stream.json` 或 `water_surface.json`。R14 亮纹的下游相位仍是原公式。

| 固定机位 | 原样 | 整理后 |
| --- | --- | --- |
| 岸上第一人称 | [原画面](screenshots/farm-k16-01-creek-eye-before.jpg) | [浅台变得好辨认](screenshots/farm-k16-01-creek-eye-after.jpg) |
| 俯视原岸 | [原画面](screenshots/farm-k16-02-creek-top-before.jpg) | [只改变这一小段的显色](screenshots/farm-k16-02-creek-top-after.jpg) |

## 北湖：打断沿岸排成一条线的芦苇

在北岸选了一个离码头约 28 米、离汇口约 31 米的小湾。用原来的游戏内低多边形碎石与芦苇，一边留较高的芦苇丛，另一边更低、更疏，中间让碎石先于草露出来。石头下面按实际地形三角形落脚。这是景观，不新增实体障碍、采集点或游泳入口；原码头、船和湖面仍在原位置。

| 固定机位 | 原样 | 整理后 |
| --- | --- | --- |
| 岸上第一人称 | [原来的长条芦苇](screenshots/farm-k16-03-lake-eye-before.jpg) | [两丛之间的低矮碎石](screenshots/farm-k16-03-lake-eye-after.jpg) |
| 俯视整处小湾 | [原画面](screenshots/farm-k16-04-lake-top-before.jpg) | [俯视看到中间的留白](screenshots/farm-k16-04-lake-top-after.jpg) |
| 原有码头 |  | [通行对照](screenshots/farm-k16-05-dock-control-after.jpg) |

设计观察参考 [USGS 河道浅滩、缓段与河岸分层](https://water.usgs.gov/nawqa/protocols/OFR-93-406/invp9.html)、[EPA 岸边植物与碎石环境](https://www.epa.gov/national-aquatic-resource-surveys/indicators-physical-habitat-complexity) 和 [《A Short Hike》开发者的岸边体验](https://www.ashorthike.com/press/)；未导入外部素材。

### 复核

测试脚本 `tests/farm_k16_shore_pocket.gd` 使用真实 C 键第一人称与另外的固定俯视镜头。前后使用隔离测试档、同机位、同日照和相同水纹时钟。无窗口 22/22，既有溪流 24/24、湖岸 8/8。原生 Vulkan 同机位前后分别 24/24 与 27/27，前后的取样坐标、签名距离、水面和床高记录完全一致。两张溪流图各选中 475 个湿台像素，按 8 位 RGB 通道的平均绝对差计，眼高/俯视变化约 6.87/6.47；干地、对岸、段外所抽样像素均不超过 0.01。图中变化刻意很轻，这是显色的取样，不是河宽测试。北湖岸整批仍是一张表面，无附加碰撞：6,705 → 6,434 个三角形；独立重新生成前后几何，目标小湾外各处装饰面逐顶点完全一样。原码头/汇口的净距仍约 4.96/5.98 米。

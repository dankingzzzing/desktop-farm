# K30 · 会馆表情、人物动作与夜场层次

基线：K29（4ebe075）。这轮只修改角色与环境表现，保留三层动线、真实 3D 实体控制、赔率和结算。

| 轮次 | 观察 | 修改 | 验收 |
| --- | --- | --- | --- |
| 表情 | 眼睛是固定在冠面上的静态网格 | 九名员工在原面上眨眼、看工作手、对现有交互作短暂回应 | 相同第一人称机位对比；眼镜、道具、手和脸不一起变形 |
| 动作 | 三楼馆员原有抬腕，却不像在讲解眼前展品 | 空掌示意，再用木铜指示杆朝六分仪，停留后收回 | 看真实展品与杆的关系，不碰撞，不盖控件 |
| 灯光 | 灰地板与亮徽章抢视线，主吊灯只像黄铜线圈 | 夜色底、暖光台面、环形吊灯玻璃件和脚下镶边分开 | 相同站位照明与桌面可读性，不改全局曝光，不加频闪 |
| 一楼前台 | 沿真实进场路线能看到大块空白侧墙 | 挂壁式凭单柜与工作物件；与三楼豪华层保留造型区分 | 同机位照片和真实通道通过性 |

参照 [Gamble With Your Friends 开发者 Steam 页](https://store.steampowered.com/app/3892270/Gamble_With_Your_Friends/) 的分区主题和角色表达、[BioShock 开发者访谈](https://www.unrealengine.com/blog/bioshock) 的灯具与场景风格统一、[《Asha》场景作者访谈](https://www.unrealengine.com/developer-interviews/exploring-asha-go-behind-the-scenes-of-a-rookie-award-winning-game-environment) 的金属和玻璃局部高光。前台参考 [BU Hospitality Review 的历史前台格柜](https://www.bu.edu/bhr/files/2017/06/A-Fragment-of-the-Past-The-System-of-Hotel-Front-Office-Racks_Szende-Reddy_June-17-1.pdf#page=8)。[Poly Haven CC0 吊灯](https://polyhaven.com/a/Chandelier_03) 的枝状造型、尺寸与现有星环主灯不合，保留原创星环并适配切面坠件。未提取 Steam 游戏资产。

## 实机验收

- [三层员工表情](screenshots/k30-casino-velvet/staff-expressions.webp)：三处真实互动站位；首列是 K30 同姿态采样的 K29 静止眼形，而不是另一次 K29 截图。走访 108.7 米，原生 82/82、无窗口 55/55，九名员工各保持原单表面。前台接待眯眼、轮盘荷官抬眼；不暗示输赢。
- [馆员三帧](screenshots/k30-casino-velvet/curator-compare.webp)：48.3 米实走，121/121。指示杆约转 37.5°，33 相位检查手与道具接触且杆不穿进实景六分仪，停用时复位。
- [三楼观星厅灯光](screenshots/k30-casino-velvet/observatory-light-comparison.webp)：32 枚固定切面琉璃、夜色铺地与局部暖金色。18 盏灯、1 盏投影灯，与旧版相同。相同入口机位、相同招牌区域的近白像素 486→0；窗景取样中位 84→84，并非全局压暗。48.2 米实走，轮盘桌和赛马桌真实进入/退出，23/23。
- [一楼前台凭单柜](screenshots/k30-casino-velvet/register-compare.webp)：29.3 米相同路线，14/14，挂壁木柜、分格凭单、账夹和钥匙不占通道。
- [三层入口总览](screenshots/k30-casino-velvet/three-floor-entrance-compare.webp)：冻结版本 264 米，158/158，18 只手在可达站位独立可见；1280×800 与 900×600 各 66/66、43 个实体操作点可用，三层起跳保留。旧总几何组数阈值仍有 3 项超限，几何诊断 83/86；独立批次与细节上限未新增失败，不作帧率或整体亮度结论。

24 次 Godot 导入/验收全部自行退出（包括中间诊断失败），无强停，无残留调试进程，未切换前台，未改正式存档。

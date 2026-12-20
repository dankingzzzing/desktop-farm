# 农场堆肥箱 · 资产来源

- 原文件 `slatted_timber_compost_bin_cc0.glb`：3D Assets（3DAssets.dev，作者标注 AI 辅助），[Slatted Timber Compost Bin](https://3dassets.dev/assets/allotments-and-community-garden-compost-bin-slatted-be5ba898)，[CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/)。原 GLB 42,312 字节、360 三角面，SHA-256 `6df56fb428db564f2b41f23b286d56f5f7fce5839014bdad3163c60f2faa3170`。项目版将量化顶点还原到浮点并把 WebP 转为 PNG，以兼容 Godot 直接读取；保留原节点、面数、纹理像素与铰链。项目版 168256 字节，SHA-256 `e385e377e4056c1966cedec25e34759a9943c67b70c61a2aba69450b0611a692`。
- 项目沿用原木条箱体与铰链，缩放到农田小道尺度，铰链和内容分离后由真实批次状态分别驱动。新底座、五金和成熟土粒为项目原创。外部模型未加入碰撞、不作为新交互。
- 对照的 [Grab3D 木条堆肥箱](https://grab3d.com/models/props/compost-bin/) 为 CC0，但原体积高 1.89 m、13,786 三角面且处理态内容合为一种，未导入。阶段的木条、合页和翻料外形亦参考 [威斯康星大学推广部的木制堆肥箱](https://hort.extension.wisc.edu/articles/wood-3-bin-composter-do-it-yourself-compost-bin-instructions/)；未使用参考照片或图纸作为游戏贴图。
- 本轮适配未改 GLB 文件：继续实例化 CC0 木条箱与原铰链，在场景中用本项目的低对比木纹替换橘色锯齿贴图和块状把手。新增四角垫石、提手与盖下横档，将原叶片和泥块替换成有底有侧、贴近箱壁的分层土体。装料、熟成与空箱均读取同一批次；没有复制商业游戏的画面或贴图。

# 农田工蜂 · 巡护

在播种 → 田区管理 → 自动照料里，先为本区升级 II 级协作工位，再开启巡护。田边工具架旁会多一只巡护工蜂。它有自己的停靠座、绿围腰、折叠草耙和竹圈布网。原有工具架仍会翻起本次作业对应的叶片和甲虫标记。

**工蜂只演示已成功保存的工作。** 它飞到真实作业畦的边缘：有草时伸耙，有虫时伸网，两类同时发生时依次使用两件工具。未开启巡护、手动接手、失败写入和重读旧回执，都不产生一次新的飞行。机器仍遵守原全农场每 8 秒最多一单，巡护每单只处理一畦生长中的作物，不施肥、不增产。实际走到田边可见，不增加玩家碰撞。

## 三张实机图

照片来自同一次 Godot 4.7.2 / Vulkan 隔离验收。光照、工具架、农田、农作物和蜂均在游戏场景内；只用验收相机取近景。

| 停靠 | 除草 | 除虫 |
| --- | --- | --- |
| ![工蜂和工具架](screenshots/care-bee-01-dock.jpg) | ![工蜂伸草耙](screenshots/care-bee-02-weed.jpg) | ![工蜂伸圆口布网](screenshots/care-bee-03-pest.jpg) |

## 来源与验收

- 复用已适配的 [Quaternius CC0 Bee](https://poly.pizza/m/HvfIku26CK) 身体和翼铰；巡护配件和动作系桌面农场原创，未重新导入第三方文件。[许可与原文件校验](../assets/farm_worker/CREDITS.md)
- 参考 [Rusty’s Retirement · Steam](https://store.steampowered.com/app/2666510/Rustys_Retirement/) 让助手的职责可辨认，以及 [Stardew Valley 开发者更新](https://www.stardewvalley.net/stardew-valley-v1-1-changelog/) 让帮手保持固定服务范围。不提取对标游戏的资源。
- 真入口、六区地块、护草虫、失败回滚、成功重试、旧回执不重播：无窗 **80/80**；Windows RTX 4060 私有 Vulkan **83/83**（含 3 张实拍）；原工具架 **77/77**、原自动化 **67/67**。验收仅使用临时存档。

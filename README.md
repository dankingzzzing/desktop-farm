# 桌面农场 · A Little Meadow

一款用 Godot 制作的 3D 牧场经营游戏。在溪谷种田、照料动物、探索菜谱、钓鱼和交付料理订单。市场价格会随游戏日期和事件变化。

## 在 Godot 中运行

1. 克隆本仓库。
2. 将本机已获授权的《桌面农场》工程中的动物素材补到同名的 assets/animals 目录。所需文件见下节。
3. 用 Godot 4.7.2 打开 project.godot，等待首次资源导入，然后按 F5。

WASD 移动，Shift 加速，E 交互，F7 切换实地与观景，F11 切换全屏。

## 本地动物素材

牧场动物使用了 SURIYUN 的 Cute Pet 模型和纹理。公开工程保留导入配置和游戏数据。运行前需要准备项目已转换好的 GLB、配套 PNG 和 coats 子目录的贴图，保持原文件名。所需 GLB 如下。

- alpaca.glb、cat.glb、chick.glb、chicken.glb、cow.glb、dog.glb
- duck.glb、goata.glb、horse.glb、pig.glb、rabbit.glb、sheep.glb

已有完整工程的团队成员可以从原工程复制 assets/animals 中缺少的文件。Unity 素材包中的 FBX 需先转换并保留工程所用的动画名，单独下载素材包后应先完成此步骤。 [素材来源](https://assetstore.unity.com/packages/3d/characters/animals/mammals/cute-pet-96976)

## 工程入口

- scenes/main.tscn 和 scripts/main.gd 负责场景启动。
- scripts/farm_state.gd 管理存档、养殖、种植和经营状态。
- assets、shaders 存放游戏素材和着色器。启动缓存会在运行时生成。
- 字体许可文件位于 assets/ui/fonts。

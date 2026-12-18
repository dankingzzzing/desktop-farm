# 金穗会馆 · 非人角色造型素材

新版折耳兔与鸭嘴勤务员的源文件、校验值和授权见 [角色资源许可](CHARACTER_CREDITS.md)。以下两件是旧版仍保留的菌冠、花瓣配件。

实际使用的两套素材均由 **Quaternius** 创作，出自作者公开的 [Stylized Nature MegaKit](https://poly.pizza/bundle/Stylized-Nature-MegaKit-T34GZFA0fm)。两项作者发布页均标注 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)。原有九名工作人员的身体、壳体、岗位装束和动作由项目自行实现，不包含人类模型。

| 场景 | 原始模型 | X × Y × Z（归一尺寸） | 三角面 |
| --- | --- | --- | --- |
| `shelf_cap.tscn` · 层叠木生菌 | [Mushroom Laetiporus](https://poly.pizza/m/mxDOl0n6zt) · [源 GLB](https://static.poly.pizza/65e92d92-b597-4719-b759-866b8d6a8f5d.glb) | 1.000 × 0.561 × 0.808 | 3,216 |
| `petal_bloom.tscn` · 枝生花簇 | [Flower Group](https://poly.pizza/m/LqTljN6Wg2) · [源 GLB](https://static.poly.pizza/48045fd1-cc1b-410d-871e-3501db7262fd.glb) | 1.000 × 1.397 × 0.768 | 1,690 |

适配：保留原始网格和贴图 UV，缩减贴图并内嵌本地颜色材质。两件以 X 宽 1 单位归一、底部 Y=0、XZ 底部中心为装配点，随各自载体缩放，分别作为 1F 工坊技工的木生菌冠、2F 引位员的花瓣装饰。运行不需要联网、原始 GLB、编辑器或导入缓存。

源 GLB 的 SHA-256：
- Mushroom Laetiporus：`fa2de0946185aa357e7e3a7808263ba98bdeb5dbd69173042e8712a0b22e6f7b`
- Flower Group：`f15532740ff5d60bcab5ce6b53a18829a23131cbfcafb19b6e9feb2c622c9962`

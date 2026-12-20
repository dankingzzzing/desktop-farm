# 溪流 · 沿弯道的亮纹

溪流的短亮纹现在顺着河道转弯，而不是在低视角里挤成一团。缓段保留较长的细纹，浅滩仍偏碎、较快。没有改河床、岸边通路、鱼群、钓点或可涉水范围；村里池塘、饮水槽和北湖仍是各自原有的外观。

这次只替换一层细亮纹。它使用溪流网格原有的横向坐标与下游米数；新纹路与原主水纹共用一套下游时钟。浅滩的原有距离压缩没有动，并且从头到尾仍单调向下游。光纹快慢是着色参数，不是玩家或鱼受到的真实水流推力。

![浅滩以前的实机](screenshots/farm-creek-r14-riffle-before.jpg)
![浅滩现有的实机](screenshots/farm-creek-r14-riffle-after.jpg)
![紧接着下游运动](screenshots/farm-creek-r14-riffle-after-later.jpg)

[弯道原样](screenshots/farm-creek-r14-bend-before.jpg) · [弯道更新](screenshots/farm-creek-r14-bend-after.jpg) · [弯道后来一帧](screenshots/farm-creek-r14-bend-after-later.jpg)

两处都用同机位的实际第一人称岸边相机，材质对照时保持镜头、鱼、环境和秒数；比对时间帧时只推进水材质时钟。参考 [Godot 4.7 水面采样约束](https://docs.godotengine.org/en/4.7/tutorials/shaders/screen-reading_shaders.html) 与 [GPU Gems 的多尺度水面分工](https://developer.nvidia.com/gpugems/gpugems/part-i-natural-effects/chapter-1-effective-water-simulation-physical-models)，未导入外部素材。

回归入口：`tests/farm_r14_creek_glints.gd` 与 `tests/stream_detail.gd`。原生对照另加 `--r14-shots` 与 `--r14-controls=<绝对目录>`；对照目录的 `creek-before.gdshader` 是 `5b01b92` 中的原始 `shaders/water.gdshader`，不要从玩家存档中取文件。

**本轮实测**：原生 Vulkan 27/27；新无窗口 11/11、既有溪流回归 24/24。两处在间隔 0.56 秒的帧中，材质变化的匹配峰都落在下游：浅滩约 35.5 厘米、弯道约 21.3 厘米。这是两处屏幕纹样的诊断，不是测得河水或角色的速度。测试进程均已退出，用独立测试存档。

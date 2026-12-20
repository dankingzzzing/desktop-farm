# 六种圈舍动物的收料动作

靠近圈舍，不必打开菜单。成年居民状态良好、圈内确实新增了一份可收集的垫料时，可以看到其中一只短暂挪重心：鸡短促收腿，兔用后腿微蹲，奶山羊在偏后腿时轻动尾节。不是每只动物一起表演，也不需要赶在动画结束前按键。错过动作，材料仍在圈里。

| 第一人称实机 / 同机位 | 动作前 | 回执后的姿态 |
| --- | --- | --- |
| 鸡：支撑腿短促折起，圆身遮住一部分动作 | ![鸡动作前](screenshots/k22-animal-litter/chicken-before.jpg) | ![鸡挪重心](screenshots/k22-animal-litter/chicken-shift.jpg) |
| 牛：慢慢把重心转到后腿，头颈随动 | ![牛动作前](screenshots/k22-animal-litter/cow-before.jpg) | ![牛换重心](screenshots/k22-animal-litter/cow-shift.jpg) |
| 绵羊：羊毛团轮廓保持稳定，后腿小幅挪动 | ![绵羊动作前](screenshots/k22-animal-litter/sheep-before.jpg) | ![绵羊挪腿](screenshots/k22-animal-litter/sheep-shift.jpg) |
| 猪：后腿与头颈短促联动 | ![猪动作前](screenshots/k22-animal-litter/pig-before.jpg) | ![猪挪动](screenshots/k22-animal-litter/pig-shift.jpg) |
| 兔：收一下后腿，颈部轻点；没有虚构的耳朵骨骼 | ![兔动作前](screenshots/k22-animal-litter/rabbit-before.jpg) | ![兔挪动](screenshots/k22-animal-litter/rabbit-shift.jpg) |
| 奶山羊：后胯稳住，尾节与头部跟随 | ![奶山羊动作前](screenshots/k22-animal-litter/milk_goat-before.jpg) | ![奶山羊换重心](screenshots/k22-animal-litter/milk_goat-shift.jpg) |

**触发边界。** 这是圈舍库存成功落盘后的回应，不是动画产生物料。多人选时优先静立，条件相同的居民按编号轮换；不打断抱起、抚摸、休息或避雨。没有适合演出的动物就静默入库，读档不重播。不同动作约 0.86–1.28 秒，不变形缩放、不推位置，不用行走随机数，也不增加蛋、奶或收益。

**制作依据。** [《牧场物语：重聚矿石镇》官方牧场介绍](https://www.storyofseasons.com/fomt/lifeonthefarm/)按动物种类组织日常照料。本工程从中提炼的设计约束是「同样的农活，不同动物有自己的回应」；动作本身是给工程既有本地 SURIYUN Cute Pet 骨架设计的。没有从参考游戏提取模型、贴图或动作。为减小资源和性能负担，仅在触发时为一只动物创建短时姿态层，复用原模型实际具备的 Eat、Walk、Run 或 Jump 关节曲线。

**验收方法。** 在隔离临时存档加载正式农场，推进 29.5 + 0.55 秒，观察成功时圈库存、骨骼和居民选择。另以两名合格居民核对两次轮换，并检查暂停、抱起中断、读档不补播；拍摄时固定同一只动物、机位及原始待机姿态，只比较短动作的叠加层。图为正式第一人称相机采集的原始游戏画面，选取动作中段方便看腿部；小动物变化较克制，静帧最好对照看。


结果：无头 40/40；Windows RTX 4060 第一人称实机 52/52（额外 12 项检查截图写出）。六种实际导入骨架均有局部关节变化；鸡的 Eat 动作主要由根关节表现，既有 Head 通道基本静止。本次不动根骨，仅以支撑腿微动为准，不把它描述为显眼的点头。

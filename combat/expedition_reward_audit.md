# 阶段 06 准备 · 远征奖励与存档接口审查

统一远征通过 managed_expedition.gd 收集结果，由实际供应方结算。通用结果中的 rewards.status 仍为 pending_balance。剧情奖励和料理归仓已在各自现有事务中保存。

| 结果 | 当前剧情进度与奖励 | 料理处理 |
| --- | --- | --- |
| 成功撤离且线索齐全 | Map01 按旧桥规则保存章节与 100 金币。Map03 保存样本阶段并补齐实验食材。Map02 保存运输路线已恢复，蜜派实际送达时才按原有规则结算 160 金币 | 已吃部分保留消费记录，余量按批次返还 |
| 成功撤离但线索未齐 | 可以结算撤离，剧情状态保留在当前章节 | 同上 |
| 皮卡主动撤离 | 不推进剧情，不发剧情奖励 | 同上 |
| 战败或放弃 | 不推进剧情，不发剧情奖励 | 同上 |
| 加载失败 | 不推进剧情，不发剧情奖励 | 返还未使用的全部料理 |
| 进程中断 | 当前调查没有提交，恢复农场后可再次出发 | 从已保存的料理托管记录返还未吃部分 |

## 保存顺序和重复提交

1. 料理出发扣库与托管记录一起写入 Farm 存档。每次食用先记录消耗，完成结算后返还未吃部分。
2. test_expedition_service.gd 使用当前宿主内的结算缓存，拦截同一局重复结算。阶段 04 的记录恢复测试覆盖跨进程的料理重复返还。
3. moon_story.gd 的阶段或线路标记保护剧情重复奖励。阶段 03 隔离回归已覆盖三图重复提交，阶段 05 加跑该回归。
4. 未来常规远征奖励如果需要跨重启恢复，应使用持久化远征标识并在一个存档事务写入奖励与领取凭据。现有运行期编号不可作为跨会话奖励凭据。
5. 旧版 test_ledger.gd 的奖励和地图数据属于独立测试。实际奖励资格及数值列为待确定事项。

## 接口位置

- combat/topdown_prototype/expedition_hub/managed_expedition.gd
- combat/topdown_prototype/expedition_hub/test_expedition_service.gd
- combat/topdown_prototype/expedition_hub/farm_meal_service.gd
- scripts/moon_story.gd
- combat/integration/test_ledger.gd

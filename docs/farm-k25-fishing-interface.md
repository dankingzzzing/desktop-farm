# K25 · 第一人称钓鱼界面

范围：钓组提示、搏鱼操作、准备与结算键盘操作。延续 K24 的水面做法；不调整鱼群、装备效果、钓获概率、判定时限、库存与保存格式。

## 参考依据

- [Fishing Planet · Steam 官方页](https://store.steampowered.com/app/380600/Fishing_Planet/) 与[游戏的张力指标说明](https://wiki.fishingplanet.com/index.php?title=Indicators&oldid=697)：屏幕反馈应补足手上不可能感到的松紧，而不是把整个说明书压在水面上。
- [The Angler · 沉底钓开发日志](https://cotwtheangler.com/news/developer-diary-introducing-bottom-fishing/)：没有浮漂时，竿尖和辅助提示承担鱼讯；不需要画一个不存在的漂。
- [The Angler · 官方 1.1.3 更新](https://cotwtheangler.com/news/patch-notes-1-1-3/)：将可读的咬口提示与看漂聚焦拆开。农场已经有 V 看漂，这次不重复造镜头，也不复制任何美术或玩法资产。

## 分轮验收

| 轮次 | 基线问题 | 应验证的玩家操作 |
| --- | --- | --- |
| 1 · 等口与咬口 | 三种钓法共用晃动的红白漂；拟饵没出水却提示划开水面 | 浮钓、底钓、拟饵分别认得出；真咬钩才倒计时、提示左键；关闭声音仍可识别 |
| 2 · 搏鱼与点击 | 「浮漂留在绿色带」不是张力判定；重复的指引；点被动面板可能真的加力 | 横向可鼠标反牵或用键盘，纵向用相应按键；张力正常、过松、过紧不用只猜颜色；窄窗实际命中区与画面一致 |
| 3 · 准备与结算 | 界面按钮不接收焦点，Tab 被拦截；原本 Enter 的快捷动作可能与选项冲突 | 实际 Tab / Shift+Tab 与 Enter 可放流或留鱼，鼠标仍可用；保留明确告知的旧收竿规则；还原隐藏/显示 HUD 状态，不重复结算 |


## 实机截图

- 三种钓组：[浮钓近看](screenshots/k25-fishing-interface/wait_float_observe.webp)、[沉底看竿尖](screenshots/k25-fishing-interface/wait_bottom.webp)、[Q 挑动拟饵](screenshots/k25-fishing-interface/wait_lure_jig.webp)。
- 真咬口：[浮漂近看旧版](screenshots/k25-fishing-interface/before_bite_float.webp) → [新版](screenshots/k25-fishing-interface/bite_float.webp)；[沉底旧版](screenshots/k25-fishing-interface/before_bite_bottom.webp) → [新版](screenshots/k25-fishing-interface/bite_bottom.webp)；[拟饵](screenshots/k25-fishing-interface/bite_lure.webp)。
- 900×600 搏鱼：[横向旧版](screenshots/k25-fishing-interface/before_fight_horizontal.webp) → [鼠标反向或按键](screenshots/k25-fishing-interface/fight_horizontal.webp)；[纵向旧版](screenshots/k25-fishing-interface/before_fight_vertical.webp) → [只提示对应的键](screenshots/k25-fishing-interface/fight_vertical.webp)。实机卡片高度约从 439 像素减至 287 像素。同机位、同鱼讯时刻；独立运行的环境动效没有逐像素冻结。
- 900×600 键盘：[准备页焦点](screenshots/k25-fishing-interface/tackle_keyboard.webp)、[结果页焦点落在「放回水中」](screenshots/k25-fishing-interface/result_release_focus.webp)、[已放流](screenshots/k25-fishing-interface/result_released.webp)。**E／Esc 或不聚焦按钮时按回车**仍会按原规则留鱼收竿；照片只展示状态，键盘结算通过单独的真实事件测试。

![900×600：搏鱼时右侧只强调当前有效动作](screenshots/k25-fishing-interface/fight_horizontal.webp)

![900×600：Tab 选中放回水中](screenshots/k25-fishing-interface/result_release_focus.webp)

## 本地验证

测试使用独立空存档和非前台 Windows 桌面。渔获、张力与鱼讯由现有逻辑生成；不把截图当作输入或存档断言。钓鱼入口使用真实游戏场景。

| 验证 | 结果 |
| --- | --- |
| 隔离场景真实按键输入、Tab 循环、按键取消、留鱼/放流只结算一次、退出后还原 HUD | 无窗口 71/71；164 个真实 Viewport 键盘事件 |
| 独立 Windows 实机截图夹具：三种钓法、两段真实鱼势、窄窗焦点 | K24 基线 74/74；K25 80/80。测试静音；19 张游戏实拍包括 4 张基线图 |
| 旧钓鱼鱼讯测试、鼠标反牵、原第一人称溪岸/船钓 | 35/35（另有窄窗请求用例 36/36）、32/32、64/64 |
| 旧落水接触、钓组动作回归 | 15/15、23/23 |

夹具：[真实键盘与指针](../tests/k25_fishing_interface.gd) · [私有桌面截图](../tests/k25_fishing_interface_capture.gd)。

实际 900×600 / RTX 4060 的真实键鼠测试：118/118，164 个 Viewport 键盘事件（截图夹具另计）。本轮共 21 次隔离 Godot 启动均已退出，无残留、未强制结束；初次资源导入异常退出后，第二次导入成功。试验存档未用于正式游戏。

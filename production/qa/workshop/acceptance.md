# 酒水研发与营业验收

2026-12-15，Windows Godot 4.7.2.stable.official.ed1daf0bf，Compatibility 渲染器。测试使用内存账本或独立临时存档。正式存档未参与验证。

## 试玩顺序

先在[外场](desktop.png)等首单，店铺旁点「研发酒水」。拿到两份松木皮后按引导可试调松香拉格。若希望空手开局，在[研发图鉴](catalog.png)切到自由试调。进[大厅](hall.png)也能使用同一入口。

一个可复现实验是在[试调台](start.png)选落日威士忌和摇和。维持 45 ml 基酒、两块冰，用 5 ml 柠檬汁和 5 ml 糖浆做第一杯。在金色区松手可得 72 分。把柠檬汁改为 15 ml，糖浆改为 10 ml，在金色区松手可达 100 分。[品鉴图](taste.png)显示分差、建议、杯饰和预计售价。命名为「暮金海岸」后点击定稿并上架，可以在[菜单](menu.png)看到售价、耗时、偏好与累计销量。

## 验证结果

| 项目 | 范围与结果 |
| --- | --- |
| 开张与收益 | 1280、1920、4096 逻辑宽度下首杯分别在 7.9、7.9、8.1 秒售出，第五杯分别为 66.9、83.4、117.6 秒。五杯麦酒合计 48 金币、20 经营值。主动停业、旧空白档、升级快照和二轮奖励通过。 |
| 研发台 | 全部 20 款研发酒均可达满分。验证原料与等级限制、低分、重复提交、同分换杯饰、改良、菜单容量、存档过滤与资产清单。通过合成鼠标事件和悬停通知操作真实按钮，覆盖拖瓶、增减量、切手法、按杯或按钮调制、命名、上下架、试调中按 Esc。OpenGL 原生窗口另行渲染、读取画面。 |
| 两场交接 | 在大厅启动，验证旧待交付记录不发奖、微信与研发互斥、研发时营业继续、定稿与撤酒、同一顾客跨场保留、反复往返、重启后菜单与单品销量一致。 |
| 数值节奏 | 五个固定种子按脚本优先开发满分材料酒、摆桌、装饰与招募，升到五级的中位时间 20.67 分钟。此数据不代表纯挂机到五级的用时。 |

命令见[项目首页](../../../README.md)。原有 `tests/` 目录在本轮开始时已被移除，未执行历史全套回归。原生窗口测试用合成输入，不覆盖多屏 DPI、人工手感与长期挂机稳定性。背景与角色的审美及商用发布仍需人工复核。

## 美术来源与设计参考

研发台背景使用内置 imagegen 生成，保留在 [research_counter.png](../../../assets/cat_bar/environment/research_counter.png)。酒瓶、摇壶与杯子沿用项目素材，操作界面、杯内液体、冰块、杯饰、星光和经营反馈由引擎绘制。资产清单标记为待审。

参考[《回家调一杯》书目及内容介绍](https://www.megbook.com.tw/mall/detail.jsp?proID=4152059)和[公开的风味微调介绍](https://post.smzdm.com/zz/p/a3rzpodn/)，将调整配比、比较试验结果和设计新品转化为游戏机制。游戏酒型、评分数值和经营规则由本项目设计。

### 背景生成提示原文

```text
Square 1:1, full bleed original pixel art game background for a cozy cat tavern drink workshop, no UI. First-person view from behind the bar. A very broad bare warm cherry wooden bartop fills the entire LOWER 55 percent of the frame, horizontal rear edge going dead straight across at 45% from top. Leave this surface COMPLETELY CLEAR especially the entire wide middle foreground, to place draggable glassware later in the game. Subtle wood grain and bands of light. Upper 45 percent: a wide arched window centered on a luminous indigo mountain town with tiny lights, shooting star, bright crescent moon, drifting clouds at blue hour, golden lamps, lush trailing greenery, a few miniature bottle shelves at extreme edges, honeylit timber beams. On the right on the window ledge peeking curiously over the BACK EDGE of the counter a very cute tiny round cream calico cat with a teal bandana and paws resting, at about 80% x, 37% y. Center and foreground EMPTY. Hand-authored deluxe 16-bit Japanese pixel art, distinct chunky sharp pixel clusters, restrained high contrast amber, teal, deep plum shadows, luminous highlights, strong charming graphic silhouettes. No signage, no letters, no text, no numbers, no UI, no frame, no foreground props or drinks or people.
```

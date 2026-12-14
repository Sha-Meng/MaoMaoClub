# Tasks

- [x] 阅读 `AGENTS.md`、`maomao-godot`、`docs/open-spec-workflow.md`、`openspec/project.md`、相关能力规格及上一轮纯图标界面实机问题记录。
- [x] 创建 `openspec/changes/refine-cat-bar-and-phone-experience/` 中文提案、设计取舍、任务清单与 `cat-bar-scene`、`phone-wechat-simulation` 规格增量。
- [x] 实现 CatBar 大厅场景化营业核对顶栏、清晰门/研发/手机微牌、满堂彩进度说明、三只猫停业场景/店员/顾客同步及不可操作明确原因浮条（无大面板遮场景）。
- [x] 实现手机非对称工作机主页、微信带中文标签与状态点的清晰三页签、单一上下文返回导航，以及单双击、空白输入提示、长消息换行与上限、焦点释放和关闭/切场防穿透保护。
- [x] 重写微信三角色（及旅行猫扩展联系人）多主题语料、自然未听懂接话与角色专属朋友圈模板池，强化确定性防复读与活跃窗口去重，保持玩家历史与旧存档兼容。
- [x] 编写并运行 `tools/verification/check_cat_bar_and_phone.gd` 独立临时存档验证脚本，回归 `check_shared_tavern.gd` 与资产校验，在原生图形模式下导出新版大厅、手机、三人同一话题对照、朋友圈、边界交互、重载切场的纯游戏截图、连续帧与短视频核验。
- [x] 将已验证的规格增量合入 `openspec/specs/cat-bar-scene/spec.md` 与 `openspec/specs/phone-wechat-simulation/spec.md`，并将本变更归档至 `openspec/changes/archive/`。

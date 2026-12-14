## MODIFIED Requirements

### Requirement: 固定版本的策划工具

工程 SHALL 自带 GdesignerTools 1.3.0，在 Godot 4.7.2 默认启用。技术文档 SHALL 记录上游提交、兼容改动与验证方法。

#### Scenario: 首次打开工程

- WHEN 开发者用固定引擎导入工程并打开策划工具
- THEN 游戏进程、演员、关卡、技能和引导五页均可打开项目资源
- AND 首次进入演员和关卡页时使用工程配置的演员库和已绑定编辑场景的大厅关卡，不覆盖手动打开的文档
- AND 默认资源缺失时保留空页，只有明确选择生成示例时才写入示例资源

#### Scenario: 撤销关卡编辑

- WHEN 策划修改摆放后撤销并重做
- THEN 关卡的 `layout_id` 和编辑场景 `scene_path` 保持绑定

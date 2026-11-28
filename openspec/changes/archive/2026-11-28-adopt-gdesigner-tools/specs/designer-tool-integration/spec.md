## ADDED Requirements

### Requirement: 固定版本的策划工具

工程 SHALL 自带指定提交的 GdesignerTools 并在 Godot 4.6.3 默认启用。技术文档 SHALL 记录来源、上游版本、兼容改动与验证方法。

#### Scenario: 首次打开工程

- WHEN 开发者用固定引擎首次导入工程
- THEN 工具可加载，策划可从演员和关卡编辑器打开正式游戏资源。

### Requirement: 演员库驱动正式营业

桌面人物资料和 CatBar 卡座顾客原型 SHALL 来自可在 GdesignerTools 打开的演员库。编辑器稳定编号和业务存档标识 SHALL 在修改显示名后保持有效。

#### Scenario: 使用策划保存的演员

- WHEN 启动桌面酒馆或恢复人物检查点
- THEN 从演员库读取六位顾客和三位店员，保留既有角色身份、资料和轮转顺序。
- WHEN CatBar 按固定种子选择氛围顾客
- THEN 从配置的演员库选择，并使用对应角色标识和表现资源。

### Requirement: 关卡摆放驱动 CatBar 服务位置

CatBar SHALL 从 GdesignerTools 关卡读取取杯点与卡座位置。场景内的送酒目标、杯子展示与对应的氛围座位 SHALL 使用同一组位置。

#### Scenario: 移动营业挂点

- WHEN 策划保存新的取杯或卡座坐标并重新运行 CatBar
- THEN 对应的营业节点使用新坐标，送酒结算和座位租约保持有效。

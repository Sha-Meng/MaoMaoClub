## MODIFIED Requirements

### Requirement: Godot 版本固定

项目 SHALL 使用已安装的 Windows Godot 4.7.2 stable，精确构建为 `4.7.2.stable.official.ed1daf0bf`。项目版本记录、独立启动和测试入口 SHALL 对应同一构建。

#### Scenario: 验证本机引擎

- WHEN 从项目入口运行或测试
- THEN 使用与 `.godot-version` 一致的 Godot，测试报告对应实际运行版本

# OpenSpec 开发流程

## Purpose

规定开发者何时提出变更、如何核对项目约束，以及何时将经过验证的行为写入现行规格。项目自有文档与规格正文使用中文。

## Requirements

### Requirement: 非平凡改动先提出变更

涉及玩法、架构、界面、内容、构建、测试、存档、输入或工具的非平凡改动，开发者 SHALL 先在 `openspec/changes/<change_id>/` 描述目标行为，再修改运行时代码或 Godot 场景。

#### Scenario: 新增玩法系统

- **WHEN** 开发者开始新增玩法系统
- **THEN** 变更目录包含 `proposal.md`、`tasks.md` 和受影响能力的规格增量

### Requirement: 现行行为写入能力规格

实现并验收的行为 SHALL 记录在 `openspec/specs/`。待实现或待验收的目标由相应变更跟踪。

#### Scenario: 完成变更

- **WHEN** 变更已完成实现和验证
- **THEN** 将已验收行为合入 `openspec/specs/<capability>/spec.md`
- **AND** 将完成的变更归档至 `openspec/changes/archive/`

### Requirement: 实施前核对项目上下文

开展 OpenSpec 工作前，开发者 SHALL 先阅读项目上下文和相关能力规格。

#### Scenario: 准备实施

- **WHEN** 开发者开始一项非平凡任务
- **THEN** 核对 `openspec/project.md` 和 `openspec/specs/` 下对应能力的现行承诺

### Requirement: 核对版本兼容性

规格依赖的 Godot 行为、API 和工具 SHALL 与固定引擎兼容。采用更高版本的功能前须获得用户对升级的明确同意。

#### Scenario: 提出依赖引擎版本的行为

- **WHEN** 变更依赖某项 Godot API 或引擎行为
- **THEN** 在 Godot 4.7.2 stable 上核实兼容性，需升级的方案须先标明前置条件

### Requirement: Godot 版本固定

项目的设计、实现、测试、场景、构建和性能建议 SHALL 统一面向 Godot 4.7.2 stable，
精确构建为 `4.7.2.stable.official.ed1daf0bf`。版本升级 MUST 同步根约束、版本文件、
技术偏好和项目 Godot 技能，并 MUST 重新运行兼容性测试。

#### Scenario: 使用当前编辑器开发

- **WHEN** 开发者使用项目约定的 Windows Godot 编辑器打开项目
- **THEN** 编辑器版本为 Godot 4.7.2 stable
- **AND** 自动化验证使用相同精确构建的 console 程序

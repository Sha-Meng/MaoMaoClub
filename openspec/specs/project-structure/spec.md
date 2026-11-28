# 工程目录与运行入口

## Purpose

规定玩法代码、策划资源、美术源文件与项目文档的存放位置，以及应用入口和玩法模块的职责。[目录与资源索引](../../../docs/project-structure-plan.md)

## Requirements

### Requirement: 按玩法组织运行时

运行时代码和场景 SHALL 按玩法归入对应功能目录，GdesignerTools 策划资源使用正式场景或游戏进程引用的资源路径。

#### Scenario: 扩展调酒玩法

- **WHEN** 开发者扩展 CatBar 的器具交互和场景陈列
- **THEN** 调酒实现归入 `features/cat_bar/bartending/`，通过 `game_res/level/` 中的调酒台关卡读取陈列位置

### Requirement: 应用入口负责启动与路由

项目主场景 SHALL 负责启动和应用流程。桌面营业、CatBar 调制与送达由对应玩法模块负责。

#### Scenario: 启动正式玩法

- **WHEN** Godot 加载 `app/main.tscn`
- **THEN** 入口取得单实例锁并加载 `game_res/game_mode/maomao_club.tres`
- **AND** 进程配置选择玩法模块，各模块在进入和离开时管理自己的系统及场景

### Requirement: 美术源文件隔离导入

可编辑的美术源文件、制作工程和参考素材 SHALL 存放在带 `.gdignore` 的源目录。正式场景引用可导入的运行时成品。

#### Scenario: 加入制作源文件

- **WHEN** 加入桌面人物的 Blender 工程或 CatBar 的分层美术文件
- **THEN** 分别归入 `assets/source/` 或 `art_source/cat_bar/`，由相应源目录的 `.gdignore` 隔离导入

### Requirement: 设计、技术与制作文档分工

项目 SHALL 按用途分别归档设计文档、技术说明和制作管理资料。

#### Scenario: 记录核心玩法

- **WHEN** 文档描述游戏设计和核心循环
- **THEN** 将其写入 `design/`

#### Scenario: 记录技术架构

- **WHEN** 文档说明项目如何实现
- **THEN** 将其写入 `docs/`

#### Scenario: 归档计划与验收记录

- **WHEN** 文档记录待办、测试、发布、缺陷、里程碑或试玩
- **THEN** 将其写入 `production/`

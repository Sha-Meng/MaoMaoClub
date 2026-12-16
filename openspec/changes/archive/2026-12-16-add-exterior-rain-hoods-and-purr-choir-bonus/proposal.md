# Change: 新增外场雨夜过客霓虹防雨微光/寒夜暖息与「全员呼噜协奏」当班猫团队彩蛋

## Why

桌面挂机游戏的灵魂在于“经得起细看的街巷烟火气”与“摸猫正向情感回馈”：微雨夜巷里匆匆走过的街坊若能呈现防水霓虹肩线反光与寒夜呵出的细微白气，而玩家逐一顺毛令所有在岗猫咪同时打起呼噜时能触发「全员呼噜协奏」金色音符与庆贺提示，将让外场陪伴感再上一个台阶，同时严守零天际线膨胀与零主随机流偏移。

## What Changes

- 在 `TavernSimulation` 新增 `purr_choir_triggered(duty_count, center)` 信号与 `is_purr_choir_active()`（当至少有 2 只在岗猫咪且全部在岗猫咪同时处于 `is_purring()` 时激活）；当玩家点击顺毛凑齐全部在岗猫咪呼噜状态时触发协奏信号，在 `TavernLoopController` 联动和弦音效、店铺轮廓内星火与温馨提示（不改动金币或经济随机数）。
- 在 `TavernWorldView._draw_person` 为达成全员呼噜协奏的在岗猫增添金色整像素音符微标，并为微雨/夜晚时段的外场顾客绘制严格钳制在 `person_bounds(person)` 内部的霓虹防雨肩檐反光与寒夜微弱呵气白雾，提供 `has_guest_weather_detail(person)` 供自动化核验。
- 扩展 `check_exterior_hud.gd` 与 `check_idle_sales.gd` 验证全员呼噜协奏触发、雨夜顾客细节激活、`interaction_rects()` 严格零膨胀以及自动挂机确定性零偏移。

## Impact

- Affected specs: `desktop-idle-experience`, `taskbar-tavern-presentation`
- Affected code: `features/tavern/tavern_simulation.gd`, `features/tavern/tavern_world_view.gd`, `features/tavern_loop/tavern_loop_controller.gd`, `tools/verification/check_exterior_hud.gd`

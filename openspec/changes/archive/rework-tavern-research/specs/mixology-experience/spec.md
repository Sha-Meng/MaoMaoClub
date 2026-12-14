## MODIFIED Requirements

### Requirement: 新品研发代替手动送酒

玩家 MUST 能在两处试调、品鉴、定稿与维护同一份菜单。

#### Scenario: 定稿后上架

- WHEN 试调获得足够品质并满足研发条件
- THEN 首次定稿解锁新品，菜单有空位时可直接上架。菜单已满仍可保存新品，重复提交不重复扣料或产生销售。

## ADDED Requirements

### Requirement: 杯饰与经营取舍

定稿 MUST 保存杯饰。不同杯饰在客流和制作时长间取舍，菜单按酒款展示销售记录。

#### Scenario: 更换杯饰

- WHEN 玩家在相同品质下改变杯饰并重新定稿
- THEN 后续点单按新吸引力和制作时长计算，已成交的销量不变，不重复扣料。

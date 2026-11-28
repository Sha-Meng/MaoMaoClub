## MODIFIED Requirements

### Requirement: 调酒研发

CatBar 的经营进度模型 MUST 支持消耗猫薄荷叶解锁内场酒水，并把库存和已研发酒水写入 `content_unlocks` 存档分区。桌面酒摊的材料、研发与今日菜单由 `camp-tavern-economy` 定义，两者库存互不相通。

#### Scenario: 研发可解锁酒水

- **WHEN** 模型使用一份猫薄荷叶研发尚未解锁的 `starlight_fizz`
- **THEN** 材料扣除一次，酒水加入已研发列表
- **AND** 材料不足或对同一酒水再次研发时，库存保持原值

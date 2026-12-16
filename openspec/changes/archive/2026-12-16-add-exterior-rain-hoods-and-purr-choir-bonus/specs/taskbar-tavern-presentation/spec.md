## ADDED Requirements

### Requirement: 外场雨夜顾客防雨霓虹微光与寒夜呵气细节

外场顾客在微雨天气步行或候单时 SHALL 呈现整像素防水帽檐/肩线霓虹微光，并在夜间寒冷或微雨时段偶现轻微像素白气呵息；上述角色天气微细节与在岗猫呼噜协奏音符 MUST 严格钳制在对应角色既有的 `person_bounds` 包围盒之内，不得扩大 `TavernWorldView.interaction_rects()` 的桌面鼠标穿透拦截区域。

#### Scenario: 微雨夜晚观察街面顾客细节与天际线稳定性

- **WHEN** 外场处于微雨夜晚且街面有路过或候单顾客
- **THEN** 顾客轮廓内呈现柔和的防雨霓虹反光与寒夜呵气微粒，且 `interaction_rects()` 与无天气微细节时逐像素一致

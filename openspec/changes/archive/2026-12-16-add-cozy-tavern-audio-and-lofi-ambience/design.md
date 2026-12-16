# Design: 全场景程序化治愈音效与桌面免打扰混音架构

## 架构分层与所有权

遵循 `maomao-godot` 的 Layer Cake 原则：
- **Data (`TavernProgress`)**：拥有 `sfx_mode: int`（`0=静音, 1=轻柔, 2=标准`）和 `bgm_enabled: bool`，通过 `set_sfx_mode()` / `set_bgm_enabled()` 修改并发出 `changed` 信号，随 `to_data()` / `restore()` 持久化，**绝对不消耗任何 `TavernSimulation.rng` 随机数**。
- **Presentation (`TavernAudioDirector` 节点)**：只监听 `TavernSimulation`、`TavernProgress`、`TavernWorldView`、`HudView`、`CatBarController` 与 `PhoneShell` 的业务信号并发声，绝不反向修改经济或模拟状态。
- **Static PCM Cache**：所有 `AudioStreamWAV`（含 8 秒 `22050 Hz` 16-bit Rhodes Lo-Fi 循环）在首次实例化时生成并缓存在类静态字典中，外场与 CatBar 反复切场零额外 CPU 合成开销；首尾采用包络余弦淡入淡出消除循环接缝咔哒声。
- **桌面低干扰响度预算**：桌面外场默认混音比普通全屏游戏低 `6~10 dB`（轻柔档再降 `7 dB`），外场仅当开启氛围乐且摆放《赛博猫音响》时以轻柔黑胶音量播放（未摆放音响但显式开启氛围乐时提供极低声晚风和弦），大厅内场则呈现温暖完整的室内爵士酒馆氛围；当 `sfx_mode == 0` 时作为全局总静音闸门同步静音氛围乐与 `DrinkWorkshop`。

# 店长腿形与迈步修订验证

日期：2026-10-18。范围为独立店长样片，Godot 4.6.3；不迁移正式营业或其他角色。

## 本轮反馈与修正

用户对照运行画面与目标图，指出腿形仍有明显差距。本轮对照归档于 `assets/source/references/2026_10_18_manager_leg_shape/`，修订前工程和预览保留于 `assets/source/manager_blender/rejected_v3/`。

- 用内置 imagegen 重画接近伸直的腿稿，消除原画固有的 S 形屈曲。仅双腿使用新图，上半身继续使用原图。
- 校准髋点、腿长与膝点，步行周期位移从 22 调为 54 px，接触时腿向前后伸展，经过时交叉屈膝。
- 支撑后段绕脚掌前部抬跟 18°，再连续进入摆动。检测脚掌接触点锁地，允许踝点随抬跟转动。
- 起步 20.8 px、停步 26.2 px，空手/持杯共享腿部动作，仍为 8 片段、216 帧。
- 预览回绕区间扩大到 320 px，覆盖自动演示约 209 px 的行程，避免新增步幅导致演示中途瞬移。

新源稿为 `assets/source/manager_blender/extended_leg_parts_v4.png`，完整提示词见同目录 `extended_leg_generation_prompt.md`。可编辑 `manager_rig.blend` 已打包两张原稿和所有动作。

## 检查结果

| 检查 | 结果 | 证据 |
| --- | --- | --- |
| Godot 动作与控件 | 765 断言，0 失败，含不同帧率、起停、换杯、双向及控件 | `unit_report.json` |
| 真实骨骼 | 216 帧；足端误差约 0.0000544；接触点漂移与高度误差最大约 0.00000935 逻辑单位 | `rig_report.json` |
| 支撑腿伸展 | 空手/持杯接触关键帧均约 19.4° 屈膝，小于 30° 门限 | `rig_report.json` |
| 前后交替与遮挡 | 每周期两次交叉，远踝减近踝横向差约 -23.1 至 +29.1 px；近远层固定 | `rig_report.json` |
| 网格与杯子 | 216 帧可见面片反折为 0；杯相对手骨矩阵误差小于 0.000007 | `rig_report.json` |
| 实际 PNG | 216 帧无独立 alpha 岛；空手/持杯的站立→起步→行走→停步→站立连接帧像素差为 0 | `pixel_report.json` |
| Godot 实际渲染 | 330 帧、11 秒，常驻与 2.5 倍、深浅底及左右方向 | `render_report.json` |
| 资源 | 图集 1408×5184，PNG 5,447,167 字节；RGBA8 无 mipmap 约 27.84 MiB | `asset_report.json` |

原有营业与存档的基线检查为 54 用例、7314 断言通过，保留于 `regression_report.json`；本轮没有修改相关业务代码，未重复运行这组基线测试。

渲染报告平均等待约 4.76 ms、最大约 9.46 ms，包含等待渲染信号，不是独立 GPU 基准。预览总纹理约 46.27 MiB，包含字体与界面。

## 视觉自查

查看了空手/持杯各 30 帧下身、起停关键帧、同尺寸前后对照及真实 Godot 窗口。实际操作半速和深浅底，最终恢复浅底、1× 自动演示并保留窗口。

与上版相比，接触姿势的腿伸展和前后脚距更加明确，后脚有抬跟，原来持续蜷在腹下的形状已调整。近侧腿根仍有绘稿轮廓线；上半身摆臂与表情沿用样片实现，不能将技术检查通过表述为整套人物动画已达到最终美术质量。

## 查看结果

- `manager_leg_refined_v4.gif`：本轮 Godot 实际播放预览。
- `leg_refinement_comparison.png`：同尺寸修订前后对照，上为旧版，下为本轮。
- `lower_body_all_frames.png`、`lower_body_cup_all_frames.png`：完整周期。
- `start_anatomy.png`、`stop_anatomy.png`：起停姿势。
- 启动：`tools/run_manager_lab.ps1`。

当前停步仍会等待完整周期后收步，最坏约 1.87 秒；坐姿、饮酒、表情和全员迁移继续由 `adopt-authored-character-animation` 跟踪。

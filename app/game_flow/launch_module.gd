extends GDGameFramework.GameModuleBase

const MODULE_CATEGORY := GDCoreTypes.ModuleCategory.SCENE
const TICK_ENABLED := false


func on_begin_play(ctx: GDGameFramework.GameModeContext) -> void:
	var app := ctx.services.resolve(MaoGameServices.HOST) as MaoMaoApplication
	if app == null:
		report_fault(&"begin_play", "找不到启动参数。")
		return
	var target: StringName = &"cat_bar" if app.cat_bar_enabled else &"desktop"
	if not GDGameMode.current.switch_state(target, &"launch"):
		report_fault(&"begin_play", "游戏进程缺少启动状态 %s。" % target)

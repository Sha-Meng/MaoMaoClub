extends SceneTree

## 数值节奏报告：用若干固定种子跑脚本玩家，打印升级时间线和短板分布。
## 用法：Godot --headless --path . --script res://tests/balance/run_tavern_balance.gd [-- --verbose]


func _initialize() -> void:
	var verbose: bool = "--verbose" in OS.get_cmdline_user_args()
	var totals: Array[float] = []
	for random_seed: int in [17, 101, 2026, 4242, 90210]:
		var simulation := TavernSimulation.new(random_seed)
		var bot := TavernBalanceBot.new(simulation)
		bot.play(45.0 * 60.0)
		var report: Dictionary = bot.report()
		totals.append(float(report["minutes"]))
		print("seed %d: %s" % [random_seed, JSON.stringify(report)])
		var errors: Array[String] = simulation.validate_invariants()
		if not errors.is_empty():
			print("  不变量错误: ", errors)
		if verbose:
			for line: String in bot.timeline:
				print("  ", line)
			print("  最近两分钟: ", JSON.stringify(simulation.progress.summary()))
	totals.sort()
	print("满级用时（分钟）: 最短 %.1f 中位 %.1f 最长 %.1f" % [totals[0], totals[totals.size() / 2], totals[totals.size() - 1]])
	quit(0)

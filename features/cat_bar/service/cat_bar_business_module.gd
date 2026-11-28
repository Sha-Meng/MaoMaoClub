extends GDGameFramework.GameModuleBase

const MODULE_CATEGORY := GDCoreTypes.ModuleCategory.PLAYER
const TICK_ENABLED := false


func on_construct(_ctx: GDGameFramework.GameModeContext) -> void:
	provide_service(MaoGameServices.CAT_BAR_BUSINESS, CatBarBusiness.new())

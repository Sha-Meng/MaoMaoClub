# 猫猫酒馆美术指南

外场是一间香港街边酒馆，推门进入暖木与鼠尾草绿的大厅。琥珀色玻璃、米白衣袖和深色像素轮廓把两个空间联系起来。外场的电子元件集中在招牌、穿戴配件和老式设备的小指示灯。

| 场合 | 颜色与材质 | 小尺寸下优先保留的形状 |
| --- | --- | --- |
| 外场 | 深碧釉砖、栗红雨篷、琥珀玻璃和铜灯 | 珊瑚红「貓貓酒館」横招、侧挂酒字牌、左客门、右服务窗 |
| 大厅 | 深绿酒架、蜂蜜色灯光、珊瑚色卡座 | 山景窗、独立瓶形、连续台面、座位间的走道 |
| 角色 | 梅褐轮廓、奶油亮部、深绿马甲与围裙 | 耳尖、尾形、鞋底、手杯接点，以及每人一处电子配件 |
| 原料 | 蓝紫月光酒、梅紫甜酒、琥珀威士忌、浅蓝伏特加、海绿白朗姆 | 月牙、太阳、水滴、船帆和鱼形纸标；冰块用浅色阶，薄荷保留叶尖 |
| 界面 | 深青搪瓷底、奶油色纸张、黄铜镶边 | 分页小图标、实心选中边、压下的底沿、投放框和文字反馈 |

## 像素与布局

- 外立面按 352×176 原生像素导入。客门位于立面左侧，服务窗沿在第 123 行。霓虹横招、侧招和灯具以独立的发光遮罩随夜色点亮。
- 大厅底图为 480×270，在 960×540 画布上放大两倍。酒瓶留出轮廓间距，装饰优先落在台面两端。演员、拿取物和液面独立绘制。
- 室内四格角色使用 114×114 像素底稿，按 11 倍保存以匹配既有 627×627 槽位。角色图集与物件采用近邻采样。
- UI 在逻辑分辨率直接排版中文。经营页使用明亮纸质标题，调酒卡以深青签条标出配方名。手机主页用 300×100 邮筒明信片，微信用联系人头像与原有配图标识区分内容。
- UI 色值、图标和描边入口为 [TavernTheme](../../../ui/tavern_theme.gd)。深青为 `#203437`，纸色为 `#F5E6C6`，黄铜为 `#C89C61`，投放提示为 `#B4D7A4`。玻璃与服装沿用原物件色相，经色阶材质收拢高光与暗部。

## 外场制作记录

以室内角色图集为参考，按三位员工、六种顾客绘制独立站姿、岗位和社交动作。图像生成时固定同排身份、右向三分之四视角、透明留白、可见鞋底；六格饮用依次表现低持、抬杯、近唇、轻啜、下移与放回。九种体型的站姿取约 39–52 像素高度，用近邻采样放入各自的业务身高。

门店以香港街铺为题，保留中文横招与侧招、低矮条纹雨篷和可摆放两名员工的暗色窗洞。装饰单独绘制，场景与建造页共用像素贴图。材料图集每项占 20×20 像素。

[外场角色、道具与动作资源](../../../assets/tavern/README.md) · [任务栏日夜对照](../../../production/qa/neon_street/day-night.png) · [全员动作](../../../production/qa/neon_street/cast.png)

## 驿站版本的初稿记录

通过内置 ImageGen 生成下列素材，由 Godot 缩放、切片并写入运行时目录。原料图按九宫格切分，黄铜瓶塞和图形纸标用于区分液体。生成素材的人工美术与发布审阅沿用项目资产清单。

<details>
<summary>临街立面生成提示原文</summary>

[运行时素材](../../../assets/tavern/outdoor_frontage.png)

Redraw this 2:1 transparent game sprite in beautiful low-resolution hand-placed pixel art of a rural railway halt cat tavern with subtle steampunk. Precise straight-on orthographic front view, exact same full-bleed building proportions and coordinates as reference. Architecture touches image left right and bottom, little transparent negative space at roof corners only. Restrained 2D SNES style uniform square pixel clusters, large purposeful shapes, gentle colors of a pastoral hand painted animated film. Warm apricot plaster, gray teal slate roof, sage/ivory striped fabric awning, glowing honey pane window in green arched door, copper gutter, small copper brewing apparatus with pressure dial on shelf at far right, left-side climbing nasturtiums. Door at x10-28%, clear EMPTY pale nameplate at x12-28% y20-28%. Long open bar on right two thirds, service counter lip must be at y68%, front panel from y71% to bottom, abstract small gold cat paw motif. Cool deep teal recess for actors under canopy. Simple, charming, clean readable pixel silhouettes and light. No characters, NO text, no background, no cast shadow outside footprint. Keep original functional layout exactly. A transparent production game sprite.

</details>

<details>
<summary>大厅生成提示原文</summary>

[运行时素材](../../../assets/cat_bar/environment/cat_bar_hall_generated.png)

Redraw this entire exact landscape 16:9 videogame background plate, matching perspective and exact on-screen positions of all interactive architectural elements. Exceptional original hand-pixelled 2D scene, discernible square pixel clusters, 480x270 logical pixel art enlarged nearest, restrained flat shading, no dithering. Mood of a pastoral Japanese animated film, delicate botanical sage, airy blue-green painted timbers, cream plaster, warm honey wood, muted coral cushions, soft amber lamps against cool shadow. A railway-stop tavern run by cats. A compact copper steam still with one pressure dial on the far right replaces the gramophone. At center of back wall in empty rectangle show a luminous countryside window with distant rounded teal hills in peach sunset. Painted cat sign at upper left. KEEP composition precisely. Door far left x5% from y20 to 45%; shelves left and right upper third, largely EMPTY darker sage backing to display in-game bottles, very few background bottles at edges. Clear continuous honey countertop top at y36-45%, front edge at y46%, no objects on countertop; stools at y50%. Foreground left right booths centered at x16%/84% y77% and round table x50% y76%, walking aisles clear. A quiet cozy lived-in interior with bold simple silhouette contrasts. No characters or text or UI or lettering.

</details>

<details>
<summary>室内角色生成提示原文</summary>

[运行时素材](../../../assets/cat_bar/characters/cat_roles_atlas_generated.png)

Redraw this production game sprite sheet exactly as a well-spaced square 2x2 sheet of 4 individual cats. Full transparent backgrounds across whole sheet, no shadows, no floor, no outlines around frames, no lettering. Each figure centered inside its same quadrant with 8% padding on all sides to allow slicing, same relative position/size/pose. Render in simple chunky pixel art as if SNES 48x48 pixels per figure, purposeful square clusters, compact silhouettes, clean readable eyes and clothes, very limited colors, saturated colors only for tiny brass highlights. Natural delicate cel color design, ink-blue outlines, sage fabric, buttermilk highlights, dusky peach glints. Gentle country railway tavern, hint of old brass hardware, not costumes covered in gears. TOP LEFT reserved gray charcoal tabby bartender standing upright with cream shirt, pine-green WAISTCOAT, reddish bow tie, brass pocket watch chain, holding one coupe with honey drink. TOP RIGHT cheerful ginger cat, standing in sage work apron and cap carrying serving tray. BOTTOM LEFT seated smoky lilac cat in dusty plum coat holding small cup. BOTTOM RIGHT seated slate blue office cat in cream shirt and loosened ochre tie holding small cup. Consistent small-scale character proportions, appealing expressions. No extra accessories or scene elements. All four complete from ears to feet.

</details>

<details>
<summary>手机明信片生成提示原文</summary>

[运行时素材](../../../assets/cat_bar/ui/station_postcard.png)

Asset type: very wide panoramic 3:1 illustration for a 300x100 pixel screen in a cozy game, full bleed. Rural hillside railway halt seen from outside on a bright breezy afternoon, small green enamel postbox with brass clasp and a cream envelope at the right edge, winding track and slim telegraph poles in middle distance, small coral and cream awning of tavern amid trees at left. Broad quiet painterly masses of warm sage and blue-green hills, apricot wildflowers, ivory cumulus and dusty blue sky. Fine delicacy of Japanese animation background color with precise chunky orthogonal pixel clusters in a deliberately low-resolution game painting. Restrained scale and simple forms, very little texture, no dither, no typography or letters or card border. Strong horizontal composition, intimate pastoral mood, evenly lit, no brand, no people.

</details>

<details>
<summary>九种调酒原料生成提示原文</summary>

[运行时素材](../../../assets/cat_bar/ingredients)

A production videogame inventory sprite sheet with TRANSPARENT background, 3 columns by 3 rows, exactly nine isolated sprites in nine equally sized square cells. Every sprite fully inside its own cell and centered with room around edges, no decorative grid or borders, nothing between items. A cozy pastoral railway cat tavern, subtle brass caps, ink-teal outlines, cream paper emblems with NO text. TRUE chunky 24x32 pixel art for small icons, extremely simple distinct silhouettes, 3-tone flat shading, solid pixels, matte painted glass with just one block of reflection, no fine texture, no gradients, no sparkling metal. Row 1 from left: 1. tall muted indigo blue gin bottle with a large ivory crescent moon emblem; 2. squat plum purple liqueur bottle with peach sun emblem; 3. amber orange square whiskey bottle with pale cream sun label. Row 2 from left: 4. tall icy blue slim vodka bottle with white droplet emblem; 5. pale sea-glass green white rum bottle with ivory sail emblem; 6. amber fish oil cruet with a tiny fish label and brass stopper. Row 3 from left: 7. shallow blue-green metal bucket of chunky translucent ice cubes; 8. small earthenware spice pot with three sharp mint leaves; 9. a small brown coiled animal dropping, simple cartoon silhouette, no face. Consistent front view and relative scale within each cell, do not add any characters, typography, floor or cast shadows. Nine items total, room to slice and display them independently.

</details>

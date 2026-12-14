# DIABLO II · 重生（程序化 3D 重制）

用 **Godot 4.7（Forward+）** 做成的一款《暗黑破坏神 II》风格的 ARPG。
**没有任何外部下载资源**：地形、材质、3D 模型、角色骨架与动作、粒子、UI、图标、音乐、音效全部由仓库里的 Python / GDScript 代码在运行时或构建时程序化生成。

> 这是个人致敬项目，不是 Blizzard 官方作品。

## 运行

双击 `run.cmd`，或：

```
"E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe" --path E:\development\diablo2-reborn
```

首次运行请先让 Godot 生成 `.godot/` 缓存（或执行一次 `--import`，见下）。

## 操作

| 按键 | 作用 |
| --- | --- |
| 鼠标左键 | 移动 / 选中并近战、射击、交互（NPC、传送门、传送小站、储物箱、地面物品）；按住持续移动/攻击 |
| 鼠标右键 | 施放右键绑定技能（绑定为“普通攻击”时等同于左键）；按住持续施放 |
| Shift + 左键 | 原地攻击 / 不移动 |
| Q / W / E / R | 施放快捷栏绑定的技能（按 T 在技能面板里绑定） |
| 1–4 | 使用腰带格子的药剂 |
| Tab | 开关大地图（自动地图） |
| I | 背包 / 装备（在储物箱旁打开会显示储物箱） |
| C | 角色属性，按 `+` 分配属性点 |
| T | 技能面板：学习技能、绑定到左/右键/QWER |
| J | 任务日志 |
| Esc | 关闭面板 / 暂停（音量、存档、返回标题、退出） |
| Alt | 显示地面物品名称 |

## 内容与系统

- **5 个职业**：亚马逊、法师、死灵法师、圣骑士、野蛮人。每个职业 3 个技能系、共 **92 个技能**（投射物、近战、新星、闪电链、火墙/暴风雪/陨石、诅咒、召唤、光环、战吼、传送、跳跃、冲锋、旋风、恐惧、尸爆等类型都有实际战斗结算）。
- **5 幕 × 125 张地图（原作区域全部补齐）**：每个城镇（罗格营地 / 鲁·高因 / 库拉斯特海港 / 群魔堡垒 / 哈洛加斯）与野外/地下城都实时程序化生成并 3D 渲染。区域之间通过出口/传送小站/城镇传送门移动。按原作关卡结构补齐全部缺失区域：
  - 第一幕：洞穴 1-2、地下通道 1-2、地洞 1-2、塔地牢 1-5、监牢 2-3、内侧回廊、大教堂、墓穴、陵墓、秘密母牛关。
  - 第二幕：下水道 1-3（罗达门特）、石墓 1-2、亡者大厅 1-3、蛆虫巢穴 1-3、古代通道 1-2、利爪蝮蛇神殿 1-2、后宫 1-2、宫殿地下室 1-3、术士的峡谷 + 七座塔尔·拉夏古墓（真墓通往墓室/都瑞尔）。
  - 第三幕：下层库拉斯特、蜘蛛巢穴、蛛网洞穴、沼泽地洞 1-3、剥皮地牢 1-3、库拉斯特下水道 1-2、废弃神殿、废弃圣堂、遗忘圣物、遗忘神殿。
  - 第五幕：阿巴顿、阿克伦之坑、炼狱之坑、冰冻之河、漂泊者洞穴、亚瑞特山顶（远古之人）、世界之石要塞三层、世界之石大殿（巴尔）、尼拉塞克的神殿 → 痛苦之厅 → 苦痛之厅 → 沃特之厅（尼拉塞克）。
  - 出口链按原作重排：第二幕改走 宫殿 → 神秘避难所 → 术士的峡谷 → 古墓（不再是山谷直达）；第三幕经 下层库拉斯特；第五幕 血腥丘陵 → … → 亚瑞特山顶 → 世界之石要塞 1-3 → 毁灭王座 → 世界之石大殿；女伯爵移到塔地牢五层、申克移到血腥丘陵、巴尔移到世界之石大殿。所有野外/地牢（39 张）都会生成可发现、可传送的传送小站；自测会校验出口图双向连通与 125 张地图生成。
- **战斗**：命中率、闪避、格挡、暴击、物理与火/冰/闪电/毒素/魔法伤害、抗性、诅咒增伤、生命/法力偷取、击退、冰冻/减速/中毒持续伤害、精英词缀、Boss 技能（新星、闪电、冲锋、召唤、传送等）、雇佣兵与召唤物 AI、药水、掉落与拾取。
- **装备**：白/魔法/稀有/暗金/套装品质，随机词缀、需求（等级/力量/敏捷）、耐久与价值、未鉴定物品、商店买卖、赌博、储物箱、腰带、10×4 背包。
- **任务（27 条）**：主线 9 条（邪恶洞窟 → 血鸦 → 寻找凯恩 → 遗忘之塔 → 安达利尔 → 都瑞尔 → 墨菲斯托 → 迪亚波罗 → 巴尔，逐幕解锁；胜利后解锁噩梦/地狱难度）。原作的 18 条支线任务补齐，带任务物品与关卡门禁：
  - 第一幕：趁手的工具（兵营找赫拉迪克之锤交恰西）；怀特的腿（崔斯特瑞姆，母牛关门禁之一）。
  - 第二幕：罗达门特的巢穴（下水道三层，技能点 +1）；被污染的太阳（蝮蛇护符）；赫拉迪克的法杖（方块 + 国王之杖 + 蝮蛇护符自动合成，打开塔·拉夏密室）；神秘避难所（击败召唤者，开启术士的峡谷传送门）。
  - 第三幕：拉姆·艾森之书（废弃神殿，属性点 +5）；旧宗教之刃（剥皮丛林找吉德宾交奥玛斯，得稀有戒指）；金鸟（蜘蛛森林玉雕交阿尔科，生命上限 +20）；卡利姆的意志（眼/脑/心/连枷 + 方块合成）；被玷污的神殿（崔凡克最高议会；与卡利姆之意志共同开启憎恨的囚牢）。
  - 第四幕：堕落天使（绝望平原伊祖尔，技能点 +2）；地狱熔炉（火焰之河海法斯托掉落地狱熔炉之锤）。
  - 第五幕：围攻哈洛加斯（血腥丘陵申克）；营救山中的野蛮人（冰冻高地/亚瑞特高原 3 名被囚禁野蛮人）；冰之囚（冰冻之河用解冻药剂救安雅，得抗性卷轴）；哈洛加斯的背叛（沃特之厅尼拉塞克，安亚发布）；仪式的通道（亚瑞特山顶远古之人，开启世界之石要塞）。
  - 任务物品：赫拉迪克之锤/方块/国王之杖/蝮蛇护符/赫拉迪克的法杖/卡利姆之眼·脑·心·连枷·意志/拉姆·艾森之书/玉雕/吉德宾/地狱熔炉之锤/怀特的腿/抗性卷轴。地面任务物品带金色光柱和常显名称，不能出售；集齐部件自动合成（方块保留）。专家模式（死亡删除存档）。
- **存档**：8 个存档位（JSON，位于 `user://saves/`），切换区域、完成任务、购买/学习时自动保存。
- **渲染**：程序化 PBR 贴图（反照率 + 法线 + 自发光）、地形 splat 混合着色器、水面/岩浆着色器、Forward+ 实时光照与阴影、SSAO、体积雾、ACES 色调映射、泛光、景深外后处理（锐化/暗角/颗粒/色差/受伤红晕）。植被、树木、石柱、墓碑、帐篷、营火、传送门、小站等几十种道具均由顶点/网格代码搭建。
- **角色与动画（v2 升级）**：英雄/NPC/类人怪物全部改用 v2 建模：放样（loft）雕刻的头骨/五官（眼白+虹膜+瞳孔、眉弓、鼻、唇、耳、胡须/刘海/马尾等多股发束）、有肌肉/甲片轮廓的锥形四肢、分指手掌、带鞋底与靴筒的靴子；按职业区分甲胄体系（板甲/皮甲/法袍/赤膊/毛皮/破布/绷带/骷髅/恶魔），含分层护肩、胸甲、裙甲、罩袍纹章、披风、箭袋、法杖宝珠、盾牌凸饰与十字纹等细节。动作控制器改为姿态混合（平滑阻尼）+ 解析式两骨腿部 IK（脚落地不滑步、下蹲/前冲时膝自动弯曲）+ 攻击三变体（横斩/劈砍/突刺，可连段轮换）+ 弓手拉弓与释放 + 施法起手/推掌/收势 + 受击后仰 + 两段式倒地（屈膝→后仰倒下带弹回）+ 披风/马尾弹簧次级运动；Actor 转向也改为平滑转体。骨骼网格按“关节+材质”合并，并用模板缓存实例化以保持性能。
- **训练木人**：每个城镇（罗格营地等）出生点旁放着可攻击的木质训练木人（草帽、麻袋头、胸口同心圆靶、横臂麻手套、稻草裙、十字木底座）。左键点它即进入战斗目标：普攻与技能都能打、佣兵/召唤物不会主动打它；受击闪白+弹簧晃动、飘伤害数字；名字与血条常显；不会死，血打空后自动回满并提示「木人重置」；不掉落、不给经验、不计任务。
- **程序化树木 v2**：树皮换成纵向沟壑贴图；橡树/秋叶橡树=弯曲树干 + 5 根板根 + 4-5 条主枝（各有 2 条副枝）+ 每枝一簇随机朝向的叶卡；松树/雪松=11 层下垂松枝（每层 4 主枝 + 3 短内枝，不再用叠锥）；枯树/雪枯树=递归三级弯曲枝杈；棕榈=12-15 片弓形羽叶（含枯叶）；沼泽树=板根 + 深色叶冠 + 垂挂苔藓卡；灌木=叶簇+花。新增 `card_leaves/card_leaves_gold/card_leaves_dark/card_pine_bough(_snow)/card_palm_frond(_dry)/card_moss` 贴图（生成脚本 `tools/gen_cards2.py`，含新 bark 贴图）；每棵树按材质合并成约 5 个 MeshInstance，每类树保留 8 个缓存变体，进图耗时仍约 0.5-0.7 秒。
- **环境塑造 v2（五批升级）**：
  1. **光照/氛围**：重调雪地（不过曝）、地狱（去全红、熔岩自发光边缘）、洞穴/地牢（可读性、更亮的英雄灯）；接入 `WorldDB` 里定义多年的 `biome.particles`（雪 / 落叶 / 飘尘 / 火星 / 沼泽萤光，跟随英雄的 GPU 粒子）；`biome.modulate` 参与地面着色；地牢/洞穴沿墙自动挂火把（每区最多 16 支，带真实光源）并在出生点保底 2 支；城镇灯柱 / 房屋门窗光源。
  2. **地形**：地形 shader 加第二套旋转/偏移采样 + 细颗粒噪声破平铺；每 2 米高度叠加一次低频山脊/土丘起伏（保留出生点与道路平缓）；水岸湿边+泡沫线、熔岩岸焦黑边+发光裂缝（顶点色蓝通道传岸线权重）；沙/雪/沼泽/地狱/码头加干草、雪草、芦苇、灰烬草丛（MultiMesh）；程序化地面贴花（落叶/苔藓/脚印/裂纹/血迹/焦痕，`tools/gen_decals.py` + `MatLib.decal`）。
  3. **城镇**：`_gen_town` 真正铺出广场（biome.second 铺装）；新增房屋（营地木屋/沙漠平顶+圆顶+遮阳棚/码头苔石木屋/堡垒垛口塔楼/北地雪顶+烟囱）、市场摊、灯柱、木栅/石墙环带（道路留缺口）、补给堆、武器架、横幅；每条街有 6-7 栋建筑 + 4 摊 + 5-6 灯；城镇镜头稍拉远；建筑按 3x3 占位并寻路阻挡。
  4. **环境叙事**：野外每图 3-5 处小景（断墙、石拱门、废弃营地、倒木树桩、符文石阵、墓群、方尖碑）；地牢墙挂破布幡/骷髅战利品；地面贴花按生态成套分布。
  5. **动态/声音**：植被叶卡改用风摆着色器 `shaders/foliage.gdshader`（按 UV 高度加权摆动，树/草/棕榈/苔藓不同幅度）；程序化环境底噪 `tools/gen_ambient.py` 生成森林/沙漠/丛林/雪原/地狱/地牢/城镇 7 条循环环境音，按区域自动淡入切换。
- **音频**：7 首程序化音乐（标题/城镇/野外/地下城/Boss/沙漠/地狱 等）+ 约 50 个音效。

## 技术结构

```
main.gd / main.tscn      入口、标题 ↔ 游戏切换、调试/截图/自测场景
scripts/3d/              world3d.gd（核心世界）、actor.gd、actor_model.gd、char_builder.gd、
                         prop_factory.gd、terrain_builder.gd、env_kit.gd、mat_lib.gd、mesh_kit.gd、
                         fx3d.gd、skill_engine.gd、monster_ai.gd、ally_ai.gd
scripts/world/mapgen.gd  地图生成（野外/洞窟/营地，A* 网格、出口、道具布置）
scripts/data/            职业、技能、物品、怪物、区域、任务/NPC 数据表（纯 GDScript 字典）
scripts/core/itemgen.gd  物品生成与描述
scripts/autoload/        Assets（图集/贴图/音频清单）、Audio、Game（状态、存档、数值派生）
scripts/ui/              标题界面、HUD、背包/装备、属性、技能、任务、NPC 对话（商店/赌博/佣兵/远行）、
                         传送小站、暂停、死亡面板
shaders/                 地形、水面、岩浆、后处理着色器
assets/gen/              2D 程序化产物（图集、UI、头像、标题图、音乐/音效）
assets/gen3d/tex/        3D PBR 贴图、植物卡片、粒子贴图
tools/                   资产生成脚本（Python）+ run_godot.ps1（带超时的启动包装）
shots/                   截图与自测日志
```

重新生成全部资源（可选，仓库已带产物）：

```
python tools/gen_terrain.py   ...  # 旧的 2D 地形（仅参考）
python tools/gen_tex3d.py          # 3D PBR 贴图
python tools/gen_chars.py          # 2D 角色图集（标题/头像等 2D 部分仍会使用）
python tools/gen_ui.py
python tools/gen_icons.py
python tools/gen_audio.py
```

## 自测与截图（开发用）

```
# 重建 Godot 全局类缓存
"E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path E:\development\diablo2-reborn --import

# 无头自测：标题/面板 UI、125 张地图生成、出口图双向连通、39 张野外/地牢小站落点、27 条任务数据校验与支线物品流程（法杖合成/被污染的太阳/金鸟/冰之囚/恰西的锤子）、战斗、掉落、任务、传送门、全部 92 个技能、存档
...console.exe --headless --fixed-fps 60 --path E:\development\diablo2-reborn -- --scenario=autotest

# 截图（自动退出；建议用带超时的包装脚本）
powershell -File tools\run_godot.ps1 -GodotArgs "--resolution 1600x900 --quit-after 300 -- --scenario=play --area=blood_moor --cls=paladin --lvl=8 --stuff=1 --mobs=3 --shot=E:/development/diablo2-reborn/shots/shot_play.png --frames=50" -TimeoutSec 90
```

调试参数：`--scenario=title|world|play|autotest|showcase`、`--area=<id>`、`--cls=<class>`、`--lvl=<n>`、`--skills=a,b,c`、`--skill_lvl=<n>`、`--stuff=1`（测试物品/金币）、`--unlock_all=1`、`--mobs=<n>`、`--cast=<skill_id>`、`--open=inv|char|skill|quest|dialog|shop|gamble|merc|stash|pause|waypoint`、`--shot=<path>`、`--frames=<n>`、`--pos=<tx>,<ty>`（把英雄传送到指定格，仅 `play`）、`--camyaw=<deg>`（相机水平角）；角色/道具特写舞台：`--scenario=showcase --kinds=hero_paladin,prop_ruin_wall,prop_house_camp --poses=idle,idle,idle --spacing=1.35 --shot=<path>`。

环境升级验证图：`shots/env2_den_of_evil.png`（洞穴提亮 + 壁挂火把）、`env3_bloody_foothills.png`（雪地修正 + 雪草/贴花）、`env3_great_marsh.png`（沼泽草丛/蕨/粒子）、`env_final_rogue_town.png`、`env_final_lut.png`（城镇广场+房屋/摊/灯柱/栅栏）、`env_final_forest.png`（落叶/落叶贴花/草簇/地形起伏）、`showcase_vignettes1.png`（断墙/石拱/营地/倒木/石阵/墓群）、`showcase_vignettes2.png`（方尖碑/墙幡/骷髅壁饰/房屋/摊/栅栏）；改版前对照见 `env_den_of_evil.png`、`env_river_of_flame.png`、`env_bloody_foothills.png`、`env_lut_gholein.png`、`env_rocky_waste.png`、`env_spider_forest.png`。

补齐区域验证图（`--scenario=play --area=<id>`）：`shots/areas_canyon_of_the_magi.png`（术士的峡谷 + 小站）、`areas_tal_rashas_tomb_1.png`、`areas_sewers_3.png`、`areas_cathedral.png`、`areas_lower_kurast.png`、`areas_tower_cellar_5.png`、`areas_frozen_river.png`、`areas_arreat_summit.png`（山顶 + 小站）、`areas_worldstone_chamber.png`、`areas_halls_of_vaught.png`。支线任务物品截图：`shots/quest_halls_of_the_dead_3.png`（赫拉迪克方块）、`quest_claw_viper_temple_2.png`（蝮蛇护符）、`quest_spider_cavern.png`（卡利姆之眼），均带金色光柱与常显名称。

角色设计对比与动画姿态表见 `shots/showcase_before.png`（旧版）、`shots/showcase_v2_heroes.png`、`shots/showcase_v2_monsters1.png`、`shots/showcase_v2_monsters2.png`、`shots/showcase_v2_poses.png`；非类人怪物 v2 见 `shots/showcase_v2_creatures1.png`（硬毛老鼠/蜘蛛/圣甲虫）、`shots/showcase_v2_creatures2.png`（血鹰/魔虫）、`shots/showcase_v2_spider.png`、`shots/showcase_v2_maggot.png`。

非类人怪物（v2）：硬毛老鼠=放样躯干+30 根背刺+长耳獠牙+刺尾，四足改为两段关节 IK 步态；蜘蛛/圣甲虫=分节八足/六足 IK（膝部外拱、对角步态摆足落地）、八眼/螯牙/纺器与甲壳鞘翅、头角、发光斑纹；血鹰=双层羽片的翅膀（8 主羽+5 覆羽）、扇尾、爪与头冠，振翅/俯冲；魔虫=10 节体节 + 环节环带 + 背刺 + 弯曲大颚/触须/牙列，行走为蛇形波动、攻击为抬头蓄力→扑咬。

训练木人特写与放置见 `shots/showcase_dummy.png`、`shots/shot_town_dummy.png`；树木改版前后对比见 `shots/trees_before_1..3.png` 与 `shots/trees_after_1..3.png`（1=橡树/松树，2=枯树/棕榈/沼泽树，3=松树/橡树/雪松）。

## 已知限制

- 画质是“程序化 3D 暗黑风”，比 2D 首版有质的提升，但**没有**达到商业 3A 的画面水准（模型由基础几何体拼装，动画为程序化摆动）。
- 合成（赫拉迪姆方块）、符文之语、珠宝、雇佣兵装备、PvP、联机、过场动画、完整第二至五幕任务文本等未实现或大幅简化；第二幕起主要是“击杀 Boss 解锁下一幕”。
- 3D 模式下的部分 2D 时代遗留资源（如旧地形/角色图集）只用于标题、头像或图标。

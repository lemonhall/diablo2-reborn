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
| Alt | 临时显示附近（30 格内）怪物名字+血条，以及地面掉落名称（按品质着色） |
| L | 切换“名称常显”：掉落名称与怪物名字/血条一直显示（写入设置，再按关闭） |
| B | 赫拉迪克方块面板（符文/宝石升级、打孔、橙色合成、洗词缀、底材升级、洗点令牌） |
| X | 切换主副武器（当前武器/盾与备用武器/盾互换） |

## 内容与系统

- **5 个职业**：亚马逊、法师、死灵法师、圣骑士、野蛮人。每个职业 3 个技能系、共 **92 个技能**（投射物、近战、新星、闪电链、火墙/暴风雪/陨石、诅咒、召唤、光环、战吼、传送、跳跃、冲锋、旋风、恐惧、尸爆等类型都有实际战斗结算）。
- **5 幕 × 125 张地图（原作区域全部补齐）**：每个城镇（罗格营地 / 鲁·高因 / 库拉斯特海港 / 群魔堡垒 / 哈洛加斯）与野外/地下城都实时程序化生成并 3D 渲染。区域之间通过出口/传送小站/城镇传送门移动。按原作关卡结构补齐全部缺失区域：
  - 第一幕：洞穴 1-2、地下通道 1-2、地洞 1-2、塔地牢 1-5、监牢 2-3、内侧回廊、大教堂、墓穴、陵墓、秘密母牛关。
  - 第二幕：下水道 1-3（罗达门特）、石墓 1-2、亡者大厅 1-3、蛆虫巢穴 1-3、古代通道 1-2、利爪蝮蛇神殿 1-2、后宫 1-2、宫殿地下室 1-3、术士的峡谷 + 七座塔尔·拉夏古墓（真墓通往墓室/都瑞尔）。
  - 第三幕：下层库拉斯特、蜘蛛巢穴、蛛网洞穴、沼泽地洞 1-3、剥皮地牢 1-3、库拉斯特下水道 1-2、废弃神殿、废弃圣堂、遗忘圣物、遗忘神殿。
  - 第五幕：阿巴顿、阿克伦之坑、炼狱之坑、冰冻之河、漂泊者洞穴、亚瑞特山顶（远古之人）、世界之石要塞三层、世界之石大殿（巴尔）、尼拉塞克的神殿 → 痛苦之厅 → 苦痛之厅 → 沃特之厅（尼拉塞克）。
  - 出口链按原作重排：第二幕改走 宫殿 → 神秘避难所 → 术士的峡谷 → 古墓（不再是山谷直达）；第三幕经 下层库拉斯特；第五幕 血腥丘陵 → … → 亚瑞特山顶 → 世界之石要塞 1-3 → 毁灭王座 → 世界之石大殿；女伯爵移到塔地牢五层、申克移到血腥丘陵、巴尔移到世界之石大殿。所有野外/地牢（39 张）都会生成可发现、可传送的传送小站；自测会校验出口图双向连通与 125 张地图生成。
- **战斗**：命中率、闪避、格挡、暴击、物理与火/冰/闪电/毒素/魔法伤害、抗性、诅咒增伤、生命/法力偷取、击退、冰冻/减速/中毒持续伤害、精英词缀、Boss 技能（新星、闪电、冲锋、召唤、传送等）、雇佣兵与召唤物 AI、药水、掉落与拾取。
- **装备**：白/魔法/稀有/暗金/套装/合成/符文之语品质，随机词缀、需求（等级/力量/敏捷）、价值、未鉴定物品、商店买卖、赌博、储物箱、腰带、10×4 背包（未实现耐久度与修理）。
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
- **怪物图鉴 v3（补齐原作 + 超越原作）**：`monsters_db.gd` 共 **104 个条目**（84 种在区域刷怪池中）。补齐原作缺失家族：干尸/大木乃伊、利爪蝮蛇/蝾螈、近战腐化罗格、血氏族羊头人、灵魂杀手、刺木巨怪、地狱女巫、骷髅法师（火球/寒冰/闪电三系）、幽光、石像鬼陷阱、复生尸兵、巨汉（Blunderbore）、怨灵/冰霜怨灵、死亡领主/地狱领主、蛛魔、毁灭仆从、骸骨领主；并新增 8 种原作没有的怪物：洞穴蝙蝠、雷蝠、墓穴猎犬、地狱犬、霜狼、熔岩魔像、沼泽潜伏者、冰霜怨灵。新增 14 个程序化模型 SPECS（viper/bat/hound/rogue_melee/skeleton_mage/gloam/wraith/gargoyle/death_lord/hell_lord/minion/magma_golem/bog_lurker/bone_warlord），远程怪新增火球/寒冰弹/闪电弹视觉与元素伤害。
- **具名超独特（44 个固定刷新）**：每个区域除随机 unique 外还会固定刷新原作的超独特/精英，如冷鸦、毕须博须、拉卡尼休、血女巫、格里斯瓦德、铁匠、皮兹·污牙、骨灰、牙皮、爬行怪、火眼、甲虫爆裂、暗长老、冷虫、尖牙、远古卡、燃烧的萨萨克、风暴之树、恩杜古、女仆萨莉娜、泥沼之王、最高议会三人（格勒布/伊斯梅尔/图尔克）、囚牢守卫三人（布雷姆/维安/马弗）、三封印 Boss（大维齐尔/迪塞斯领主/灵魂污染者）、撕魂、绝望之影、屠城者、艾德里奇、瑟斯·索克、斯纳普切、冰霜之牙、碎骨者、皮叔、毁灭者李斯特、世界之石的守门人等。超独特有固定名字/头衔、4.2 倍生命、词缀与橙色光环，部分带独立体型/配色；随机 unique 名字与头衔池也扩到 40/18 个。
- **装备与掉落 v4（补齐原作装备体系）**：物品底材共 **216 种**（含法杖、权杖、圣骑士盾、法师宝珠、死灵头颅、野蛮人头盔、亚马逊标枪/矛/弓等 22 种职业专属底材，以及 19 种可升级的扩展/精英底材）；新增 **33 符文、28 宝石（7 种 × 4 档）、珠宝、3 种护身符（小/大/超大）与 3 件暗金护身符（基德的好运、毁灭小护身符、地狱火炬）、5 种 Boss 精华与救赎令牌**；暗金 25 件。新图标（符文、宝石、护身符、珠宝、宝珠、头颅、权杖、圣骑士盾）由 `tools/gen_icons.py` 生成，图集 206 个图标。
  - **镶嵌**：白色/超强装备可能带自然孔（武器最多 3–6 孔、盾/甲 4 孔、头盔 3 孔），背包里按住符文/宝石/珠宝拖到带孔装备上即可镶嵌（装备栏里的也能拖）；物品说明显示孔位、已镶嵌内容、符文之语、无形、超强与职业限制。
  - **符文之语 37 条**：Stealth 潜行、Ancient's Pledge 远古誓言、Spirit 精神、Insight 眼光、Lore 知识、Leaf 叶子、Strength 力量、Honor 荣耀、King's Grace 国王的恩典、Black 黑色、White 白色、Memory 记忆、Nadir 天底、Radiance 光辉、Smoke 烟雾、Wealth 财富、Peace 和平、Treachery 背叛、Duress 强制、Lionheart 狮心、Fortitude 坚毅、Grief 悲伤、Oath 誓言、Lawbringer 执法者、Infinity 无限、Obedience 遵从、Crescent Moon 新月、Call to Arms 战争召唤、Heart of the Oak 橡树之心、Death 死亡、Faith 信念、Enigma 谜团、Breath of the Dying 死亡呼吸、Edge 边缘、Harmony 和谐、Melody 旋律（符文顺序、底材类型与属性写在 `items_db.gd` 的 `RUNEWORDS`）。
  - **赫拉迪克方块面板（B 键）**：3 符文→下一级符文、3 宝石→上一档宝石、打孔配方（武器 Tal+Amn+完美红宝石；防具/头盔/盾 Ral+Thul+完美紫水晶）、橙色合成（魔法装备+珠宝+符文+完美宝石 → 橙色合成装备）、洗词缀（魔法装备+3 完美宝石）、底材升级（扩展/精英：武器 Ral+Sol+完美绿宝石 / Lum+Pul+完美绿宝石；防具 Tal+Shael+完美钻石 / Ko+Um+完美钻石）、五章 Boss 精华 → 救赎令牌。
  - **其他**：超强（+5–15% 伤害/防御）与无形（伤害/防御 +50%，5% 概率）；护身符放在背包即生效（不计入储物箱）；职业专属装备仅对应职业可穿戴；**双武器切换 X 键**（把当前武器/盾换到副手，再换回来）；救赎令牌右键重置属性点与技能点。
  - **掉落**：MF 对稀有/套装/暗金有递减（600/500/250 常数，魔法不递减）；怪物额外掉落符文（随区域等级）、宝石、珠宝、魔法护身符，不受 MF 影响；**女伯爵**每次必掉 2–3 个随难度提升的符文；五章 Boss 每难度首次击杀掉落对应精华；Boss 还有概率掉暗金护身符。掉落池 110+ 区域不变。
  - **任务服务**：恰西的注入（白色/超强装备 → 稀有，每难度一次，D2 风格）、拉扎鲁克的打孔（白/超强打满孔，魔法/稀有/套装/暗金 1 孔，每难度一次）、安亚的命名（物品名加上角色名，每难度一次）；任务奖励已接入这些解锁。
  - 简化说明：单个符文/宝石的镶嵌效果按“一套统一属性”处理（原版分武器/护甲），未实现耐久修理与装备打孔数受底材限制的完整表，符文之语数值为简化版；无独立方块界面布局（配方集中在方块面板）；护身符词缀为通用池。**玩家双持、佣兵装备等保持原样**。
- **佣兵系统 v5**：`MercsDB` 定义 **10 种佣兵**：
  - 第一幕（卡夏）：罗格弓箭手（火焰箭 / 冰箭，弓/弩）；
  - 第二幕（格雷兹）：沙漠佣兵 4 种光环——力量（友军伤害 +20%+8%/级）、祝福瞄准（命中 +30%+10%/级）、反抗（防御 +50%+10%/级）、神圣冰冻（每 1 秒对周围敌人造成寒冷脉冲并冻缓 25%+等级%）；
  - 第三幕（新增 NPC 艾西亚拉）：铁狼法师火/冰/闪电三系（火球/寒冰弹/闪电弹，剑）；
  - 第五幕（夸尔凯克）：野蛮人战士（剑/斧/锤，需完成“营救山中的野蛮人”解锁）。
  - 雇佣/替换/复活按类型与等级收费；佣兵随角色升级（升级时回满生命，角色每次升级同步）；可装备**头盔 / 护甲 / 武器**（按佣兵类型限制武器种类，不能用职业专属装备，装备属性计入佣兵生命、伤害、命中、防御与攻速），可解雇或替换（装备都会退回背包）；佣兵死亡后回城找任意佣兵队长复活；佣兵页显示装备槽与可装备的背包物品、可用雇佣列表。佣兵有独立模型/配色与光环提示光。
  - 简化：佣兵没有独立技能树；沙漠佣兵四种光环不分难度全部可雇；光环只作用于英雄（单机）；佣兵升级跟随角色等级而不是独立经验。
- **早期游戏平衡（新手保护）**：
  - 区域等级 ≤3（鲜血荒地、邪恶洞窟）：**怪物数量保持原值**（鲜血荒地 26 只、邪恶洞窟 40 只），只是**只单只刷新**（不再 3 只一组）、无冠军/无随机暗金/无具名超独特（角色 <5 级时），刷新距英雄至少 12 格；
  - 区域等级 ≤8：数量保持原值、小群 1–2 只；角色 <4 级时低等级区域不出随机 unique，4 级后最多 1 只；冠军概率降到 3%（≤5 级）；
  - 普通怪前期缩放：≤3 级伤害 ×0.7、生命 ×0.85；4–6 级 ×0.82/×0.92；≤10 级伤害 ×0.92；前期 Boss 生命 ×0.8、伤害 ×0.85；
  - 怪物不再隔墙警惕（需要视线），前期仇恨范围 ×0.8；群组警报半径 7→4；脱战距离 20 格（unique/champion 26，Boss 不脱战），回巢后 2.5 秒内不再重新仇恨；
  - 新角色 **+1 初始技能点**（法师可直接学火弹接上右键默认技能），腰带预装 3 瓶初级治疗 + 1 瓶初级法力，进入游戏提示按 T 学技能、按 1–4 喝药。
- **名称显示（D2 手感）**：**按住 Alt** 临时显示 30 格内怪物名字+血条与地面掉落名称；**按 L** 切换“名称常显”（掉落名称 + 怪物名字/血条一直显示，`settings.always_labels` 会存盘，再按 L 关闭）。地面掉落名字按品质着色：白（普通/超强）、蓝（魔法/宝石）、黄（稀有）、金褐（暗金）、绿（套装）、橙（合成）、金（符文之语）、橙黄（符文）；任务物品常显并带光柱。标题页提示已加入 Alt/L。
- **状态可视化（v6）**：白骨装甲 buff 生效期间，角色四周有最多 **7 根小块白骨绕着飞**（两层反向旋转轨道：外圈 4 根、内圈 3 根，各自上下浮动并自转，随角色移动）；骨头的可见数量随剩余吸收量减少（`可见数 = ceil(7 × 当前吸收 / 初始吸收)`，吸收耗尽自动碎甲并移除 buff 与运行时加成，提示“白骨装甲被击碎了”）；左上角白骨装甲只保留图标，不再显示秒数。**召唤物也显示在左上角**：按类型聚合显示图标 + 数量 + 剩余秒数（骷髅复生/黏土石魔/重生/女武神，例：`45s ×2`、`60s ×1`），倒计时取该类型剩余时间最大值。
- **调试器清理（第二批 52 条）**：消掉整数除法警告（地图生成 w/2、h/2 改 `int(x / 2.0)`，格数/尺寸计算、时间格式、DEX 防御、ilvl/2 等）；把遮蔽 Node/Object 内建成员的 `name`（assets 5 个函数、audio 2 个、world3d 局部）、`tr`（char_builder/mapgen/ui_theme）、`show`（actor）、`mi`（mesh_kit.attach）、`seed`（mesh_kit.rock/rock_mesh）改名；`_cols`/`_rows` 局部删除；`tmpl` 内部块改名 `cached_tmpl`；删除未使用的 `_shader_cache`/`_env_cache`/`_label_mat` 与局部 `total`/`side`/`ed_bonus`；mesh_kit 去掉 float→int 的窄化转换；world3d 传送回城参数的 Vector3/null 三元改为 if 语句。
- **调试器清理**：清除 GDScript 未使用参数、局部变量、私有类变量、循环变量警告，修复 4 处不兼容三元运算（INCOMPATIBLE_TERNARY）与 2 处变量遮蔽（shadowed variable）；修复 `prop_factory` 将已挂在父节点的 OmniLight 再次 `add_child` 的运行时报错（Can't add child ... already has a parent）。autotest 全绿。
- **可开启宝箱（爆一地版）**：地牢/洞穴等带 `chest1` 的区域宝箱左键可开：独立 `Lid` 绕后沿翻转打开（Tween 0.38s）+ 金色光效 + 34 粒金色粒子爆发 + 头顶标签「宝箱」→「空宝箱」；**开箱音效重做**（`tools/gen_audio.py` 的 `sfx_chest()` 生成 `assets/gen/audio/sfx_chest.wav`，2.05 秒分层：铁锁扣点击 → 木铰链吱呀（带 stick-slip 抖动、音高随盖子抬起升高）→ 气流/木头低鸣 → 盖子撞后背板闷响 → 金币撒落的高频叮当 → 宝箱闪光铃音 + 短混响）。战利品：**2–3 堆金币** + **3–5 件装备**（+130 MF）+ 55% 额外一件高 MF（+260）装备 + 1–2 瓶治疗药 + 1–2 个宝石/符文/珠宝/护身符；散落在箱子四周（可达的空格内保留散落偏移，不再全挤在格子中心）。每个宝箱只能开一次。autotest：`chest detect=true opened=true loot=10 rich=true lid_open=true no_double=true`。截图 `shots/chest_open.png`。
- **佣兵语音交互（耳机说话 + TTS 回话）**：HUD 聊天框新增语音：按住 **V**（或输入框左侧「按住说」按钮、松开即发送）→ `AudioStreamMicrophone` + `AudioEffectRecord`（16-bit，独立静音总线 `MercVoiceMic`，audio/driver/enable_input=true）录到 `user://voice/merc_input.wav` → `tools/voice_bridge.mjs`（本地 HTTP 127.0.0.1:8790，游戏正常游玩时自动拉起、退出时杀掉）→ ffmpeg 转 16k 单声道 → **本地 SenseVoice（sherpa-onnx 常驻识别器，模型取自 `~/.dsh/speech-to-text/sensevoice/models`）** → 文本自动填入并发送；回复由 **edge-tts**（默认 `zh-CN-XiaoyiNeural`、`+8%`，mp3 缓存）合成，网络不可用时回退 Windows SAPI（Huihui）→ ffmpeg 转 mp3 → Godot `AudioStreamMP3` 播放。聊天框左上「语音 开/关」切换播报；输入发送后自动释放焦点，方便直接按 V 说话。语音相关配置在 `user://merc_ai_config.json`：`voice_bridge`、`asr_language`、`speech_enabled`、`speech_voice`、`speech_rate`（也支持环境变量 `MERC_VOICE_BRIDGE` / `MERC_ASR_LANG` / `MERC_TTS_VOICE` / `MERC_TTS_RATE` / `MERC_SPEECH_ENABLED`）；桥的依赖可用 `VOICE_SHERPA_ADDON` / `VOICE_MODEL_ROOT` / `FFMPEG_PATH` / `VOICE_EDGE_TTS` / `MERC_NODE` 覆盖。桥端点：`GET /health`、`POST /stt`（WAV bytes）、`POST /tts`（JSON）。**麦克风设备与静音保护**：聊天框「设置」新增麦克风下拉（`AudioServer.get_input_device_list()`，保存到 `mic_device` / 环境变量 `MERC_MIC_DEVICE`，切换时 `AudioServer.set_input_device()` + `set_input_device_active(true)`）；录音停止后先算 PCM16 峰值，**峰值 < 200 视为没收到声音**，不再送去识别（否则 SenseVoice 会把静音幻觉成“我。”之类），而是提示“麦克风没有声音（峰值 N）：检查耳机/麦克风是否静音、Windows 默认输入设备，或设置里换一个设备”；语音桥 `/stt` 也有同样的静音保护。实测本机默认输入 `Default`→`麦克风 (UGREEN USB MIC-CM727)` 录到 2.45 秒全零，而 `麦克风阵列 (英特尔® 智音技术)` 有信号（峰值 139），所以默认麦静音时需要在下拉里换设备或取消静音。autotest：`merc_chat … voice=true silence_guard=true`。命令行实测：SenseVoice 识别 SAPI 合成测试音频得「艾琳守在这里，别乱跑。」；edge-tts 生成 3.0 秒 mp3。autotest：`merc_chat … voice=true`。截图 `shots/merc_voice.png`。（当前终端无法自动验证真实耳机录音，需在游戏里按住 V 实测；失败时看语音桥/麦克风权限。）**监听/回声修复（2026-12-16）**：在 Godot 4.7.2 上实测 `AudioServer.set_bus_send(bus, "")` 并不能阻止总线到达 Master（测试音：bus_peak == master_peak），所以之前录音时玩家会从音响听到自己的声音（侧音监听 sidetone/声反馈，和 TTS 叠加后变成回授啸叫）；现在明确 `AudioServer.set_bus_mute(bidx, true)`（实测静音后 `AudioEffectRecord` 仍录到同样的峰值）。同时 PTT 改为半双工：按住 V 时若 TTS 正在播报立即打断（barge-in），录音/识别期间不再启动新 TTS，取消中的 TTS 响应按 generation 丢弃，避免她自己的声音被麦克风录回 DeepSeek 形成回声循环。

- **佣兵事件记忆（文字版眼睛 + 记忆工具，silent memory）**：`scripts/ai/merc_memory.gd`（`MercMemory`）。游戏里真实发生的事件会自动写进她脑子里的记忆，但**不会调用 LLM、不触发回复、不弹聊天消息**；只有下一次聊天时才拼进 system prompt。两层存储都在 `Game.character["mercenary"]["memory"]`（随存档保存；只在已雇佣且存活时记录；新雇佣从空白开始；`get_game_state` 也返回当前记忆块）：
  - **events（会衰减）**：`world3d._kill_actor` 普通击杀按 45 秒/同区域合并（`击杀了 X ×N`）；精英/冠军/首领单独记，带**最后一击归属**（你/我/召唤物）；`world3d._drop_item_at` 记稀有及以上掉落（普通/魔法/金币忽略）；`Game.gain_xp` 升级；`_hero_death` 玩家倒下（180 秒内同区域合并次数，带击杀者）与 `resurrect_hero` 复活；`_hero_update` 玩家低于 20% 生命的濒死（45 秒节流）；佣兵倒下（`_kill_actor` 佣兵分支，合并 180 秒）、复活（`Game.revive_mercenary`）；佣兵自动喝你的药（`_update_merc_potions`，90 秒合并，记当时生命%）；任务接取/目标完成（`start_quest`/`_complete_objective`，`_finish_quest` 同时记事件+里程碑）。艾宾浩斯式强度 `0.5^(age/half_life)`：普通击杀 8 分钟、稀有掉落/升级 45 分钟、精英/套装 12 小时、首领/暗金/符文之语/任务物品 30 天；强度 <0.05 剪掉、<0.12 不展示；最多 80 条、每次展示 12 条事件，共 1400 字符。
  - **milestones（永久，不衰减，最多 80 条）**：首次击败每个首领（`boss_<id>`）、首次击败精英、首次见到暗金/套装/高级符文（Pul 及以上 `first_high_rune`）、首次合成每个符文之语（`runeword_<id>`）、首次装备暗金武器（`first_unique_weapon`）、首次踏入每一幕（`act_<n>`）、首次到达城镇（`town_<id>`）、点亮小站（`wp_<id>`）、首次见到每个 NPC（`npc_<id>`）、雇佣（`hired`）、完成任务（`quest_<qid>`）。渲染按 importance 优先、再按时间，最多展示 10 条里程碑 + 12 条最近事件（1400 字预算）。
  - **`remember_this` Agent 工具**：玩家分享个人喜好/经历/称呼/约定/共同经历，或明确说“记住…”时，她可以在回答前调用，把一条 `note` 写进记忆（`text` 简短中文；`importance` 2/3/4；回调 `_tool_remember`）。每轮最多 1 条（`_turn_note_used`），每天最多 8 条（`NOTE_DAILY_CAP`），同文 5 分钟内去重；权限门放行 `remember_this`。普通闲聊/临时状态不调用。
  - system prompt 的记忆块按 `【一直记得的事】` / `【最近记得的事】` 两段给出，带相对时间、区域与事件；指令要求她“不要主动逐条汇报，只在玩家聊到时自然带过；太久远的小事已经记不清了”。
  - autotest：`AUTOTEST merc_memory kill=true boss=true drop=true trivial_ignored=true decay=true silent=true context=true`、`AUTOTEST merc_memory2 milestones=true note=true tool_limit=true death=true potion=true quest=true explore=true self=true gear=true context=true`。
- **佣兵自然语言战术指令（Agent tools）**：给 OpenAgentic 注册了 6 个战术工具，玩家在聊天框用自然语言下命令，Agent 自己决定调用哪个工具，再由 `AllyAI` 把指令落到佣兵身体上：`merc_follow`（跟上/回来/自由行动）、`merc_hold`（守在这/原地待命，记录脚下锚点）、`merc_defend`（保护我/贴身防守，只在英雄 6.5 格内接敌）、`merc_attack`（冲上去/主动进攻，22 格内主动索敌，可带 `duration_sec`）、`merc_focus`（集火：`pick=hero_target/nearest/strongest/ranged`，锁定目标直到倒下，可带 `duration_sec`）、`merc_regroup`（撤回来/别打了，回英雄身边并暂时停手 6 秒）、`merc_clear`（把全图都清理掉/全图清理/扫图/带骷髅把怪清干净：佣兵当队长带所有召唤物全图索敌清理，途中自动拾取掉落物——金币/装备→玩家背包、药水→腰带；背包满时留在地上不刷屏；清完自动恢复跟随；切换区域重置为 follow）、`merc_sell_junk`（把背包里低价值物品卖掉换钱/清背包/卖破烂）：`scripts/ai/merc_trader.gd`（v2 更主动）：先用玩家已有的鉴定书页/鉴定之书鉴定未鉴定装备（每件耗 1 次）；普通/魔法/稀有装备按商人收购价不超过 `200 + 玩家等级×30`（最高 3000）就卖，空孔/无形也可卖；暗金/套装每种只留价值最高的一件，其余重复全卖；带镶嵌物/符文之语/手工/有自定义名/任务物品/护身符/珠宝/符文/宝石/药水/卷轴一律保留，未鉴定且无鉴定书页的也留着。按 `ItemGen.sell_value` 直接给金币，只动 `inv`，不碰装备/腰带/仓库；佣兵未雇佣或倒下时拒绝。指令存在 `Game.character["mercenary"]["order"]`（`mode/pick/target_id/anchor/until/rev`，进存档）；`AllyAI._update_merc` 按模式筛选目标/回锚点/锁目标/停火，指令变化或目标死亡自动清目标，切换区域时把 hold/focus/regroup/clear 重置为 follow；全图清理时 `AllyAI` 的召唤物分支改为跟佣兵走并攻击佣兵的当前目标（佣兵是队长）；权限门放行 `get_game_state` 与 `merc_*`。系统提示和 `get_game_state` 都带「当前战术指令」，Agent 被要求：玩家下战术命令时必须调工具而不是嘴上答应，工具执行后用角色口吻简短确认；普通闲聊不调工具。实测：`AUTOTEST merc_orders focus=true hold=true`（`merc_chat` 也校验 6 个工具已注册、提示含战术指令说明）。
- **佣兵聊天 `no_output` 修复（2026-12-16）**：`deepseek_chat_provider.gd` 用 Godot 4.7.2 的 `HTTPClient` 直连 `api.deepseek.com` 时，域名解析可能先拿到不可达的 IPv6，连接停在 `CONNECTING` 直到 15 秒 `connect_timeout`。现在先 `IP.resolve_hostname(host, TYPE_IPV4)` 用 IPv4 连接，TLS 仍用原域名做 SNI/证书校验（`TLSOptions.client(null, host)`），并显式带 `host:` 头；实测同一会话从超时变为约 7 秒内正常返回。另修复 `addons/openagentic/runtime/OAAgentRuntime.gd` 的 GDScript lambda 捕获 bug：回调里给 `provider_error`（String）赋值不会传回外层，导致所有 provider 错误都被显示成 `no_output`；改成存 `provider_error_box: Array`。`deepseek_chat_provider.gd` 还在无文本无工具调用时输出 `empty_output(finish=..., reasoning_chars=...)` 诊断，不再静默 `no_output`。改完需要重启游戏使脚本生效。
- **插件化（2026-12-16）**：DeepSeek Chat Completions Provider、IPv4/SNI `OAHttpConnect` 与事件记忆引擎已上移到 OpenAgentic 插件（`addons/openagentic/providers/OADeepSeekChatProvider.gd`、`core/OAHttpConnect.gd`、`memory/OAMemoryBank.gd`；上游 `openagentic-sdk-gdscript` 提交 `ebab160`）。游戏内 `scripts/ai/deepseek_chat_provider.gd` 现在只是继承上游 provider 的兼容别名；`scripts/ai/merc_memory.gd` 只保留 diablo2-reborn 的事件钩子、重要度分级与中文文案，衰减/里程碑/note 限流/渲染预算等委托 `OAMemoryBank`，记忆仍存在角色存档的 `mercenary.memory` 里。autotest 全绿。
- **佣兵存活 / 阵亡 / 自动喝药**：现在敌人会攻击队伍 1（召唤物、佣兵），所以佣兵真的会死。倒下时 `mercenary.alive=false`、HUD 提示「佣兵倒下了！回到城镇找佣兵队长复活。」；回城在佣兵队长（第一幕卡夏）对话「佣兵事务」里点「复活佣兵（N 金币）」即可满血复活，解雇/换佣兵时装备自动退回背包。**加血**：佣兵生命低于 35% 时会自动从你的腰带（优先）或背包里喝一瓶 `heal / rejuv / full_rejuv` 药水（2 秒冷却，HUD 提示「佣兵喝下了…」）；你不需要手动拖药，也不会消耗法力药剂。目前没有做手动灌药按钮。autotest：`merc_auto_potion healed=true`。佣兵等级随角色等级同步（面板里有说明）。
- **佣兵 AI 闲聊（HUD 常驻聊天框）**：不是弹窗面板，而是**游戏日常界面左侧的 HUD 小聊天框**（雇佣佣兵后自动出现，打开其他面板时自动隐藏）。按 **Enter** 聚焦输入框、输入后回车发送、Esc 收起输入；因为输入框获得焦点时游戏快捷键与鼠标点击被拦截，打字不会误触技能/移动。聊天后端借用柠檬叔自己的 **OpenAgentic Godot 框架**（`addons/openagentic/`，Apache-2.0，Godot Asset Library #4766：运行时循环、按存档+佣兵的事件溯源 JSONL 会话、SSE 流式输出、工具循环/权限门、事件回放），底层用本仓库新增的 `scripts/ai/deepseek_chat_provider.gd` 把它们转换成 **DeepSeek Chat Completions API**（OpenAI 兼容）直连，不需要 Responses 代理。默认模型 `deepseek-flash`、接口 `https://api.deepseek.com/chat/completions`；可在聊天框右上「设置」改接口地址/模型/API Key/温度（存本机 `user://merc_ai_config.json`，不进仓库），或环境变量 `DEEPSEEK_API_KEY`/`DSF_API_KEY`、`DEEPSEEK_BASE_URL`/`DSF_BASE_URL`、`DEEPSEEK_MODEL`/`DSF_MODEL`。若官方 API 提示没有 `deepseek-flash`，把模型改成 `deepseek-chat`。系统提示严格限定角色扮演（第一人称中文、1–3 句、禁止提 AI/模型/提示词/API、禁止替玩家做决定），并把当前游戏状态作为上下文（角色名/职业/等级/血蓝/金币/难度/地点/附近与全图存活敌人数/进行中与待复命任务/佣兵身份等级血量与装备/药水数）；另注册只读工具 `get_game_state` 让模型可按需刷新状态（权限门只放行该工具），其余工具全部拒绝。会话/事件按 `slot_N` + `merc_<名字>` 存在 `user://openagentic/saves/`，可回放续聊。截图 `shots/merc_chat.png`。autotest：`merc_chat hud_box=true context=true framework=true provider_conv=true`。
- **佣兵装备面板（O）**：按 `O` / HUD「佣兵 O」按钮 / 卡夏对话「打开佣兵装备面板（O 键）」打开（实现为 `inv_panel` 的 `merc` 模式）：左侧显示佣兵名 · 类型 · 等级 · 存活状态 · 生命/攻击/防御，以及 **头盔 / 护甲 / 武器** 三个装备格（只能放非职业专属装备、武器类型受佣兵限制）；右侧是主角的 40×20 背包，可直接拖装备到左侧格子穿上，右键快速装备、右键装备格/拖回背包卸下，Shift+左键快速装备。佣兵等级目前**随角色等级同步**（角色升级时她自动升级并重生，HP/伤害/光环按等级成长，面板有说明）。autotest：`merc_panel open=true drag_equip=true right_unequip=true`。截图 `shots/merc_panel.png`。
- **佣兵解锁提示细化**：卡夏对话的「佣兵事务」在未解锁时按任务进度分别提示：`q2_raven` 已完成待复命 →「血鸦已经倒下了，先点上面的『复命：姐妹们的墓地』」；进行中 →「血鸦还活着，在埋骨之地（从冰冷之原过去）」；`q1_den` 未完成 →「先清邪恶洞窟并找阿卡拉复命」；都就绪但没接 →「找卡夏接受『姐妹们的墓地』」。避免玩家误以为杀了血鸦没生效（实际是没接/没复命）。
- **召唤物仇恨修复**：怪物 AI 以前只把英雄当目标/仇恨源，骷髅、佣兵打它也不还手。现在：`MonsterAI._targets_of` 把英雄 + 存活友方（召唤物/佣兵）都列为候选，闲置索敌、近战/远程攻击、特殊技能、冰霜光环、逃跑方向都用当前目标（`tgt`）而不是写死英雄；`_raw_damage` 里对 team 2 的受击加 `MonsterAI.on_attacked`：谁打它（英雄/召唤/佣兵）就立刻转火谁、进入 chase，并按攻击者 `_alert_pack` 叫醒 4 格内同族；只有目标确实是英雄时才触发吸蓝/诅咒；亡灵复活的目标也改为当前攻击者。autotest：`summon_aggro target=true fight=true`。
- **地面拾取修复**：三处根因都处理了。① `_update_world_items` 在遍历 `world_items` 的同时对自动拾取的金币调用 `_pickup_ground_item`→`erase()`，边遍历边删数组会让循环跳过紧邻的条目，重建 `keep` 时把它们从 `world_items` 里静默丢掉——图标/名字/光柱节点还在、却不再参与点击命中（开箱爆一地后踩到金币就吞掉周围装备的幽灵物品就是这么来的）；改成遍历 `world_items.duplicate()`。② 点击命中改为屏幕空间优先（`_ground_item_at_screen`：把每个地面物品的图标/标签锚点投影到屏幕，鼠标 86px 内选最近，再退回地面 1.7 格半径），点浮空名字/光柱不再被映射到它身后的地面或宝箱。③ 掉落/可达性兜底照旧：`_reachable_free_tile_near` 用 AStar 连通性选可达落点；点不可达物品先 `_ensure_entry_reachable` 挪到脚边；空格子按偏移散落不再全挤格子中心。autotest：`ground_drop reachable=true relocated=true`、`ground_keep gold_picked_and_item_kept=true`、`chest click_pick=true`。
- **存档系统 v2**：暂停菜单「保存游戏」不再直接覆盖当前槽位，而是打开**存档位选择页**（8 个槽位；显示角色名 · 职业 · 等级 · 区域 · 本地保存时间，当前槽位有“当前”标记）。空槽位或当前槽位点击即保存；已有存档的其他槽位需**再点一次确认覆盖**；保存成功后 `Game.current_slot` 切到该槽位，返回提示“已保存到存档位 N”。暂停菜单新增**自动保存**开关（`Game.settings.autosave`，默认开）：游戏中每 60 秒、以及切换区域后约 2 秒自动保存到当前槽位（槽位 1–8），HUD 提示“已自动保存（定时/切换区域）”；切换区域、返回标题、退出按钮仍会保存；角色 stats 记录 `autosaves` / `manual_saves`。autotest：`save_ui picker=true overwrite_confirm=true autosave=true`。截图 `shots/save_slots.png`。
- **存档时间与类型标记（v2.1）**：存档文件新增 `save_kind`（`manual`/`auto`，旧存档缺省按手动）。`Game.save_game(slot, kind="auto")`：暂停菜单选槽位保存、新角色首次保存为手动；自动保存、切区域、返回标题/退出、任务完成、技能加点等自动写入为自动。`Game.save_time_text` 按本地时区输出完整 `YYYY-MM-DD HH:MM:SS`，存档列表（标题页读取存档 + 暂停菜单存档位选择）都显示「… · 手动存档/自动存档 · 2026-12-15 23:31:31」；标题列表宽度加到 1080、暂停面板 1000 以容纳时间。autotest `save_ui` 额外校验存档位 8 手动保存后 `save_kind=manual` 且时间串长 19、自动保存后 `save_kind=auto`。截图 `shots/title_slots.png`。
- **大背包 v2（40×20）**：背包与**储物箱都是 40×20（各 800 格）**；格子 29px，面板 1540×780（左列装备/属性/腰带，右侧 40×20 网格）。储物箱面板改成单大网格 + 顶部「背包 / 储物箱」页签切换（Shift+左键跨箱快速移动照旧），整理按钮在储物箱视图下是「整理储物箱」。`Game.sort_grid`（`sort_inventory`/`sort_stash`）用占用位图装填（大件优先、按行从左到右从上到下紧凑摆放，满包先按总面积预检）；拾取自动重排照旧。autotest：`inventory_big cols=40 rows=20 filled=796 overflow_rejected=true`、`stash_big cols=40 rows=20 count=800 fits_800=true sort_ok=true unique_cells=800`、`wild_pickup picked=true kept_after_town=true`。截图 `shots/inv40.png`、`shots/stash40.png`。
- **大背包 v1（10×20，已被 v2 替代）**：背包从 10×4 扩到 **10×20（200 格）**，格宽 34px、面板 1040×830，装备/属性在左、背包网格居中、腰带移到右侧；储物箱仍为 6×8。拾取地面物品（长杖/护甲等）自动整包重排后仍放不下才提示缺口尺寸；`整理背包` 按钮按大件优先、从上到下从左上紧凑装填。换区/回城后背包内容保持不变（autotest:`wild_pickup picked=true kept_after_town=true`），200 格满后新增被拒绝（`inventory20 rows=20 filled=196 overflow_rejected=true`）。
- **背包空间修正**：背包/储物箱的物品现在按真实底材尺寸绘制与命中（长杖/短杖 1×4、护甲 2×3、盾牌 2×2、靴子 2×2、戒指等 1×1；多格物品有品质色边框与居中图标），拖动残影也显示真实占格。拾取时若当前布局没有足够连续空格会自动**整包重排**（按占格面积从大到小、逐列自底向上装填），成功后提示“已自动整理背包并拾取：…”，仍放不下才提示“需要 X×Y 连续空格”。背包面板右上角新增「整理背包」按钮（游戏内 `Game.sort_inventory()`）。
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

# 无头自测：标题/面板 UI、125 张地图生成、出口图双向连通、39 张野外/地牢小站落点、27 条任务数据校验与支线物品流程（法杖合成/被污染的太阳/金鸟/冰之囚/恰西的锤子）、104 条怪物数据与 32 套模型校验/44 个具名超独特刷新、装备系统（216 底材 / 33 符文 / 28 宝石 / 37 符文之语：潜行镶出、宝石镶嵌、护身符生效、无形、职业限制、方块符文与宝石升级、橙色合成、洗词缀、打孔配方、底材升级、救赎令牌与洗点、注入/打孔/命名服务、Boss 精华与女伯爵符文掉落）、佣兵系统（10 种类型 / 雇佣扣费 / 装备与武器限制 / 光环加成 / 复活 / 升级同步 / 解雇退装备）、早期新手强度（初始技能点+腰带药水、鲜血荒地 26 只普通怪单只刷新且无 unique）、战斗、掉落、任务、传送门、全部 92 个技能、存档
...console.exe --headless --fixed-fps 60 --path E:\development\diablo2-reborn -- --scenario=autotest

# 全流程战役浸泡测试（死灵+佣兵，接/做/交任务→五幕→巴尔→秘密母牛关，循环到时限）
powershell -File tools\soak.ps1 -Hours 8            # 过夜跑法（headless，固定 60fps，默认 8 小时；日志 shots\soak_<时间>.log）
powershell -File tools\soak.ps1 -Seconds 120 -AreaLimit 2 -Boost 8 -Acts 1   # 快速冒烟（仅前 2 个战斗区域）
powershell -File tools\soak.ps1 -Hours 8 -Detach     # 后台启动，立即返回 PID 与日志路径

# 截图（自动退出；建议用带超时的包装脚本）
powershell -File tools\run_godot.ps1 -GodotArgs "--resolution 1600x900 --quit-after 300 -- --scenario=play --area=blood_moor --cls=paladin --lvl=8 --stuff=1 --mobs=3 --shot=E:/development/diablo2-reborn/shots/shot_play.png --frames=50" -TimeoutSec 90
```

**战役浸泡测试** `--scenario=soak`（别名 `campaign`，代码 `scripts/dev/soak_runner.gd`，启动器 `tools/soak.ps1`）：用测试夹具（99 级死灵、全部死灵技能 20 级、`desert_might` 99 级佣兵开局预雇、巨额生命法力、腰带测试药水）走真实任务状态机。每幕先到城镇“接任务/交任务”（调用与对话框按钮等价的 `world.start_quest` / `world.turn_in_quest`），按幕内顺序进入全部区域（等价于 `world.enter_area`），用 `merc_clear` 让佣兵带骷髅/黏土石魔清场；清完触发 Cain/野蛮人囚犯/安雅交互，自动拾取任务物品、走 `MercTrader.sell_junk()` 卖垃圾，其余非任务战利品搬进测试角色仓库避免背包堵住任务掉落；任务物品齐了会走真实 `assemble` 合成；交任务解锁下一幕，最终验证 `q9_baal` 与 `nightmare` 解锁，再打巴尔后的秘密母牛关。每个战斗区域成功、超时或报错都单独计时并写一行 `SOAK AREA ...`，每幕 `SOAK ACT_END`，整轮 `SOAK TOUR_DONE ... main_ok=... all_areas=...`；支持 `-Hours/-Seconds/-Loops/-AreaLimit/-AreaTimeout/-Acts/-Boost/-Cow/-Detach/-Windowed`。`-Boost N` 只加速我方佣兵/召唤物的移动与攻速（测试用，不动敌人与任务逻辑）。只使用测试槽 9（游戏自身任务完成会写槽 9）；正常退出会删除测试槽，不碰玩家槽 0-8。`--scenario` 下自动保存已禁用。当前脚本直接按任务计划 `enter_area`，不模拟走出口格/鼠标对话（UI 另有 autotest 覆盖）。

调试参数：`--scenario=title|world|play|autotest|showcase|soak`、`--area=<id>`、`--cls=<class>`、`--lvl=<n>`、`--skills=a,b,c`、`--skill_lvl=<n>`、`--stuff=1`（测试物品/金币）、`--unlock_all=1`、`--mobs=<n>`、`--cast=<skill_id>`、`--open=inv|char|skill|quest|dialog|shop|gamble|merc|stash|pause|waypoint`、`--shot=<path>`、`--frames=<n>`、`--pos=<tx>,<ty>`（把英雄传送到指定格，仅 `play`）、`--camyaw=<deg>`（相机水平角）；角色/道具特写舞台：`--scenario=showcase --kinds=hero_paladin,prop_ruin_wall,prop_house_camp --poses=idle,idle,idle --spacing=1.35 --shot=<path>`。

环境升级验证图：`shots/env2_den_of_evil.png`（洞穴提亮 + 壁挂火把）、`env3_bloody_foothills.png`（雪地修正 + 雪草/贴花）、`env3_great_marsh.png`（沼泽草丛/蕨/粒子）、`env_final_rogue_town.png`、`env_final_lut.png`（城镇广场+房屋/摊/灯柱/栅栏）、`env_final_forest.png`（落叶/落叶贴花/草簇/地形起伏）、`showcase_vignettes1.png`（断墙/石拱/营地/倒木/石阵/墓群）、`showcase_vignettes2.png`（方尖碑/墙幡/骷髅壁饰/房屋/摊/栅栏）；改版前对照见 `env_den_of_evil.png`、`env_river_of_flame.png`、`env_bloody_foothills.png`、`env_lut_gholein.png`、`env_rocky_waste.png`、`env_spider_forest.png`。

补齐区域验证图（`--scenario=play --area=<id>`）：`shots/areas_canyon_of_the_magi.png`（术士的峡谷 + 小站）、`areas_tal_rashas_tomb_1.png`、`areas_sewers_3.png`、`areas_cathedral.png`、`areas_lower_kurast.png`、`areas_tower_cellar_5.png`、`areas_frozen_river.png`、`areas_arreat_summit.png`（山顶 + 小站）、`areas_worldstone_chamber.png`、`areas_halls_of_vaught.png`。支线任务物品截图：`shots/quest_halls_of_the_dead_3.png`（赫拉迪克方块）、`quest_claw_viper_temple_2.png`（蝮蛇护符）、`quest_spider_cavern.png`（卡利姆之眼），均带金色光柱与常显名称。怪物图鉴 v3 模型特写：`shots/bestiary_new1.png`（利爪蝮蛇/洞穴蝙蝠/墓穴猎犬/腐化罗格战士/骷髅法师/幽光）、`bestiary_new2.png`（怨灵/石像鬼/沼泽潜伏者/骸骨领主/死亡领主/地狱领主/熔岩魔像/毁灭仆从）。装备系统截图：`shots/equip_inv_v4.png`（背包里的符文/宝石/护身符/珠宝/潜行符文之语护甲）、`equip_cube_v4.png`（赫拉迪克方块面板）、`preview_icons.png`（新增的符文、宝石、护身符、珠宝、宝珠、头颅图标）。佣兵系统截图：`shots/merc_rogue_v5.png`（卡夏的佣兵页：已雇罗格、装备槽、可装备物品、雇佣/解雇）、`merc_desert_v5.png`（格雷兹：四种沙漠佣兵光环与价格）。名称显示截图：`shots/labels_reveal2.png`（L/Alt 常显模式下，白/蓝/金/宝石色的地面掉落名称与提示）。佣兵面板截图：`shots/merc_panel.png`。佣兵 HUD 聊天截图：`shots/merc_chat.png`。佣兵语音聊天截图：`shots/merc_voice.png`。宝箱截图：`shots/chest_open.png`。存档位选择页截图：`shots/save_slots.png`。标题页读取存档（含时间与自动/手动标记）：`shots/title_slots.png`。大背包截图：`shots/inv40.png`（40×20 背包 + 真实占格 + 整理按钮）、`shots/stash40.png`（40×20 储物箱 + 背包/储物箱页签）。状态特效截图：`shots/bone_armor_v6.png`（白骨装甲护罩 + 左上角 buff 秒数 + 召唤物 45s×2 / 60s×1 计时）。

角色设计对比与动画姿态表见 `shots/showcase_before.png`（旧版）、`shots/showcase_v2_heroes.png`、`shots/showcase_v2_monsters1.png`、`shots/showcase_v2_monsters2.png`、`shots/showcase_v2_poses.png`；非类人怪物 v2 见 `shots/showcase_v2_creatures1.png`（硬毛老鼠/蜘蛛/圣甲虫）、`shots/showcase_v2_creatures2.png`（血鹰/魔虫）、`shots/showcase_v2_spider.png`、`shots/showcase_v2_maggot.png`。

非类人怪物（v2）：硬毛老鼠=放样躯干+30 根背刺+长耳獠牙+刺尾，四足改为两段关节 IK 步态；蜘蛛/圣甲虫=分节八足/六足 IK（膝部外拱、对角步态摆足落地）、八眼/螯牙/纺器与甲壳鞘翅、头角、发光斑纹；血鹰=双层羽片的翅膀（8 主羽+5 覆羽）、扇尾、爪与头冠，振翅/俯冲；魔虫=10 节体节 + 环节环带 + 背刺 + 弯曲大颚/触须/牙列，行走为蛇形波动、攻击为抬头蓄力→扑咬。

训练木人特写与放置见 `shots/showcase_dummy.png`、`shots/shot_town_dummy.png`；树木改版前后对比见 `shots/trees_before_1..3.png` 与 `shots/trees_after_1..3.png`（1=橡树/松树，2=枯树/棕榈/沼泽树，3=松树/橡树/雪松）。

## 已知限制

- 画质是“程序化 3D 暗黑风”，比 2D 首版有质的提升，但**没有**达到商业 3A 的画面水准（模型由基础几何体拼装，动画为程序化摆动）。
- 合成（赫拉迪姆方块）、符文之语、珠宝、雇佣兵装备、PvP、联机、过场动画、完整第二至五幕任务文本等未实现或大幅简化；第二幕起主要是“击杀 Boss 解锁下一幕”。
- 3D 模式下的部分 2D 时代遗留资源（如旧地形/角色图集）只用于标题、头像或图标。

## 过夜浸泡后的稳定化（2026-12-17）

- 8 小时过夜（12 tours / 1373 个区域）暴露了 32 次区域超时，其中 30 次是怪已清光但佣兵拾取收尾走了 300 秒还没结束；还产生 12 条 `Lambda capture ... was freed`。
- **清场拾取收尾**（`ally_ai.gd`）：任务物品优先于普通掉落；跳过不可达掉落；骷髅/佣兵等全部召唤物一起捡附近掉落；拾取阶段有 45 秒游戏时上限，到点结束清场并把剩余掉落留在原地提示。这修掉了第 11 轮蜘蛛森林漏玉雕导致 26/27 的问题（玉雕现在会被优先拾取），以及敌人清光后的长收尾超时。
- **延迟回调**（`ally_ai.gd`、`monster_ai.gd`、`skill_engine.gd`）：攻击/技能的前摇回调不再直接捕获 `Actor`，改为捕获 `instance_id` 并在回调里用 `world._actor_by_id()` 取回存活对象；目标在延迟期间死亡时不再打印 freed capture。
- **刷怪位置可达性**（`mapgen.gd`、`world3d.gd`）：`spawn_tiles` 用 4 邻域 flood fill 只保留与出生点连通的格子；世界侧刷普通怪、散怪、独特怪时再做 `_tile_reachable` 检查，避免把怪刷进隔离区，佣兵一直追一个到不了的目标（过夜中 `tal_rashas_tomb_2`、`throne_of_destruction` 的未清完超时）。
- **soak_runner.gd**：新增 `--stress-areas=a,b,c --loops=N` 定点复跑模式；`SOAK AREA` 增 `enemies_left` / `loot_left` / `loot_blocked`，超时增 `TIMEOUT_DIAG`（敌人剩余、可达性、剩余掉落、佣兵路径状态）。
- 验证：`AUTOTEST DONE` 全过（208 行，无 FAIL/SCRIPT ERROR）；12 个过夜超时高发区域复跑 12/12 清完、0 超时（最长 164.4s；修复前 `spider_forest` 300s 超时，修复后 164.4s 完成）；最终刷怪过滤代码复测 `jail` / `tal_rashas_tomb_2` / `throne_of_destruction` 3/3、0 超时。退出时 Godot headless Dummy 渲染器的 `RID allocations ... leaked at exit` 收尾日志仍在；本轮未重跑 8 小时完整过夜。
- **地牢墙顶 Z-fighting**（`world3d.gd::_make_wall_mesh`）：墙体主体和压顶本来都在 `h - 0.1` 结束，压顶还宽 `CELL + 0.14` 与邻墙压顶重叠，深度缓冲打架后墙顶出现条纹状破损并随镜头闪烁。改为墙身正好 `CELL`、压顶高于墙身并与底座一起内缩 `CELL - 0.06`，相邻墙只在格边相接，不再共面。修复前/后截图：`shots/acne_before_jail.png` / `shots/acne_after2_seed1.png`（`--seed=1` 是本次加的调试参数，可复现同一布局截图）。
- **道具共面自动审计**（`scripts/dev/zfight_audit.gd`，`--scenario=zfight_audit`）：对 51 类程序化道具 × 3 个 seed 汇总每个三角形的世界平面/朝向，同向同面的三角形再做 SAT 重叠检查，报告 `ZFIGHT_PAIR` / `ZFIGHT_PROP_SUMMARY`。首扫 53 个道具命中、187 对；修掉了 `tombstone1-4`（碑身/圆拱/十字架共面）、`sarcophagus`（金带走线与盖顶共面）、`barrel1/2`、`crate1/2`、`cart1`、`walltorch`、`ruin_arch`、`grave_cluster`、`obelisk`、`wall_drape`、`waypoint`、`mushroom2` 的重叠面；复扫 **51 类 × 3 seed 全部 0 命中**。以后新增道具先跑这个审计，不需要靠肉眼逐个看。

---

> **License notice (2026-12-20):** this repository is licensed under the **MIT + NO CLAUDE License (MITNC-1.0)** — see [LICENSE](LICENSE). It supersedes earlier license statements in this README. Third-party components keep their original licenses. Upstream license: https://github.com/the-shop/mitnc

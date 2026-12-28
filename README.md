# 野战工具箱 · Field Kit

给《土豆兄弟》1.2.0.4 增加五种道具。合集已经包括配重扳手，使用 [Field Kit 1.0.0](dist/SpudLab-FieldKit-1.0.0.zip) 一个包即可。使用游戏内置的 ModLoader 6.3.0，无其他前置模组。

## 在这台电脑上试玩

双击 [试玩野战工具箱.cmd](试玩野战工具箱.cmd)，等待独立工程加载。第一波商店有 330 材料，全能型角色已带冲锋枪和配重扳手。点卡片下方的价格购买，点右下角「出发」进入第二波。试玩为静音模式，每次重新开局，和 Steam 正式存档分开。

- 想看穿透和点燃，先买火柴和棱镜。冲锋枪射速高，更容易看出区别。
- 想看属性变化，买苗圃后收获从 8 变成 18，最大生命从 15 变成 13。买拳套后可在属性栏看到生命窃取和范围变化。

[首屏实测](../Brotato-Modding/local/fieldkit/profile/Roaming/BrotatoBallastLab/preview.png) · [买齐四件](../Brotato-Modding/local/fieldkit/profile/Roaming/BrotatoBallastLab/bought.png)

## 道具与取舍

| 道具 | 品质 | 一件的效果 | 基础价 | 抽取上限 |
|---|---|---|---:|---:|
| [配重扳手](src/wrench.tres) | 白 | 工程学 +2，速度 −2% | 18 | 无 |
| [玻璃苗圃](src/nursery.tres) | 白 | 收获 +10，最大生命值 −2 | 20 | 无 |
| [余烬火柴](src/ember.tres) | 蓝 | 攻击有 20% 概率点燃，基础每跳 2 伤害，共 3 跳，按 100% 元素伤害加成。远程伤害 −1 | 39 | 3 |
| [急救拳套](src/mitt.tres) | 蓝 | 近战伤害 +3，生命窃取 +3%，范围 −25 | 43 | 无 |
| [相位棱镜](src/prism.tres) | 紫 | 穿透 +1，每次穿透的伤害衰减减少 10 个百分点，攻击速度 −8% | 79 | 3 |

游戏根据波次和角色计算实际标价。上限用于正常商店抽取。正式包沿用原版抽取规则，不固定货架，也不赠送武器或材料。初版数值主要用于体验玩法，尚未做长局平衡测试。

## 开发与复测

在本目录用 Python 3 运行命令。构建只用标准库，重新绘制 [图标](art/) 才需要 Pillow。运行和测试依赖同级的 [本地开发环境](../Brotato-Modding/开发环境.md)。

| 命令 | 工作内容 |
|---|---|
| `python build.py` | 写入并重新读取验证 `dist` 下的 ZIP，包含清单、入口、五份道具资源及五个透明图标。 |
| `python lab.py demo` | 与双击试玩脚本相同，每次用固定货架开局。 |
| `python lab.py play` | 启动本地工程的常规流程，可从主菜单新开一局。 |
| `python lab.py test` | 隐藏窗口运行购买和读档两个进程，失败时返回非零退出码。 |
| `python lab.py check_demo` | 检查四个货位、起始材料和扳手，保存首屏截图后退出。 |
| `python lab.py editor` | 打开单独的 Godot 工程浏览原版场景和脚本。改动模组后用 demo 或 test 重建并运行。 |

### 接口与实测

1. [入口](src/mod_main.gd) 按 `my_id` 去重，加载图标和效果，在 `_ready` 注册到 `base_game_item_set.items`，补齐解锁记录并刷新缓存。扳手与单件版沿用同一 ID。[单件版接口笔记](../Brotato-BallastWrench/README.md) 记录了为什么不只调用 `add_mod_item`。
2. [测试场景](tests/fieldkit.gd) 在第 18 波用种子 1712 调用原版 `get_player_shop_items`，第 267 次生成时已见到全部五种道具。这个次数只用于复现实验。随后回到第一波，预装扳手并把四件新品放入货架。触发四张商品卡片的购买按钮，分别扣除 23、43、48、87 材料，剩余 129。
3. 第二套通过 `RunData.add_item` 加入，按下出发按钮后确认第 2 波已开始。重启进程恢复商店，验证五种道具各有两件，再加入第三套检查限量与属性。此时又生成 500 次商店，三种无限量道具均出现，火柴和棱镜均未再次上架。最后重开并验证清零。
4. [WeaponService](../Brotato-Modding/local/project/singletons/weapon_service.gd) 计算武器数据。[BurningData.merge](../Brotato-Modding/local/project/effects/burning_data.gd) 累加全局点燃概率与伤害，取最长持续时间。自带燃烧的武器有独立合并规则，以下数据仅代表初级冲锋枪，无其他火源或元素加成。

| 测量阶段 | 点燃概率 | 基础燃伤 | 穿透 | 每次穿透衰减 |
|---|---:|---:|---:|---:|
| 初始 | 0% | 0 | 0 | 50% |
| 一套 | 20% | 3 × 2 | 1 | 40% |
| 两套、跨波、重启读档 | 40% | 3 × 4 | 2 | 30% |
| 三套 | 60% | 3 × 6 | 3 | 20% |

[购买与出发日志](../Brotato-Modding/local/fieldkit/logs/buy.log) · [读档与限量日志](../Brotato-Modding/local/fieldkit/logs/resume.log) · [试玩日志](../Brotato-Modding/local/fieldkit/logs/check_demo.log)

上述数值来自原版武器初始化结果，未统计敌人实际受击次数。无模组冲锋枪对照组也有 Attach 场景和退出资源释放警告。未测试 Steam 正式客户端、多人、其他模组组合或强制移除燃烧道具的效果。本工程不含原版游戏文件，ZIP 不含测试脚本。

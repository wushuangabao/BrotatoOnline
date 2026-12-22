# Brotato Online Friends

**简体中文** | [English](README.en.md)

> **独立维护版 6.8.13（2026-12-22）**。原作者：six666；独立维护：wushuangabao。
> 朋友间信任联机：个人商店与机械升级本地立即生效，再同步结果；支持客户端本地多人，全房间最多四人。保留失败重试和客户端自动进场修复。完整说明和验证范围见 [CHANGELOG.md](CHANGELOG.md)。
> 新 Mod ID：`wushuangabao-BrotatoOnlineFriends`。作为独立创意工坊 Mod 发布，所有玩家须使用此版本，并停用原版及旧修复版 `six666-BrotatoOnline`。
> [原项目](https://github.com/xx666zz/BrotatoOnline) · [修复版源码](https://github.com/wushuangabao/BrotatoOnline) · [GPL-3.0 许可证](LICENSE)

> 为《Brotato》提供远程联机与局域网联机支持，采用Host主导的混合同步方案。

![Brotato](https://img.shields.io/badge/Brotato-1.2.0.7-6c5ce7)
![ModLoader](https://img.shields.io/badge/ModLoader-6.3.0-0984e3)
![Players](https://img.shields.io/badge/Players-1--4-00b894)
![License](https://img.shields.io/badge/License-GPL--3.0-f39c12)

Brotato Online是一个为《土豆兄弟》添加多人联机支持的Mod。目前支持Steam好友大厅、Steam公共大厅和LAN联机，并同步从角色选择、武器选择、难度选择到战斗、升级、商店和继续游戏的主要流程。

项目目标在尽量保留原版合作流程和Mod兼容性的前提下，让不同机器上的玩家共享同一局游戏。

## 如何使用

### 幻界树海与卡皮巴拉联机兼容（6.8.13）

- 修复幻界树海职业选择卡住的问题。房主为每名玩家生成候选职业，各自选择或跳过，所有人确认后继续结算。
- 修复幻界树海选图不同步、客机多生成一只双生精英的问题。双生精英仍会在同伴阵亡后切换阶段。
- 同步商店祝福、消耗的灵魂和刷新时随机获得的道具。同名道具的祝福状态分别保存。
- 客机添加本地玩家时，如果重连导致加入请求丢失，现在会自动重试，直到房主确认或拒绝。
- 修复卡皮巴拉突破时的同步问题。突破确认和属性四选一分步处理，连续突破后双方在商店和下一波看到相同的角色强化与领取进度。

这两个内容 Mod 都是可选的。联机时各端请启用相同版本。使用幻界树海时，还需同时启用 Yoko-NewContentLoader 和 Yoko-MoreStatsContainer。

### 游戏 1.2.0.7（6.8.12）

房主决定本局是否启用游戏自带的道具禁用功能。客机的道具禁用设置和挑战解锁进度不受影响。修复了客机使用禁用券后，该玩家仍可能抽到已禁用道具的问题。修复了与卡皮巴拉 2.1.5 同时启用时的击杀计数显示和蟾蜍、金蟾吐弹同步问题。保留对卡皮巴拉 2.1.1 的支持。

### 局域网断线与房间延迟（6.8.6）

局域网房间里，一名客户端离开后，其他玩家可以继续游戏。房间列表按实际探测往返时间显示延迟，旧版房主的延迟显示为「--」。

### 游戏 1.2.0.2 兼容修复（6.8.5）

宝箱领取同步房主最终库存、突变效果、瘤和进化值，客户端不重新随机突变；满血拾取的属性、追踪和波次计数统一按剩余额度夹取。

### 装备效果与关联属性同步（6.8.4）

修复武器出售、购买和合成后的效果不同步、已移除结构仍提供加成，以及道具数量与关联属性缓存停留在旧状态的问题。完整状态恢复后，装备与其效果重新绑定；火焰炮塔等嵌套燃烧数据和描述参数也完整保留。修复位于通用同步层，不依赖角色专用代码。另修复描述参数在反复同步后增长，以及海贝、标枪、建造者等原生子效果重复追加的问题。

所有玩家须使用 **6.8.13**（网络协议 **6.5.7**）。存档格式不变。验证涵盖双方购买、合成、出售、重复状态恢复和跨波，详见[最新回归验证](docs/effect-lifecycle-validation.md)；实体设备与 Steam 双机不属于本次自动化验证。

### 客户端收益与统计同步（6.8.3）

修复客户端原生步数产生的材料和属性收益丢失、重复增加，以及旧网络数据覆盖角色实际最大生命的问题。纯显示统计在波末交接，支持原版和 Mod 的自定义数字、数组及清零，避免把双方模拟伤害相加。

同一游戏进程退出标题后重回原战斗，可以补交尚未确认的收益；主机读取旧存档或死亡重试时，则以对应检查点恢复。等待客户端最终记录时，主机暂停战斗并显示提示，客户端重新加入、完成交接后继续结算。未交接记录保存在内存中，不保证退出整个游戏、崩溃或断电后的恢复。

以下为 6.8.3 发布时的验证记录：存档格式不变；原始 6.8.1 联机旧档的 16 种设备组合续玩、944 条断言通过。收益/统计回归另有 91 条通过，使用本机两个零售游戏进程、真实 LAN、FiveItemShop 1.1.3 及删除旧统计适配的 Noobs 1.1.0 测试包。实体手柄和 Steam 双机仍需实测。详见[收益与统计验证](docs/movement-rewards-validation.md)。

### 选人输入与旧档续玩修复（6.8.2）

修复客户端选人初始化后的角色列表隐藏、多余加入框，以及选人/武器页面本机输入影响远程席位的问题。续玩旧档时，客户端额外席位优先使用空闲的已连接手柄，最后回退到键盘；保留当前进程已有的设备选择。

6.8.1 的联机合作存档可继续使用，保留原来的存档和联机身份文件。先接好本次设备，原主机点“继续游戏”，客户端从主菜单加入主机新开的房间。角色归属按存档身份恢复，输入设备可以改用本次的双手柄或手柄＋键盘组合。

使用原始 6.8.1 创建四份联机存档，再分别用四种主客设备组合续档，16 条路径、944 条运行时断言通过；选人/选武器回归另有 414 条通过。测试采用本机独立进程、真实 ENet/LAN 和模拟输入，实体手柄短断连后的互换问题尚未定位或修复，Steam 跨机器及创意工坊安装仍需实测。详见 [旧档兼容性](docs/save-compatibility-validation.md) 与 [输入验证报告](docs/selection-input-validation.md)。

### 波次结算修复（6.8.1）

房主先进入商店时，客户端会先完成本机波末回调、收获和每波状态清理，再接收房主最终状态并切换场景。修复本地步数累计遗漏和未拾取材料账本不同步，并防止重复结算。已用本机双进程 LAN 验证延迟结算、宝箱与升级、恐龙蛋与变异、无尽收获衰减及材料转换；详见 [验证报告](docs/wave-settlement-validation.md)。

### 朋友间信任商店（6.8.0 起）

个人商店由操作方执行：购买、刷新、锁定、合成、回收、拆解与机械升级立即在本地生效，随机结果也由客户端生成。房主接收每名玩家的结果并转发给其他玩家，不重新执行点击或用旧快照撤销操作。短时间内的操作合并成结果快照，未确认的最新结果会重发。

房主仍协调公共战场和场景切换。开打前通过准备握手收集各客户端最后的商店状态；连接仍在但结果未到齐时重试交接。角色归属、商店批次和递增版本号用于防止串号、重复应用及旧包回退。这次没有改为全局客户端权威，也没有改动升级奖励和宝箱页面的权限。

这里的交接包含完整个人 `PlayerRunData`（装备及改造、道具与角色效果、生命值、等级经验、金币、芯片等）和商品／锁定／刷新数据。房主收齐后，结合波次、难度、地图、DLC、精英与事件安排等公共配置重新构建进场快照；上一波的敌人、弹丸和临时场景节点不作为个人状态携带。

本版使用网络协议 **`6.5.7`**，房主和客户端须一起更新至 **6.8.13**，不能与 6.8.12 或更早版本混用。独立 ID 使用单独的 Mod 设置与联机身份存储，不自动迁移旧版数据。按旧 Mod ID 声明依赖、加载顺序或查找 API 的其他 Mod 需要适配新 ID。

### 客户端本地多人

客户端进入房间的角色选择页面后，其他本地设备长按原版合作模式的加入键（手柄 A／确认键，键盘空格，以界面提示为准）约 0.7 秒即可申请加入。已占用的设备继续控制原角色；新增角色由房主分配后显示在所有机器上。

- 支持键鼠加手柄、多个手柄；全房间合计最多 4 人，例如房主 1 人＋客户端 3 人，或双方各 2 人。
- 每名本地玩家独立选人、购物、移动、受伤和死亡。开局后固定角色数量；新增玩家需返回角色选择页面。
- 默认首名玩家沿用联机设置中的输入设备。若希望首名玩家使用键鼠，请先将该设置选为键鼠，再让其他手柄加入。
- 断线重连保留同一连接的所有角色。继续多人存档前请连接对应数量的设备；踢出客户端会移除该客户端的所有角色。
- 6.8.13 使用网络协议 `6.5.7`，房主和所有客户端须一起更新，6.8.12 及更早版本使用不同的协议。

自动验证使用本机两个独立 Godot 进程、真实 LAN 传输和模拟设备输入；实体手柄及 Steam 跨机器联机仍需实机验证。测试命令与边界见 [tests/README.md](tests/README.md)。

### Steam联机

1. 所有玩家安装并启用 **Brotato Online Friends**，停用原版和旧修复版 `six666-BrotatoOnline`。
2. 房主在游戏内创建大厅。
3. 通过Steam邀请好友，或将大厅设为公开。
4. Client通过Steam邀请或“加入大厅”进入房间。
5. 所有人进入同一联机会话后，按正常合作模式进行角色、武器和游戏流程选择。

### LAN联机

同一局域网内可以直接使用LAN模式，不依赖Steam大厅发现。

- 优先使用大厅列表中的LAN自动发现房间；
- 如果广播发现不可用，可使用“IP直连（LAN）”输入房主IP和端口；
- 默认游戏端口为`27462`，LAN发现使用`27463`。

> 公共大厅和LAN大厅会显示在同一个大厅浏览界面中。

### 继续存档与断线重连

继续多人存档时，玩家可以按任意顺序重新加入，角色、装备和商店数据仍对应原来的角色槽位。

- 旧版存档首次继续时，房主需在“角色归属”界面分配玩家；以后会自动识别。更换玩家或设备时，可通过“重新分配角色”调整。

- 战斗或商店中仅允许原玩家断线重连。需要换人时，返回主菜单，由房主点击“继续”重新分配。

- 身份记录独立保存在 `user://mod_data/wushuangabao-BrotatoOnlineFriends/`，不会修改原版存档结构。迁移存档时建议一同备份。

角色归属恢复与重新分配功能由 [@Perdixky](https://github.com/Perdixky) 在 [PR #12](https://github.com/xx666zz/BrotatoOnline/pull/12) 中贡献。

## 功能

### 联机与大厅

- 最多支持4名玩家联机
- Steam好友大厅与好友邀请
- Steam公共大厅浏览
- 公共大厅显示房主、人数、游戏阶段和延迟
- 加入前查看房主加载的Mod列表
- LAN房间自动发现
- LAN手动IP+端口直连
- Steam与LAN共用同一套游戏会话逻辑
- 协议/版本不兼容、房间已满、房间失效等情况提供明确提示

### 游戏流程同步

- 角色选择与武器选择
- 难度、区域和Run配置
- 游戏开始与场景切换
- 战斗波次与关键战斗状态
- 玩家血量、死亡与失败流程
- 升级选择、物品箱和商店流程
- 准备/取消准备等联机菜单操作
- 原版合作存档继续游戏
- 运行中断线槽位保留与继续游戏重连流程

### 战斗同步

Brotato Online并不是完整的Host权威模拟，而是根据不同状态采用不同同步策略。整体上由Host主导共享流程和关键状态，同时保留Client本地模拟，以尽量复用Brotato原版逻辑并降低同步开销。

### 联机体验

- 快捷聊天轮盘
- 支持自定义快捷用语，单条最多20个字符
- 可禁用自定义快捷用语，只接收原版快捷用语
- 可选择本机联机输入设备
- 支持键鼠和手柄
- 可为本机控制角色添加描边，方便多人战斗时识别
- 主机异常断开时，Client会安全结束当前联机会话并返回主菜单
- 中英文界面文本

## 安装

### Steam创意工坊

如果使用创意工坊版本，订阅 Brotato Online Friends 并在 ModLoader 中启用，同时停用原版和旧修复版。

### 手动安装/开发版本

将项目作为ModLoader可识别的Godot Mod安装，并确保目录名与Mod标识保持一致：

```text
wushuangabao-BrotatoOnlineFriends
```

当前兼容版本：

| 项目                 | 版本         |
| ------------------ | ---------- |
| Brotato（本地验证）  | `1.2.0.7` |
| ModLoader          | `6.3.0`    |
| Brotato Online 发布版本 | `6.8.13` |
| Brotato Online网络协议 | `6.5.7` |
| 最大玩家数              | `4`        |

## 网络架构

```mermaid
flowchart TD
    A[Steam Lobby / SteamNetworkingMessages] --> S[SessionManager]
    B[LAN Discovery / ENet] --> S

    S --> M[MenuSyncManager]
    S --> I[OnlineInputManager]
    S --> R[BattleReplicaManager]

    M --> G[Brotato原版合作流程]
    I --> G
    R --> G

    S --> API[BrotatoOnlineAPI]
    API --> MOD[第三方Mod]
```

核心原则：**SessionManager负责会话、Host/Client角色和消息路由，Steam/LAN只负责传输；菜单、输入和战斗分别采用适合自身状态的同步方式。**

这样可以避免把游戏逻辑绑定到单一网络后端，也方便后续继续调整战斗同步而不影响大厅与连接层。

## 主要模块

```text
wushuangabao-BrotatoOnlineFriends/
├─ manifest.json
├─ mod_main.gd
├─ scripts/
│  ├─ session_manager.gd
│  ├─ steam_transport.gd
│  ├─ lan_transport.gd
│  ├─ lan_discovery.gd
│  ├─ public_lobby_browser.gd
│  ├─ menu_sync_manager.gd
│  ├─ online_player_slot_manager.gd
│  ├─ online_input_manager.gd
│  ├─ battle_replica_manager.gd
│  ├─ state_snapshot.gd
│  ├─ upgrade_runtime_sync.gd
│  ├─ online_mod_settings_manager.gd
│  ├─ quick_chat_wheel.gd
│  ├─ brotato_online_api.gd
│  └─ ...
├─ extensions/
│  └─ ...
├─ docs/
│  ├─ API.md
│  └─ API.en.md
└─ translations/
   ├─ brotato_online_zh.txt
   └─ brotato_online_en.txt
```

| 模块                               | 作用                                     |
| -------------------------------- | -------------------------------------- |
| `session_manager.gd`             | 统一管理联机会话、Host/Client角色、连接、断线、重连和网络消息路由 |
| `steam_transport.gd`             | Steam大厅回调与SteamNetworkingMessages传输    |
| `lan_transport.gd`               | LAN/ENet连接与数据传输                        |
| `lan_discovery.gd`               | 局域网房间广播发现                              |
| `public_lobby_browser.gd`        | Steam公共大厅、LAN房间、延迟测试和房主Mod信息界面         |
| `menu_sync_manager.gd`           | 角色、武器、升级、商店等菜单阶段同步                     |
| `online_player_slot_manager.gd`  | 玩家槽位、远程玩家占位和输入设备映射                     |
| `online_input_manager.gd`        | Client输入采集与Host侧输入应用                   |
| `battle_replica_manager.gd`      | Client战斗状态应用、实体表现和战斗结束流程协调             |
| `state_snapshot.gd`              | Host战斗快照、关键状态和事件序列化                    |
| `upgrade_runtime_sync.gd`        | 升级运行时状态同步                              |
| `online_mod_settings_manager.gd` | 输入设备、角色描边、快捷用语等联机设置                    |
| `brotato_online_api.gd`          | 面向第三方Mod的稳定联机API                       |

`extensions/`中的脚本用于处理原版逻辑在跨机器联机后出现的边界情况，例如失效节点访问、玩家数量差异、场景退出、商店交互、暂停菜单焦点和战斗清理时序。

## 第三方Mod API

Brotato Online提供公开API，第三方Mod不需要直接依赖内部Manager。

完整文档：[`docs/API.md`](docs/API.md)

### 获取API

```gdscript
var bo_api = null

func _ready():
    var apis = get_tree().get_nodes_in_group("brotato_online_api")
    if apis.size() > 0:
        bo_api = apis[0]
```

### 第三方Mod的权威逻辑辅助判断

```gdscript
if bo_api == null or bo_api.should_run_authoritative_logic():
    # 离线或Host：执行真正改变游戏结果的逻辑
    run_gameplay_logic()
else:
    # Client：只执行本地表现、UI或向Host发送请求
    run_client_visual_logic()
```

API还提供：

- 当前是否联机，以及当前机器是Host还是Client
- 当前联机阶段与上下文
- 本机拥有的玩家索引
- 判断某个玩家是否属于本机
- Client向Host发送自定义消息
- Host广播或向指定玩家发送消息
- 阶段变化、槽位变化和第三方Mod消息事件

`should_run_authoritative_logic()`是给第三方Mod使用的安全默认判断：当某段自定义逻辑只能执行一次并会改变共享游戏状态时，通常应只在离线或Host执行。它并不表示Brotato Online内部所有战斗逻辑都采用Host权威模拟。

第三方Mod应优先通过`BrotatoOnlineAPI`接入，不要直接访问内部Manager节点。

## Mod兼容性

Brotato Online会尽量保留原版合作逻辑，但联机环境下仍需要区分Host与Client的职责。

通常兼容性较好的Mod：

- 仅新增角色、武器等游戏内容，且联机双方都安装了对应Mod
- 不改写原版联机菜单交互或关键同步流程的内容型Mod
- 使用Brotato Online API显式适配联机的Mod

更容易产生冲突的Mod：

- 修改角色选择、武器选择、升级、商店等UI交互的Mod；按钮点击、焦点和页面状态可能无法在Host与Client之间正确同步
- 大幅重写敌人、商店、升级、战斗结束或场景切换流程
- 修改原版合作玩家槽位或输入映射

单纯“新增内容”和“改写现有流程”是两类情况。比如新增角色或武器通常可以直接沿用现有选择与同步流程；而即使只是UI类Mod，只要替换了按钮、焦点或页面推进逻辑，也可能导致客户端点击无法同步。

公共大厅可以在加入前查看房主的Mod列表，但**Mod列表一致不代表一定兼容，Mod列表不一致也不代表无法联机**。最终仍取决于相关Mod是否修改了需要同步的游戏逻辑。

## 文档

- [`README.en.md`](README.en.md)：English README
- [`docs/API.md`](docs/API.md)：中文API文档
- [`docs/API.en.md`](docs/API.en.md)：English API documentation
- [`scripts/brotato_online_api.gd`](scripts/brotato_online_api.gd)：实际暴露的API实现

## License

本项目使用[GNU General Public License v3.0](LICENSE)发布。

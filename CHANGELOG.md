# Brotato Online — 非官方修复版 / Unofficial Fixed Release

## 6.8.13 — 2026-12-22

- 修复幻界树海职业选择卡住的问题。房主为每名玩家生成候选职业，各自选择或跳过，所有人确认后继续结算。
- 修复幻界树海选图不同步、客机多生成一只双生精英的问题。双生精英仍会在同伴阵亡后切换阶段。
- 同步商店祝福、消耗的灵魂和刷新时随机获得的道具。同名道具的祝福状态分别保存。
- 客机添加本地玩家时，如果重连导致加入请求丢失，现在会自动重试，直到房主确认或拒绝。
- 修复卡皮巴拉突破时的同步问题。突破确认和属性四选一分步处理，连续突破后双方在商店和下一波看到相同的角色强化与领取进度。
- 调整与幻界树海同时启用时的敌人脚本加载顺序。网络协议更新到 6.5.7，房主和客机需一起更新。

- Fixed a stall during Sylvan Fantasy job selection. The host rolls each player's options. Each player picks a job or skips, and rewards continue once everyone has decided.
- Guests now load the host's Sylvan Fantasy map. Twin elites spawn as a single pair and still change phase when one dies.
- Shop blessings, soul costs and random reroll rewards now sync across players. Blessed items stay distinct from unblessed copies of the same item.
- If a reconnect interrupts a guest’s request to add a local player, the guest retries until the host confirms or declines.
- Fixed Capybara realm breakthroughs. The confirmation and stat choice are handled separately. Character bonuses and claimed realms stay in sync through the shop and the next wave, including consecutive breakthroughs.
- Adjusted enemy script loading when Sylvan Fantasy is enabled. Network protocol 6.5.7 requires the host and every guest to update together.

## 6.8.12 — 2026-12-21

房主决定本局是否启用游戏自带的道具禁用功能。客机的道具禁用设置和挑战解锁进度不受影响。修复了客机使用禁用券后，该玩家仍可能抽到已禁用道具的问题。修复了与卡皮巴拉 2.1.5 同时启用时的击杀计数显示和蟾蜍、金蟾吐弹同步问题。保留对卡皮巴拉 2.1.1 的支持。适配游戏 1.2.0.7，网络协议 6.5.6。房主与所有客户端须一起更新。

The host decides whether the base game’s item bans are enabled for the run. Guests keep their own item ban settings and challenge unlocks. Fixed an issue where an item could reappear for a guest who had spent a token to ban it. Fixed the kill counter display and projectile sync for toads and golden toads in Capybara 2.1.5. Capybara 2.1.1 is still supported. Updated for Brotato 1.2.0.7. The host and all guests must update together for network protocol 6.5.6.

## 6.8.11 — 2026-12-03

同步房主的 DLC 属性开关与角色资格，修复进化果实、挖掘点、同玩家多只恐龙的状态，以及铲子挖箱概率和武器计数。 游戏版本 1.2.0.5，网络协议 6.5.5。

## 6.8.10 — 2026-11-30

逐箱选择只回传当前选项和剩余数量。拿取奖励后同步入库结果，库存不一致时自动校正。从商店开战只补交尚未确认的个人改动，开战配置压缩传输，等待就绪时用小消息查询，减少后期客机进场时已错过的战斗时间。

Each crate decision returns the current offer and remaining counts. Taking a reward syncs the result after it enters the inventory, with a full correction if inventories disagree. Leaving the shop sends only outstanding personal edits. Compressed battle settings and small readiness checks reduce the time clients miss at the start of a wave on slow connections.

## 6.8.9 — 2026-11-28

孔明灯会计入客机命中的蓄伤和击退。任一端触发点燃后，两端都显示预警，并按房主的爆点结算和移除。

应龙振翅弹和两种鬼虎的冲锋斩击按房主的方向、速度和伤害同步。白饭材料和小猪汉堡幸运按拾取玩家结算，进入商店和下一波时保留。

修复波末普通升级切换到卡皮巴拉晶化时，客户端可能停留在战场的问题。客户端合成武器后保留可操作的商店焦点。客户端加入第二个本地玩家时，选角页沿用房主分配的席位，等待房主确认后再进入武器选择。

## 6.8.8 — 2026-11-27 — 卡皮巴拉联机适配与选角修复

房主与客机同时启用 Dbear-Capybara 2.1.1 时，两端可以在波末分别选择或拒绝晶化。房主生成选项并结算每名玩家的奖励。

光棱塔由房主结算能源和经验，客机同步核心消耗与道具记录。金蟾和蟾蜍按武器归属合并吞弹，按房主确定的方向和伤害发射反弹。

客机可见魔蝎尾刺预警、应龙闪电与旱魃火柱。鬼虎的环绕召唤和死亡成长、桃花妖的光环效果、河蚌的护甲按房主结果同步。血族佩剑和卡路里加特林会把拥有该席位的玩家实际触发的治疗、拾取计入房主结算。

敌人出生时沿用房主的晶化变异结果。客机能看到霸下的潜水预警和锁定位置、饕餮吞噬的猎物与成长，以及应龙和旱魃的阶段保护。炼丹炉在两端显示相同的进化阶段，客机也可以拾取金丹，奖励由房主结算一次。

镇妖塔同步血量、破损外观和死亡。半血召出的小怪和死亡召出的首领保留镇妖塔的颜色与击杀归属。召唤首领按塔的血量设定生命上限，死亡掉落 8 个材料和 1 个普通箱子。

魂幡按房主记录生成友军，绑定灵魂随道具进入下一波。狐火格挡奖励、环绕圣剑、蓝鲸射击和炮塔位置随房主同步。击杀召出的宠物保留主人的效果，死神镰刀按房主确认的击杀数计算伤害。赵子龙炼化武器后，两端同步武器、永久属性和分支点数。

房主在选角时更改启用的内容集后，双方刷新角色列表，已禁用内容集的角色不能被选中。

## 6.8.7 — 2026-11-24 — Brotato 1.2.0.4

远端购买道具时触发新版装备属性奖励。多人个人商店中，回收武器产生的迷雾视野豁免会随开波同步。局域网玩家断开后，待发消息会跳过已离线的 LAN 身份。

## 6.8.6 — 2026-11-19 — 局域网断线与房间延迟

局域网房间里，一名客户端离开后，其他玩家可以继续游戏。房间列表按实际探测往返时间显示延迟，旧版房主的延迟显示为「--」。

When one client leaves a LAN room, the other players stay connected. The room list measures latency from the probe the host answered and shows “--” for older hosts.

## 6.8.5 — 2026-11-13 — 游戏 1.2.0.2 兼容修复

- 宝箱领取发送房主执行后的完整结果，包含突变/瘤效果、进化值、武器合成和本波拾取上限状态；客户端恢复库存效果关联与缓存，不再次调用原生领取或消耗随机数。
- 宝箱结果使用商店状态版本号及波次校验，拒绝重复、过期结果及个人商店操作后的迟到覆盖。
- 远端满血拾取统一按本波剩余额度计算属性、波次计数和 Extra Stomach 追踪增量。
- 网络协议升至 `6.5.4`，所有玩家须使用 `6.8.5`，拒绝与 `6.8.4` 旧协议混用。存档格式不变。
- 新增 `Test-Game1202Compat.ps1` 定向回归；相关联机验证范围见 `docs/game-1202-compatibility-validation.md`。


## 6.8.4 — 2026-11-11 — 装备效果与关联属性同步

- 武器替换类增量携带操作后的完整效果状态，避免只更新装备列表而保留旧结构、套装效果；已有完整状态不再被第二次独立反序列化的装备覆盖。
- 完整玩家状态恢复后重新绑定装备与原生资源型效果，清理对应玩家的道具数量、不同道具和重复装备缓存，并重算 LinkedStats；不重复执行 apply/unapply，不重复发放收益。
- 扩展原生序列化效果的嵌套深度预算，保留火焰炮塔的燃烧数据和描述参数，避免退回本地模板导致效果无法匹配。通用导出属性仍使用原来的浅层限制。
- 发布前独立审核补充修复：完整状态同时保存描述参数的初始化标志，避免反复查看说明后参数增长；恢复原生子效果前替换子效果数组，避免海贝、标枪、建造者等效果重复追加。使用新数组保护共享模板，不回放收益，也不猜测清理旧档中已经累计的异常状态。
- 网络协议 `6.5.3`；所有玩家须使用最终的 6.8.4。存档格式不变。发布前重新验证：效果生命周期 184、装备 300、机械化升级 48、收益重连 32、6.8.1 联机旧档创建/续玩 62，共 626 项断言通过；证据与边界见 `docs/effect-lifecycle-validation.md`。早期测试报告保留在 `docs/equipment-effects-validation.md`。

Weapon mutations now synchronize their resulting effects, and restored resource-valued effects are rebound to their owning inventory. Per-player item-count caches and linked statistics refresh after full-state replacement. Nested native effect state, including flame-turret burning data and description arguments, is preserved instead of falling back to local templates. Effects are not replayed, avoiding duplicate rewards. Following pre-release independent review, this version preserves the description-initialization flag and replaces native subeffect arrays before deserialization, preventing repeated text arguments and duplicated Seashell, Javelin or Builder subeffects without mutating shared templates. It does not guess how to repair already accumulated state in old saves. Protocol 6.5.3 requires every peer to use the final 6.8.4 build. The save format is unchanged. Fresh regressions passed 626 assertions (184 effect lifecycle, 300 equipment, 48 mechanical upgrades, 32 rewards/rejoin and 62 original LAN-save create/resume checks). See docs/effect-lifecycle-validation.md for evidence and limits.

## 6.8.3 — 2026-11-10 — 客户端收益与统计同步

- 原生步数效果只由对应玩家的本机执行；材料和属性以累计差额同步、确认和去重，避免主机旧快照撤销收益或重复增加属性。修复旧最大生命采样反向覆盖客户端实际生命上限的问题。
- 通用数字/数组统计按本地玩家归属交接，纯显示统计在波末上传；保留自定义统计键、零值和空数组，不再依赖 Noobs 专用网络统计适配。
- 同次战斗重新入房恢复尚未确认的收益，死亡重试及读档按新检查点恢复；主机等待最终记录时暂停战斗并显示提示，重连交接完成后继续原生结算。
- 网络协议升级为 `6.5.1`，拒绝 6.8.2 及更早版本混入；所有玩家须一起更新到 6.8.3。存档格式不变。收益/统计回归 91 条、原始 6.8.1 联机旧档矩阵 944 条断言通过；详细证据与未验证范围见 `docs/movement-rewards-validation.md`。

Native movement rewards now use owner-local execution and acknowledged cumulative deltas. Numeric and array tracking transfers at wave end, including custom keys and empty arrays. Same-attempt rejoin preserves pending owner gains; retry and saved-game resume use their checkpoints. Combat pauses while the host waits for final records. Network protocol 6.5.1 rejects older peers; update everyone to 6.8.3. The save format is unchanged. Reward/statistics regressions passed 91 assertions, and the original 6.8.1 LAN save matrix passed all 16 paths and 944 assertions.

## 6.8.2 — 2026-11-10 — 选人输入与联机旧档续玩修复

- 客户端选人初始化清空阵容时延后恢复权威布局，并重新同步界面与焦点，修复角色列表隐藏和多余加入框。
- 选人和武器页面按本机席位隔离输入；移除会同时别名本机键盘与第一手柄的远程占位设备 0，安全占位不足时拒绝不完整布局，避免串号。
- 修复客户端重启续档后第二个席位优先绑定键盘、忽略已连接第二手柄的问题：保留当前进程已有选择，否则先用空闲已连接手柄，最后回退键盘。
- 未改变存档格式或身份记录。原始 6.8.1 创建的四份真实 LAN 合作存档，分别以四种主客输入组合续档，16 条路径、944 条断言通过；角色、装备、进度与归属保持正确，设备按本次配置恢复。选人/武器及加入顺序回归另有 414 条通过。
- Mod ID 保持 `wushuangabao-BrotatoOnlineFriends`，网络协议保持 `6.5.0`；主机和所有客户端一起更新至 6.8.2。继续旧档需保留原存档和身份文件，客户端从主菜单加入主机重开的房间。
- 验证使用本机独立引擎进程、真实 ENet/LAN 和模拟设备输入；实体 A 键故障、短断连后手柄互换、Steam 跨机器及创意工坊安装尚未验证。未对未定位的热插拔问题作推测性修改。详见 `docs/selection-input-validation.md` 与 `docs/save-compatibility-validation.md`。

Fixes client character-screen initialization, isolates local selection input from remote seats, and uses available connected controllers before the keyboard fallback when restoring additional client seats. Save format and player identities are unchanged. All 16 cross-configuration paths from original 6.8.1 network saves passed, including changing devices on either peer; 944 save/resume assertions and 414 selection assertions passed. Update all peers to 6.8.2. Physical hotplug behavior, Steam WAN and Workshop installation remain unverified.

## 6.8.1 — 2026-11-09 — 波次结算同步修复

- Steam 已初始化且可取得有效 Steam ID 时直接复用现有实例，不再重复调用 `steamInitEx()` / `steamInit()`；未就绪时保留原有初始化及 LAN 回退流程。此修订沿用 6.8.1 并重新打包。
- 房主先进入商店时，客户端等待本机波末效果、收获计时器与 `RunData.on_wave_end()` 完成，再应用房主最终状态和切换场景，保留本地回调、步数进度及每波计数清理。
- 成功结束战斗的房主终态先于客户端计时器到达时，客户端仍执行原版波末效果；三个结算计时器入口增加单波去重，避免重复奖励和副作用。
- 场景同步补充未拾取材料账本 `bonus_gold` / `total_bonus_gold`。随机变异和恐龙蛋仍由房主结算并同步，客户端不重复抽取。
- 新增双进程 LAN 延迟结算与重复回调回归测试。详细验证范围和证据见 `docs/wave-settlement-validation.md`。
- Mod ID 保持 `wushuangabao-BrotatoOnlineFriends`，网络协议保持 `6.5.0`；房主和所有客户端均应更新至 6.8.1，确保各端都具备本次结算修复。

Clients now finish native local wave settlement before applying the host's shop state. Successful cleanup entries execute native wave-end effects, duplicate timer callbacks are ignored, and scene synchronization includes the leftover-material ledger. Host-owned mutation and dinosaur-egg results remain authoritative. The Mod ID and wire protocol remain unchanged; update every peer to 6.8.1 so all peers receive these fixes.

The revised 6.8.1 package also reuses an already initialized Steam instance with a valid Steam ID, avoiding repeated initialization while retaining initialization and LAN fallback for unavailable instances.

## 6.8.0 — 2026-11-09 — Brotato Online Friends

原作者 / Original author: **six666**。独立维护 / Fork maintainer: **wushuangabao**。本版本基于原项目修改，保留作者与许可证声明，遵循 GNU GPL v3。

- 个人商店操作改为客户端本地执行并同步结果，涵盖购买、刷新、锁定、合成、回收、拆解和机械升级；房主不重复抽取随机结果或回放这些操作。
- 合并短时间内的操作快照，重发未确认结果；按玩家归属、商店批次和版本号处理重复及过期包，防止旧快照和场景 RunData 撤销本地操作。
- 开打前收集客户端完整个人运行状态，包括武器、道具、属性效果、材料、机械芯片、生命、等级和经验，再构建进场数据；等待结果时重试交接，避免丢失最后一次购买或升级。
- 修复机械升级旧武器引用误匹配、迟到回包关闭当前弹窗、拒绝回包重建武器栏后丢失焦点，以及原版移除旧武器时的邻近槽位跳转。
- 使用独立 Mod ID **`wushuangabao-BrotatoOnlineFriends`**，可新建创意工坊条目发布。资源路径、节点查找、API 标识、设置与身份存储、大厅元数据和测试入口均切换到新 ID；声明与 `six666-BrotatoOnline` 互斥，避免同时加载两套联机逻辑。
- 网络协议升至 `6.5.0`；所有参与者须更新至 6.8.0。独立 ID 不自动迁移旧版 Mod 设置与身份文件；按旧 ID 集成的第三方 Mod 需要适配。

Personal shops now execute locally and synchronize owner results, including random rerolls and mechanical choices. Coalesced snapshots, acknowledgement retries, per-shop epochs and per-player revisions preserve local edits. The start handshake gathers full personal run state before building battle data. Mechanical upgrades preserve weapon identity and focus across delayed messages. This independent release uses Mod ID **`wushuangabao-BrotatoOnlineFriends`** and wire protocol **`6.5.0`**. Runtime paths, API IDs, settings/identity storage and lobby metadata use the new ID. Disable `six666-BrotatoOnline`; the manifest declares it incompatible. All peers must update to 6.8.0. Settings/identity data are not automatically migrated, and third-party integrations using the original ID need updating.

验证范围：GodotSteam 3.6、本机独立进程和真实 LAN；覆盖本地即时操作、完整个人状态交接、机械升级、1＋3／2＋2 本地多人、重连、失败重试和迟到客户端恢复。测试使用受控场景与输入，不代表实体手柄、Steam 跨机器网络或创意工坊订阅安装已验证。发布 ZIP 不包含游戏、测试、存档或日志。

Validation uses GodotSteam 3.6, independent local processes and real LAN with controlled fixtures/input. Coverage includes immediate shop actions, full personal-state handoff, mechanical upgrades, 1+3/2+2 local co-op, reconnect, retry and late-client recovery. Physical controllers, Steam WAN and Workshop subscription installation remain unverified. The ZIP excludes the game, tests, saves and logs.

## 6.7.0 — 2026-11-09

原作者 / Original author: **six666**。修复维护者 / Fix maintainer: **wushuangabao**。

This unofficial release was modified by wushuangabao on 2026-11-09. Original authorship and existing notices are retained. Distributed under the GNU GPL v3; see [LICENSE](LICENSE).

### 新增与修复

1. **客户端本地多人**：进入房间的角色选择页后，额外设备长按原版加入键约 0.7 秒即可加入。支持键鼠加手柄或多个手柄，全房间合计最多四人，例如房主一人加客户端三人、双方各两人。
2. **按角色同步与校验**：同一连接可拥有多个角色，各自独立选人、购物、移动、受伤和死亡；房主按连接归属校验角色编号，防止误操作其他玩家。同步补齐升级交互、DLC 拾取、暂停焦点和本地角色描边的多人归属处理。
3. **归属与重连**：为同一客户端的不同角色保留独立座位标识；断线重连恢复全部角色，存档归属布局支持一个客户端对应多个角色。踢出客户端会移除其全部角色。
4. **加入边界**：仅在角色选择阶段增加玩家，开局后固定阵容；重复加入请求不创建重复角色，迟到的拒绝消息不清除已确认座位。修复新增设备重建选人界面时的失效焦点引用。
5. 包含 6.6.8 的商店锁定与购买同步修复，以及此前的暂停商店同步、失败重试和客户端自动进场修复。

### 安装与兼容

- **房主和所有客户端均须更新至 6.7.0**。网络协议从 `6.3.0` 升至 `6.4.0`，不兼容 6.6.8 及更早版本；LAN 协议仍为 `4`。
- 内部 Mod ID 保持 `six666-BrotatoOnline`，请勿与原版同时启用。首名玩家使用联机设置中的输入设备；继续多人存档前请连接足够数量的设备。
- 发布 ZIP 仅含 Mod 源码、许可证、文档和打包脚本，不含游戏、测试场景、存档、日志或其他 Mod。

### 验证与范围

- GodotSteam 3.6、恢复的 Brotato 1.2.0.1 项目：两个独立本地进程通过真实 LAN 验证 **1＋3** 和 **2＋2** 组合，仅启用 BrotatoOnline，使用隔离存档。
- 注入设备长按事件经过原版加入计时器；选人、购物、开战、独立移动与受伤、次要角色死亡和重连采用实际生产代码。另验证人数上限、重复加入、归属越界拒绝、DLC 拾取校验和存档角色布局恢复。
- 原有商店同步 40 项、失败重试 10 项、自动进场 18 项受控运行时回归通过。复现脚本与准确验证边界见源码仓库 `tests/README.md`。
- 测试使用模拟输入、受控商店与伤害场景、主动触发的断线重连；存档测试覆盖归属布局恢复，未覆盖重启双方后点击继续的完整流程。实体手柄、Steam 跨机器联机、所有 DLC/第三方 Mod 组合及最终 ZIP 的创意工坊订阅安装尚未验证。

### Changes (English)

- Multiple local players can join one client by holding the vanilla co-op join button on additional devices during character selection. Keyboard/mouse plus controllers and multiple controllers share a four-player room limit.
- Track ownership per seat for independent character selection, shopping, movement, damage and death. Extend progression interactions, DLC pickup validation, pause focus and local outlines to all local seats.
- Preserve every seat on reconnect and distinguish seats in saved ownership layouts. Kicking a client removes all its seats. Reject over-capacity and in-run additions, handle duplicate requests safely, and clear stale focus references before selection controls are freed.
- Includes all 6.6.8 shop fixes and earlier retry/catchup fixes. Update **all peers to 6.7.0**: network protocol is now `6.4.0`, incompatible with 6.6.8 and earlier. LAN protocol and internal Mod ID remain unchanged.

Validation: two independent local LAN processes pass host 1 + client 3 and host 2 + client 2 scenarios with injected device input and controlled gameplay fixtures. Checks include per-seat actions, damage/death, reconnect, capacity, ownership rejection, DLC pickup routing and saved-layout restoration. The existing 68 shop/retry/catchup checks also pass. Physical controllers, Steam sessions across computers, a full restart-and-Continue flow, all DLC/third-party Mod combinations and Workshop installation of the final ZIP have not been tested.

## 6.6.8 — 2026-11-08

原作者 / Original author: **six666**。修复维护者 / Fix maintainer: **wushuangabao**。

This unofficial release was modified by wushuangabao on 2026-11-08. Original authorship and existing notices are retained. Distributed under the GNU GPL v3; see [LICENSE](LICENSE).

### 修复内容

1. **锁定商品恢复操作**：主机拒绝解锁或购买请求后，即使返回的权威状态与先前相同，也会恢复客户端的锁定标记、商品可用状态和按钮，避免纠正消息被缓存去重跳过。
2. **已购武器同步恢复**：修复较早的合成结果覆盖客户端随后购买的武器，而主机购买成功回复未能纠正的情况。购买成功后核对背包、金币和商品状态；不一致时自动向主机请求完整恢复，不重复购买或扣款。
3. **延迟消息保护**：通过主机状态版本防止旧消息回滚已恢复的数据。较新的局部消息抢先到达时，会补取完整状态；延迟购买回执和恢复响应不会仅因动作顺序而被丢弃。
4. 包含 6.6.7 的暂停商店同步、失败重试场景重载和客户端自动进场修复。

### 安装与兼容

- 房主和所有客户端均应更新至 **6.6.8**；购买回执恢复需要两端使用更新后的 Mod。
- 内部 Mod ID 仍为 `six666-BrotatoOnline`，请勿与原版同时启用。
- 网络协议仍为 `6.3.0`，LAN 协议仍为 `4`；协议号相同不代表旧版本具备本次修复。
- 更新现有创意工坊条目的 Mod ZIP 即可。ZIP 不含游戏本体、其他 Mod、测试场景、测试存档或日志。

### 已完成验证与范围

- 修复代码提交：`fff4e83`。GodotSteam 3.6、恢复的 Brotato 1.2.0.1 项目，40 项商店运行时检查通过；此前的 10 项重试和 18 项自动进场回归也通过。
- 商店测试仅启用 BrotatoOnline，使用隔离存档；普通冲锋枪和眼镜从上一波锁定保留，受控投递主机拒绝/纠正消息，验证恢复后可再次解锁和购买。
- 两个独立本地 Godot 进程通过真实 LAN 执行“合成两把手枪后立即购买锁定冲锋枪”：两端均保留二级手枪和冲锋枪，金币一致为 9920；没有重复购买。
- 覆盖延迟消息、完整恢复与局部锁定消息交错、重复恢复抑制以及上一波回执忽略。复现脚本和说明位于源码仓库的 `tests/`，不放入发布 ZIP。
- 锁定测试验证的是拒绝请求后的恢复路径，尚未还原用户长时间游玩的全部前置过程。本次没有验证 Steam 外网、不同物理机器或最终 ZIP 的创意工坊订阅安装。

### Changes (English)

- Restore locked offers and their buttons after rejected unlock/purchase requests, even when the host correction matches a previously cached state.
- Recover purchased weapons overwritten by an earlier combine result. Successful purchases include a compact inventory, gold and shop receipt; mismatches trigger a private authoritative repair without buying or charging twice.
- Prevent delayed messages from undoing repaired state. Request current full state when a newer partial delta overtakes a receipt or repair, and process delayed purchase results instead of dropping them solely because of action ordering.
- Includes all fixes from 6.6.7. Update **both the host and every client to 6.6.8**. The internal Mod ID and wire protocol versions remain unchanged; enable this release instead of the original.

Validation covers gameplay commit `fff4e83`: 40 shop checks plus the existing 28 retry/catchup checks passed. Two independent local LAN processes completed the combine-then-buy scenario with identical weapons and gold. Shop tests use isolated saves with only BrotatoOnline enabled. The lock regression uses controlled host rejection delivery, not the complete preceding long-play sequence. Steam WAN, separate-machine play and installation of the final ZIP through Workshop have not been tested in this release.

## 6.6.7 — 2026-11-06

原作者 / Original author: **six666**

修复维护者 / Fix maintainer: **wushuangabao**

This is a modified, unofficial release of Brotato Online, maintained by wushuangabao. The changes below were made on 2026-11-06. Original authorship and existing notices are retained. Distributed under the GNU GPL v3; see [LICENSE](LICENSE).

原项目 / Upstream: https://github.com/xx666zz/BrotatoOnline

修复版源码 / Fork source: https://github.com/wushuangabao/BrotatoOnline

### 修复内容

1. **暂停状态下商店同步**：暂停时继续处理商店同步，避免房主购物只修改本地状态。
2. **失败后重试重载**：新战斗批次绕过旧场景切换的去重窗口；重复或过期的重试消息不会再次重载或回写旧数据。
3. **客户端自动进场**：房主开打后，继续向尚未确认进场的客户端补发开始指令；客户端成功进场后补同步已有实体和当前战场状态。就绪回报丢失时可重新确认，不重复重载。

### 安装与兼容

- 创意工坊建议标题：**Brotato Online — 非官方联机修复版**。
- 保留内部 Mod ID `six666-BrotatoOnline`，请勿与原版同时启用。
- 房主和所有客户端应使用同一修复版本；不保证与未修复客户端混用的行为。
- 发布版本为 `6.6.7`；网络协议仍为 `6.3.0`，LAN 协议仍为 `4`。
- ZIP 仅含 Mod 源码和文档，不含游戏本体、其他 Mod、测试存档或测试场景。

### 已完成验证

- GodotSteam 3.6、恢复的 Brotato 1.2.0.1 项目：28 项受控运行时回归通过。
- 两个独立本地进程通过 LAN 在无尽第 22 波验证死亡、失败结算、双方点击重试和重新进场。
- 拦截客户端 18 次开局消息后解除拦截：客户端无需再次点击即可自动进入房主正在进行的战斗，采样倒计时差约 0.08 秒。
- 自动进场后客户端受到 1000 点伤害，房主正确同步血量；重复开局消息未造成再次重载。
- 测试使用隔离存档、增加的最大生命值和受控致命伤害，未开启无敌；Steam 外网和不同物理机器尚未验证。
- 上述游戏行为验证针对修复代码提交 `5ed7228ab01c615f605573aa9c0a4262ed2269dc`；本次发布额外更新版本与说明元数据。发布 ZIP 仍需在 Steam 游戏中进行订阅安装验证。

### Changes (English)

- Keep shop synchronization processing while paused, including host purchases.
- Allow new retry generations to reload the battle immediately, while ignoring duplicate/stale retry commands and their old RunData.
- Resend battle-start commands to unready clients after the host starts; accept late readiness acknowledgments and send existing entities plus current battle state. Repeated commands do not reload a client that already entered.

Enable this release **instead of** the original, and use the same release on every peer. The internal Mod ID and network protocol remain unchanged. Local two-process LAN tests passed, including controlled start-message loss and synchronized client damage after recovery. Steam WAN testing has not been performed. The 28 runtime checks and LAN tests cover gameplay code at commit `5ed7228`; this release additionally updates package metadata. Installation of the final ZIP through Steam still needs testing.

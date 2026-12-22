# Retry scene reload regression

## Selection input and client scene initialization

```powershell
./tests/Test-SelectionInput.ps1 -ProjectPath E:/github/BrotatoMod/RecoveredProject-1.2.0.7 -Godot E:/github/BrotatoMod/work/compat-1.2.0.4/engine/Brotato-source.exe -Case single
# Run LAN cases sequentially; all use localhost port 59128.
foreach ($case in 'three', 'pads', 'keyboard', 'late_keyboard') {
    ./tests/Test-SelectionInput.ps1 -ProjectPath E:/github/BrotatoMod/RecoveredProject-1.2.0.7 -Godot E:/github/BrotatoMod/work/compat-1.2.0.4/engine/Brotato-source.exe -Case $case
}
```

The current suite runs in the 1.2.0.4 development project with FiveItemShop 1.1.8 and NoobsWantToLive 1.1.9. Deploy this checkout to the project's `mods-unpacked/wushuangabao-BrotatoOnlineFriends` directory and copy `tests/fixtures/Local-InputProbe` to the sibling `mods-unpacked/Local-InputProbe` directory. The runner checks source and fixture hashes before starting the game. Each peer uses a separate profile under the workspace's `logs/selection-*` directory. The fixture suppresses Steam room creation for the LAN tests, which use the production ENet transport.

`single` uses controlled session/roster setup with real native weapon scenes and Godot Input events. It checks keyboard/gamepad ownership, legacy device-0 alias layouts with every emulator forcibly enabled before polling, directional navigation, one confirmation/pick, all ten weapon-bearing Noobs characters, offline co-op input, exhausted placeholder allocation and atomic client layout rejection. This is not an end-to-end network test.

LAN cases attach simulated controllers through `Input.joy_connection_changed`, join additional local seats through vanilla's held-button timer, and confirm selections with `Input.parse_input_event`. Fixtures place focus on a known selectable item; they do not replace the native confirmation callback. File barriers coordinate stages between processes. Cases cover two host pads plus two separate clients (`three`); two pads per peer (`pads`); host pad plus keyboard and two client pads (`keyboard`); and host pad, then two client pads, then host keyboard (`late_keyboard`). Assertions cover visible character grids, exact join-panel counts, local focus/device/ownership, four occupied panels after focus synchronization, weapon confirmation, and the roster on entering battle. These tests do not establish physical HID/Steam Input behavior, hotplug recovery, Steam WAN or a full playthrough.

The historical negative control requires a separate old project with FiveItemShop 1.1.3, NoobsWantToLive 1.1.0 and the original 6.8.1 ZIP. Deploy its release scripts there while retaining the test fixtures and pass `-BaselineArchive <6.8.1.zip>`. The runner validates production hashes against the archive; failures are expected. Restore the checkout's scripts before the fixed-code run. See `docs/selection-input-validation.md` for evidence and scope.

On 2026-11-19 the 1.2.0.2 project passed 414 assertions with Friends 6.8.6. The five cases passed 179 (single), 81 (three), 52 (pads), 52 (keyboard), and 50 (late keyboard) assertions. Every LAN peer reached battle with four players. The paths under the former diagnosis project in the historical validation reports refer to retired runs.

## Trusted personal shop results

```powershell
./tests/Test-TrustedShopLan.ps1 -ProjectPath E:/github/BrotatoMod/RecoveredProject-1.2.0.7 -Godot E:/github/BrotatoMod/work/compat-1.2.0.4/engine/Brotato-source.exe
```

Two isolated Godot processes use production ENet and native shop callbacks. Assertions cover immediate lock/unlock (including the native retained-offer list), random reroll and charge, locked-offer retention, combine-then-buy, recycling, stale shop/scene-state suppression, host mirroring, duplicate/older revisions, old shop epochs, and seat ownership. The final recycle result is deliberately withheld from the normal publisher; the real start ACK must deliver it before both processes enter the battle. Controlled personal health, level/XP, chips and an armor effect also verify the handoff covers more than equipment and gold. A forced clock-ACK deadline verifies the host retries rather than committing old inventory. Publication timing, fixture data and the timeout are controlled; no gameplay or transport helper is substituted. Logs and source hashes are retained in `logs/trusted-shop-lan`.

The 40-check reconciliation suite below deliberately omits owner-epoch negotiation in its test manager and continues to cover the bootstrap/fallback reconciliation path. Its rejection behavior is not the normal owner-operated shop behavior. All LAN suites share port 27462 and must run sequentially.

## Mechanical weapon upgrades

```powershell
./tests/Test-MecaUpgradeLan.ps1 -ProjectPath E:/github/BrotatoMod/RecoveredProject-1.2.0.7 -Godot E:/github/BrotatoMod/work/compat-1.2.0.4/engine/Brotato-source.exe
```

Uses two independent GodotSteam processes and production ENet on localhost port 27462 (run LAN suites sequentially). Deploy the current scripts and fixture first; the runner checks hashes and isolates profiles with only BrotatoOnline enabled and saving disabled. Evidence is retained in `logs/meca-upgrade-lan`.

The controlled endless-wave-21 shop fixture has a normal pistol, an SMG, a mechanical pistol and 80 items. Native focus and button signals drive six upgrades, alternating attribute choices. Preview and upgrade must complete in the input frame, before a host response. Host snapshots are deliberately sent before preview and during an open choice; an invalid legacy confirmation tests rejection traffic, and a double press tests single charging. Both peers must agree on rank, attributes and chips, with focus retained on the upgraded weapon. Additional boundary checks cover a late success while another weapon popup is open, stable identity lookup after Resource replacement, and ambiguous identical copies. These last checks inject state at the production helper boundary; they are not a natural packet-delay reproduction. No production helper is substituted. This does not establish physical mouse/controller, Steam WAN or arbitrary Mod compatibility.

## Multiple local client players

```powershell
./tests/Test-ClientCoopLan.ps1 -ProjectPath E:/github/BrotatoMod/RecoveredProject-1.2.0.7 -Godot E:/github/BrotatoMod/work/compat-1.2.0.4/engine/Brotato-source.exe -HostPlayers 1 -ClientPlayers 3
./tests/Test-ClientCoopLan.ps1 -ProjectPath E:/github/BrotatoMod/RecoveredProject-1.2.0.7 -Godot E:/github/BrotatoMod/work/compat-1.2.0.4/engine/Brotato-source.exe -HostPlayers 2 -ClientPlayers 2
```

Run these sequentially: both use localhost port 27462. The runner verifies every deployed production GDScript plus the fixture, isolates profiles with only BrotatoOnline enabled, and records source hashes, both process logs, JSON results and screenshots in `logs/client-local-coop-lan`. Saving is disabled.

The client injects held joypad accept events through Godot Input and vanilla's 0.7-second join timer. Physical controllers are not simulated as attached hardware, so vanilla may display keyboard icons for these injected devices. Selection and purchase use production UI callbacks. A controlled endless-wave-21 fixture supplies ordinary retained locked weapons and separate gold/inventories. Movement, damage, secondary-player death, host automatic battle start and reconnect use real production nodes and ENet transport. Reconnection is triggered explicitly; this is not an uncontrolled network-failure test.

Assertions cover independent seats, character confirmations, purchases, movement and damage; four-player capacity and duplicate joins; fixed battle rosters; authenticated ownership rejecting host-slot input/death spoofing; secondary-seat DLC pickup validation; saved ownership/layout restoration; and reconnect retaining all seats. The saved-layout check does not exercise restarting both applications and clicking Continue. Host extra seats are fixture-created. These tests do not establish physical-controller, Steam WAN, all-DLC or third-party-Mod compatibility.

## Retry reload

Install this checkout at `<Godot project>/mods-unpacked/wushuangabao-BrotatoOnlineFriends`, including `tests`, then run:

```powershell
./tests/Test-RetryReload.ps1 -ProjectPath E:/github/BrotatoMod/RecoveredProject-1.2.0.7 -Godot E:/github/BrotatoMod/work/compat-1.2.0.4/engine/Brotato-source.exe
```

Use the recovered Brotato project and its matching 1.2.0.4 engine as shown above. The runner isolates user data, disables saving, verifies the deployed dispatcher hash, and writes timestamped logs and screenshots beside the project under `logs/retry-reload-regression`.

This is a controlled runtime regression using actual battle scenes and the unmodified production scene dispatcher. It constructs a failed-wave UI state, supplies the retry message at the menu-sync boundary, and checks scene instance IDs. A test subclass isolates network roster lookup and RunData deserialization. It does not claim to exercise natural combat deaths, Steam/LAN delivery, or the full host/client ready handshake.

Coverage: a new retry within the previous 12-second flight window; repeated requests before/after scene creation; ordinary scene refresh; successive generations with identical path/config; late duplicate and stale generations after natural window expiry; session reset allowing start IDs to restart. Old duplicate/stale retries must not reapply RunData.

## Automatic late-client recovery

```powershell
./tests/Test-RetryReload.ps1 -ProjectPath E:/github/BrotatoMod/RecoveredProject-1.2.0.7 -Godot E:/github/BrotatoMod/work/compat-1.2.0.4/engine/Brotato-source.exe -Suite recovery
```

The recovery suite runs host and client session state machines in one Godot process, with controlled message delivery. It drops the first start commit, forces the host ready deadline to expire, and verifies that a retry brings the client into a real new battle scene. It then drops the first ready ACK and verifies recovery without another scene reload. Other checks cover resend rate limits, queued-message backpressure, wrong-peer/stale ACKs, stale prepare/commit messages, finished battles, generation changes, session reset, and the reliable entity plus current-snapshot catchup packets.

The test substitutes transport delivery, host scene execution (the shared SceneTree belongs to the client), inventory deserialization and snapshot contents. Production recovery, timeout, commit, ACK, scene dispatch and catchup serialization execute unchanged. This is not a two-computer LAN/Steam or natural-combat test.

## Shop lock and purchase reconciliation

Before owner-epoch handoff, failed lock/buy corrections must bypass both whole-state and slot-state deduplication: identical host snapshots can still repair a locally changed card. The retained fallback protocol uses purchase receipts, private repairs and host revisions. The 40-check suite explicitly exercises that bootstrap/fallback path; normal personal shops now use owner results as described above.

```powershell
./tests/Test-RetryReload.ps1 -ProjectPath E:/github/BrotatoMod/RecoveredProject-1.2.0.7 -Godot E:/github/BrotatoMod/work/compat-1.2.0.4/engine/Brotato-source.exe -Suite shop
./tests/Test-ShopPurchaseLan.ps1 -ProjectPath E:/github/BrotatoMod/RecoveredProject-1.2.0.7 -Godot E:/github/BrotatoMod/work/compat-1.2.0.4/engine/Brotato-source.exe
```

Both shop runners use isolated saves and enable only BrotatoOnline. Install the current scripts and test scenes in the project before running them. The LAN suite uses localhost port 27462, which must be free.

The 40-check shop suite uses actual CoopShop, ordinary SMG/Lens offers retained from the previous wave, and native purchase/lock code. Controlled delivery of host rejection snapshots verifies that identical cached states restore lock visuals, sold/active state, button availability, gold and inventory. It also covers a state arriving after a successful purchase receipt, one outstanding repair, no duplicate purchase, no repair loop, old corrections/receipts/rerolls after a newer repair, partial lock deltas overtaking receipts or repairs, and ignoring receipts from a previous wave. Identity lookup is isolated in a test manager; transport rejection and the earlier cause of stale input are not simulated as natural gameplay.

The LAN suite launches two independent Godot processes. A controlled wave-21 fixture gives the client two pistols and a locked SMG from wave 20. Client production UI callbacks combine the pistols and buy the SMG in one turn, before receiving either reply. With owner handoff enabled, production ENet, native local actions, result mirroring and gear UI run unchanged. Both peers must finish with a tier-II pistol, one SMG and 9920 gold. Logs, source hashes, JSON snapshots and rendered screenshots are retained. This is not a Steam WAN or separate-machine test.

## Native wave settlement while the client is late

Steam initialization can be checked independently with `./tests/Test-SteamTransportInit.ps1`. This runs the production transport in a minimal Godot project with controlled Steam API doubles, covering existing initialization, repeated setup, callback deduplication, fresh/legacy initialization, failures, missing singleton and Steam not running. It does not verify a real Steam login or Steam networking.

```powershell
foreach ($mode in 'end', 'harvest', 'wave', 'rewards', 'endless', 'cleanup') {
    ./tests/Test-WaveSettlementLan.ps1 -ProjectPath E:/github/BrotatoMod/RecoveredProject-1.2.0.7 -Godot E:/github/BrotatoMod/work/compat-1.2.0.4/engine/Brotato-source.exe -Mode $mode
}
```

Deploy the current production scripts plus `wave_settlement_lan.gd`, `wave_settlement_lan.tscn`, `wave_settlement_delay_main.gd` and the existing `meca_upgrade_lan.gd` helper first. The runner checks deployed hashes and starts two independent GodotSteam 3.6 processes with isolated save directories and only Friends enabled. Do not run other LAN suites concurrently: they share localhost port 27462.

- `end`: pause the client's native EndWaveTimer until the host has entered the shop and sent its full scene state over ENet.
- `harvest`: delay the client's HarvestingTimer instead.
- `wave`: a test-only Main extension delays entry into the client's native WaveTimer callback, including terminal-packet entry.
- `rewards`: delay HarvestingTimer, give the client a native crate queue and enough harvesting XP to level up, then use the real client UI signals to take a controlled cake offer and a range upgrade. The host reaches the shop only after these choices finish.
- `endless`: delay EndWaveTimer during an endless wave; include the native demon conversion effect and verify harvesting decay.
- `cleanup`: the test-only Main extension first enters successful `clean_up_room()` directly; the production drain barrier must run native WaveTimer effects before cleanup. EndWaveTimer remains delayed until the host reaches the shop.

The client must remain in its old Main scene until the injected delay is released. Assertions cover the `end_of_the_wave` signal, local ProgressData steps, per-wave reset, currency, XP/level, wave-end stats, harvesting growth/decay, pending mutations, a dinosaur egg advancing once, and the shared bonus-material ledger. After native settlement, the test invokes all three timer callbacks again and delivers three duplicate shop states; no measured reward or callback may repeat. Host/client final snapshots must match.

Controlled setup uses no enemies, shortened waves, seeded bonus-material accounting and a queued crate; it does not test physical pickup claims, Steam WAN, achievement-server writes or every item combination. The crate/upgrade actions, native settlement, production start handshake and ENet scene transfer are real. See `docs/wave-settlement-validation.md` for the retained pre-fix failure and post-fix evidence.

## Movement rewards and owner tracking (6.8.3)

`Test-MovementRewardsLan.ps1 -Case hiker -WaitRejoin -OnlinePackage <candidate.zip>` runs two retail game processes over real localhost ENet. Also run `-Case cat`, `-Case tracking -HardRejoin`, and `-Case multi` sequentially. The runner requires FiveItemShop 1.1.3 and the Noobs review package with its old Online tracking adapter removed. It refuses to replace ZIPs while the target game is running, verifies candidate entries against current source, records package hashes and uses fresh isolated user data.

The probe drives native movement, damage, death/retry and UI callbacks. Report/ACK loss, snapshot order and old-packet replay are controlled injections. Multi-seat input is synthetic; it does not test physical controllers. See `docs/movement-rewards-validation.md` for results and remaining limits.


## Pickup and crate compatibility regression

Use the matching game engine explicitly with `-Godot`, and deploy the independent
repository to `RecoveredProject-1.2.0.7/mods-unpacked/wushuangabao-BrotatoOnlineFriends`.
Run `Test-Game1202Compat.ps1 -ProjectPath <project> -Godot <matching engine>` for
native-versus-remote pickup allowance and authoritative crate regression checks.
The crate fixture emits the real native signal and JSON-roundtrips its result;
different endpoint seeds must not change the client's final inventory or effects.

For single-account source LAN tests, copy `tests/fixtures/Local-InputProbe` to the
isolated project's `mods-unpacked/Local-InputProbe`. The LAN runners enable this
existing fixture to disable Steam room creation while retaining real ENet traffic.
Run `Test-WaveSettlementLan.ps1 -Mode compat -ProjectPath <project> -Godot <engine>`
to exercise native crate selection and mutation over two real LAN processes.
Do not run LAN suites concurrently. See `docs/game-1202-compatibility-validation.md`.

## Equipment effects (6.8.4)

Run `Test-EquipmentEffectsLan.ps1 -OnlinePackage <zip> -Character xiao_tian_cai -Wave 1`, and repeat with `streamer` and wave `21`. The default runner stages the current retail executable and PCK from the workspace with FiveItemShop 1.1.7 and Noobs 1.1.9 in a temporary Workshop directory. Pass `-Runner <path>` to use a prepared runner. It uses two real ENet peers with fresh user data and refuses to overwrite mounted ZIPs while its game process is running.

The probe seeds the same purchase offer on both peers and emits native UI signals. It checks purchases, duplicate wrenches, combination, sales, landmine copies, effect ownership, item-count caches, linked armor/engineering, currency and two native wave transitions. Repeated full-state restoration is controlled injection at the production receiver. A nested flame-turret roundtrip covers non-template burning data and description arguments.

`Test-MecaUpgradeRetail.ps1 -OnlinePackage <zip>` runs the existing mechanical-upgrade assertions in the same isolated retail setup. Only the test bootstrap and dynamic LAN port differ from the source-project runner; assertions are unchanged. See `docs/equipment-effects-validation.md` for retained failures, evidence and limits.

## Wave-end job and realm choices

Run the workspace retail runner on Windows from the BrotatoMod root. It builds a temporary probe from `tests/wave_choices_lan.gd` and runs two LAN peers on an inactive desktop with separate save folders. Set the paths to a 1.2.0.7 retail folder, a folder containing the Sylvan Fantasy, NewContentLoader and MoreStatsContainer ZIPs, and a Capybara ZIP. The host and guest must use the same Friends build.

```powershell
python -B scripts/test_game_1204_retail.py lan-fantasy-jobs lan-fantasy-skip lan-capy-realms lan-capy-recovery lan-mixed-rewards lan-mixed-four lan-mixed-four-rejoin --local-mods --installed $game --fantasy-dir $fantasy --capybara-package $capybara --friends-package $friends
```

- `lan-fantasy-jobs` compares the ordered job lists, decisions and effect counts. `lan-fantasy-sage` checks a guest-only job offer on wave 1. `lan-fantasy-skip` uses a controller to skip a second-stage job on wave 10.
- `lan-capy-realms` exercises consecutive breakthroughs. `lan-capy-recovery` hides a guest-only panel and resends the previous confirmation while the stat picker is visible.
- `lan-mixed-rewards` combines both mods and an ordinary level-up. `lan-mixed-four` uses two local seats per peer, two skips, and positive and negative cultivation.
- `lan-mixed-four-rejoin` drops the first request to add the fourth player, then verifies that the client retries and stops when the host confirms the seat.
- `lan-all-rewards` also loads the FiveItemShop and NoobsWantToLive builds from `dist` and queues a crystal choice after the realm picker. Run `lan-crystal-accept` and `lan-crystal-reject` to cover Capybara's separate crystal queue.

## Sylvan Fantasy map and shop progression

From the same directory, use the two prerequisite ZIPs and Sylvan Fantasy 1.1.1. These cases use real shop Ready buttons on both peers, an isolated save per peer and the hidden desktop configured by the Python runner.

The Python retail runner and `Invoke-IsolatedRetailTest.ps1` reuse the executable path under `work/migration-retail-loopback`. A local `work/retail-test-slot.txt` can pin the eight-character suffix of an existing test slot. Each run creates a fresh directory and stops if that slot is occupied. With a pinned slot, the runners check for existing inbound TCP and UDP blocks on all current Windows network profiles before launching. They stop if the block is missing. The child processes receive `BROTATO_ONLINE_LOOPBACK_ONLY=1` so the host listens on `127.0.0.1`, clients connect only to that address and LAN discovery stays off. Normal game launches keep network discovery. The runners do not change Windows Firewall rules.

```powershell
python -B scripts/test_game_1204_retail.py lan-fantasy-shop lan-fantasy-effects lan-fantasy-pause lan-fantasy-retry lan-fantasy-boss lan-fantasy-mixed --local-mods --installed $game --fantasy-dir $fantasy --capybara-package $capybara --friends-package $friends --five-version 1.2.3
```

- Shop selects zone 1002 from the character menu, opens and closes the job browser, then blesses one of two identical items on each seat. It checks both soul balances, the remaining ordinary copies and the next shop.
- Effects gives each local seat a guaranteed reroll reward and gives the observing peer zero chance. Both peers must see one reward and one reroll per seat.
- Pause covers the World Tree wave. The guest pauses on the job picker, opens the job browser and resumes after the host chooses.
- Retry wipes the party, confirms the native retry on each peer and checks that only one twin pair spawns. Killing one on the host must advance the survivor on both peers.
- Boss checks both Sylvan Fantasy bosses in wave 20 and the co-op victory scene.
- Mixed repeats the shop flow with Capybara, FiveItemShop and NoobsWantToLive and checks the fifth offer on both peers. Both seats enter with two jobs and keep them when they choose a third.

The runner rejects script errors, wrong game versions, missing packages, nonzero exits or unequal peer results. Compare the shop and next-wave states in each peer's result JSON. The probe files are excluded from the Workshop ZIP.

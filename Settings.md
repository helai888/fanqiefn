# 设置与备份 · settings6

五张截图确认 23/12/9 行。详见 [逐项清单](Screenshot.md)。页面按组原地展开；41 个分类开关、总开关和玻璃开关保存本地状态。总开关关闭时保留各值并禁用下级开关，这是复刻版约定。书城顶部导航隐藏、底部导航隐藏和默认启动页已接入本地配置。候选项和联动规则为暂定实现，尚未与原版的三个二级页面对照。玻璃详情沿用上版预览。顶部导航、底部导航、隐藏项与默认启动页现提供显式绑定接口，独立验收界面已调用这些接口。尚未自动挂载到宿主设置；优化与增强类开关仍只保存偏好，番茄小说私有容器尚未接线。

## 同一目标接入

在宿主拥有的设置列表中 `#import "Original/FNSettings.h"`，主线程调用 `[stack addArrangedSubview:FNSettingsEntry(self)]`（stack 为纵向 UIStackView，self 为所在控制器），或在已有行的选择事件中调用 `[self.navigationController pushViewController:FNMakeSettings() animated:YES]`。两种选一。`FNReadSettings()` 读当前生效的玻璃值；总开关关闭时仅将 `enabled` 置为 0，保留已保存的两项强度。宿主可在收到 `FNPurify.homeGlassMaterial.changed` 或 `FNPurify.homeGlassSelection.changed` 后重读；通知本身不替代底栏装配。

### 导航读取与刷新

`FNReadNavigationSettings()` 返回当前生效的三个值；总开关关闭时返回 `{0,0,0}`，保留已保存的选择。宿主可监听 `FNNavigationSettingsDidChange`，再读取配置；通知只在生效值变化时发送。该读取接口本身不操作宿主控件；底栏由下文的显式绑定接口更新，候选项索引仍须与实际界面对照。接口与通知供同一构建目标使用。

## 存储与导入

沿用独立偏好键 fanqiefn.replica.settings.v1。导出 JSON fanqiefn.replica/v3：在原有 45 个字段上新增 `nav.topHidden`、`nav.bottomHidden`、`nav.start`，共 48 项。v1/v2 文件仍可导入，但只接受各自版本的字段。禁止未知键。上限 65536 字节。合并保留未列值，覆盖从复刻初始值开始（仅总开关开启、强度各 100）。清除配置同样重置为复刻初始值。这些不是原版出厂默认值。

选择 [截图配置](screenshot-settings.json) 并合并，可保留两个强度，只设置截图中能看见的 43 个开关。示例由截图手工转录，不是从备份提取。提供的 713 字节样本以 FQCF 开头，仅据此识别并提示，不推断版本、加密或内部字段。未将样本打包。原版读写需要格式说明或配套的导入导出接口。

## 三个二级页面

- 顶部暂定「推荐、小说、听书、短剧、漫画」；底部暂定「书城、短剧、福利、书架、我的」。隐藏选项即时保存，每组至少留一项。两组的位掩码按上述顺序从最低位开始。
- 启动页以 0 表示「跟随 App 设置」，1–5 对应上述底部项。点选即保存，回到首页显示当前选择；隐藏当前启动项或将启动页设为已隐藏项时保留旧配置。
- 导入会校验合并或覆盖后的组合。合并保留未提供的导航字段；覆盖或清除将未提供的导航字段重置为 0。无效组合整笔拒绝。确认弹窗分别显示合并、覆盖后的导航隐藏项和启动页；冲突选项禁用，提交时再次校验。

## 验收

- `python3 tests/catalog.py` 对照截图状态序列、数量与 JSON 示例；`python3 check.py` 和 `python3 audit.py --check` 检查结构和接口。`tests/choices.cpp` 通过编译期断言穷举 6144 个导航组合。
- Mac 上 `sh test-store.sh` 检查 Foundation 格式、合并覆盖、类型与旧版本；`sh check-ios.sh` 编译双架构。
- 真机：合并示例后逐组核对开关，关闭总开关再开启，确认保留；调整参数后导出、清除再导入；选 FQCF 和损坏文件，确认原状态未变。检查深色模式、窄屏及滚动。

## 底部导航接线 · settings5

同一构建目标内，在标准 `UITabBarController` 完成 `viewControllers` 装配后，主线程调用 `FNBindBottomTabs(tabs, slots)`。`slots` 和原列表一一对应：0 书城、1 短剧、2 福利、3 书架、4 我的、-1 由宿主管理且始终保留。映射只使用宿主提供的编号，不按标题或当前显示顺序猜测。如果宿主会主动替换列表，先 `FNUnbindBottomTabs(tabs)` 再替换、重绑；发现列表已经由宿主改动时，接线层不会用旧快照覆盖它。

绑定后，设置、备份恢复和总开关共同使用同一路径刷新底栏。仍可见的当前项保持选中，选中项被隐藏时选中第一项。关闭总开关或解绑会恢复原列表和顺序。若宿主只有部分候选项、筛选会隐藏它的所有页面，则保留原列表。启动页与顶部导航见下文；番茄小说的私有容器尚未接入。

## 顶部导航、隐藏项和启动页 · settings6

所有绑定接口在主线程调用，且只作用于宿主明确传入的对象：

```objc
#import "Original/FNSettings.h"
FNBindTopItem(topLabel, 1); // 1 对应顶部候选「小说」
FNBindHiddenItem(profileSearch, @"hide.profileSearch");
FNBindBottomTabs(tabs, @[@0, @1, @2, @3, @4]);
FNApplyLaunchChoice(tabs); // 冷启动装配后调用一次
```

- `FNBindHiddenItem` 只接受清单中的 `hide.*` 键；`FNBindTopItem` 只接受 0–4。绑定即应用当前设置，配置更新、恢复、清除和总开关更新均经同一路径刷新。
- 绑定表弱引用控件，保存初始 `hidden`。实际值为「原本隐藏，或总开关开启且该项要求隐藏」。关闭总开关和 `FNUnbindItem` 恢复原值；再次绑定先解除旧绑定。绑定期间接线层管理 `hidden`，宿主要改变可见性或复用控件时，先解绑再更新并重绑。
- `UIStackView` 的 arranged subview 隐藏时可收起位置；普通 UIView 仅改变可见性，宿主负责布局。顶部接口不操作选中项，也不推测顶部私有容器的分页行为。
- `FNApplyLaunchChoice` 按底栏绑定的 slot 查找实际控制器，只选仍可见的目标。跟随 App、总开关关闭、目标缺席、未绑定或宿主已换列表时返回 NO，并保留当前选中项。接口不记录调用次数：宿主负责每次冷启动仅调用一次，设置编辑和热启动时不调用。
- 独立验收界面的玻璃由标准 `UITabBarAppearance` 演示，并监听两个玻璃通知；这不是原版液态玻璃渲染的行为对齐证明。

## settings6 验收步骤与环境

在 macOS 上启动一个 iOS 模拟器后运行 `sh test-tabs-ios.sh`。五个底栏页面均有「番茄净化」入口：

1. 隐藏短剧，返回检查底栏；关闭总开关检查原位置恢复，再开启检查隐藏状态恢复。
2. 在书城顶部隐藏「小说」，返回检查；开启「隐藏我的页搜索框」，在我的页检查样例行收起。关闭总开关后两处恢复。
3. 默认启动页选择「我的」，当前页面保持不变；结束验收 App 后重启应选择「我的」。隐藏该启动项时应提示冲突并保留旧值。
4. 开启玻璃并调整两项强度；关闭总开关检查样例底栏恢复默认外观，再开启检查保存的强度生效。
5. 导出、清除、导入，重复核对上述样例。检查窄屏、深色模式和滚动。

自动回归：`sh test-bindings-ios.sh` 在模拟器执行生产绑定与配置提交逻辑，涵盖键校验、总开关、弱引用释放、初始隐藏恢复、slot 映射、启动项选择与宿主换列表；成功输出 `bindings regression OK`。脚本单独编译测试程序，不混入发行目标。

本轮实际完成：结构检查、方法清单检查、截图目录检查、三组 C++ 编译期断言和七组 C 测试。Alpine/iSH 下使用 `TEST_RUNNER=/lib/ld-musl-aarch64.so.1 sh test.sh` 执行本机 C 测试；默认仍直接执行测试程序。当前环境没有 Xcode：`check-ios.sh`、`test-store.sh`、`test-bindings-ios.sh` 与 UIKit 界面步骤均待 macOS/iOS 验证。验收 App 使用独立 Bundle ID 和标准 UIKit，不替换宿主 App。

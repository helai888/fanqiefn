# fanqiefn · settings8-stable1 源码版

## 本版验收

- 预览包含五个可点击标签。图标可调 16–30 pt，文字可调 9–15 pt。默认 22 / 11 pt，悬浮与触觉默认关闭。宿主需按 [接入声明](Original/FNSettings.h) 放置并刷新背景，在用户切换标签时转发反馈。
- JSON v5 全量共 53 项，支持复刻版 v1–v4 导入。用 v4 备份试验时，合并应保留上述四项，覆盖应恢复默认值。确认前可对照两种结果。旧版无法直接导入 v5，请保留升级前的备份。
- 保存草稿、提交设置、导入确认及撤销前重新读取偏好。若其他页面改动同一参数且与草稿不一致，应阻止保存。不同字段应保留两边的修改。此检查不提供跨进程原子写入。
- 本机可运行 `python3 check.py`、`python3 audit.py --check`、`python3 tests/catalog.py`。在 Mac 上运行 `sh test.sh`、`sh test-store.sh`、`sh check-ios.sh`，启动模拟器后运行 `sh test-bindings-ios.sh`。本次未编译或进行真机验收。

## 历史说明 · settings7 及更早版本

「液态玻璃参数调节」可在图标＋文字、仅图标、仅文字之间切换；即时预览，点完成才记住选择。已绑定的标准底栏使用同一设置。详情见 [GlassArtwork.md](GlassArtwork.md)。继续保留原有设置、备份与本地文本导出。

本版本从用户提供的 settings6-fix1 源码继续开发。变更、当前验证结果及真机步骤见 [settings7.md](settings7.md)。本地工具实际生成 UTF-8 TXT；备份恢复会核对预览时的配置。仍需有权限的宿主显式接入设置和导航接口，不会自动修改番茄小说。

## 早期基线

从 GlassIcons/Original 按 recovered/OriginalBaseline.md 独立复制。单一 fanqiefn 目标只编译清单中的 17 个类，滤镜沿用原版 Bundle ID。未包含原二进制、额外首页宿主、图标模块或发行资源。请勿与原版同名类混载。

镜片手势使用 UIView 遮罩，快照保存在手势处理器上，另一个仅转发帧回调的处理器实例弱引用手势所有者。此项为重建逻辑，待核实释放、取消及切后台行为。桥接文件删除了未来功能注释。其余实现按源文件复制。

- `python3 check.py`：检查目标、源码清单、实现类名、引号引用的本地依赖和已知图标标识。
- `sh test.sh`：编译并执行七组 C 规则断言，需要可执行的临时目录。
- `sh check-ios.sh`：在完整 Xcode 环境对两个架构分别编译和临时链接；Theos 工程另用 `make clean all` 验证。

此工程仅为源码基线。类名齐全不等于接口或行为一致。原设置入口、宿主接线、资源、配置往返及真机交互均需逐项对照。

## 方法级复核

`python3 audit.py` 根据 arm64-353.json 及当前源码更新 Methods.md。`python3 audit.py --check` 比对已记录的报告，已纳入两条检查脚本。它检查清单是否变化，不验证方法体。

已将 FNBookExportOperation.cancelled 对齐为原子属性及默认 getter。书籍导出任务的释放、数量校验、分享与启动流程仍待还原。

## 设置与配置 · settings6

详见 [Settings.md](Settings.md)。复刻版使用独立存储及 JSON v3，兼容复刻版 v1/v2 导入；原版 FQCF 仅识别。见 [截图状态表](Screenshot.md)。`sh test-store.sh` 用 macOS Foundation 执行文件内容与偏好读写测试；`sh test.sh` 包含配置更新规则编译期断言。`sh check-ios.sh` 检查 iOS 两个架构。


## settings6 续作

保留 settings5 后的顶部导航、隐藏项、启动页与五页独立验收改动，补齐接入契约、纯规则断言及模拟器绑定回归。`FNReadSettings()` 现在按总开关返回生效值，同时保留强度。

- `TEST_RUNNER=/lib/ld-musl-aarch64.so.1 sh test.sh`：Alpine/iSH 本机完整回归；其他环境用 `sh test.sh`。
- `sh test-bindings-ios.sh`：Xcode + 已启动模拟器的生产绑定回归，待在 macOS 执行。
- `sh test-tabs-ios.sh`：五页样例界面，手动步骤见 Settings.md。

这是源码续作包；本轮未生成 iOS dylib/deb，私有宿主接线和原版行为对照仍待验收。

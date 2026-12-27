# settings6 验证记录

环境：Alpine/iSH，aarch64；没有 Xcode/xcrun。

实际命令：

```sh
TEST_RUNNER=/lib/ld-musl-aarch64.so.1 sh test.sh
```

退出码：0。输出：

```text
17 classes, 34 headers, single target OK
显式实现 83；属性推定 100；缺失 0；编码差异 0
44 rows, 3 links, 43 screenshot switches OK
tests/choices.cpp compile-time assertions OK
tests/config.cpp compile-time assertions OK
tests/items.cpp compile-time assertions OK
tests/card.c OK
tests/footer.c OK
tests/glass.c OK
tests/legacy_lens.c OK
tests/lens.c OK
tests/native.c OK
tests/preview.c OK
```

五个 shell 脚本逐个执行 `sh -n`，均通过。新增 `tests/bindings.objc` 仅完成源码编写，尚未 iOS 编译或运行；`check-ios.sh`、`test-store.sh`、`test-bindings-ios.sh` 和样例界面验收均待 Xcode 环境。

本包是源码归档，不含新编译的 dylib/deb。

## settings6-fix1：UIBarButtonItem 选择器修正

`Original/SettingsUI.h` 两处完成按钮改用 `initWithBarButtonSystemItem:primaryAction:`，保留 UIAction 回调与弱引用。`check.py` 增加旧选择器拼写检查，覆盖 `check-ios.sh` 和本地测试入口。

实际验证：隔离副本恢复一处旧写法，确认 `check.py` 以非零状态捕获；两处生产调用检查通过；完整本地回归重跑，退出码 0。当前环境没有 Xcode/xcrun 或 Theos 构建工具，本次未执行 SDK 编译与 Theos 构建。

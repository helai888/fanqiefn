# fanqiefn 二进制重建基线

原始输入是 `layout/Library/MobileSubstrate/DynamicLibraries/fanqiefn.dylib`，包内没有 `.m/.mm/.h` 源码。`fanqiefn-objc.json` 由 `tools/recover-objc.py` 从 arm64 Objective-C runtime 元数据恢复，包含 17 个类、125 个方法和 12 个动态依赖；`FanqiefnRecovered.h` 是可编译的声明草稿。

当前已确认的液态玻璃相关类：

- `FNLegacyGlassView`
- `FNLegacyLensGestureHandler`
- `FNNativeHomeTabBar`
- `FNNativeTabBarBridge`
- `FNGlassSettingsCard`
- `FNGlassPreviewView`
- `FNBackdropActionDelegate`

下一步把 `FNLegacyLensGestureHandler`、`FNNativeTabBarBridge`、`FNGlassSettingsCard` 和 `FNGlassPreviewView` 的实现按方法签名、字符串、常量和调用关系恢复到同一个 `fanqiefn` 源目标，再把导航图标逻辑并入这些实现。此文件夹记录恢复证据，不把独立 `fanqiefnIcons.dylib` 当作最终架构。

## 接口校验检查点

在 GlassIcons 根目录运行 `python3 tools/generate_headers.py` 重建两份头文件，随后运行 `python3 tests/headers.py`。总头文件导入玻璃头文件，避免重复定义。125 条实例方法记录中，5 条 `.cxx_destruct` 只保留在 JSON，其余 120 条用 Clang AST 逐类核对选择器。测试使用精简 UIKit 类型桩，不等同于 iOS SDK 构建。声明中的 NSObject 是占位父类，id 不代表已确定具体对象类型，block 参数列表尚未确定。接入实际视图实现之前仍需核对父类和生命周期。

## 实现清单与图标配置检查点

项目根目录执行 `python3 tools/coverage_report.py > recovered/Coverage.md` 生成当前 Makefile 直接列出的类清单。清单只统计同名实现，不评估行为等价性。`IconPreferences.h` 管理新增的图标偏好，不是原插件备份与恢复模块。读取时只规范化内存副本，点完成才保存。真机待验：旧设置迁移、取消编辑、重启后恢复、重置与同标题标签的预设回退。

`clang -target arm64-apple-ios15.0 -fobjc-arc -Werror -fsyntax-only tests/preferences_syntax.m` 用类型桩检查语法；`tests/preferences.c` 检查数值与长度规则。

# 番茄净化 · 导航图标整合版 3.5.3.1

本目录构建一个与原 `fanqiefn` 同包的 rootless tweak。构建出的入口为 `fanqiefn.dylib`，启动时先加载 `fanqie3x.dylib`（原始核心的独立安装名），再安装导航图标设置功能；原核心和 `SettingsIcons` 图片资源随包保留。

## 构建

目标环境：rootless、iOS 15.0 以上、arm64/arm64e、已配置 Theos 和 iOS SDK。

```sh
# 第一次准备原插件核心和资源
python3 tools/prepare-core.py ../fanqiefn_3.5.3_arm64.deb

# 生成可安装的 deb
make clean package FINALPACKAGE=1
```

`prepare-core.py` 会从原始 deb 的 `data.tar.*` 提取 `fanqiefn.dylib` 与 10 个设置图片资源，把原核心的 `LC_ID_DYLIB` 改成 `@rpath/fanqie3x.dylib`。Makefile 在 layout 阶段后使用 Theos 的 `ldid` 为这个已改名核心重新签名。

如果已有自己的原插件包，直接把 deb 路径传给脚本：

```sh
python3 tools/prepare-core.py /path/to/fanqiefn_3.5.3_arm64.deb
```

## 使用

1. 安装生成的 `fanqiefn` deb，包管理器会处理旧版 `local.fq.glassicons`。
2. 重启番茄小说进程。
3. 在「番茄净化 → 液态玻璃」相关设置中打开导航图标设置；也可在玻璃底栏双指轻点一次，或在参数预览页点「图标设置」。
4. 选择「原样、文字、图文、图标」和图标大小，逐个标签设置常态/选中图标，点「完成」保存。

## 文件说明

- `Icons.m`：导航图标设置页、系统符号/本地缩略图、底栏绘制、原插件类方法连接。
- `Metrics.h`：预览与底栏共用的尺寸计算。
- `NavigationRules.h`：液态玻璃设置分组和紧凑底栏定位。
- `fanqiefn.plist`：同包入口的 Bundle 过滤。
- `layout/Library/MobileSubstrate/DynamicLibraries/fanqie3x.dylib`：由原 deb 生成并改名的原插件核心。
- `layout/Library/Application Support/fanqiefn/SettingsIcons/`：原插件随包图片资源。
- `tools/prepare-core.py`：原 deb 提取、Mach-O 安装名处理和资源同步脚本。

## 回滚

安装前保留原始 `fanqiefn_3.5.3_arm64.deb`。出现界面异常时，重新安装原包并重启番茄小说进程即可；图标设置使用独立偏好键 `local.fq.glassicons.preferences.v1`。

## 回归检查

布局和导航单测：

```sh
cc -std=c11 tests/metrics.c -o /tmp/fqicons-metrics && /tmp/fqicons-metrics
cc -std=c11 tests/navigation.c -o /tmp/fqicons-nav && /tmp/fqicons-nav
```

Theos 构建前可以检查核心切片和安装名：

```sh
file layout/Library/MobileSubstrate/DynamicLibraries/fanqie3x.dylib
strings layout/Library/MobileSubstrate/DynamicLibraries/fanqie3x.dylib | grep '@rpath/fanqie3x.dylib'
```

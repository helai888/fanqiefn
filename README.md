# fanqiefn 单目标开发工程 · dev12

在安装完整 Xcode 的 Mac 上执行 `sh check-ios.sh`，用 iPhoneOS SDK 编译所有源码并临时链接，退出时清理临时产物。页尾组件 FNBookEndFooter 仅做布局适配，默认高度暂为零，尚未接入阅读器。

在有 Theos 和 iOS SDK 的环境用 `make clean all` 测试编译和链接。仅做构建验证，无发行 control、原始核心、安装资源或测试桩。禁止与原版同名类同时加载。当前为 9 个重建类、确认调度、图标编辑器和实验性双模式宿主适配器，缺少其余原始功能及设备验证；并非完整替换包。

宿主适配默认关闭。在开发测试环境将布尔偏好 `local.fq.glassicons.dev.nativeHost` 设为 YES，并选用非原样的图标模式。只在 2–5 个标签均有唯一类型、有效标题、顺序一致且可响应 TouchUpInside 或 PrimaryActionTriggered 的原按钮时尝试装配；切回原样或关闭偏好后重新布局以恢复。检查重排、快速点按、离开窗口和恢复。

经典镜片使用 `local.fq.glassicons.dev.classicHost`，默认关闭。两个开关同时打开时原生优先。经典模式双指横滑选中，双指轻点打开编辑器；复用宿主原底栏，仅追加镜片层。重复标题使用 UITabBarItem 自身图片，可能保留系统标题。

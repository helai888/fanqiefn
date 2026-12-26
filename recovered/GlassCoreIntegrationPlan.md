# 液态玻璃核心恢复计划

## 已恢复的边界

`FNLegacyLensGestureHandler` 负责经典底栏的双指镜片手势、色彩遮罩、标题遮罩和标签选择；`FNNativeTabBarBridge` 负责原生底栏与宿主控制器同步；`FNGlassPreviewView` 和 `FNGlassSettingsCard` 负责设置页预览与参数卡片；`FNLegacyGlassView`、`FNNativeHomeTabBar` 是视图边界；`FNBackdropActionDelegate` 负责图层动作。

## 单一目标合并点

1. 保留原 `fanqiefn` 的类名、设置键、资源路径和底栏回调边界。
2. 把导航图标状态放入原液态玻璃状态对象，不创建第二个 tweak target。
3. 在 `FNLegacyLensGestureHandler` / `FNNativeTabBarBridge` 的布局和选择同步路径调用图标绘制。
4. 在 `FNGlassSettingsCard` / `FNGlassPreviewView` 的原有参数页追加图标设置行和编辑器入口。
5. 最终 Makefile 只保留 `TWEAK_NAME := fanqiefn`，plist 只保留 `fanqiefn.plist`。

## 证据约束

当前二进制没有方法体源码，恢复的声明来自 Objective-C runtime 元数据；方法体需要依据 `glass-strings.txt`、反汇编调用关系和现有界面行为逐段重建。原始 `fanqiefn.dylib` 在源代码重建完成前作为行为基线保留，不直接冒充已恢复源码。

## 预览手势实现检查点（3.5.3.5 源码分支）

`LensRules.h` 通过等宽槽位计算预览索引，左右布局均支持。6% 边界防抖和 1.25 倍横向判定是新设计值，并非原始实现的已知常量。`Icons.m` 中的 FQGILensStrip 仅在编辑器预览启用单指横滑，不注册首页手势。下一步核对首页实际可见按钮顺序和非等宽布局，再决定映射方式。

真机验收：在图文、纯图标、纯文字模式点按与横滑，检查正常/选中图像与辅助功能选中标记；从预览区竖滑应滚动列表；横滑中断应恢复起始项；多次切换显示模式后再次测试竖滑。原样模式应只显示说明文字。

## 首页选中同步与预览坐标检查点

经典底栏读取 selectIndex，原生底栏读取 selectedItem；绘制和打开编辑器共用 resolveSelection。实时索引丢失时，仅在最近一次记录的同一窗口内按标签 ID 重新查找。预览横滑使用编辑器按钮实测区间，布局未就绪时回退等宽规则。首页手势仍由原核心处理。

真机待验：分别从经典和原生底栏的非首项进入编辑器，核对高亮；更换标签顺序后再次打开；切换底栏样式并检查隐藏视图是否影响预览。首页非等宽镜片跟随仍待接入。

## 第七阶段检查点

Original 分支的经典手势现与编辑器共用 fgMeasuredIndex，详细约定见 Original/README.md。待验证真实宿主按钮区间、反向排列、旋转取消及选中动画期间的遮罩恢复。下一步统一图标状态与选中同步接口，保留原核心作为对照。

## 第八阶段检查点

Icons.m 使用窗口级标签和 ID 缓存；重建分支两个选择路径接入可选 FNIconHost 通知。详细兼容范围见 Original/README.md。下一步实现宿主侧渲染与异步确认，再做设备验收。当前发行目标未切换。

## 第九、十阶段检查点

图标绘制入口已连接两个重建选择路径，确认任务按底栏独立管理。tools/source_target.py 可生成独立单目标开发工程，保留根目录发行方案。后续优先完成 SDK 编译链接、真实宿主装配与设备验证，详见 Original/README.md。

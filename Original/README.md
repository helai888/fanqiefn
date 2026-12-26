# 番茄净化 3.5.3 独立源码重建

当前基线为 recovered/original-353.json，针对原版 arm64。17 类，201 条实例方法记录（含 14 条 .cxx_destruct），60 个成员变量、75 条属性记录。11 项 LC_LOAD_DYLIB，不含组件自身。早期的 125 条记录与占位父类头文件仅作历史对照。imp 为原始列表字段，非方法体源码。

FNWeakPlaybackOwner 依据 weak、nonatomic、id 属性和实例方法重建。运行 python3 tests/original.py 核对二进制清单、编译器输出和 arm64 目标文件，使用最小 NSObject 声明。独立源码不与原版同名类一起加载。尚无整包构建或设备验证。

## 第二阶段：FNGlassSettingsCard

原版四个方法均已实现。卡片圆角 12、左右留白 12、首行距顶 10、行距 4；空卡片高 16。普通控件按返回高度向上取整且最低 20，UISlider 和 UISegmentedControl 高 28。另有固定 48 的类型判断尚未确认，当前用 FNCardTallControl 协议显式标记，不代表原版协议。原版传入控件集合的具体类型待核对。

从包根目录执行 python3 -B tests/original.py 检查两类的 arm64 编译与原始元数据。cc -std=c11 tests/card.c -lm -o card-test 后运行 ./card-test 可验证布局。当前未做真机比对。下一项：FNGlassPreviewView 和卡片间的尺寸协作。

## 第三阶段：FNGlassPreviewView

已复建预览布局及刷新框架。宽度大于 24 时布局，预览高 130，单独放在卡片中共高 150。底板高 50，左右边距 10；封面横向间隔 5。第二个标签为蓝色。临时项：封面与标签文案、辅助功能文本、系统模糊材质、底板圆角、固定字号 15 和缩放强度 100。原版材质、选中效果和配置读取仍待对照。tests/preview.c 校验布局计算，tests/original.py 使用 UIKit 声明桩验证三类编译，不含设备渲染测试。

## 第四阶段：经典玻璃底板与图层代理

FNBackdropActionDelegate 返回 NSNull 抑制隐式动作。FNLegacyGlassView 接入预览，内容通过 contentView 承载。阴影半径 14、偏移 (0,5)，浅色/深色透明度分别为 0.16/0.24。几何测试覆盖高度变化和圆角上限。底板仍用 UIKit 系统模糊，原版滤镜与填充图生成、缓存尚待重建。测试桩只用于独立目标文件编译。

下一步 FNNativeHomeTabBar：已核对 didMoveToWindow 和 layoutSubviews 触发 scheduleOpticsRefresh，使用 opticsRefreshPending 合并刷新，refreshOptics: 涉及不同状态的标题属性。刷新时序及配置来源仍待确认，本轮未接入原生底栏。

## 第五阶段：原生底栏与桥接初版

FNNativeHomeTabBar 用主队列合并布局刷新，跨窗口过期任务重新排队。常态和选中态使用 Caption2 作为临时字体，保留其他标题属性。原版多次延迟刷新时序及字号来源尚待复核。

FNNativeTabBarBridge 依赖工程内的 FNTabHost 适配协议。调用方需持有遵循该协议的控制器，传入预建的 nativeBar 和与 items 同序、唯一的数值 types（1–10 项），然后 refresh；切换宿主或替换底栏前先 restoreHost:。协议并非原版宿主的实际接口，当前工程未接入真实控制器。外观保存、重复刷新、宿主拒绝切换和退出时恢复需要设备验收。

执行 python3 -B tests/original.py 检查七类目标文件与接口。tests/native.c 覆盖刷新判定与标签索引，未模拟 UIKit 事件。后续：核对刷新时序与宿主适配，再推进 FNLegacyLensGestureHandler。

## 第六阶段：经典镜片手势初版

FNLegacyLensGestureHandler 的 29 条方法记录（包括自动生成访问器与析构）由 tests/original.py 核对。原版槽位左右留白 4、上下 3，方向判定为横向速度绝对值大于纵向，结束后着色期限 0.7 秒。拖动跟随与松手命中采用当前实现的中心定位，不代表原版全部速度补偿。着色使用蓝色遮罩和标题副本，尚未核对原始色彩参数。

接入约定：由主线程上的宿主实现 FNLensHost（工程适配协议），按视觉顺序提供按钮、标题和底板；持有处理器并设置 bar，将横滑识别器的 target/action 和 delegate 交给处理器。切换宿主前调用 cancelLensTint。尚未连接真实宿主。真机待测：快速松手、取消、后台切换、旋转、已有标题遮罩的恢复及连续拖动。tests/legacy_lens.c 仅测几何和状态规则。

## 第七阶段：经典镜片非等宽槽位

手势开始时将 2–10 个按钮的 bounds 转到底板坐标，横向裁至左右各 4 点的内区。按实际宽度跟随，松手按对应的按钮对象提交；空隙取最近区间，等距取宿主数组中靠前的项。顺序可反向。重叠、完全越界、按钮集合变化或拖动中横向区间改变时取消。规则属于工程实现，并非原版算法结论。tests/legacy_lens.c 验证几何与边界，UIKit 事件仍待真机确认。

下一项：把图标状态和选择同步抽为原生与经典底栏共用的接口，验证标签重排后按 ID 保存选择。当前仍为独立源码，未进入发行目标。

## 第八阶段：图标选择同步接口

IconState.h 统一类型键、选中解析和常态/选中态判定。Icons.m 按 UIWindow 保存标签与最近 ID；优先取有效实时位置，实时位置缺失时按 ID 在新顺序中查找。编辑器打开时读取同一状态，预览点击只影响草稿。唯一类型沿用 t数字；重复类型用 t数字:标题，标题也相同时跳过该组底栏的自定义绘制。重复类型的旧位置相关键未自动迁移，可能需要重选图标。

重建分支新增可选 FNIconHost。原生桥接同步后和经典镜片提交后按宿主实际 fnSelectedType 通知渲染器，要求类型唯一、同步提交，接收端只刷新图标。协议仍待真实控制器实现。tests/icon_state.c 覆盖 1–10 项循环重排、优先级、重复与缺失键。未做 UIKit 整包和真机验证。源码快照未包含 layout；tests/original.py 需在含原核心的工作区执行。

下一步：接入宿主渲染器，核对异步选择确认、拒绝切换、跨窗口和两种底栏互切后的图标显示。

## 第九阶段：底栏选择确认与联动刷新

重建分支直接调用 Icons.m 的 FNRenderIcons，沿用主线程刷新队列。原生桥接以宿主实际选择为准；经典镜片提交后重新读取底栏。40、150、450 ms 为工程复核时间点，新请求替换旧票据，复核时检查窗口、宿主和可见性。超过 450 ms 的变更仍依赖宿主后续同步或布局事件。tests/confirm.c 覆盖判定规则，并非 UIKit 运行测试。

## 第十阶段：隔离的单目标开发工程

从 GlassIcons 根目录执行 `python3 -B tools/source_target.py ../fanqiefn-dev10`，输出位置须为新目录。使用 `python3 -B tests/source_target.py` 校验过滤配置、源码清单与 9 个 arm64 测试桩目标文件。工程仅一个 fanqiefn 目标，包含 Icons.m、8 个重建类文件及确认调度，不含原始核心、发行控制文件或资源。根目录 Makefile 继续保留旧发行方案。两者的同名类不得在一个进程同时加载。

下一步在 Theos 和 iOS SDK 环境执行 `make clean all`，核对 Icons.m 与完整链接，装配实际控制器、底栏和手势。真机验证拒绝/延迟选择、连点、切窗、样式互切及保存后刷新。当前版本仅用于源码构建验证。

## 第十一阶段：原生宿主适配初版

FNHomeHost 通过现有底栏刷新路径装配，仅在单目标开发版开启 `local.fq.glassicons.dev.nativeHost` 布尔偏好且使用非原样模式时生效。2–5 项、唯一类型、标题完整、原控件顺序一致且支持 TouchUpInside 才挂载。通过原控件转发点击，宿主索引决定选中项。退出窗口、关闭开关或模型失配时在刷新中恢复原外观。经典镜片的真实宿主仍待接入。

导出：`python3 -B tools/source_target.py ../fanqiefn-dev11`。15 组 C 规则、原类接口、头文件及偏好语法检查通过。tests/source_target.py 验证单目标的 11 个编译单元清单，其中 10 个由声明桩生成 arm64 目标文件。下一步用真实 SDK 构建 Icons.m 及完整链接，核对原控件事件、重复挂载、标签重排、退出恢复和辅助功能。

## dev11.1：稳定性修复与镜片接入

1–2：挂载未完成时在 finally 中回滚，拒绝复用隐藏、透明、不可交互或空尺寸底栏。3–4：同名标题走原生 item 图像回退；缓存比较标签身份和偏好版本。5–6：重复点击转发给原控件，图片回调校验任务编号和当前页面。7：绘制期间合并请求，最多一次补绘。8：支持 TouchUpInside 和 PrimaryActionTriggered，优先前者，只转发一次；仅有手势或代理的按钮保留原底栏。9：宿主选择事件直接同步，短时复核作为补充。10：开发版使用透明镜片层和双指横滑，复用原始底栏和按钮，不重建背景材质。

开发开关 local.fq.glassicons.dev.nativeHost 和 local.fq.glassicons.dev.classicHost 默认关闭，原生优先；选非原样模式并刷新底栏。两种适配均要求 2–5 个唯一类型及对应原始控件。真机待验：故障回滚、同名标签、复用缓存、连续点击、导入即返回、刷新重入、延迟切换、两种事件、双指横滑和轻点、切窗及还原。重复标题可能保留系统文字。

新增 tests/stability.c 和 tests/changed_icons.py。16 组 C 规则通过，10 个 arm64 目标文件使用声明桩编译，Icons.m 仅抽取缓存、回调和队列片段做语法检查。完整 iOS SDK 编译、链接及真机验收仍待完成。导出 python3 -B tools/source_target.py ../fanqiefn-dev11.1。

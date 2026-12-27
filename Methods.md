# 3.5.3 arm64 接口对照

依据 `GlassIcons/recovered/original-353.json` 的本地快照（去除 imp）。183 项不含 4 个 dealloc 和 14 个 .cxx_destruct。原表未列出类方法。

显式实现 83；属性推定 100；缺失 0；编码差异 0

静态扫描当前源码格式，去掉栈偏移后比较类型。对象具体类型、Block 内部签名、成员布局、编译器实际合成及运行行为未验证。dealloc 单列，仅检查显式实现。

| 类 | 同名父类 | 基线 | 显式 | 属性推定 | 缺失 | 编码差异 | dealloc |
|---|---|---:|---:|---:|---:|---:|---|
| [FNBookExportOperation](Original/FNBookExportOperation.m) | NSObject | 37 | 13 | 24 | 0 | 0 | 缺失 |
| [FNBookExportRowHelper](Original/FNBookExportRowHelper.m) | NSObject | 8 | 2 | 6 | 0 | 0 | — |
| [FNExportSink](Original/FNExportSink.m) | NSObject | 6 | 2 | 4 | 0 | 0 | — |
| [FNStoredZIP](Original/FNStoredZIP.m) | NSObject | 9 | 3 | 6 | 0 | 0 | — |
| [FNChapterParagraphParser](Original/FNChapterParagraphParser.m) | NSObject | 21 | 9 | 12 | 0 | 0 | — |
| [FNBackdropActionDelegate](Original/FNBackdropActionDelegate.m) | NSObject | 1 | 1 | 0 | 0 | 0 | — |
| [FNLegacyGlassView](Original/FNLegacyGlassView.m) | UIView | 5 | 4 | 1 | 0 | 0 | — |
| [FNLegacyLensGestureHandler](Original/FNLegacyLensGestureHandler.m) | NSObject | 27 | 11 | 16 | 0 | 0 | 有 |
| [FNNativeHomeTabBar](Original/FNNativeHomeTabBar.m) | UITabBar | 6 | 4 | 2 | 0 | 0 | — |
| [FNNativeTabBarBridge](Original/FNNativeTabBarBridge.m) | NSObject | 18 | 4 | 14 | 0 | 0 | — |
| [FNWeakPlaybackOwner](Original/FNWeakPlaybackOwner.m) | NSObject | 2 | 0 | 2 | 0 | 0 | — |
| [FNConfigFileOperation](Original/FNConfigFileOperation.m) | NSObject | 13 | 7 | 6 | 0 | 0 | 有 |
| [FNWechatRewardSaver](Original/FNWechatRewardSaver.m) | NSObject | 3 | 1 | 2 | 0 | 0 | — |
| [FNGlassSettingsCard](Original/FNGlassSettingsCard.m) | UIView | 4 | 4 | 0 | 0 | 0 | — |
| [FNGlassPreviewView](Original/FNGlassPreviewView.m) | UIView | 5 | 5 | 0 | 0 | 0 | — |
| [FNProfileSearchObserver](Original/FNProfileSearchObserver.m) | NSObject | 4 | 2 | 2 | 0 | 0 | 有 |
| [FNBookEndFooter](Original/FNBookEndFooter.m) | NSObject | 14 | 11 | 3 | 0 | 0 | — |

## FNBookExportOperation

额外选择器（含推定）：init

原版带存储属性中未找到同名声明：无

| 实例方法 | 原始编码 | 源码推定编码 | 结果 |
|---|---|---|---|
| `finish` | `v16@0:8` | `v@:` | 显式实现 |
| `cancel` | `v16@0:8` | `v@:` | 显式实现 |
| `presentationControllerDidDismiss:` | `v24@0:8@16` | `v@:@` | 显式实现 |
| `popoverPresentationControllerDidDismissPopover:` | `v24@0:8@16` | `v@:@` | 显式实现 |
| `present:completion:` | `v32@0:8@16@?24` | `v@:@@?` | 显式实现 |
| `offerScope` | `v16@0:8` | `v@:` | 显式实现 |
| `validatedCount:` | `Q24@0:8@16` | `Q@:@` | 显式实现 |
| `countChanged:` | `v24@0:8@16` | `v@:@` | 显式实现 |
| `offerRecentCount` | `v16@0:8` | `v@:` | 显式实现 |
| `offerFormats` | `v16@0:8` | `v@:` | 显式实现 |
| `showFailure:` | `v24@0:8@16` | `v@:@` | 显式实现 |
| `shareFile:` | `v24@0:8@16` | `v@:@` | 显式实现 |
| `beginExport:` | `v24@0:8q16` | `v@:q` | 显式实现 |
| `owner` | `@16@0:8` | `@@:` | 属性推定 |
| `setOwner:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `anchor` | `@16@0:8` | `@@:` | 属性推定 |
| `setAnchor:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `bookID` | `@16@0:8` | `@@:` | 属性推定 |
| `setBookID:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `bookTitle` | `@16@0:8` | `@@:` | 属性推定 |
| `setBookTitle:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `scopeTitle` | `@16@0:8` | `@@:` | 属性推定 |
| `setScopeTitle:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `recentCount` | `Q16@0:8` | `Q@:` | 属性推定 |
| `setRecentCount:` | `v24@0:8Q16` | `v@:Q` | 属性推定 |
| `phase` | `q16@0:8` | `q@:` | 属性推定 |
| `setPhase:` | `v24@0:8q16` | `v@:q` | 属性推定 |
| `cancelled` | `B16@0:8` | `B@:` | 属性推定 |
| `setCancelled:` | `v20@0:8B16` | `v@:B` | 属性推定 |
| `workerStarted` | `B16@0:8` | `B@:` | 属性推定 |
| `setWorkerStarted:` | `v20@0:8B16` | `v@:B` | 属性推定 |
| `presented` | `@16@0:8` | `@@:` | 属性推定 |
| `setPresented:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `temporaryDirectory` | `@16@0:8` | `@@:` | 属性推定 |
| `setTemporaryDirectory:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `countAction` | `@16@0:8` | `@@:` | 属性推定 |
| `setCountAction:` | `v24@0:8@16` | `v@:@` | 属性推定 |

## FNBookExportRowHelper

额外选择器（含推定）：无

原版带存储属性中未找到同名声明：无

| 实例方法 | 原始编码 | 源码推定编码 | 结果 |
|---|---|---|---|
| `restoreLabels` | `v16@0:8` | `v@:` | 显式实现 |
| `tap` | `v16@0:8` | `v@:` | 显式实现 |
| `cell` | `@16@0:8` | `@@:` | 属性推定 |
| `setCell:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `button` | `@16@0:8` | `@@:` | 属性推定 |
| `setButton:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `labelFrames` | `@16@0:8` | `@@:` | 属性推定 |
| `setLabelFrames:` | `v24@0:8@16` | `v@:@` | 属性推定 |

## FNExportSink

额外选择器（含推定）：无

原版带存储属性中未找到同名声明：无

| 实例方法 | 原始编码 | 源码推定编码 | 结果 |
|---|---|---|---|
| `write:error:` | `B32@0:8@16^@24` | `B@:@^@` | 显式实现 |
| `text:error:` | `B32@0:8@16^@24` | `B@:@^@` | 显式实现 |
| `handle` | `@16@0:8` | `@@:` | 属性推定 |
| `setHandle:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `offset` | `Q16@0:8` | `Q@:` | 属性推定 |
| `setOffset:` | `v24@0:8Q16` | `v@:Q` | 属性推定 |

## FNStoredZIP

额外选择器（含推定）：无

原版带存储属性中未找到同名声明：无

| 实例方法 | 原始编码 | 源码推定编码 | 结果 |
|---|---|---|---|
| `init` | `@16@0:8` | `@@:` | 显式实现 |
| `addName:text:error:` | `B40@0:8@16@24^@32` | `B@:@@^@` | 显式实现 |
| `finish:` | `B24@0:8^@16` | `B@:^@` | 显式实现 |
| `sink` | `@16@0:8` | `@@:` | 属性推定 |
| `setSink:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `directory` | `@16@0:8` | `@@:` | 属性推定 |
| `setDirectory:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `count` | `Q16@0:8` | `Q@:` | 属性推定 |
| `setCount:` | `v24@0:8Q16` | `v@:Q` | 属性推定 |

## FNChapterParagraphParser

额外选择器（含推定）：无

原版带存储属性中未找到同名声明：无

| 实例方法 | 原始编码 | 源码推定编码 | 结果 |
|---|---|---|---|
| `init` | `@16@0:8` | `@@:` | 显式实现 |
| `flush` | `v16@0:8` | `v@:` | 显式实现 |
| `parser:didStartElement:namespaceURI:qualifiedName:attributes:` | `v56@0:8@16@24@32@40@48` | `v@:@@@@@` | 显式实现 |
| `parser:didEndElement:namespaceURI:qualifiedName:` | `v48@0:8@16@24@32@40` | `v@:@@@@` | 显式实现 |
| `parser:foundCharacters:` | `v32@0:8@16@24` | `v@:@@` | 显式实现 |
| `parser:foundIgnorableWhitespace:` | `v32@0:8@16@24` | `v@:@@` | 显式实现 |
| `parser:foundCDATA:` | `v32@0:8@16@24` | `v@:@@` | 显式实现 |
| `parser:resolveExternalEntityName:systemID:` | `@40@0:8@16@24@32` | `@@:@@@` | 显式实现 |
| `parser:parseErrorOccurred:` | `v32@0:8@16@24` | `v@:@@` | 显式实现 |
| `paragraphs` | `@16@0:8` | `@@:` | 属性推定 |
| `setParagraphs:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `current` | `@16@0:8` | `@@:` | 属性推定 |
| `setCurrent:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `chapterTitle` | `@16@0:8` | `@@:` | 属性推定 |
| `setChapterTitle:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `skippedDepth` | `Q16@0:8` | `Q@:` | 属性推定 |
| `setSkippedDepth:` | `v24@0:8Q16` | `v@:Q` | 属性推定 |
| `headingCandidate` | `B16@0:8` | `B@:` | 属性推定 |
| `setHeadingCandidate:` | `v20@0:8B16` | `v@:B` | 属性推定 |
| `failure` | `@16@0:8` | `@@:` | 属性推定 |
| `setFailure:` | `v24@0:8@16` | `v@:@` | 属性推定 |

## FNBackdropActionDelegate

额外选择器（含推定）：无

原版带存储属性中未找到同名声明：无

| 实例方法 | 原始编码 | 源码推定编码 | 结果 |
|---|---|---|---|
| `actionForLayer:forKey:` | `@32@0:8@16@24` | `@@:@@` | 显式实现 |

## FNLegacyGlassView

额外选择器（含推定）：无

原版带存储属性中未找到同名声明：无

| 实例方法 | 原始编码 | 源码推定编码 | 结果 |
|---|---|---|---|
| `initWithFrame:` | `@48@0:8{CGRect={CGPoint=dd}{CGSize=dd}}16` | `@@:{CGRect={CGPoint=dd}{CGSize=dd}}` | 显式实现 |
| `layoutSubviews` | `v16@0:8` | `v@:` | 显式实现 |
| `traitCollectionDidChange:` | `v24@0:8@16` | `v@:@` | 显式实现 |
| `updateWithCornerRadius:` | `v24@0:8d16` | `v@:d` | 显式实现 |
| `contentView` | `@16@0:8` | `@@:` | 属性推定 |

## FNLegacyLensGestureHandler

额外选择器（含推定）：initForTicks:、initialSize、resignActive:、setInitialSize:、setSnapshotButtons:、setSnapshotLayout:、setSnapshotPlate:、setTickOwner:、snapshotButtons、snapshotLayout、snapshotPlate、tick:、tickOwner

原版带存储属性中未找到同名声明：无

| 实例方法 | 原始编码 | 源码推定编码 | 结果 |
|---|---|---|---|
| `init` | `@16@0:8` | `@@:` | 显式实现 |
| `cancelLensTint` | `v16@0:8` | `v@:` | 显式实现 |
| `gestureRecognizer:shouldReceiveTouch:` | `B32@0:8@16@24` | `B@:@@` | 显式实现 |
| `gestureRecognizerShouldBegin:` | `B24@0:8@16` | `B@:@` | 显式实现 |
| `stopLensTint` | `v16@0:8` | `v@:` | 显式实现 |
| `beginLensTint` | `v16@0:8` | `v@:` | 显式实现 |
| `updateLensTint` | `v16@0:8` | `v@:` | 显式实现 |
| `visibleButtonCount` | `q16@0:8` | `q@:` | 显式实现 |
| `slotFrameAtIndex:count:plate:` | `{CGRect={CGPoint=dd}{CGSize=dd}}40@0:8q16q24@32` | `{CGRect={CGPoint=dd}{CGSize=dd}}@:qq@` | 显式实现 |
| `selectTabAtIndex:` | `v24@0:8q16` | `v@:q` | 显式实现 |
| `handlePan:` | `v24@0:8@16` | `v@:@` | 显式实现 |
| `tintOverlay` | `@16@0:8` | `@@:` | 属性推定 |
| `setTintOverlay:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `tintMask` | `@16@0:8` | `@@:` | 属性推定 |
| `setTintMask:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `tintSources` | `@16@0:8` | `@@:` | 属性推定 |
| `setTintSources:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `originalTitleMasks` | `@16@0:8` | `@@:` | 属性推定 |
| `setOriginalTitleMasks:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `titleCutoutMasks` | `@16@0:8` | `@@:` | 属性推定 |
| `setTitleCutoutMasks:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `tintDisplayLink` | `@16@0:8` | `@@:` | 属性推定 |
| `setTintDisplayLink:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `tintDeadline` | `d16@0:8` | `d@:` | 属性推定 |
| `setTintDeadline:` | `v24@0:8d16` | `v@:d` | 属性推定 |
| `bar` | `@16@0:8` | `@@:` | 属性推定 |
| `setBar:` | `v24@0:8@16` | `v@:@` | 属性推定 |

## FNNativeHomeTabBar

额外选择器（含推定）：无

原版带存储属性中未找到同名声明：无

| 实例方法 | 原始编码 | 源码推定编码 | 结果 |
|---|---|---|---|
| `didMoveToWindow` | `v16@0:8` | `v@:` | 显式实现 |
| `layoutSubviews` | `v16@0:8` | `v@:` | 显式实现 |
| `scheduleOpticsRefresh` | `v16@0:8` | `v@:` | 显式实现 |
| `refreshOptics:` | `v24@0:8@16` | `v@:@` | 显式实现 |
| `opticsRefreshPending` | `B16@0:8` | `B@:` | 属性推定 |
| `setOpticsRefreshPending:` | `v20@0:8B16` | `v@:B` | 属性推定 |

## FNNativeTabBarBridge

额外选择器（含推定）：无

原版带存储属性中未找到同名声明：无

| 实例方法 | 原始编码 | 源码推定编码 | 结果 |
|---|---|---|---|
| `syncSelection` | `v16@0:8` | `v@:` | 显式实现 |
| `restoreHost:` | `v24@0:8@16` | `v@:@` | 显式实现 |
| `refresh` | `v16@0:8` | `v@:` | 显式实现 |
| `tabBar:didSelectItem:` | `v32@0:8@16@24` | `v@:@@` | 显式实现 |
| `controller` | `@16@0:8` | `@@:` | 属性推定 |
| `setController:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `nativeBar` | `@16@0:8` | `@@:` | 属性推定 |
| `setNativeBar:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `types` | `@16@0:8` | `@@:` | 属性推定 |
| `setTypes:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `originalOpacities` | `@16@0:8` | `@@:` | 属性推定 |
| `setOriginalOpacities:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `originalBackground` | `@16@0:8` | `@@:` | 属性推定 |
| `setOriginalBackground:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `originalBackdropVisibility` | `@16@0:8` | `@@:` | 属性推定 |
| `setOriginalBackdropVisibility:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `hostSelection` | `q16@0:8` | `q@:` | 属性推定 |
| `setHostSelection:` | `v24@0:8q16` | `v@:q` | 属性推定 |

## FNWeakPlaybackOwner

额外选择器（含推定）：无

原版带存储属性中未找到同名声明：无

| 实例方法 | 原始编码 | 源码推定编码 | 结果 |
|---|---|---|---|
| `owner` | `@16@0:8` | `@@:` | 属性推定 |
| `setOwner:` | `v24@0:8@16` | `v@:@` | 属性推定 |

## FNConfigFileOperation

额外选择器（含推定）：无

原版带存储属性中未找到同名声明：无

| 实例方法 | 原始编码 | 源码推定编码 | 结果 |
|---|---|---|---|
| `finish` | `v16@0:8` | `v@:` | 显式实现 |
| `message:` | `v24@0:8@16` | `v@:@` | 显式实现 |
| `restore:replace:` | `v28@0:8@16B24` | `v@:@B` | 显式实现 |
| `offerRestore:` | `v24@0:8@16` | `v@:@` | 显式实现 |
| `readURL:` | `v24@0:8@16` | `v@:@` | 显式实现 |
| `documentPickerWasCancelled:` | `v24@0:8@16` | `v@:@` | 显式实现 |
| `documentPicker:didPickDocumentsAtURLs:` | `v32@0:8@16@24` | `v@:@@` | 显式实现 |
| `owner` | `@16@0:8` | `@@:` | 属性推定 |
| `setOwner:` | `v24@0:8@16` | `v@:@` | 属性推定 |
| `importing` | `B16@0:8` | `B@:` | 属性推定 |
| `setImporting:` | `v20@0:8B16` | `v@:B` | 属性推定 |
| `temporaryDirectory` | `@16@0:8` | `@@:` | 属性推定 |
| `setTemporaryDirectory:` | `v24@0:8@16` | `v@:@` | 属性推定 |

## FNWechatRewardSaver

额外选择器（含推定）：无

原版带存储属性中未找到同名声明：无

| 实例方法 | 原始编码 | 源码推定编码 | 结果 |
|---|---|---|---|
| `image:didFinishSavingWithError:contextInfo:` | `v40@0:8@16@24^v32` | `v@:@@^v` | 显式实现 |
| `presenter` | `@16@0:8` | `@@:` | 属性推定 |
| `setPresenter:` | `v24@0:8@16` | `v@:@` | 属性推定 |

## FNGlassSettingsCard

额外选择器（含推定）：无

原版带存储属性中未找到同名声明：无

| 实例方法 | 原始编码 | 源码推定编码 | 结果 |
|---|---|---|---|
| `initWithControls:` | `@24@0:8@16` | `@@:@` | 显式实现 |
| `arrangeWidth:apply:` | `d28@0:8d16B24` | `d@:dB` | 显式实现 |
| `sizeThatFits:` | `{CGSize=dd}32@0:8{CGSize=dd}16` | `{CGSize=dd}@:{CGSize=dd}` | 显式实现 |
| `layoutSubviews` | `v16@0:8` | `v@:` | 显式实现 |

## FNGlassPreviewView

额外选择器（含推定）：无

原版带存储属性中未找到同名声明：无

| 实例方法 | 原始编码 | 源码推定编码 | 结果 |
|---|---|---|---|
| `initWithSelection:` | `@20@0:8B16` | `@@:B` | 显式实现 |
| `sizeThatFits:` | `{CGSize=dd}32@0:8{CGSize=dd}16` | `{CGSize=dd}@:{CGSize=dd}` | 显式实现 |
| `layoutSubviews` | `v16@0:8` | `v@:` | 显式实现 |
| `reloadMaterial` | `v16@0:8` | `v@:` | 显式实现 |
| `refresh` | `v16@0:8` | `v@:` | 显式实现 |

## FNProfileSearchObserver

额外选择器（含推定）：environmentChanged:

原版带存储属性中未找到同名声明：无

| 实例方法 | 原始编码 | 源码推定编码 | 结果 |
|---|---|---|---|
| `init` | `@16@0:8` | `@@:` | 显式实现 |
| `refresh` | `v16@0:8` | `v@:` | 显式实现 |
| `bar` | `@16@0:8` | `@@:` | 属性推定 |
| `setBar:` | `v24@0:8@16` | `v@:@` | 属性推定 |

## FNBookEndFooter

额外选择器（含推定）：无

原版带存储属性中未找到同名声明：无

| 实例方法 | 原始编码 | 源码推定编码 | 结果 |
|---|---|---|---|
| `init` | `@16@0:8` | `@@:` | 显式实现 |
| `view` | `@16@0:8` | `@@:` | 显式实现 |
| `calculateViewSizeWithMaxWidth:` | `{CGSize=dd}24@0:8d16` | `{CGSize=dd}@:d` | 显式实现 |
| `topMargin` | `@16@0:8` | `@@:` | 显式实现 |
| `bottomMargin` | `@16@0:8` | `@@:` | 显式实现 |
| `needTopLine` | `B16@0:8` | `B@:` | 显式实现 |
| `needBottomLine` | `B16@0:8` | `B@:` | 显式实现 |
| `topLineHeight` | `@16@0:8` | `@@:` | 显式实现 |
| `topLineMargin` | `@16@0:8` | `@@:` | 显式实现 |
| `topLineColor` | `@16@0:8` | `@@:` | 显式实现 |
| `padding` | `d16@0:8` | `d@:` | 属性推定 |
| `setPadding:` | `v24@0:8d16` | `v@:d` | 显式实现 |
| `spacerView` | `@16@0:8` | `@@:` | 属性推定 |
| `setSpacerView:` | `v24@0:8@16` | `v@:@` | 属性推定 |

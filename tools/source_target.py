"""Export a clean, single-module development tree. Never stage layout/ binaries."""
from pathlib import Path
import plistlib,shutil,sys
ROOT=Path(__file__).resolve().parents[1]

def export(out):
    out=Path(out).resolve()
    if ROOT==out or ROOT in out.parents:
        raise ValueError('Choose a new directory outside GlassIcons')
    modules=sorted((ROOT/'Original').glob('FN*.m'))
    sources=['Icons.m']+[str(f.relative_to(ROOT)) for f in modules]
    flt=plistlib.loads((ROOT/'fanqiefnIcons.plist').read_bytes())
    if flt!={'Filter':{'Bundles':['com.dragon.read']}}:
        raise ValueError('Unexpected bundle filter')
    out.mkdir(parents=True,exist_ok=False)
    (out/'Original').mkdir()
    for file in [ROOT/'Icons.m',*ROOT.glob('*.h'),*modules,*(ROOT/'Original').glob('*.h')]:
        shutil.copyfile(file,out/file.relative_to(ROOT))
    (out/'fanqiefn.plist').write_bytes(plistlib.dumps(flt))
    (out/'Makefile').write_text('''TARGET := iphone:clang:latest:15.0
ARCHS := arm64
THEOS_PACKAGE_SCHEME := rootless
include $(THEOS)/makefiles/common.mk
TWEAK_NAME := fanqiefn
fanqiefn_FILES := '''+' '.join(sources)+'''
fanqiefn_CFLAGS := -DFN_SOURCE_TARGET=1 -fobjc-arc -fblocks -fvisibility=hidden -Wno-deprecated-declarations
fanqiefn_FRAMEWORKS := UIKit Foundation CoreFoundation QuartzCore ImageIO CoreGraphics PhotosUI UniformTypeIdentifiers
include $(THEOS_MAKE_PATH)/tweak.mk
''')
    (out/'README.md').write_text('''# fanqiefn 单目标开发工程 · dev11.1

在有 Theos 和 iOS SDK 的环境用 `make clean all` 测试编译和链接。仅做构建验证，无发行 control、原始核心、安装资源或测试桩。禁止与原版同名类同时加载。当前为 8 个重建类、确认调度、图标编辑器和实验性双模式宿主适配器，缺少其余原始功能及设备验证；并非完整替换包。

宿主适配默认关闭。在开发测试环境将布尔偏好 `local.fq.glassicons.dev.nativeHost` 设为 YES，并选用非原样的图标模式。只在 2–5 个标签均有唯一类型、有效标题、顺序一致且可响应 TouchUpInside 或 PrimaryActionTriggered 的原按钮时尝试装配；切回原样或关闭偏好后重新布局以恢复。检查重排、快速点按、离开窗口和恢复。

经典镜片使用 `local.fq.glassicons.dev.classicHost`，默认关闭。两个开关同时打开时原生优先。经典模式双指横滑选中，双指轻点打开编辑器；复用宿主原底栏，仅追加镜片层。重复标题使用 UITabBarItem 自身图片，可能保留系统标题。
''')
    return sources

if __name__=='__main__':
    if len(sys.argv)!=2:raise SystemExit('python3 tools/source_target.py NEW_DIRECTORY')
    print('Exported:',*export(sys.argv[1]))

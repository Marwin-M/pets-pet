# 版本图片归档

更新日期：2026-12-11。用于各版本更新说明及 GitHub Release，图片按版本独立保存，不引用会被新版本覆盖的 `Previews/Assets/current.png`。

本目录保留原文件字节，没有重新绘制历史界面，也没有运行或重装旧应用。1.0.0 为历史实机截图；其余主要为原生组件评审图、程序绘制的菜单／位置示意及评审页面截图，具体性质写在对应版本说明中。

早期原图的 27／74、68／42 是历史读数或当时评审样本，作为原始历史参考保留。1.3.0 起公开的 5H＋W 演示使用 66／88；倒计时示例保留原有 1.2 天与周额度 88。所有演示数值都不代表当前账号用量，不改变应用真实数据读取。

## 来源

每张图片的完整来源与 SHA-256 见 [sources.json](sources.json)。`sourcePackageSHA256` 用于确认来源压缩包，`sha256` 用于核对提取图片与原文件一致。

### 1.7.6

`1.7.6/sidebar-light.png` 和 `sidebar-dark.png` 截自 `Previews/position.html` 的新版侧栏布局，使用原生额度组件的评审图片，展示最后一条对话可滚到额度卡上方。两张图均为 696 × 518 像素，演示值为 5H 剩余 66、W 剩余 88。

### 1.7.2

`1.7.2/quota-light.png`、`quota-dark.png` 复用已核对的原生组件图，固定演示 5H 剩余 66、W 剩余 88；`menu-light.png`、`menu-dark.png` 由 `Tools/Preview.swift --menu` 按本次菜单入口生成，为原生绘制的布局示意，不是运行中应用截图。随 1.7.2 GitHub Release 公开展示，并按版本本地归档。

<a id="v100"></a>

### 1.0.0

来自 `dist/releases/1.0.0/preview.png`，拍摄于 2026-10-16 17:34:58；该版由 0.1.1 二进制封存，没有可确认匹配的完整源码快照。

<a id="v110"></a>

### 1.1.0

来自 `dist/releases/1.1.0/preview.png`，与该版匹配源码包的 `Previews/Assets/current.png` 一致。

<a id="v120"></a>

### 1.2.0

浅色来自本版留档 `preview.png`，深色与图标来自本版匹配源码包 `PetsPet-1.2.0-source.zip`。

<a id="v121"></a>

### 1.2.1

浅色来自本版留档 `preview.png`，深色来自本版匹配源码包；外观沿用 1.2.0。

<a id="v122"></a>

### 1.2.2

浅色来自本版留档 `preview.png`，深色来自本版匹配源码包；中央标签已改为上 5H、下 W。

<a id="v123"></a>

### 1.2.3

浅色来自本版留档 `preview.png`，深色来自本版匹配源码包；外观沿用 1.2.2，位置修复另见文字验收记录。

<a id="v130"></a>

### 1.3.0

以 [GitHub v1.3.0 最终公开发布资料](https://github.com/Marwin-M/pets-pet/releases/tag/v1.3.0) 为准：`preview.png` 及 `PetsPet-1.3.0-source.zip`。公开源码包经过发布整理，与更早的本地源码留档不是同一文件；本次未覆盖原源码包。侧栏图是开发阶段评审页面留图，图中目录数值按当时样本保留，最终统计以版本正文的十进制口径为准。

<a id="v140"></a>

### 1.4.0

来自本版留档 `preview.png` 及匹配源码包，包含额度、Pro 倒计时和 Plus 倒计时的深浅样式。

<a id="v141"></a>

### 1.4.1

来自本版留档 `preview.png`（菜单布局示意）及匹配源码包中的额度／Pro 倒计时图。

<a id="v150"></a>

### 1.5.0

图片保留本版构建 18 时的原始归档字节，构建 19 仅修复逻辑、没有界面变化，因此原样复用；`sources.json` 保留提取时的来源包校验值。浅色侧栏位置图来自原构建的 `preview.png`；深色位置图来自已公开的 [1.5.0 文档提交 cce2d40](https://github.com/Marwin-M/pets-pet/commit/cce2d40bce8ccab54a219e6d41f1bb154a3be51b) 中的 `Previews/Assets/position-layout-dark.png`。额度与浅深菜单来自原构建的匹配源码包。

<a id="v170"></a>

### 1.7.0

`startup-html.png` 与 `startup-html-ultrawide.png` 为真实 WebKit 对内置十秒动画的普通／宽屏渲染，扩散光圈保持圆形。只展示 HTML 前景，不包含窗口背后的系统毛玻璃，也不是客户端冷启动截图。`startup-loading.png` 保留开发期间的原生 loading 样式参考；额度模式继续使用已核对的 66／88 示例，不改真实读取。


<a id="v171"></a>

### 1.7.1

`startup-light.png`、`startup-dark.png` 及对应宽屏图为本版真实 WebKit 对明暗两套默认动画的渲染。浅色图为透明前景，深色图包含 Divine 素材自带背景；不含系统毛玻璃，也不是实际客户端冷启动截图。制作日期 2026-10-25；普通图 960 × 600，宽屏图 1680 × 480。浅色沿用已修正圆形光圈的资源；深色来自用户提供的 `ChatGPT-splash-divine.html`，原文件保持不变。

构建 28 同版本修订（2026-10-28）：深色普通／宽屏图更新为修复标题错位字影后的原生 WebKit 渲染，取动画第 3 秒。普通窗口为 1438 × 932 点、Retina 2×，输出 2876 × 1864 像素；宽屏窗口为 1680 × 480 点，遵循动画画布的像素上限。浅色画面未改变，继续使用已核对原图。均不含系统毛玻璃或真实客户端冷启动；来源及 SHA-256 已同步到 `sources.json`。

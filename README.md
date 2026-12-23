<p align="center"><img src="Resources/Logo.png" width="96" height="96" alt=""></p>

# MacDefaultApps · 默认应用管理器

在一个窗口里设置多种文件的默认打开方式。可以先把代码交给 VS Code，再把图片交给「预览」，最后一起核对并应用。界面为简体中文。

A native SwiftUI utility for macOS. Choose default apps for multiple file types, review the entire batch, and restore the last successful changes. The interface is in Simplified Chinese.

**Quick start** · Requires macOS 14+ and Xcode Command Line Tools. Run `make build` in the repository root, then open `.build/MacDefaultApps.app`.

![在同一窗口选择文件类型，核对当前和拟用的默认应用](Resources/Preview.png)

_图中以示例设置演示分组选择。三种类型已选好应用，另两种正等待指定。_

## 从源码运行

需要 macOS 14 或更新版本、支持 macOS 14 SDK 的 Xcode 或 Command Line Tools。构建脚本会为本机架构编译，使用系统自带的框架和工具，无需安装第三方软件包。

如果还没有 Apple 开发工具，请先运行 `xcode-select --install`。

可以按下方命令克隆并构建。如果已[下载源码](https://github.com/yueyuexing/MacDefaultApps/archive/refs/heads/main.zip)，在解压后的目录里从第一条 `make` 命令开始即可。

```sh
git clone https://github.com/yueyuexing/MacDefaultApps.git
cd MacDefaultApps
make build
open .build/MacDefaultApps.app
```

要长期使用，运行 `open .build`，将 **MacDefaultApps.app** 拖到「应用程序」。构建产物使用本地临时签名，未做 Apple 公证。

## 试一次批量设置

1. 在「全部类型」搜索框粘贴 `.py .js .json .yaml`。点「全选」只会选中当前搜索结果。也可以从左侧九个分类里勾选，切换分类时会保留选择。
2. 点「选择应用」，搜索 `VS Code` 并选用。已有相同设置的类型会自动跳过。想处理另一组文件时，重复前两步即可。
3. 在「待更改」中检查每行的当前应用和目标应用。点「预览更改」后仍可以返回，只有点击「应用」才会向 macOS 提交设置。
4. 按 macOS 的提示逐项确认。工具会重新读取实际设置，并列出本次成功、取消或跳过的项目。

找不到某个格式时，用左下角的「添加文件后缀」一次输入多个后缀。如果应用列表没有你需要的程序，可以从访达手动选择。

## 恢复与限制

- **恢复上次更改**　点工具栏的回转箭头，可以预览并恢复最近一批成功修改前的默认应用。如果原应用已移除、原来没有默认应用，或该类型之后又改过，工具会跳过它。新的成功批次会替代上一批恢复记录。
- **同一行共用一个设置**　macOS 按统一类型标识符（UTType）管理默认应用。例如，系统将 `.jpg` 和 `.jpeg` 视为同一类型时，两者只能一起更改。实际类型和别名会随系统和已安装应用变化。
- **确认与停止**　macOS 可能要求按类型确认，或拒绝部分更改。点「停止后续更改」会等待当前请求完成，已成功的项目仍保留。
- **应用兼容性**　可以选择未声明支持某种格式的程序，请先确认它能处理对应文件。网页等类型可能还会受默认浏览器设置影响。

## 本地数据

应用通过 `NSWorkspace` 读取、设置默认应用，使用 `UTType` 识别文件后缀。自定义后缀和最近一批更改记录（类型标识及应用路径）保存在本机的应用偏好中。未提交的选择只在当前会话中保留。工具不读取文档内容，不上传应用列表或使用记录。

## 开发与测试

```sh
make test
make clean
```

测试用内存中的模拟服务和隔离的临时偏好域验证设置、取消、跳过、部分失败与恢复流程，不会更改系统的文件关联。`make clean` 仅清除项目下的 `.build` 目录。

| 路径 | 内容 |
| --- | --- |
| [Sources/Catalog.swift](Sources/Catalog.swift) | 内置分类和后缀 |
| [Sources/Types.swift](Sources/Types.swift) | 类型合并、应用发现与系统接口 |
| [Sources/Model.swift](Sources/Model.swift) | 勾选、更改预览、逐项核对与恢复 |
| [Sources/UI.swift](Sources/UI.swift) · [Sources/Sheets.swift](Sources/Sheets.swift) | 主窗口、应用选择器和预览 |
| [Tools/DrawIcon.m](Tools/DrawIcon.m) | 构建时绘制应用图标 |
| [Tests/Tests.swift](Tests/Tests.swift) | 模拟测试 |

## 许可证

[MIT License](LICENSE)

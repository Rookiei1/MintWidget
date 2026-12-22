# 言片 · MintWidget

把 AI 写的 JSON 变成 iPhone 主屏幕小组件。支持 iOS 17 及以上，提供小号、中号和三个独立卡位。iOS 26 上系统语言模型可用时，直接输入需求即可生成。其他设备可复制提示词给任意聊天助手。

## 第一次使用

1. 选择「卡片 1」，在「让 AI 设计」里输入“做一个 2028 年春节前去旅行的倒计时，出发日是 1 月 12 日”。
2. 点击「本机生成」，或点「复制 AI 提示词」，把提示词发送给聊天助手，再复制回复，回到言片点「粘贴」。
3. 检查大小两种预览，点击「保存到卡片 1」。只有保存过的内容会留到下次启动。
4. 长按主屏幕空白处，通过「编辑」或 ＋ 添加「言片」。长按小组件，在「编辑小组件」里选择卡位。点击已添加的小组件会回到对应编辑页。

可以直接试用下面这段代码。

```json
{
  "title": "去大理",
  "value": "距出发还有",
  "mode": "countdown",
  "target": "2028-01-12",
  "symbol": "airplane",
  "colors": ["#272351", "#6653A2"]
}
```

## 格式

|字段|含义|
|---|---|
|title、value|必填，标题最多 20 字，正文最多 32 字。动态模式把正文放在数值下方|
|mode|text 静态文字、date 日期、year 年度进度、countdown 倒计时|
|target|倒计时的公历日期 yyyy-MM-dd，按设备本地时区计算|
|note|静态文字下的备注，最多 48 字|
|layout|plain 普通、ring 圆环、chart 柱形图|
|progress|0 到 1，普通布局可显示进度条，圆环布局必填，year 自动计算|
|bars|柱形图需要 2 至 14 个 0 到 1 的数|
|symbol|系统 SF Symbols 名称，需设备支持|
|colors|两个 #RRGGBB 渐变色，白色文字适合搭配深背景|

只接受不超过 16 KB 的声明式 JSON。没有远程脚本、任意 Swift 执行或外部实时数据源。示例阅读记录是演示数据。刷新由 WidgetKit 调度，桌面尺寸和刷新时间可能与预览有差异。应用通过 App Group 在本机共享已保存的卡片。复制提示词后，由你决定是否发送给外部服务。

## 开发与验证

macOS 上使用 Xcode 26 和 XcodeGen。在项目根目录执行以下命令。

```sh
swiftc Shared/Card.swift Tests/main.swift -o /tmp/mint-tests
/tmp/mint-tests
xcodegen generate
open MintWidget.xcodeproj
```

自行签名时请为两个 target 分配自己的 Bundle ID 和同一个 App Group，并同步修改 Shared/Mint.entitlements 和 Shared/Face.swift。公开 CI 只验证模型、编译和扩展嵌入。发布使用独立私有环境，先诊断注册，再初始化描述文件，日常发布只读使用签名资料。

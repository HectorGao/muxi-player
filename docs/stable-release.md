# 首个正式版准备

2026-12-02 核对时，本机安装的 alpha.13 是 Apple Silicon 预览版，使用临时签名。钥匙串的代码签名检查返回 `0 valid identities found`。打包脚本与 GitHub 标签流程仍按预览版工作。正式版发布需要先准备可用的 Developer ID Application 签名身份和 Apple 公证凭据。

1. **片源和缓存。** 用固定的测试片库在 CI 验证搜索、分页、断网读缓存和恢复联网后的更新。另用真实片源抽查目录、分集与播放。核对默认源的公开访问方式和使用条件，确认停用片源后不会继续请求，缓存增长有上限，清理缓存会保留收藏、续播和账号。
2. **播放和升级。** 在 Apple Silicon 的最低支持版本 macOS 14 与当前受支持版本上验证干净安装。用可测试的 Emby、Jellyfin、网页与 CMS 样本覆盖播放、切换字幕和音轨、长时间播放、双全屏、断线及续播。用现有 alpha 安装验证升级后的媒体源、钥匙串、收藏和历史，并记录是否需要手动下载安装包。
3. **签名和公证。** 单独增加正式版打包入口。为内置库、Sparkle 和 app 签名，启用 Hardened Runtime，验证其下的实际播放和更新。以最终签名后的库更新运行库哈希。用 `notarytool` 提交并取得 `Accepted`，附加并验证公证票据，从带票据的 app 生成最终 ZIP，并验证最终 DMG。用下载后的文件通过 Gatekeeper 检查。参见 [Apple 公证要求](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution)及 [分发包验证](https://developer.apple.com/documentation/xcode/packaging-mac-software-for-distribution)。
4. **发布和更新。** 正式标签使用通过以上验收的包，避免现有标签流程自动用预览包发布。继续附带项目源码、对应依赖源码、清单和校验值。公开下载核对成功后，再签名并发布更新归档。核对从预览版到正式版的实际安装流程；正式版默认接收稳定更新，预览更新由用户选择。参见 [Sparkle 签名与更新文档](https://sparkle-project.org/documentation/)。

发布范围先保持 Apple Silicon。Intel 和 Windows 分别在对应平台完成构建和播放验收后再列为支持平台。

正式版之后优先把默认片源清单与应用更新分开。清单保留稳定的片源身份和用户开关，应用验证清单签名后才使用新地址，下载失败时沿用上次可用清单。界面分别显示目录可达和播放抽测结果，避免把测速通过当作线路可播。

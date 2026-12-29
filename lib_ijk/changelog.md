# 1.0.8
- 更新 `@seagazer/ccplayer-base` 至 1.0.4，实现 `IPlayerAsync` 与 `IPlayerCapability`（`isFeatureSupported` 统一返回 `false`）
- 修复 `setOption()` 同分类多选项互相覆盖的问题，改为二维存储并在初始化/重建时重新应用
- 监听器改用 `ListenerRegistry` 去重；`release()` 清空监听与状态
- `getBufferPosition()` 返回有效缓冲位置（不可得时返回 0）；`addOnBufferProgressChangedListener()` 不再抛异常
- `setSurface()` 改为告警降级，不再抛异常；异常回调去重，非网络源进入 `STATE_ERROR` 且只上报一次
- `onInfo` 10000/10001/10002 映射缓冲开始/结束/更新状态；缓冲进度由百分比换算为时长
- `startTo()` 记住待执行 seek，在 `onPrepared()` 后执行；重建 native 时重新应用上下文、options 与消息监听
- 修复 `audioInterrupt` 将 DUCK/UNDUCK 误映射为焦点丢失/获取的问题
- 降低高频日志级别

# 1.0.7
- 更新@seagazer/ccplayer-base至1.0.3，跟随 ccplayer 1.3.4 的音频焦点策略、监听注册表与能力查询基座
- 本插件不提供字幕、多轨、超分等能力，CcPlayer.isFeatureSupported 对 IjkPlayer 统一返回 false
- 升级 @ohos/ijkplayer 至 2.0.13
  - 修复 9 项 FFmpeg 安全漏洞（CVE-2018-13301、CVE-2019-11339、CVE-2022-48434、CVE-2023-6603、CVE-2023-6605、CVE-2024-31578、CVE-2024-36617、CVE-2025-10256、CVE-2025-1594）
  - 修复日志文件内存泄漏问题
  - 修复并发调用 stopRecord 导致 pthread_join 崩溃的问题
  - 新增 auto-mediacodec 选项，可通过 setOption 设置
  - 原生库调整为 FFmpeg 动态库拆分，arm64 体积由 26M 增至 27M
- ArkTS 接口声明未变化，IjkPlayerImpl 无需改动

# 1.0.6
- 更新@seagazer/ccplayer-base至1.0.2
- 更新@ohos/ijkplayer至2.0.9
- targetSdkVersion更新至6.1.0（API23）
- 修复部分问题

# 1.0.5
- 增加多路视频同时播放，多路并行需要同时使用多实例方式
- 新增setXComponentId/getXComponentId接口
- 底层同步更新@ohos/ijkplayer至2.0.7版本

# 1.0.4
- 默认开启倍速播放能力，setPlaySpeed前无需再主动配置

# 1.0.3
- 新增setPlaySpeed接口实现
- 修复MediaSource请求头未设置问题

# 1.0.2
- 修复START状态二次失效问题

# 1.0.1
- 新增setOption参数配置接口

# 1.0.0

- 初始版本(基于@ohos/ijkplayer 2.0.6版本)
- 支持网络视频基础播放能力
- 需结合@seagazer/ccplayer使用

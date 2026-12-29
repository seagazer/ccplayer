# 1.0.4

- 新增 `IPlayerAsync` 接口，提供可选的异步生命周期 `stopAsync()` / `resetAsync()` / `releaseAsync()`，不破坏已有 `IPlayer` 实现
- 新增 `AspectRatioCalculator` 模块，导出 `calculateSurfaceSize()` 与 `SurfaceSize`，统一画面比例计算：`AUTO`/固定比例/`CUSTOM` 为 contain，`FILL` 为 cover（保持比例裁切），`STRETCH` 为拉伸铺满
- `PlatformSupport.atLeast()` 在 API 26+ 设备上优先使用 `deviceInfo.apiAvailable('26.0.0')` 判断，旧设备回退 `sdkApiVersion`
- `MediaSource` 新增 `filePath`、`fdOffset`、`fdLength`、`prepareForUse(context)`，支持释放后重新打开文件描述符/rawfile；`release()` 保持幂等
- `MediaSourceFactory.createFile()` 记录文件路径，配合 `prepareForUse()` 支持同一媒体源重复播放
- `IPip` 新增 `isPipActive()` 接口（API 23+）
- 明确 `AspectRatio.FILL` 与 `AspectRatio.STRETCH` 的语义注释

# 1.0.3

- 新增 `PlatformSupport`，封装 `deviceInfo.sdkApiVersion` 与 `canIUse`，用于新版本 API 的运行时门禁
- 新增 `PlayerFeature` 枚举与 `IPlayerCapability` 接口，作为独立能力查询契约，不污染 `IPlayer` 公开接口
- 新增 `AudioFocusStrategy` 枚举，用于区分音频焦点的自动处理与手动处理策略
- 新增 `ListenerRegistry`，基于 Set 实现监听器注册表，避免重复添加导致的重复回调
- `MediaSource` 新增 `fd` 字段与 `bindFd()` 接口，本地文件源的文件描述符由媒体源自持、由 `release()` 统一关闭
- `MediaSource.release()` 调整为幂等实现，避免重复关闭已被系统复用的 fd
- `MediaSourceFactory.createFile()` 不再依赖 `fd://` 字符串反解文件描述符

# 1.0.2

- AspectRatio新增Custom模式，支持用户自定义画面宽高比

# 1.0.1

- 细节优化，修复命名错误问题

# 1.0.0

- 初始版本

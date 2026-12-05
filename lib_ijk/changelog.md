# 1.0.7
- 更新@seagazer/ccplayer-base至1.0.3，跟随 ccplayer 1.3.4 的音频焦点策略、监听注册表与能力查询基座
- 本插件不提供字幕、多轨、超分等能力，CcPlayer.isFeatureSupported 对 IjkPlayer 统一返回 false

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

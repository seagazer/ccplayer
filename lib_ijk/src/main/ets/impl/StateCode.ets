/**
 * Defined the code of ijk callback.
 *
 * Author: Seagazer
 * Date: 2025/8/3
 */
export class StateCode {
    // 10000	缓冲开始	播放器开始缓冲数据
    // 10001	缓冲结束	缓冲完成，即将开始播放
    // 10002	正在缓冲中	extra 参数通常携带缓冲进度（百分比）
    // 10008	播放达到文件末尾（EOF）	媒体文件播放完成
    // 20001	网络带宽不足	可能导致播放卡顿
    // 20002	尝试重新连接网络	网络中断后重试连接
    // 20003	网络连接恢复	网络重新连接成功
    // 20004	开始尝试加载媒体数据	启动媒体加载流程
    // 30001	切换视频轨道	如从标清切换到高清
    // 30002	切换音频轨道	切换不同的音频流
    // 30003	视频解码器初始化完成	视频解码组件准备就绪
    // 30004	音频解码器初始化完成	音频解码组件准备就绪
    // 80001	硬解码开启成功	成功启用硬件解码
    // 80002	硬解码开启失败	自动切换到软件解码
    // 90001	播放器内部状态变化	如从暂停切换到播放状态

    static readonly MEDIA_INFO_VIDEO_RENDERING_START = 3
    static readonly MEDIA_INFO_BUFFERING_START = 10000
    static readonly MEDIA_INFO_BUFFERING_END = 10001
    static readonly MEDIA_INFO_BUFFERING_UPDATE = 10002
}
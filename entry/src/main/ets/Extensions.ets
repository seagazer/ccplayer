import { UIContext } from '@kit.ArkUI';
import { CcPlayer, MediaSource, MediaSourceFactory, PlayerFeature, PlayerState } from '@seagazer/ccplayer';
import { Logger } from './Logger';

const TAG = '[Extensions]'

/**
 * 将毫秒时间格式化为 mm:ss 或 h:mm:ss。
 */
export function timeToString(time: number): string {
    const totalSeconds = Math.max(0, Math.floor(time / 1000))
    const hours = Math.floor(totalSeconds / 3600)
    const minutes = Math.floor((totalSeconds % 3600) / 60)
    const seconds = totalSeconds % 60
    const minuteText = minutes < 10 ? `0${minutes}` : `${minutes}`
    const secondText = seconds < 10 ? `0${seconds}` : `${seconds}`
    return hours > 0 ? `${hours}:${minuteText}:${secondText}` : `${minuteText}:${secondText}`
}

export function toast(uiContext: UIContext, message: string, duration: number = 2000): void {
    try {
        uiContext.getPromptAction().showToast({
            message: message,
            duration: duration
        })
    } catch (e) {
        Logger.e(TAG, 'show toast error= ' + JSON.stringify(e))
    }
}

/**
 * 将播放器状态映射为便于阅读的中文文案。
 */
export function playerStateLabel(state: PlayerState): string {
    switch (state) {
        case PlayerState.STATE_NOT_INIT:
            return '未初始化'
        case PlayerState.STATE_IDLE:
            return '空闲'
        case PlayerState.STATE_PREPARED:
            return '已准备'
        case PlayerState.STATE_STARTED:
            return '播放中'
        case PlayerState.STATE_PAUSED:
            return '已暂停'
        case PlayerState.STATE_STOPPED:
            return '已停止'
        case PlayerState.STATE_COMPLETED:
            return '播放完成'
        case PlayerState.STATE_ERROR:
            return '播放错误'
        case PlayerState.STATE_BUFFER_START:
            return '缓冲中'
        case PlayerState.STATE_BUFFER_END:
            return '缓冲完成'
        case PlayerState.STATE_BUFFER_UPDATE:
            return '缓冲更新'
        default:
            return state
    }
}

export const LOGO_COLOR =
    ['#ffc84747', '#ff5dd2c8', '#ff021fb2', '#ffb3d84f', '#ff6ac847', '#ffd29f5d', '#ff5d8cd7', '#ffd84f4f', '#ffdd77e8']

// 与 PiPWindow.PiPState 对应的状态值，示例工程用数字比较以避免引入 syscap 告警
export const PIP_STATE_ABOUT_TO_START: number = 1
export const PIP_STATE_STARTED: number = 2
export const PIP_STATE_ABOUT_TO_STOP: number = 3
export const PIP_STATE_STOPPED: number = 4

export interface SampleMedia {
    title: string
    asset: string
}

export const VIDEO_SOURCES: SampleMedia[] = [
    { title: '测试视频 1', asset: 'video1.mp4' },
    { title: '测试视频 2', asset: 'video2.mp4' }
]

export const MUSIC_SOURCES: SampleMedia[] = [
    { title: '示例音乐 1', asset: 'music1.mp3' },
    { title: '示例音乐 2', asset: 'music2.mp3' }
]

/**
 * 创建 rawfile 目录下的示例媒体源。
 */
export function createAssetsSource(media: SampleMedia): MediaSource {
    return MediaSourceFactory.createAssets(media.title, media.asset)
}

export interface FeatureItem {
    label: string
    supported: boolean
}

class FeatureDefine {
    feature: PlayerFeature
    label: string

    constructor(feature: PlayerFeature, label: string) {
        this.feature = feature
        this.label = label
    }
}

const FEATURE_DEFINES: FeatureDefine[] = [
    new FeatureDefine(PlayerFeature.SUBTITLE, '字幕'),
    new FeatureDefine(PlayerFeature.TRACK_SELECTION, '选轨'),
    new FeatureDefine(PlayerFeature.SUPER_RESOLUTION, '超分'),
    new FeatureDefine(PlayerFeature.OFFLINE_CACHE, '离线缓存'),
    new FeatureDefine(PlayerFeature.MEDIA_MUTE, '静音'),
    new FeatureDefine(PlayerFeature.PRECISE_SPEED, '精确倍速'),
    new FeatureDefine(PlayerFeature.PLAYBACK_RANGE, '播放区间')
]

/**
 * 查询当前播放内核的能力支持情况，用于对比不同内核（AVPlayer / IjkPlayer）。
 */
export function queryFeatures(player: CcPlayer): FeatureItem[] {
    return FEATURE_DEFINES.map((define: FeatureDefine) => {
        const item: FeatureItem = {
            label: define.label,
            supported: player.isFeatureSupported(define.feature)
        }
        return item
    })
}

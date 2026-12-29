import {
    AudioFocusEvent,
    IJK,
    IPlayer,
    IPlayerAsync,
    IPlayerCapability,
    ListenerRegistry,
    MediaLogger,
    MediaSource,
    MediaSourceType,
    PlayerFeature,
    PlayerState
} from '@seagazer/ccplayer-base';
import media from '@ohos.multimedia.media';
import {
    IjkMediaPlayer,
    InterruptEvent,
    InterruptHintType,
    OnBufferingUpdateListener,
    OnCompletionListener,
    OnErrorListener,
    OnInfoListener,
    OnPreparedListener,
    OnSeekCompleteListener,
    OnVideoSizeChangedListener
} from '@ohos/ijkplayer';
import { StateCode } from './StateCode';
import { IIjk } from '../interface/IIjk';

const TAG = "[IjkPlayerImpl]"

/**
 * The player impl of IjkPlayer.
 *
 * Author: Seagazer
 * Date: 2025/8/2
 */
export class IjkPlayerImpl implements IPlayer, IPlayerAsync, IPlayerCapability, IIjk {
    private player: IjkMediaPlayer
    private currentState = PlayerState.STATE_NOT_INIT
    private mediaSource?: MediaSource = undefined
    private seekPosition = 0
    private pendingSeekPosition = -1
    private isPlayed = false
    private errorReported = false
    private bufferPercent = -1
    private preparedListeners: ListenerRegistry<() => void> = new ListenerRegistry()
    private completedListeners: ListenerRegistry<() => void> = new ListenerRegistry()
    private progressChangedListeners: ListenerRegistry<(position: number) => void> = new ListenerRegistry()
    private bufferProgressChangedListeners: ListenerRegistry<(position: number) => void> = new ListenerRegistry()
    private errorListeners: ListenerRegistry<(code: number, message: string) => void> = new ListenerRegistry()
    private seekChangedListeners: ListenerRegistry<(position: number) => void> = new ListenerRegistry()
    private volumeChangedListeners: ListenerRegistry<(volume: number) => void> = new ListenerRegistry()
    private stateChangedListeners: ListenerRegistry<(newState: PlayerState) => void> = new ListenerRegistry()
    private videoSizeChangedListeners: ListenerRegistry<(width: number, height: number) => void> = new ListenerRegistry()
    private renderFirstFrameListeners: ListenerRegistry<() => void> = new ListenerRegistry()
    private audioFocusChangeListener: ListenerRegistry<(event: AudioFocusEvent) => void> = new ListenerRegistry()
    private isSetupListener = false
    private surfaceContext?: object = undefined
    private currentPosition = 0
    private cbVideoSize: number[] = [-1, -1]
    private cbBuffer: number = -1
    private progressTimer = -1
    private options: Map<string, Map<string, string>> = new Map()
    private xComponentId: string = IJK.ID

    constructor() {
        const id = "IjkPlayerImpl_" + new Date().getTime()
        this.player = new IjkMediaPlayer(id)
        if (MediaLogger.isDebug()) {
            this.player.setDebug(true)
        }
        this.changePlayerState(PlayerState.STATE_IDLE)
    }

    setXComponentId(id: string): void {
        this.xComponentId = id
    }

    getXComponentId(): string {
        return this.xComponentId
    }

    setOption(category: string, key: string, value: string): void {
        let categoryOptions = this.options.get(category)
        if (!categoryOptions) {
            categoryOptions = new Map<string, string>()
            this.options.set(category, categoryOptions)
        }
        categoryOptions.set(key, value)
        if (this.isSetupListener) {
            try {
                this.player.setOption(category, key, value)
            } catch (e) {
                MediaLogger.attentionE(TAG, "set option error= " + JSON.stringify(e))
            }
        }
    }

    private applyOptions(): void {
        this.options.forEach((categoryOptions: Map<string, string>, category: string) => {
            categoryOptions.forEach((value: string, key: string) => {
                MediaLogger.d(TAG, ">> set option category= " + category + ", key= " + key + ", value= " + value)
                this.player.setOption(category, key, value)
            })
        })
    }

    private initIjk(surfaceContext: object) {
        MediaLogger.d(TAG, ">> init ijk")
        this.isSetupListener = true
        this.surfaceContext = surfaceContext
        MediaLogger.d(TAG, ">> native set context= " + surfaceContext + ", xid= " + this.getXComponentId())
        this.player.setContext(surfaceContext, this.getXComponentId())
        MediaLogger.d(TAG, ">> native setup")
        this.player.native_setup()

        this.applyOptions()
        this.player.setOption(IjkMediaPlayer.OPT_CATEGORY_PLAYER, "soundtouch", "1");

        MediaLogger.d(TAG, ">> native register listeners")
        const mOnVideoSizeChangedListener: OnVideoSizeChangedListener = {
            onVideoSizeChanged: (width: number, height: number, sar_num: number, sar_den: number) => {
                MediaLogger.d(TAG, ">> System callback: onVideoSizeChanged")
                if (this.cbVideoSize[0] === width && this.cbVideoSize[1] === height) {
                    MediaLogger.w(TAG, ">> System callback: onVideoSizeChanged, but size is not changed!")
                    return
                }
                this.cbVideoSize[0] = width
                this.cbVideoSize[1] = height
                this.videoSizeChangedListeners.forEach((callback) => {
                    callback(width, height)
                })
            }
        }
        const mOnPreparedListener: OnPreparedListener = {
            onPrepared: () => {
                MediaLogger.d(TAG, ">> System callback: onPrepared")
                this.isPlayed = true
                this.changePlayerState(PlayerState.STATE_PREPARED)
                this.performPendingSeek()
                this.preparedListeners.forEach((callback) => {
                    callback()
                })
                this.startProgressTimer()
            }
        }
        const mOnCompletionListener: OnCompletionListener = {
            onCompletion: () => {
                MediaLogger.d(TAG, ">> System callback: onCompletion")
                this.changePlayerState(PlayerState.STATE_COMPLETED)
                this.completedListeners.forEach((callback) => {
                    callback()
                })
                this.stopProgressTimer()
            }
        }
        const mOnBufferingUpdateListener: OnBufferingUpdateListener = {
            onBufferingUpdate: (percent: number) => {
                if (this.cbBuffer !== percent) {
                    this.logBufferChanged(percent)
                }
            }
        }
        const mOnSeekCompleteListener: OnSeekCompleteListener = {
            onSeekComplete: () => {
                MediaLogger.d(TAG, ">> System callback: onSeekComplete")
                this.seekChangedListeners.forEach((callback) => {
                    callback(this.seekPosition)
                })
            }
        }
        const mOnInfoListener: OnInfoListener = {
            onInfo: (what: number, extra: number) => {
                MediaLogger.d(TAG, ">> System callback: onInfo= " + what)
                // 10000 缓冲开始 / 10001 缓冲结束 / 10002 正在缓冲中
                switch (what) {
                    case StateCode.MEDIA_INFO_VIDEO_RENDERING_START:
                        this.changePlayerState(PlayerState.STATE_STARTED)
                        this.renderFirstFrameListeners.forEach((callback) => {
                            callback()
                        })
                        break
                    case StateCode.MEDIA_INFO_BUFFERING_START:
                        this.changePlayerState(PlayerState.STATE_BUFFER_START)
                        break
                    case StateCode.MEDIA_INFO_BUFFERING_END:
                        this.changePlayerState(PlayerState.STATE_BUFFER_END)
                        break
                    case StateCode.MEDIA_INFO_BUFFERING_UPDATE:
                        this.changePlayerState(PlayerState.STATE_BUFFER_UPDATE)
                        break
                }
            }
        }
        const mOnErrorListener: OnErrorListener = {
            onError: (what: number, extra: number) => {
                MediaLogger.d(TAG, ">> System callback: onError= " + what)
                this.changePlayerState(PlayerState.STATE_ERROR)
                this.stopProgressTimer()
                this.reportError(what, extra.toString())
            }
        }
        this.player.setOnVideoSizeChangedListener(mOnVideoSizeChangedListener)
        this.player.setOnPreparedListener(mOnPreparedListener)
        this.player.setOnCompletionListener(mOnCompletionListener)
        this.player.setOnBufferingUpdateListener(mOnBufferingUpdateListener)
        this.player.setOnSeekCompleteListener(mOnSeekCompleteListener)
        this.player.setOnInfoListener(mOnInfoListener)
        this.player.setOnErrorListener(mOnErrorListener)
        this.player.setMessageListener()
        const audioFocusEvent: Callback<InterruptEvent> = (event) => {
            MediaLogger.d(TAG, ">> audioFocusChanged= " + event)
            switch (event.hintType) {
                case InterruptHintType.INTERRUPT_HINT_PAUSE:
                case InterruptHintType.INTERRUPT_HINT_STOP:
                    this.audioFocusChangeListener.forEach((callback) => {
                        callback(AudioFocusEvent.AUDIO_FOCUS_LOST)
                    })
                    break
                case InterruptHintType.INTERRUPT_HINT_RESUME:
                    this.audioFocusChangeListener.forEach((callback) => {
                        callback(AudioFocusEvent.AUDIO_FOCUS_GAIN)
                    })
                    break
                default:
                    // DUCK/UNDUCK only change the volume, they are not focus lost/gain events.
                    break
            }
        }
        // 设置监听音频中断事件
        this.player.on('audioInterrupt', audioFocusEvent)
    }

    private logBufferChanged(percent: number): void {
        MediaLogger.d(TAG, ">> System callback: onBufferingUpdate= " + percent)
        this.cbBuffer = percent
        this.bufferPercent = percent
        const duration = this.getDuration()
        let position = 0
        if (duration > 0 && percent > 0) {
            position = Math.round(duration * percent / 100)
            if (position > duration) {
                position = duration
            }
        }
        this.bufferProgressChangedListeners.forEach((callback) => {
            callback(position)
        })
    }

    private performPendingSeek(): void {
        if (this.pendingSeekPosition < 0) {
            return
        }
        const position = this.pendingSeekPosition
        this.pendingSeekPosition = -1
        this.seekPosition = position
        try {
            this.player.seekTo(position.toString())
        } catch (e) {
            MediaLogger.attentionE(TAG, "pending seek error= " + JSON.stringify(e))
        }
    }

    private reportError(code: number, message: string): void {
        if (this.errorReported) {
            return
        }
        this.errorReported = true
        this.errorListeners.forEach((callback) => {
            callback(code, message)
        })
    }

    private changePlayerState(state: PlayerState) {
        if (this.currentState === state) {
            return
        }
        this.currentState = state
        this.stateChangedListeners.forEach((callback) => {
            callback(state)
        })
    }

    private rebuildNative(): void {
        try {
            this.player.reset()
            this.changePlayerState(PlayerState.STATE_IDLE)
            if (this.surfaceContext !== undefined) {
                this.player.setContext(this.surfaceContext, this.getXComponentId())
            }
            this.player.native_setup()
            this.applyOptions()
            this.player.setOption(IjkMediaPlayer.OPT_CATEGORY_PLAYER, "soundtouch", "1")
            this.player.setMessageListener()
        } catch (e) {
            MediaLogger.attentionE(TAG, "rebuild native error= " + JSON.stringify(e))
        }
    }

    setMediaSource(mediaSource: MediaSource, onReady?: () => void): void {
        MediaLogger.d(TAG, ">> setMediaSource = " + JSON.stringify(mediaSource))
        this.mediaSource = mediaSource
        this.errorReported = false
        this.bufferPercent = -1
        this.cbBuffer = -1
        this.cbVideoSize = [-1, -1]
        this.pendingSeekPosition = -1
        this.seekPosition = 0
        if (mediaSource.type !== MediaSourceType.NETWORK) {
            MediaLogger.w(TAG, "The ijkPlayer is only support network source!")
            this.changePlayerState(PlayerState.STATE_ERROR)
            this.reportError(-2, "The ijkPlayer is only support network source!")
            return
        }
        if (this.isPlayed && this.isSetupListener) {
            this.rebuildNative()
        }
        const header = mediaSource.httpHeaders
        try {
            this.player.setDataSource(mediaSource.url ?? '')
            if (header !== undefined) {
                const map = new Map<string, string>()
                Object.keys(header).forEach((key) => {
                    map.set(key, header[key])
                    MediaLogger.d(TAG, "url header= [" + key + ":" + header[key] + "]")
                })
                this.player.setDataSourceHeader(map)
            }
        } catch (e) {
            MediaLogger.attentionE(TAG, "set data source error= " + JSON.stringify(e))
            this.changePlayerState(PlayerState.STATE_ERROR)
            this.reportError(-2, "set data source failed")
            return
        }
        onReady?.()
    }

    getMediaSource(): MediaSource | undefined {
        return this.mediaSource
    }

    start(): void {
        MediaLogger.d(TAG, ">> start")
        if (this.getPlayerState() === PlayerState.STATE_IDLE) {
            MediaLogger.d(TAG, ">> prepareAsync")
            this.player.prepareAsync()
        } else {
            MediaLogger.d(TAG, ">> resume play")
            this.player.start()
            this.changePlayerState(PlayerState.STATE_STARTED)
        }
        this.startProgressTimer()
    }

    startTo(position: number): void {
        MediaLogger.d(TAG, ">> start to " + position)
        const state = this.getPlayerState()
        this.start()
        if (state === PlayerState.STATE_IDLE || state === PlayerState.STATE_NOT_INIT) {
            this.pendingSeekPosition = position
        } else {
            this.seekTo(position)
        }
    }

    pause(): void {
        MediaLogger.d(TAG, ">> pause")
        this.player.pause()
        this.stopProgressTimer()
        this.changePlayerState(PlayerState.STATE_PAUSED)
    }

    stop(): void {
        MediaLogger.d(TAG, ">> stop")
        try {
            this.player.stop()
        } catch (e) {
            MediaLogger.attentionE(TAG, "stop error= " + JSON.stringify(e))
        }
        this.stopProgressTimer()
        this.changePlayerState(PlayerState.STATE_STOPPED)
    }

    reset(): void {
        MediaLogger.d(TAG, ">> reset")
        try {
            this.player.reset()
        } catch (e) {
            MediaLogger.attentionE(TAG, "reset error= " + JSON.stringify(e))
        }
        this.stopProgressTimer()
        this.pendingSeekPosition = -1
        this.seekPosition = 0
        this.bufferPercent = -1
        this.cbBuffer = -1
        this.currentPosition = 0
        this.changePlayerState(PlayerState.STATE_IDLE)
    }

    release(): void {
        MediaLogger.d(TAG, ">> release")
        this.stopProgressTimer()
        try {
            if (this.currentState !== PlayerState.STATE_IDLE && this.currentState !== PlayerState.STATE_NOT_INIT) {
                this.player.stop()
            }
        } catch (e) {
            MediaLogger.attentionE(TAG, "stop before release error= " + JSON.stringify(e))
        }
        try {
            this.player.setOnVideoSizeChangedListener(null)
            this.player.setOnPreparedListener(null)
            this.player.setOnCompletionListener(null)
            this.player.setOnBufferingUpdateListener(null)
            this.player.setOnSeekCompleteListener(null)
            this.player.setOnInfoListener(null)
            this.player.setOnErrorListener(null)
            this.player.off('audioInterrupt')
            this.player.release()
        } catch (e) {
            MediaLogger.attentionE(TAG, "release error= " + JSON.stringify(e))
        }
        this.changePlayerState(PlayerState.STATE_NOT_INIT)
        this.clearListeners()
        this.isSetupListener = false
        this.surfaceContext = undefined
        this.mediaSource = undefined
        this.isPlayed = false
        this.errorReported = false
        this.bufferPercent = -1
        this.cbBuffer = -1
        this.cbVideoSize = [-1, -1]
        this.pendingSeekPosition = -1
        this.seekPosition = 0
        this.currentPosition = 0
    }

    private clearListeners(): void {
        this.preparedListeners.clear()
        this.completedListeners.clear()
        this.progressChangedListeners.clear()
        this.bufferProgressChangedListeners.clear()
        this.errorListeners.clear()
        this.seekChangedListeners.clear()
        this.volumeChangedListeners.clear()
        this.stateChangedListeners.clear()
        this.videoSizeChangedListeners.clear()
        this.renderFirstFrameListeners.clear()
        this.audioFocusChangeListener.clear()
    }

    stopAsync(): Promise<void> {
        this.stop()
        return Promise.resolve()
    }

    resetAsync(): Promise<void> {
        this.reset()
        return Promise.resolve()
    }

    releaseAsync(): Promise<void> {
        this.release()
        return Promise.resolve()
    }

    isFeatureSupported(feature: PlayerFeature): boolean {
        // The ijk player is an extended network player, it does not support the platform features.
        return false
    }

    private startProgressTimer() {
        MediaLogger.d(TAG, "startProgressTimer")
        this.stopProgressTimer()
        this.progressTimer = setInterval(() => {
            const position = this.getCurrentPosition()
            if (this.currentPosition !== position) {
                this.progressChangedListeners.forEach((callback) => {
                    callback(position)
                })
                this.currentPosition = position
            }
        }, 300)
    }

    private stopProgressTimer() {
        if (this.progressTimer === -1) {
            return
        }
        MediaLogger.d(TAG, "stopProgressTimer")
        clearInterval(this.progressTimer)
        this.progressTimer = -1
    }

    seekTo(position: number): void {
        this.seekPosition = position
        this.player.seekTo(position.toString())
    }

    setSeekMode(mode: media.SeekMode): void {
        if (mode === media.SeekMode.SEEK_CLOSEST) {
            this.player.setOption(IjkMediaPlayer.OPT_CATEGORY_PLAYER, "enable-accurate-seek", "1")
        }
    }

    setLooper(isLoop: boolean): void {
        MediaLogger.d(TAG, ">> setLooper: " + isLoop)
        this.player.setLoopCount(isLoop)
    }

    setVolume(vol: number): void {
        const volStr = vol.toString()
        this.player.setVolume(volStr, volStr)
    }

    setPlaySpeed(speed: number): void {
        this.player.setSpeed(speed + "f");
    }

    isPlaying(): boolean {
        return this.player.isPlaying()
    }

    getDuration(): number {
        return this.player.getDuration()
    }

    getCurrentPosition(): number {
        return this.player.getCurrentPosition()
    }

    getBufferPosition(): number {
        try {
            const current = this.player.getCurrentPosition()
            const cached = Math.max(this.player.getVideoCachedDuration(), this.player.getAudioCachedDuration())
            const duration = this.player.getDuration()
            let result = cached > 0 ? current + cached : 0
            if (result <= 0 && this.bufferPercent > 0 && duration > 0) {
                result = Math.round(duration * this.bufferPercent / 100)
            }
            if (duration > 0 && result > duration) {
                result = duration
            }
            return result
        } catch (e) {
            return 0
        }
    }

    getPlayerState(): PlayerState {
        MediaLogger.d(TAG, ">> currentState: " + this.currentState)
        return this.currentState
    }

    getSystemPlayer(): IPlayer | media.AVPlayer {
        return this
    }

    getTag(): string {
        return IJK.TAG
    }

    setSurface(surfaceId: string): void {
        MediaLogger.attentionW(TAG, "The ijkPlayer does not support setSurface, use bindXComponent instead!")
    }

    bindXComponent(controller: XComponentController, loadContext: object): void {
        this.surfaceContext = loadContext
        if (!this.isSetupListener) {
            this.initIjk(loadContext)
        }
    }

    addOnPreparedListener(listener: () => void): IPlayer {
        this.preparedListeners.add(listener)
        return this
    }

    removeOnPreparedListener(listener: () => void): IPlayer {
        this.preparedListeners.remove(listener)
        return this
    }

    addOnCompletionListener(listener: () => void): IPlayer {
        this.completedListeners.add(listener)
        return this
    }

    removeOnCompletionListener(listener: () => void): IPlayer {
        this.completedListeners.remove(listener)
        return this
    }

    addOnErrorListener(listener: (code: number, message: string) => void): IPlayer {
        this.errorListeners.add(listener)
        return this
    }

    removeOnErrorListener(listener: (code: number, message: string) => void): IPlayer {
        this.errorListeners.remove(listener)
        return this
    }

    addOnProgressChangedListener(listener: (duration: number) => void): IPlayer {
        this.progressChangedListeners.add(listener)
        return this
    }

    removeOnProgressChangedListener(listener: (duration: number) => void): IPlayer {
        this.progressChangedListeners.remove(listener)
        return this
    }

    addOnBufferProgressChangedListener(listener: (duration: number) => void): IPlayer {
        this.bufferProgressChangedListeners.add(listener)
        return this
    }

    removeOnBufferProgressChangedListener(listener: (duration: number) => void): IPlayer {
        this.bufferProgressChangedListeners.remove(listener)
        return this
    }

    addOnSeekChangedListener(listener: (duration: number) => void): IPlayer {
        this.seekChangedListeners.add(listener)
        return this
    }

    removeOnSeekChangedListener(listener: (duration: number) => void): IPlayer {
        this.seekChangedListeners.remove(listener)
        return this
    }

    addOnVolumeChangedListener(listener: (volume: number) => void): IPlayer {
        this.volumeChangedListeners.add(listener)
        return this
    }

    removeOnVolumeChangedListener(listener: (volume: number) => void): IPlayer {
        this.volumeChangedListeners.remove(listener)
        return this
    }

    addOnStateChangedListener(listener: (state: PlayerState) => void): IPlayer {
        this.stateChangedListeners.add(listener)
        return this
    }

    removeOnStateChangedListener(listener: (state: PlayerState) => void): IPlayer {
        this.stateChangedListeners.remove(listener)
        return this
    }

    addOnVideoSizeChangedListener(listener: (width: number, height: number) => void): IPlayer {
        this.videoSizeChangedListeners.add(listener)
        return this
    }

    removeOnVideoSizeChangedListener(listener: (width: number, height: number) => void): IPlayer {
        this.videoSizeChangedListeners.remove(listener)
        return this
    }

    addOnRenderFirstFrameListener(listener: () => void): IPlayer {
        this.renderFirstFrameListeners.add(listener)
        return this
    }

    removeOnRenderFirstFrameListener(listener: () => void): IPlayer {
        this.renderFirstFrameListeners.remove(listener)
        return this
    }

    addOnAudioFocusChangedListener(listener: (event: AudioFocusEvent) => void): IPlayer {
        this.audioFocusChangeListener.add(listener)
        return this
    }

    removeOnAudioFocusChangedListener(listener: (event: AudioFocusEvent) => void): IPlayer {
        this.audioFocusChangeListener.remove(listener)
        return this
    }
}

import media from '@ohos.multimedia.media';
import { audio } from '@kit.AudioKit';
import {
    AudioFocusEvent,
    IPlayer,
    IPlayerAsync,
    IPlayerCapability,
    ListenerRegistry,
    MediaLogger,
    MediaSource,
    MediaSourceType,
    PlatformSupport,
    PlayerFeature,
    PlayerState
} from '@seagazer/ccplayer-base';

const TAG = "[OhosAvPlayer]"

/**
 * A player impl include audio and video for OpenHarmony 4.0+.
 *
 * Author: Seagazer
 * Date: 2024/9/18
 */
export class AvPlayerImpl implements IPlayer, IPlayerAsync, IPlayerCapability {
    static readonly TAG = "AvPlayer"
    private player?: media.AVPlayer = undefined
    private mediaSource?: MediaSource = undefined
    private curSurfaceId?: string = undefined
    private lastSurfaceId?: string = undefined
    private onReady?: () => void = undefined
    private isLazyInitForPlay = false
    private isPlayed = false
    private currentState = PlayerState.STATE_NOT_INIT
    private avState: string = ''
    private isPrepared = false
    private startPosition = -1
    private errorReported = false
    private desiredLoop?: boolean = undefined
    // The listeners are stored in a registry to avoid the duplicated callback, because the same
    // listener may be added again when the lifecycle of the page is entered repeatedly.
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
    private context: Context
    private bufferPosition: number = 0
    private seekMode: media.SeekMode = media.SeekMode.SEEK_CLOSEST
    private bufferingRecordState: PlayerState[] = []
    private isBuffering: boolean = false

    private constructor(context: Context) {
        this.context = context
        try {
            media.createAVPlayer((err, player) => {
                if (err) {
                    MediaLogger.attentionE(TAG, "init video player error = " + JSON.stringify(err))
                    this.changePlayerState(PlayerState.STATE_NOT_INIT)
                    return
                }
                MediaLogger.d(TAG, "create player success")
                this.player = player
                this.avState = 'idle'
                this.changePlayerState(PlayerState.STATE_IDLE)
                this.init()
                if (this.isLazyInitForPlay && this.mediaSource) {
                    const source = this.mediaSource
                    MediaLogger.w(TAG,
                        "the player is call start before instance is created, need to play now, url = " +
                        JSON.stringify(source))
                    this.isLazyInitForPlay = false
                    this.applyMediaSource(source).catch((e: Error) => {
                        MediaLogger.attentionE(TAG, "apply lazy media source error= " + JSON.stringify(e))
                    })
                }
            })
        } catch (e) {
            MediaLogger.attentionE(TAG, "create AVPlayer error = " + JSON.stringify(e))
            this.changePlayerState(PlayerState.STATE_NOT_INIT)
        }
    }

    static create(context: Context): IPlayer {
        return new AvPlayerImpl(context)
    }

    init() {
        this.player!.on("stateChange", (newState, _) => {
            this.avState = newState
            switch (newState) {
                case "idle":
                    MediaLogger.d(TAG, ">> System callback: idle")
                    this.changePlayerState(PlayerState.STATE_IDLE)
                    this.isPrepared = false
                    break
                case "initialized": // src ready -> initialized
                    MediaLogger.d(TAG, ">> System callback: initialized")
                    this.applySurfaceId()
                    this.preparePlayer()
                    break
                case "prepared":
                    MediaLogger.d(TAG, ">> System callback: prepared")
                    this.isPrepared = true
                    this.changePlayerState(PlayerState.STATE_PREPARED)
                    this.applyLoop()
                    this.preparedListeners.forEach((callback) => {
                        callback()
                    })
                    const onReady = this.onReady
                    this.onReady = undefined
                    onReady?.()
                    break
                case "playing":
                    MediaLogger.d(TAG, ">> System callback: playing")
                    this.changePlayerState(PlayerState.STATE_STARTED)
                    this.applyLoop()
                    break
                case "paused":
                    MediaLogger.d(TAG, ">> System callback: paused")
                    this.changePlayerState(PlayerState.STATE_PAUSED)
                    this.applyLoop()
                    break
                case "completed":
                    MediaLogger.d(TAG, ">> System callback: completed")
                    this.changePlayerState(PlayerState.STATE_COMPLETED)
                    this.applyLoop()
                    this.completedListeners.forEach((callback) => {
                        callback()
                    })
                    break
                case "stopped":
                    MediaLogger.d(TAG, ">> System callback: stopped")
                    this.changePlayerState(PlayerState.STATE_STOPPED)
                    this.isPrepared = false
                    break
                case "released":
                    MediaLogger.d(TAG, ">> System callback: released")
                    this.changePlayerState(PlayerState.STATE_NOT_INIT)
                    break
                case "error":
                    MediaLogger.attentionE(TAG, ">> System callback: error")
                    this.changePlayerState(PlayerState.STATE_ERROR)
                    this.endBuffering(true)
                    break
            }
        })
        this.player!.on("error", (err) => {
            MediaLogger.attentionE(TAG, ">> System callback: onError = " + JSON.stringify(err))
            this.changePlayerState(PlayerState.STATE_ERROR)
            this.endBuffering(true)
            if (err) {
                this.reportError(err.code, err.message)
            } else {
                this.reportError(-1, "unknown error")
            }
        })
        this.player!.on("startRenderFrame", () => {
            MediaLogger.d(TAG, ">> System callback: render first frame ")
            this.renderFirstFrameListeners.forEach((callback) => {
                callback()
            })
        })
        this.player!.on("videoSizeChange", (width: number, height: number) => {
            MediaLogger.d(TAG, ">> System callback: videoSizeChanged: " + width + " x " + height)
            this.videoSizeChangedListeners.forEach((callback) => {
                callback(width, height)
            })
        })
        this.player!.on("seekDone", (position) => {
            MediaLogger.d(TAG, ">> System callback: seekDone: " + position)
            this.seekChangedListeners.forEach((callback) => {
                callback(position)
            })
            if (this.startPosition !== -1) { // start with seek action
                this.startPosition = -1
                // The real state is driven by the 'playing' callback of system, do not change the
                // state here, otherwise the ui will show playing before the player really started.
                this.start()
            }
        })
        this.player!.on("volumeChange", (volume) => {
            MediaLogger.d(TAG, ">> System callback: volumeChange: " + volume)
            this.volumeChangedListeners.forEach((callback) => {
                callback(volume)
            })
        })
        this.player!.on("timeUpdate", (time) => {
            this.progressChangedListeners.forEach((callback) => {
                callback(time)
            })
        })
        this.player!.on("audioInterrupt", (event: audio.InterruptEvent) => {
            MediaLogger.d(TAG, ">> System callback: audioFocusChange: " + JSON.stringify(event))
            if (event.forceType === audio.InterruptForceType.INTERRUPT_FORCE) {
                switch (event.hintType) {
                    case audio.InterruptHint.INTERRUPT_HINT_PAUSE:
                    case audio.InterruptHint.INTERRUPT_HINT_STOP:
                        this.audioFocusChangeListener.forEach((listener) => {
                            listener(AudioFocusEvent.AUDIO_FOCUS_LOST)
                        })
                        break
                }
            } else { //audio.InterruptForceType.INTERRUPT_SHARE
                switch (event.hintType) {
                    case audio.InterruptHint.INTERRUPT_HINT_RESUME:
                        this.audioFocusChangeListener.forEach((listener) => {
                            listener(AudioFocusEvent.AUDIO_FOCUS_GAIN)
                        })
                        break
                }
            }
        })
        this.player!.on("bufferingUpdate", (type: media.BufferingInfoType, value: number) => {
            switch (type) {
                case media.BufferingInfoType.BUFFERING_START:
                    MediaLogger.d(TAG, ">> System callback: BUFFERING_START")
                    this.beginBuffering()
                    this.changePlayerState(PlayerState.STATE_BUFFER_START)
                    break
                case media.BufferingInfoType.BUFFERING_PERCENT:
                    MediaLogger.d(TAG, ">> System callback: BUFFERING_PERCENT, value= " + value)
                    this.changePlayerState(PlayerState.STATE_BUFFER_UPDATE)
                    break
                case media.BufferingInfoType.BUFFERING_END:
                    MediaLogger.d(TAG, ">> System callback: BUFFERING_END")
                    const lastState = this.endBuffering(false)
                    if (lastState === undefined) {
                        MediaLogger.d(TAG, "state is not changed between buffering")
                        // state not changed between buffering, just callback #BufferEnd
                        this.changePlayerState(PlayerState.STATE_BUFFER_END)
                        break
                    }
                    if (lastState === PlayerState.STATE_ERROR) {
                        // not callback anymore if cause error between buffering
                        MediaLogger.w(TAG, "last state is error between buffering")
                        break
                    }
                    MediaLogger.d(TAG, "state is changed to #" + lastState + " between buffering")
                    this.changePlayerState(PlayerState.STATE_BUFFER_END)
                    // resume to the latest state between buffering
                    this.changePlayerState(lastState)
                    // clear record state
                    this.bufferingRecordState = []
                    break
                case media.BufferingInfoType.CACHED_DURATION:
                    const current = this.getCurrentPosition();
                    const buffer = value > 0 ? (current + value) : 0;
                    this.updateBufferPosition(buffer)
                    break
            }
        })
    }

    private preparePlayer(): void {
        if (!this.player) {
            return
        }
        try {
            this.player.prepare().catch((err: Error) => {
                MediaLogger.attentionE(TAG, "prepare error= " + JSON.stringify(err))
                this.reportError(-1, err.message)
            })
        } catch (e) {
            MediaLogger.attentionE(TAG, "prepare error= " + JSON.stringify(e))
            this.reportError(-1, "prepare failed")
        }
    }

    private applyLoop(): void {
        if (!this.player || this.desiredLoop === undefined) {
            return
        }
        if (!this.isInPlayReadyState()) {
            return
        }
        try {
            this.player.loop = this.desiredLoop
        } catch (e) {
            MediaLogger.attentionE(TAG, "set loop cause error= " + JSON.stringify(e))
        }
    }

    private applySurfaceId(): void {
        if (!this.player || !this.curSurfaceId) {
            return
        }
        if (this.curSurfaceId === this.lastSurfaceId) {
            return
        }
        if (!this.canApplySurface()) {
            return
        }
        try {
            this.player.surfaceId = this.curSurfaceId
            this.lastSurfaceId = this.curSurfaceId
            MediaLogger.d(TAG, ">> set surface: " + this.curSurfaceId)
        } catch (e) {
            MediaLogger.attentionE(TAG, "set surface cause error= " + JSON.stringify(e))
        }
    }

    private canApplySurface(): boolean {
        return this.avState === 'initialized' || this.avState === 'prepared' || this.avState === 'playing' ||
            this.avState === 'paused' || this.avState === 'completed' || this.avState === 'stopped'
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

    private updateBufferPosition(value: number): void {
        const duration = this.getDuration()
        let buffer = value > 0 ? value : 0
        if (duration > 0) {
            buffer = Math.min(buffer, duration)
        }
        if (buffer > this.bufferPosition) {
            this.bufferPosition = buffer
        }
        this.notifyBufferProgress()
    }

    private resetBufferPosition(position: number = 0): void {
        const duration = this.getDuration()
        let buffer = position > 0 ? position : 0
        if (duration > 0) {
            buffer = Math.min(buffer, duration)
        }
        this.bufferPosition = buffer
        this.notifyBufferProgress()
    }

    private notifyBufferProgress(): void {
        const position = Math.round(this.bufferPosition)
        this.bufferProgressChangedListeners.forEach((callback) => callback(position))
    }

    private beginBuffering() {
        if (this.isBuffering) {
            return
        }
        this.isBuffering = true
        const currentState = this.getPlayerState()
        if (currentState !== PlayerState.STATE_BUFFER_START && currentState !== PlayerState.STATE_BUFFER_UPDATE &&
            currentState !== PlayerState.STATE_IDLE && currentState !== PlayerState.STATE_COMPLETED) {
            this.bufferingRecordState.push(currentState)
        }
    }

    private endBuffering(isEndByError: boolean) {
        if (this.isBuffering) {
            this.isBuffering = false
            MediaLogger.w(TAG, "record state between buffering is " + JSON.stringify(this.bufferingRecordState))
            if (this.bufferingRecordState.length > 0) {
                const lastState = this.bufferingRecordState.pop()
                MediaLogger.w(TAG, "last state between buffering is " + lastState)
                if (isEndByError) { // clear state
                    this.bufferingRecordState = []
                }
                return lastState
            }
        }
        return undefined
    }

    isPlaying(): boolean {
        return this.currentState === PlayerState.STATE_STARTED
    }

    getPlayerState(): PlayerState {
        MediaLogger.d(TAG, ">> currentState: " + this.currentState)
        return this.currentState
    }

    isFeatureSupported(feature: PlayerFeature): boolean {
        switch (feature) {
            case PlayerFeature.SUBTITLE:
            case PlayerFeature.TRACK_SELECTION:
                return PlatformSupport.atLeast(12)
            case PlayerFeature.MEDIA_MUTE:
                return PlatformSupport.atLeast(12)
            case PlayerFeature.SUPER_RESOLUTION:
                return PlatformSupport.atLeast(18)
            case PlayerFeature.PRECISE_SPEED:
                return PlatformSupport.atLeast(20)
            case PlayerFeature.PLAYBACK_RANGE:
                return PlatformSupport.atLeast(18)
            case PlayerFeature.OFFLINE_CACHE:
                return PlatformSupport.atLeast(23)
            default:
                // The qoe metrics is not implemented yet.
                return false
        }
    }

    private changePlayerState(state: PlayerState) {
        if (this.currentState === state) {
            return
        }
        if (this.isBuffering && state !== PlayerState.STATE_BUFFER_START && state !== PlayerState.STATE_BUFFER_UPDATE) {
            this.bufferingRecordState.push(state)
        }
        this.currentState = state
        this.stateChangedListeners.forEach((callback) => {
            callback(state)
        })
    }

    async setMediaSource(mediaSource: MediaSource, onReady?: () => void) {
        MediaLogger.d(TAG, ">> setMediaSource = " + JSON.stringify(mediaSource))
        const previousSource = this.mediaSource
        // The old player must be reset before the old media source is released, otherwise the fd
        // which is still used by the native player may be closed.
        if (this.player && this.isPlayed) {
            await this.resetPlayerForNewSource()
        }
        if (previousSource && previousSource !== mediaSource) {
            previousSource.release(this.context)
        }
        this.mediaSource = mediaSource
        this.onReady = onReady
        this.isPlayed = true
        this.isPrepared = false
        this.startPosition = -1
        this.errorReported = false
        this.bufferPosition = 0
        this.notifyBufferProgress()
        const prepared = await mediaSource.prepareForUse(this.context)
        if (!prepared) {
            this.mediaSource = undefined
            this.changePlayerState(PlayerState.STATE_ERROR)
            this.reportError(-1, "prepare media source failed")
            return
        }
        await this.applyMediaSource(mediaSource)
    }

    private async resetPlayerForNewSource(): Promise<void> {
        if (!this.player) {
            return
        }
        try {
            await this.player.reset()
        } catch (e) {
            MediaLogger.attentionE(TAG, "reset before setMediaSource cause error= " + JSON.stringify(e))
        }
        this.avState = 'idle'
        this.isPrepared = false
        this.isBuffering = false
        this.bufferingRecordState = []
    }

    getMediaSource(): MediaSource | undefined {
        return this.mediaSource
    }

    private buildPlaybackStrategy(mediaSource: MediaSource): media.PlaybackStrategy {
        if (mediaSource.strategy) {
            return mediaSource.strategy
        }
        return {
            preferredWidth: 1920,
            preferredHeight: 1080,
            preferredBufferDuration: 3,
            preferredHdr: false
        }
    }

    private async applyMediaSource(mediaSource: MediaSource): Promise<void> {
        if (!this.player) {
            MediaLogger.w(TAG,
                "the player is not created finish, mark lazy to play when the player instance is created!")
            this.isLazyInitForPlay = true
            return
        }
        this.isLazyInitForPlay = false
        try {
            if (mediaSource.type === MediaSourceType.NETWORK || mediaSource.type === MediaSourceType.STREAM) {
                await this.applyNetworkSource(mediaSource)
                return
            }
            if (PlatformSupport.atLeast(26) && mediaSource.fd !== undefined) {
                const fdSrc: media.AVFileDescriptor = { fd: mediaSource.fd }
                if (mediaSource.fdOffset !== undefined) {
                    fdSrc.offset = mediaSource.fdOffset
                }
                if (mediaSource.fdLength !== undefined) {
                    fdSrc.length = mediaSource.fdLength
                }
                const src = media.createMediaSourceWithFd(fdSrc)
                if (src) {
                    await this.player.setMediaSource(src, this.buildPlaybackStrategy(mediaSource))
                    return
                }
            }
            this.applyLocalSourceFallback(mediaSource)
        } catch (e) {
            MediaLogger.attentionE(TAG, "set media source error= " + JSON.stringify(e))
            this.reportError(-1, "set media source failed")
        }
    }

    private async applyNetworkSource(mediaSource: MediaSource): Promise<void> {
        if (!mediaSource.url) {
            this.reportError(-1, "media url is empty")
            return
        }
        const source = mediaSource.httpHeaders ?
            media.createMediaSourceWithUrl(mediaSource.url, mediaSource.httpHeaders) :
            media.createMediaSourceWithUrl(mediaSource.url)
        await this.player!.setMediaSource(source, this.buildPlaybackStrategy(mediaSource))
    }

    private applyLocalSourceFallback(mediaSource: MediaSource): void {
        // The action set surface must between set url and prepare.
        switch (mediaSource.type) {
            case MediaSourceType.ASSETS:
                if (mediaSource.fd !== undefined) {
                    const avFileDescriptor: media.AVFileDescriptor = {
                        fd: mediaSource.fd,
                        offset: mediaSource.fdOffset ?? 0,
                        length: mediaSource.fdLength ?? 0
                    }
                    this.player!.fdSrc = avFileDescriptor
                }
                break
            case MediaSourceType.FILE:
            case MediaSourceType.NETWORK:
            case MediaSourceType.STREAM:
                if (mediaSource.url) {
                    this.player!.url = mediaSource.url
                }
                break
        }
    }

    async start() {
        MediaLogger.d(TAG, ">> start, isPrepared = " + this.isPrepared)
        if (!this.player) {
            MediaLogger.attentionW(TAG, "start failed, the player is not created yet!")
            return
        }
        try {
            if (this.startPosition !== -1) { // start with seek action
                MediaLogger.d(TAG, "start to " + this.startPosition)
                this.seekTo(this.startPosition)
            } else {
                this.player.play().catch((e: Error) => {
                    MediaLogger.attentionE(TAG, "start cause error= " + JSON.stringify(e))
                })
            }
        } catch (e) {
            MediaLogger.attentionE(TAG, "start cause error= " + JSON.stringify(e))
        }
    }

    async startTo(position: number) {
        MediaLogger.d(TAG, ">> start to: " + position)
        this.startPosition = position
        await this.start()
    }

    async pause() {
        MediaLogger.d(TAG, ">> pause")
        if (!this.player) {
            MediaLogger.attentionW(TAG, "pause failed, the player is not created yet!")
            return
        }
        try {
            await this.player.pause()
        } catch (e) {
            MediaLogger.attentionE(TAG, "pause cause error= " + JSON.stringify(e))
        }
    }

    private async doStop(): Promise<void> {
        MediaLogger.d(TAG, ">> stop")
        if (!this.player) {
            MediaLogger.attentionW(TAG, "stop failed, because the player is not created yet")
            return
        }
        if (this.isInPlayReadyState()) {
            try {
                await this.player.stop()
            } catch (e) {
                MediaLogger.attentionE(TAG, "stop cause error= " + JSON.stringify(e))
            }
        } else {
            MediaLogger.attentionW(TAG, "stop failed, because current state is not prepared/playing/paused/completed")
        }
    }

    stop(): void {
        this.doStop().catch((e: Error) => {
            MediaLogger.attentionE(TAG, "stop cause error= " + JSON.stringify(e))
        })
    }

    stopAsync(): Promise<void> {
        return this.doStop()
    }

    private async doReset(): Promise<void> {
        MediaLogger.d(TAG, ">> reset")
        if (!this.player) {
            MediaLogger.attentionW(TAG, "reset failed, the player is not created yet!")
            return
        }
        try {
            await this.player.reset()
        } catch (e) {
            MediaLogger.attentionE(TAG, "reset cause error= " + JSON.stringify(e))
        }
        this.avState = 'idle'
        this.isPrepared = false
        this.isBuffering = false
        this.bufferingRecordState = []
        this.startPosition = -1
        this.errorReported = false
        this.resetBufferPosition(0)
    }

    reset(): void {
        this.doReset().catch((e: Error) => {
            MediaLogger.attentionE(TAG, "reset cause error= " + JSON.stringify(e))
        })
    }

    resetAsync(): Promise<void> {
        return this.doReset()
    }

    private detachPlayerCallbacks(player: media.AVPlayer): void {
        try {
            player.off("stateChange")
            player.off("error")
            player.off("startRenderFrame")
            player.off("videoSizeChange")
            player.off("seekDone")
            player.off("volumeChange")
            player.off("timeUpdate")
            player.off("audioInterrupt")
            player.off("bufferingUpdate")
        } catch (e) {
            MediaLogger.attentionE(TAG, "detach player callbacks error= " + JSON.stringify(e))
        }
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

    private cleanupAfterRelease(): void {
        // The media source holds the file descriptor of a local file source, it must be released here,
        // otherwise the fd will leak until another source is set.
        this.mediaSource?.release(this.context)
        this.mediaSource = undefined
        this.isPrepared = false
        this.isPlayed = false
        this.isLazyInitForPlay = false
        this.isBuffering = false
        this.bufferPosition = 0
        this.startPosition = -1
        this.lastSurfaceId = undefined
        this.bufferingRecordState = []
        this.errorReported = false
        this.desiredLoop = undefined
        this.avState = ''
    }

    release(): void {
        this.releaseAsync().catch((e: Error) => {
            MediaLogger.attentionE(TAG, "release cause error= " + JSON.stringify(e))
        })
    }

    async releaseAsync(): Promise<void> {
        MediaLogger.d(TAG, ">> release")
        const player = this.player
        if (!player) {
            this.cleanupAfterRelease()
            return
        }
        this.detachPlayerCallbacks(player)
        this.changePlayerState(PlayerState.STATE_NOT_INIT)
        this.clearListeners()
        let failed = false
        try {
            if (this.isInPlayReadyState()) {
                await player.stop()
            }
            await player.reset()
            await player.release()
        } catch (e) {
            failed = true
            MediaLogger.attentionE(TAG, "release cause error= " + JSON.stringify(e))
        }
        if (!failed) {
            // The player is destroyed, mark it undefined to avoid any use after release.
            this.player = undefined
        }
        this.cleanupAfterRelease()
        if (failed) {
            throw new Error("release player failed")
        }
    }

    seekTo(position: number) {
        MediaLogger.d(TAG, ">> seek to: " + position)
        if (this.isInPlayReadyState()) {
            this.resetBufferPosition(position)
            try {
                this.player!.seek(position, this.seekMode)
            } catch (e) {
                MediaLogger.attentionE(TAG, "seek cause error= " + JSON.stringify(e))
            }
        } else {
            MediaLogger.attentionW(TAG, "seek failed, because current state is not prepared/playing/paused/completed")
        }
    }

    setSeekMode(mode: media.SeekMode) {
        MediaLogger.d(TAG, ">> set seek mode: " + mode)
        this.seekMode = mode
    }

    setVolume(vol: number) {
        MediaLogger.d(TAG, ">> set volume: " + vol)
        if (this.isInPlayReadyState()) {
            try {
                this.player!.setVolume(vol)
            } catch (e) {
                MediaLogger.attentionE(TAG, "set volume cause error= " + JSON.stringify(e))
            }
        } else {
            MediaLogger.attentionW(TAG, "set volume failed, because current state is not prepared/playing/paused/completed")
        }
    }

    setPlaySpeed(speed: number | media.PlaybackSpeed): void {
        MediaLogger.d(TAG, ">> set play speed: " + speed)
        // only set success at state prepared/playing/paused/completed
        if (this.isInPlayReadyState()) {
            try {
                this.player!.setSpeed(speed)
            } catch (e) {
                MediaLogger.attentionE(TAG, "set speed cause error= " + JSON.stringify(e))
            }
        } else {
            MediaLogger.attentionW(TAG, "set speed failed, because current state is not prepared/playing/paused/completed")
        }
    }

    private isInPlayReadyState(): boolean {
        return this.isPlaying() || this.currentState === PlayerState.STATE_PAUSED || this.currentState === PlayerState.STATE_COMPLETED
            || this.currentState === PlayerState.STATE_PREPARED
    }

    setLooper(isLoop: boolean) {
        MediaLogger.d(TAG, ">> set loop: " + isLoop)
        this.desiredLoop = isLoop
        this.applyLoop()
    }

    getDuration(): number {
        if (!this.player) {
            return 0
        }
        return Math.round(this.player.duration)
    }

    getCurrentPosition(): number {
        if (!this.player) {
            return 0
        }
        return Math.round(this.player.currentTime)
    }

    getBufferPosition(): number {
        return Math.round(this.bufferPosition)
    }

    setSurface(surfaceId: string) {
        this.curSurfaceId = surfaceId
        this.applySurfaceId()
    }

    bindXComponent(controller: XComponentController, loadContext: object): void {
        this.curSurfaceId = controller.getXComponentSurfaceId()
        this.applySurfaceId()
    }

    getSystemPlayer(): media.AVPlayer | IPlayer {
        return this.player ?? this
    }

    getTag(): string {
        return AvPlayerImpl.TAG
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

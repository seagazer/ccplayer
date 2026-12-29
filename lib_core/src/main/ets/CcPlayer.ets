import { AvPlayerImpl } from './core/impl/AvPlayerImpl';
import { AvSessionManager } from './core/AvSessionManager';
import { BackgroundPlayManager } from './core/BackgroundPlayManager';
import { PiPWindow, window } from '@kit.ArkUI';
import { fileIo } from '@kit.CoreFileKit';
import { PipManager } from './core/PipManager';
import { GestureLiveData } from './overlay/livedata/GestureLiveData';
import {
    AudioFocusEvent,
    AudioFocusStrategy,
    AvSessionCallback,
    IAvSession,
    IMediaExt,
    IPip,
    IPlayer,
    IPlayerAsync,
    IPlayerCapability,
    MediaLogger,
    MediaSource,
    PlayerFeature,
    PlayerState
} from '@seagazer/ccplayer-base';
import { common, wantAgent } from '@kit.AbilityKit';
import { media } from '@kit.MediaKit';
import { avSession } from '@kit.AVSessionKit';
import { SuppressWarnings, SuppressWarningsType } from '@kit.BasicServicesKit';

const TAG = '[CcPlayer]'

interface CapabilityPlayer extends IPlayer, IPlayerCapability {
}

/**
 * The player for audio or video.
 *
 * Author: Seagazer
 * Date: 2022/8/17
 */
export class CcPlayer implements IPlayer, IPlayerAsync, IAvSession, IPip, IMediaExt, IPlayerCapability {
    private player: IPlayer
    private context: Context
    private isBackgroundPlay = false
    private isReleased = false
    private releaseTask?: Promise<void> = undefined
    private audioFocusStrategy: AudioFocusStrategy = AudioFocusStrategy.AUTO
    private isDefaultAudioFocusListenerAdded = false
    private playSpeed: number = 1.0
    private isLoop: boolean = false
    private volume: number = 1.0
    private videoWidth: number = 0
    private videoHeight: number = 0
    private gestureChannel: GestureLiveData = new GestureLiveData()
    private avSessionManager?: AvSessionManager = undefined
    private agentInfo?: wantAgent.WantAgentInfo = undefined
    private onMediaChangedListeners: Array<(source: MediaSource) => void> = new Array()
    private xComponentController?: XComponentController = undefined
    private pipManager?: PipManager = undefined
    private defaultAudioFocusChangedListener: (event: AudioFocusEvent) => void = (event: AudioFocusEvent) => {
        switch (event) {
            case AudioFocusEvent.AUDIO_FOCUS_LOST:
                if (this.player.isPlaying()) {
                    this.pause()
                }
                break
            case AudioFocusEvent.AUDIO_FOCUS_GAIN:
                if (this.player.getPlayerState() === PlayerState.STATE_PAUSED) {
                    this.start()
                }
                break
        }
    }

    private videoSizeChangedListener = (width: number, height: number) => {
        this.videoWidth = width
        this.videoHeight = height
    }

    constructor(context: Context) {
        this.context = context
        this.player = AvPlayerImpl.create(context)
        this.init()
    }

    private init() {
        if (this.avSessionManager) {
            MediaLogger.attentionW(TAG, "The instance of the player is changed, release the av session and reInit again!")
            this.avSessionManager.release().catch((e: Error) => {
                MediaLogger.attentionE(TAG, 'release av session cause error= ' + JSON.stringify(e))
            })
        }
        this.avSessionManager = new AvSessionManager(this)
        // The listener state belongs to the previous player instance, so reset it before attach.
        this.isDefaultAudioFocusListenerAdded = false
        if (this.audioFocusStrategy === AudioFocusStrategy.AUTO) {
            this.attachDefaultAudioFocusListener()
        }
        this.player.addOnVideoSizeChangedListener(this.videoSizeChangedListener)
    }

    private attachDefaultAudioFocusListener() {
        if (this.isDefaultAudioFocusListenerAdded) {
            return
        }
        this.player.addOnAudioFocusChangedListener(this.defaultAudioFocusChangedListener)
        this.isDefaultAudioFocusListenerAdded = true
    }

    private detachDefaultAudioFocusListener() {
        if (!this.isDefaultAudioFocusListenerAdded) {
            return
        }
        this.player.removeOnAudioFocusChangedListener(this.defaultAudioFocusChangedListener)
        this.isDefaultAudioFocusListenerAdded = false
    }

    /**
     * Set the strategy to handle the audio focus event.
     *
     * The default strategy is {@link AudioFocusStrategy.AUTO}, that means the player will pause when
     * the audio focus is lost and resume when it is gained.
     *
     * If the strategy is {@link AudioFocusStrategy.MANUAL}, the player does nothing, the user should
     * handle the event by {@link addOnAudioFocusChangedListener}.
     * @param strategy The strategy to set.
     */
    setAudioFocusStrategy(strategy: AudioFocusStrategy) {
        if (this.audioFocusStrategy === strategy) {
            return
        }
        MediaLogger.i(TAG, 'set audio focus strategy= ' + strategy)
        this.audioFocusStrategy = strategy
        if (strategy === AudioFocusStrategy.AUTO) {
            this.attachDefaultAudioFocusListener()
        } else {
            this.detachDefaultAudioFocusListener()
        }
    }

    /**
     * Get the current strategy of the audio focus.
     */
    getAudioFocusStrategy(): AudioFocusStrategy {
        return this.audioFocusStrategy
    }

    /**
     * Set the player instance implements the {@link IPlayer}.
     * @param player
     */
    public setPlayer(player: IPlayer) {
        if (this.player) {
            MediaLogger.attentionW(TAG, "The playImpl is changed, release last instance!")
            this.player.release()
        }
        this.player = player
        this.isReleased = false
        this.init()
    }

    start() {
        if (this.isPlaying()) {
            MediaLogger.attentionW(TAG, 'current state is already playing!')
            return
        }
        this.player.start()
    }

    startTo(position: number) {
        if (this.isPlaying()) {
            MediaLogger.attentionW(TAG, 'current state is already playing!')
            return
        }
        this.player.startTo(position)
    }

    pause() {
        if (this.getPlayerState() === PlayerState.STATE_PAUSED) {
            MediaLogger.attentionW(TAG, 'current state is already paused!')
            return
        }
        this.player.pause()
    }

    stop() {
        let state = this.getPlayerState()
        if (state === PlayerState.STATE_STOPPED) {
            MediaLogger.attentionW(TAG, 'current state is already stopped!')
            return
        }
        this.player.stop()
    }

    async stopAsync(): Promise<void> {
        let state = this.getPlayerState()
        if (state === PlayerState.STATE_STOPPED) {
            MediaLogger.attentionW(TAG, 'current state is already stopped!')
            return
        }
        const asyncPlayer = this.player as IPlayerAsync
        if (typeof asyncPlayer.stopAsync === 'function') {
            await asyncPlayer.stopAsync()
        } else {
            this.player.stop()
        }
    }

    reset() {
        let state = this.getPlayerState()
        if (state === PlayerState.STATE_IDLE) {
            MediaLogger.attentionW(TAG, 'current state is already idle!')
            return
        }
        this.player.reset()
    }

    async resetAsync(): Promise<void> {
        let state = this.getPlayerState()
        if (state === PlayerState.STATE_IDLE) {
            MediaLogger.attentionW(TAG, 'current state is already idle!')
            return
        }
        const asyncPlayer = this.player as IPlayerAsync
        if (typeof asyncPlayer.resetAsync === 'function') {
            await asyncPlayer.resetAsync()
        } else {
            this.player.reset()
        }
    }

    /**
     * Release the player and wait until all the asynchronous cleanup of the framework finished.
     *
     * The release order matters: the pip window and the background task must be stopped before the
     * player is released, otherwise their callbacks may access a destroyed player instance.
     *
     * Use this method in `aboutToDisappear` if you need to make sure the resources are freed before
     * the page is really gone.
     */
    async releaseAsync(): Promise<void> {
        if (this.isReleased) {
            MediaLogger.attentionW(TAG, 'the player is already released!')
            return
        }
        if (this.releaseTask) {
            return this.releaseTask
        }
        this.releaseTask = this.doReleaseAsync()
        try {
            await this.releaseTask
            this.isReleased = true
        } finally {
            this.releaseTask = undefined
        }
    }

    private async doReleaseAsync(): Promise<void> {
        let hasError = false
        try {
            await this.disablePip()
        } catch (e) {
            hasError = true
            MediaLogger.attentionE(TAG, 'disable pip during release error= ' + JSON.stringify(e))
        }
        try {
            if (this.isBackgroundPlay && this.context) {
                let stopped = await BackgroundPlayManager.stopBackground(this.context)
                MediaLogger.d(TAG, 'stop background play= ' + stopped)
                this.isBackgroundPlay = false
            }
        } catch (e) {
            hasError = true
            MediaLogger.attentionE(TAG, 'stop background during release error= ' + JSON.stringify(e))
        }
        try {
            if (this.avSessionManager) {
                const manager = this.avSessionManager
                this.avSessionManager = undefined
                await manager.release()
            }
        } catch (e) {
            hasError = true
            MediaLogger.attentionE(TAG, 'release av session during release error= ' + JSON.stringify(e))
        }
        try {
            this.detachDefaultAudioFocusListener()
            this.player.removeOnVideoSizeChangedListener(this.videoSizeChangedListener)
        } catch (e) {
            hasError = true
            MediaLogger.attentionE(TAG, 'detach listeners during release error= ' + JSON.stringify(e))
        }
        this.onMediaChangedListeners = []
        this.xComponentController = undefined
        this.pipManager = undefined
        this.videoWidth = 0
        this.videoHeight = 0
        this.playSpeed = 1.0
        this.isLoop = false
        this.volume = 1.0
        try {
            const asyncPlayer = this.player as IPlayerAsync
            if (typeof asyncPlayer.releaseAsync === 'function') {
                await asyncPlayer.releaseAsync()
            } else {
                this.player.release()
            }
        } catch (e) {
            hasError = true
            MediaLogger.attentionE(TAG, 'release player during release error= ' + JSON.stringify(e))
        }
        if (hasError) {
            // Keep the released state false so the caller can retry the cleanup.
            throw new Error('release player failed')
        }
    }

    /**
     * Release the player. This method is kept for compatibility, the asynchronous cleanup is not
     * waited, use {@link releaseAsync} instead if the release result matters.
     */
    release() {
        if (this.isReleased) {
            MediaLogger.attentionW(TAG, 'current state is already released!')
            return
        }
        this.releaseAsync().catch((e: Error) => {
            MediaLogger.attentionE(TAG, 'release cause error= ' + JSON.stringify(e))
        })
    }

    seekTo(position: number) {
        this.player.seekTo(position)
    }

    setSeekMode(mode: media.SeekMode) {
        this.player.setSeekMode(mode)
    }

    setMediaSource(mediaSource: MediaSource, onReady?: () => void) {
        this.onMediaChangedListeners.forEach((onMediaChanged) => {
            onMediaChanged(mediaSource)
        })
        this.player.setMediaSource(mediaSource, onReady)
        this.avSessionManager?.setMediaSource(mediaSource)
    }

    setLooper(isLoop: boolean) {
        this.isLoop = isLoop
        this.player.setLooper(isLoop)
        this.avSessionManager?.refreshPlaybackState()
    }

    setVolume(vol: number) {
        this.volume = vol
        this.player.setVolume(vol)
        this.avSessionManager?.refreshPlaybackState()
    }

    getVolume(): number {
        return this.volume
    }

    setPlaySpeed(speed: number | media.PlaybackSpeed): void {
        // Record the speed to sync the state to the av session, because the av session needs the
        // speed to show the fast forward state in the control center.
        this.playSpeed = speed as number
        this.player.setPlaySpeed(speed)
        this.avSessionManager?.refreshPlaybackState()
    }

    getPlaySpeed(): number {
        return this.playSpeed
    }

    isLooper(): boolean {
        return this.isLoop
    }

    getVideoWidth(): number {
        return this.videoWidth
    }

    getVideoHeight(): number {
        return this.videoHeight
    }

    /**
     * Get the gesture channel of this player.
     *
     * The CcPlayerView and the CcGestureOverlay which are bound to the same player share the same
     * channel, so the multiple players in the same page will not interfere with each other.
     */
    getGestureChannel(): GestureLiveData {
        return this.gestureChannel
    }

    isFeatureSupported(feature: PlayerFeature): boolean {
        if (this.player instanceof AvPlayerImpl) {
            return this.player.isFeatureSupported(feature)
        }
        const capability = this.player as CapabilityPlayer
        if (typeof capability.isFeatureSupported === 'function') {
            return capability.isFeatureSupported(feature)
        }
        return false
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
        return this.player.getBufferPosition()
    }

    getPlayerState(): PlayerState {
        return this.player.getPlayerState()
    }

    setSurface(surfaceId: string) {
        this.player.setSurface(surfaceId)
    }

    bindXComponent(controller: XComponentController, loadContext: object) {
        this.player.bindXComponent(controller, loadContext)
        this.setXComponentController(controller)
    }

    getMediaSource(): MediaSource | undefined {
        return this.player.getMediaSource()
    }

    getSystemPlayer(): media.AVPlayer | IPlayer {
        return this.player.getSystemPlayer()
    }

    getTag(): string {
        return this.player.getTag()
    }

    addOnPreparedListener(listener: () => void): IPlayer {
        this.player.addOnPreparedListener(listener)
        return this
    }

    removeOnPreparedListener(listener: () => void): IPlayer {
        this.player.removeOnPreparedListener(listener)
        return this
    }

    addOnBufferProgressChangedListener(listener: (duration: number) => void): IPlayer {
        this.player.addOnBufferProgressChangedListener(listener)
        return this
    }

    removeOnBufferProgressChangedListener(listener: (duration: number) => void): IPlayer {
        this.player.removeOnBufferProgressChangedListener(listener)
        return this
    }

    addOnCompletionListener(listener: () => void): IPlayer {
        this.player.addOnCompletionListener(listener)
        return this
    }

    removeOnCompletionListener(listener: () => void): IPlayer {
        this.player.removeOnCompletionListener(listener)
        return this
    }

    addOnErrorListener(listener: (code: number, message: string) => void): IPlayer {
        this.player.addOnErrorListener(listener)
        return this
    }

    removeOnErrorListener(listener: (code: number, message: string) => void): IPlayer {
        this.player.removeOnErrorListener(listener)
        return this
    }

    addOnProgressChangedListener(listener: (duration: number) => void): IPlayer {
        this.player.addOnProgressChangedListener(listener)
        return this
    }

    removeOnProgressChangedListener(listener: (duration: number) => void): IPlayer {
        this.player.removeOnProgressChangedListener(listener)
        return this
    }

    addOnSeekChangedListener(listener: (duration: number) => void): IPlayer {
        this.player.addOnSeekChangedListener(listener)
        return this
    }

    removeOnSeekChangedListener(listener: (duration: number) => void): IPlayer {
        this.player.removeOnSeekChangedListener(listener)
        return this
    }

    addOnVolumeChangedListener(listener: (volume: number) => void): IPlayer {
        this.player.addOnVolumeChangedListener(listener)
        return this
    }

    removeOnVolumeChangedListener(listener: (volume: number) => void): IPlayer {
        this.player.removeOnVolumeChangedListener(listener)
        return this
    }

    addOnStateChangedListener(listener: (state: PlayerState) => void): IPlayer {
        this.player.addOnStateChangedListener(listener)
        return this
    }

    removeOnStateChangedListener(listener: (state: PlayerState) => void): IPlayer {
        this.player.removeOnStateChangedListener(listener)
        return this
    }

    addOnVideoSizeChangedListener(listener: (width: number, height: number) => void): IPlayer {
        this.player.addOnVideoSizeChangedListener(listener)
        return this
    }

    removeOnVideoSizeChangedListener(listener: (width: number, height: number) => void): IPlayer {
        this.player.removeOnVideoSizeChangedListener(listener)
        return this
    }

    addOnRenderFirstFrameListener(listener: () => void): IPlayer {
        this.player.addOnRenderFirstFrameListener(listener)
        return this
    }

    removeOnRenderFirstFrameListener(listener: () => void): IPlayer {
        this.player.removeOnRenderFirstFrameListener(listener)
        return this
    }

    addOnAudioFocusChangedListener(listener: (event: AudioFocusEvent) => void): IPlayer {
        // Compatible with the old behavior: the default strategy is taken over by the user listener.
        // Call #setAudioFocusStrategy(AudioFocusStrategy.AUTO) to restore the default strategy, in
        // that case the default handler and the user listener work together.
        this.setAudioFocusStrategy(AudioFocusStrategy.MANUAL)
        this.player.addOnAudioFocusChangedListener(listener)
        return this
    }

    removeOnAudioFocusChangedListener(listener: (event: AudioFocusEvent) => void): IPlayer {
        this.player.removeOnAudioFocusChangedListener(listener)
        return this
    }

    async bindAvSession(context: common.BaseContext, sessionName: string, type: avSession.AVSessionType,
        agentInfo: wantAgent.WantAgentInfo) {
        this.agentInfo = agentInfo
        this.checkAvSessionManagerNotNull()
        await this.avSessionManager!.bindAvSession(context, sessionName, type, agentInfo)
    }

    addAvSessionCallback(callback: AvSessionCallback) {
        this.checkAvSessionManagerNotNull()
        this.avSessionManager!.addAvSessionCallback(callback)
    }

    removeAvSessionCallback(callback: AvSessionCallback) {
        this.checkAvSessionManagerNotNull()
        this.avSessionManager!.removeAvSessionCallback(callback)
    }

    private checkAvSessionManagerNotNull() {
        if (!this.avSessionManager) {
            // Recreate the manager when it is released before or the play impl of the player is changed.
            this.avSessionManager = new AvSessionManager(this)
        }
    }

    async setBackgroundPlayEnable(enable: boolean) {
        if (!this.context) {
            MediaLogger.attentionW(TAG, "The context is null.")
            return false
        }
        if (!this.agentInfo) {
            MediaLogger.attentionW(TAG, "The agent is null, you should call {@Link bindAvSession} first.")
            return false
        }
        if (this.isBackgroundPlay === enable) {
            return false
        }
        let result = false
        if (enable) {
            MediaLogger.d(TAG, "start background play")
            result = await BackgroundPlayManager.startBackground(this.context, this.agentInfo)
        } else {
            MediaLogger.d(TAG, "stop background play")
            result = await BackgroundPlayManager.stopBackground(this.context)
        }
        if (result) {
            this.isBackgroundPlay = enable
            if (this.avSessionManager) {
                await this.avSessionManager.setBackgroundPlayMode(enable)
            }
        }
        return result
    }

    addOnMediaChangedListener(listener: (source: MediaSource) => void) {
        this.onMediaChangedListeners.push(listener)
    }

    removeOnMediaChangedListener(listener: (source: MediaSource) => void) {
        let index = this.onMediaChangedListeners.indexOf(listener)
        if (index >= 0) {
            this.onMediaChangedListeners.splice(index, 1)
        }
    }

    setXComponentController(controller: XComponentController) {
        if (this.xComponentController !== controller) {
            MediaLogger.d(TAG, "set xComponent controller= " + controller)
            this.xComponentController = controller
            this.pipManager?.notifyControllerChanged()
        }
    }

    getXComponentController(): XComponentController | undefined {
        return this.xComponentController
    }

    private checkPipManagerNotNull() {
        if (!this.pipManager) {
            this.pipManager = new PipManager(this, this.context)
        }
    }

    canUsePip(): boolean {
        this.checkPipManagerNotNull()
        return this.pipManager!.canUsePip()
    }

    @SuppressWarnings({ rules: [SuppressWarningsType.SYSCAP] })
    async enablePip(navigationId: string, pipType: PiPWindow.PiPTemplateType = PiPWindow.PiPTemplateType.VIDEO_PLAY): Promise<void> {
        this.checkPipManagerNotNull()
        await this.pipManager!.enablePip(navigationId, pipType)
    }

    async disablePip() {
        if (!this.pipManager) {
            return
        }
        await this.pipManager.disablePip()
    }

    async startPip() {
        this.checkPipManagerNotNull()
        await this.pipManager!.startPip()
    }

    async stopPip() {
        this.checkPipManagerNotNull()
        await this.pipManager!.stopPip()
    }

    async isPipActive(): Promise<boolean> {
        if (!this.pipManager) {
            return false
        }
        return this.pipManager.isPipActive()
    }

    addOnPipStateChangedListener(listener: (state: PiPWindow.PiPState, reason: string) => void): void {
        this.checkPipManagerNotNull()
        this.pipManager!.addOnPipStateChangedListener(listener)
    }

    removeOnPipStateChangedListener(listener: (state: PiPWindow.PiPState, reason: string) => void): void {
        this.checkPipManagerNotNull()
        this.pipManager!.removeOnPipStateChangedListener(listener)
    }

    async getSnapshotFromFile(filePath: string, width: number, height: number, timestamp: number): Promise<PixelMap | undefined> {
        let imageG: media.AVImageGenerator | undefined = undefined
        let fd: number | undefined = undefined
        try {
            imageG = await media.createAVImageGenerator()
            let file = await fileIo.open(filePath, fileIo.OpenMode.READ_ONLY)
            fd = file.fd
            imageG.fdSrc = { fd: fd }
            const result =
                await imageG.fetchFrameByTime(timestamp, media.AVImageQueryOptions.AV_IMAGE_QUERY_NEXT_SYNC,
                    { width: width, height: height })
            return result
        } catch (e) {
            MediaLogger.attentionE(TAG, 'getSnapshotFromFile error= ' + JSON.stringify(e))
            return undefined
        } finally {
            if (imageG) {
                try {
                    await imageG.release()
                } catch (e) {
                    MediaLogger.attentionE(TAG, 'release snapshot generator error= ' + JSON.stringify(e))
                }
            }
            if (fd !== undefined) {
                try {
                    fileIo.close(fd)
                } catch (e) {
                    MediaLogger.attentionE(TAG, 'close snapshot file error= ' + JSON.stringify(e))
                }
            }
        }
    }

    async getSnapshotFromAssets(rawPath: string, width: number, height: number, timestamp: number): Promise<PixelMap | undefined> {
        let imageG: media.AVImageGenerator | undefined = undefined
        let isRawFdOpen = false
        try {
            imageG = await media.createAVImageGenerator()
            const afd = this.context.resourceManager.getRawFdSync(rawPath)
            isRawFdOpen = true
            imageG.fdSrc = afd
            const result =
                await imageG.fetchFrameByTime(timestamp, media.AVImageQueryOptions.AV_IMAGE_QUERY_NEXT_SYNC,
                    { width: width, height: height })
            return result
        } catch (e) {
            MediaLogger.attentionE(TAG, 'getSnapshotFromAssets error= ' + JSON.stringify(e))
            return undefined
        } finally {
            if (imageG) {
                try {
                    await imageG.release()
                } catch (e) {
                    MediaLogger.attentionE(TAG, 'release snapshot generator error= ' + JSON.stringify(e))
                }
            }
            if (isRawFdOpen) {
                try {
                    this.context.resourceManager.closeRawFdSync(rawPath)
                } catch (e) {
                    MediaLogger.attentionE(TAG, 'close snapshot assets error= ' + JSON.stringify(e))
                }
            }
        }
    }

    async setKeepScreenOn(uiContext: UIContext, keepScreenOn: boolean): Promise<boolean> {
        try {
            await window.findWindow(uiContext.getWindowName()).setWindowKeepScreenOn(keepScreenOn)
            return true
        } catch (e) {
            MediaLogger.attentionE(TAG, 'setKeepScreenOn cause error= ' + JSON.stringify(e))
            return false
        }
    }
}
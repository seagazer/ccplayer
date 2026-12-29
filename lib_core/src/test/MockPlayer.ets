import {
    AudioFocusEvent,
    IPlayer,
    IPlayerAsync,
    IPlayerCapability,
    MediaSource,
    PlayerFeature,
    PlayerState
} from '@seagazer/ccplayer-base';
import media from '@ohos.multimedia.media';

export class MockPlayer implements IPlayer {
    calls: string[] = []
    state: PlayerState = PlayerState.STATE_PREPARED
    syncStopped: boolean = false
    syncReset: boolean = false
    syncReleased: boolean = false

    start(): void {
        this.calls.push('start')
    }

    startTo(position: number): void {
        this.calls.push('startTo:' + position)
    }

    pause(): void {
        this.calls.push('pause')
    }

    stop(): void {
        this.calls.push('stop')
        this.syncStopped = true
    }

    reset(): void {
        this.calls.push('reset')
        this.syncReset = true
    }

    release(): void {
        this.calls.push('release')
        this.syncReleased = true
    }

    seekTo(position: number): void {
        this.calls.push('seekTo:' + position)
    }

    setSeekMode(mode: media.SeekMode): void {
    }

    setMediaSource(mediaSource: MediaSource, onReady?: () => void): void {
    }

    getMediaSource(): MediaSource | undefined {
        return undefined
    }

    setLooper(isLoop: boolean): void {
    }

    setVolume(vol: number): void {
    }

    setPlaySpeed(speed: number | media.PlaybackSpeed): void {
    }

    addOnPreparedListener(listener: () => void): IPlayer {
        return this
    }

    removeOnPreparedListener(listener: () => void): IPlayer {
        return this
    }

    addOnCompletionListener(listener: () => void): IPlayer {
        return this
    }

    removeOnCompletionListener(listener: () => void): IPlayer {
        return this
    }

    addOnErrorListener(listener: (code: number, message: string) => void): IPlayer {
        return this
    }

    removeOnErrorListener(listener: (code: number, message: string) => void): IPlayer {
        return this
    }

    addOnProgressChangedListener(listener: (duration: number) => void): IPlayer {
        return this
    }

    removeOnProgressChangedListener(listener: (duration: number) => void): IPlayer {
        return this
    }

    addOnBufferProgressChangedListener(listener: (duration: number) => void): IPlayer {
        return this
    }

    removeOnBufferProgressChangedListener(listener: (duration: number) => void): IPlayer {
        return this
    }

    addOnSeekChangedListener(listener: (duration: number) => void): IPlayer {
        return this
    }

    removeOnSeekChangedListener(listener: (duration: number) => void): IPlayer {
        return this
    }

    addOnVolumeChangedListener(listener: (volume: number) => void): IPlayer {
        return this
    }

    removeOnVolumeChangedListener(listener: (volume: number) => void): IPlayer {
        return this
    }

    addOnStateChangedListener(listener: (state: PlayerState) => void): IPlayer {
        return this
    }

    removeOnStateChangedListener(listener: (state: PlayerState) => void): IPlayer {
        return this
    }

    addOnAudioFocusChangedListener(listener: (event: AudioFocusEvent) => void): IPlayer {
        return this
    }

    removeOnAudioFocusChangedListener(listener: (event: AudioFocusEvent) => void): IPlayer {
        return this
    }

    isPlaying(): boolean {
        return this.state === PlayerState.STATE_STARTED
    }

    getDuration(): number {
        return 0
    }

    getCurrentPosition(): number {
        return 0
    }

    getBufferPosition(): number {
        return 0
    }

    getPlayerState(): PlayerState {
        return this.state
    }

    getSystemPlayer(): media.AVPlayer | IPlayer {
        return this
    }

    getTag(): string {
        return 'MockPlayer'
    }

    setSurface(surfaceId: string): void {
    }

    bindXComponent(controller: XComponentController, loadContext: object): void {
    }

    addOnVideoSizeChangedListener(listener: (width: number, height: number) => void): IPlayer {
        return this
    }

    removeOnVideoSizeChangedListener(listener: (width: number, height: number) => void): IPlayer {
        return this
    }

    addOnRenderFirstFrameListener(listener: () => void): IPlayer {
        return this
    }

    removeOnRenderFirstFrameListener(listener: () => void): IPlayer {
        return this
    }
}

export class MockAsyncPlayer extends MockPlayer implements IPlayerAsync {
    asyncStopped: boolean = false
    asyncReset: boolean = false
    asyncReleased: boolean = false

    async stopAsync(): Promise<void> {
        this.calls.push('stopAsync')
        await Promise.resolve()
        await Promise.resolve()
        this.asyncStopped = true
    }

    async resetAsync(): Promise<void> {
        this.calls.push('resetAsync')
        await Promise.resolve()
        await Promise.resolve()
        this.asyncReset = true
    }

    async releaseAsync(): Promise<void> {
        this.calls.push('releaseAsync')
        await Promise.resolve()
        await Promise.resolve()
        this.asyncReleased = true
    }
}

export class MockCapabilityPlayer extends MockPlayer implements IPlayerCapability {
    supported: boolean = true

    isFeatureSupported(feature: PlayerFeature): boolean {
        return this.supported
    }
}

import { common, wantAgent } from '@kit.AbilityKit';
import { CcPlayer } from '../CcPlayer';
import {
    AvSessionCallback,
    IAvSession,
    MediaLogger,
    MediaSource,
    PlatformSupport,
    PlayerState
} from '@seagazer/ccplayer-base';
import { avSession } from '@kit.AVSessionKit';

const TAG = "[AvSessionManager]"

/**
 * The manager to handle av session.
 *
 * Author: Seagazer
 * Date: 2024/10/14
 */
export class AvSessionManager implements IAvSession {
    private avSession?: avSession.AVSession = undefined
    private player: CcPlayer
    private mediaSource?: MediaSource = undefined
    private callbacks: Set<AvSessionCallback> = new Set()

    constructor(player: CcPlayer) {
        this.player = player
        this.player.addOnStateChangedListener(this.stateChangedListener)
        this.player.addOnSeekChangedListener(this.seekChangedListener)
    }

    private stateChangedListener = (state: PlayerState) => {
        this.refreshPlaybackState(state)
    }
    private seekChangedListener = (position: number) => {
        // The state must be the real state of the player, otherwise the control center will show
        // playing state after seeking while the player is paused.
        this.refreshPlaybackState(this.player.getPlayerState())
    }

    /**
     * Refresh the playback state to the av session, it can be called when the state of the player
     * which is not driven by a state changed callback is changed, for example the speed, loop mode
     * and volume.
     * @param state The state to report, the current state of the player is used when it is undefined.
     */
    refreshPlaybackState(state?: PlayerState): void {
        if (!this.avSession) {
            return
        }
        const currentState = state ?? this.player.getPlayerState()
        const avPlaybackState = this.createAvPlaybackState(currentState)
        MediaLogger.d(TAG, "refresh av state " + JSON.stringify(avPlaybackState))
        try {
            this.avSession.setAVPlaybackState(avPlaybackState).catch((e: Error) => {
                MediaLogger.attentionE(TAG, "setAVPlaybackState error= " + JSON.stringify(e))
            })
        } catch (e) {
            MediaLogger.attentionE(TAG, "setAVPlaybackState error= " + JSON.stringify(e))
        }
    }

    private async create(context: common.BaseContext, sessionName: string, type: avSession.AVSessionType) {
        MediaLogger.i(TAG, "create session name= " + sessionName + ", type= " + type)
        this.avSession = await avSession.createAVSession(context, sessionName, type)
        MediaLogger.i(TAG, "create sessionId= " + this.avSession.sessionId)
    }

    private async setLaunchInfo(agentInfo: wantAgent.WantAgentInfo) {
        if (this.avSession) {
            MediaLogger.i(TAG, "setup launch app= " + JSON.stringify(agentInfo))
            let agent = await wantAgent.getWantAgent(agentInfo)
            await this.avSession.setLaunchAbility(agent)
        }
    }

    async bindAvSession(context: common.BaseContext, sessionName: string, type: avSession.AVSessionType,
        agentInfo: wantAgent.WantAgentInfo) {
        try {
            await this.create(context, sessionName, type)
            await this.setLaunchInfo(agentInfo)
            await this.bind()
            MediaLogger.d(TAG, "bindAvSession success")
        } catch (e) {
            MediaLogger.attentionE(TAG, "bindAvSession error: " + JSON.stringify(e))
        }
    }

    addAvSessionCallback(callback: AvSessionCallback) {
        this.callbacks.add(callback)
    }

    removeAvSessionCallback(callback: AvSessionCallback) {
        this.callbacks.delete(callback)
    }

    setMediaSource(mediaSource: MediaSource) {
        MediaLogger.i(TAG, "set media source= " + JSON.stringify(mediaSource))
        this.mediaSource = mediaSource
    }

    async release(): Promise<void> {
        this.callbacks.clear()
        this.player.removeOnStateChangedListener(this.stateChangedListener)
        this.player.removeOnSeekChangedListener(this.seekChangedListener)
        const session = this.avSession
        this.avSession = undefined
        if (!session) {
            return
        }
        try {
            // Unregister all the action listeners, include the setSpeed/setLoopMode/setTargetLoopMode
            // and playNext/playPrevious, otherwise the session will hold the callbacks after release.
            session.off("play")
            session.off("pause")
            session.off("seek")
            session.off("fastForward")
            session.off("rewind")
            session.off("playNext")
            session.off("playPrevious")
            session.off("setSpeed")
            session.off("setLoopMode")
            session.off("setTargetLoopMode")
        } catch (e) {
            MediaLogger.attentionE(TAG, "release session listeners error: " + JSON.stringify(e))
        }
        try {
            await session.setAVMetadata({ assetId: "" })
        } catch (e) {
            MediaLogger.attentionE(TAG, "clear session metadata error: " + JSON.stringify(e))
        }
        try {
            await session.deactivate()
        } catch (e) {
            MediaLogger.attentionE(TAG, "deactivate session error: " + JSON.stringify(e))
        }
        try {
            await session.destroy()
            MediaLogger.d(TAG, "release session success")
        } catch (e) {
            MediaLogger.attentionE(TAG, "destroy session error: " + JSON.stringify(e))
        }
    }

    private setupMediaInfo() {
        if (this.avSession && this.mediaSource) {
            const data: avSession.AVMetadata = {
                assetId: this.mediaSource.title.toString(),
                title: this.mediaSource.title,
                mediaImage: this.mediaSource.cover,
                duration: this.player.getDuration()
            }
            MediaLogger.d(TAG, "set meta data= " + JSON.stringify(data))
            try {
                this.avSession.setAVMetadata(data).catch((e: Error) => {
                    MediaLogger.attentionE(TAG, "setAVMetadata error= " + JSON.stringify(e))
                })
            } catch (e) {
                MediaLogger.attentionE(TAG, "setAVMetadata error= " + JSON.stringify(e))
            }
        }
    }

    private async bind() {
        if (this.avSession) {
            MediaLogger.i(TAG, "bind session")
            this.setupActionListener()
            if (PlatformSupport.atLeast(26)) {
                await this.declareMediaCenterControls()
            }
            await this.avSession.activate()
        }
    }

    private async declareMediaCenterControls(): Promise<void> {
        if (!this.avSession) {
            return
        }
        try {
            const controls: Array<avSession.AVMediaCenterControlType> =
                ['playNext', 'playPrevious', 'fastForward', 'rewind', 'setSpeed', 'setLoopMode']
            await this.avSession.setMediaCenterControlType(controls)
        } catch (e) {
            MediaLogger.attentionW(TAG, "setMediaCenterControlType error= " + JSON.stringify(e))
        }
    }

    /**
     * Sync the background play switch of the app to the av session on API 24+.
     * @param enable True to enable background play, false to disable.
     */
    async setBackgroundPlayMode(enable: boolean): Promise<void> {
        if (!this.avSession || !PlatformSupport.atLeast(24)) {
            return
        }
        try {
            const mode = enable ? avSession.BackgroundPlayMode.ENABLE_BACKGROUND_PLAY :
                avSession.BackgroundPlayMode.DISABLE_BACKGROUND_PLAY
            await this.avSession.setBackgroundPlayMode(mode)
            MediaLogger.d(TAG, "set background play mode= " + mode)
        } catch (e) {
            MediaLogger.attentionW(TAG, "setBackgroundPlayMode error= " + JSON.stringify(e))
        }
    }

    private createAvPlaybackState(state: PlayerState): avSession.AVPlaybackState {
        let avState = avSession.PlaybackState.PLAYBACK_STATE_INITIAL
        switch (state) {
            case PlayerState.STATE_PREPARED:
                this.setupMediaInfo()
                avState = avSession.PlaybackState.PLAYBACK_STATE_PREPARE
                break
            case PlayerState.STATE_STARTED:
            case PlayerState.STATE_BUFFER_END:
                avState = avSession.PlaybackState.PLAYBACK_STATE_PLAY
                break
            case PlayerState.STATE_PAUSED:
                avState = avSession.PlaybackState.PLAYBACK_STATE_PAUSE
                break
            case PlayerState.STATE_STOPPED:
                avState = avSession.PlaybackState.PLAYBACK_STATE_STOP
                break
            case PlayerState.STATE_COMPLETED:
                avState = avSession.PlaybackState.PLAYBACK_STATE_COMPLETED
                break
            case PlayerState.STATE_ERROR:
                avState = avSession.PlaybackState.PLAYBACK_STATE_ERROR
                break
            case PlayerState.STATE_BUFFER_START:
                avState = avSession.PlaybackState.PLAYBACK_STATE_BUFFERING
                break
        }
        const volume = this.player.getVolume()
        const result: avSession.AVPlaybackState = {
            state: avState,
            position: {
                elapsedTime: this.player.getCurrentPosition(),
                updateTime: new Date().getTime()
            },
            duration: this.player.getDuration(),
            speed: this.player.getPlaySpeed(),
            // The buffered duration makes the progress bar of the control center show the buffer range.
            bufferedTime: this.player.getBufferPosition(),
            loopMode: this.player.isLooper() ? avSession.LoopMode.LOOP_MODE_SINGLE : avSession.LoopMode.LOOP_MODE_SEQUENCE,
            volume: volume,
            maxVolume: 1,
            muted: volume <= 0
        }
        let videoWidth = this.player.getVideoWidth()
        let videoHeight = this.player.getVideoHeight()
        if (videoWidth > 0 && videoHeight > 0) {
            result.videoWidth = videoWidth
            result.videoHeight = videoHeight
        }
        return result
    }

    private handleLoopMode(mode: avSession.LoopMode) {
        this.player.setLooper(mode === avSession.LoopMode.LOOP_MODE_SINGLE)
    }

    private setupActionListener() {
        if (!this.avSession) {
            return
        }
        try {
            this.avSession.on('play', () => {
                this.player.start()
            })
            this.avSession.on('pause', () => {
                this.player.pause()
            })
            this.avSession.on('seek', (time) => {
                this.player.seekTo(time)
            })
            this.avSession.on('fastForward', (time) => {
                if (time) {
                    let currentPosition = this.player.getCurrentPosition()
                    this.player.seekTo(currentPosition + time * 1000)
                }
            })
            this.avSession.on('rewind', (time) => {
                if (time) {
                    let currentPosition = this.player.getCurrentPosition()
                    this.player.seekTo(currentPosition - time * 1000)
                }
            })
            this.avSession.on('playNext', () => {
                this.callbacks.forEach((callback) => {
                    callback.onNext()
                })
            })
            this.avSession.on('playPrevious', () => {
                this.callbacks.forEach((callback) => {
                    callback.onPrevious()
                })
            })
            this.avSession.on('setSpeed', (speed: number) => {
                this.player.setPlaySpeed(speed)
            })
            this.avSession.on('setLoopMode', (mode: avSession.LoopMode) => {
                this.handleLoopMode(mode)
            })
            this.avSession.on('setTargetLoopMode', (mode: avSession.LoopMode) => {
                this.handleLoopMode(mode)
            })
        } catch (e) {
            MediaLogger.attentionE(TAG, "setup action listener error: " + JSON.stringify(e))
        }
    }
}

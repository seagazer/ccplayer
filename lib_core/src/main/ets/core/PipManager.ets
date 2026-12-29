import { PiPWindow } from '@kit.ArkUI';
import { SuppressWarnings, SuppressWarningsType } from '@kit.BasicServicesKit';
import { IPip, MediaLogger, PlatformSupport, PlayerState } from '@seagazer/ccplayer-base';
import { CcPlayer } from '../CcPlayer';

/**
 * The manager to handle pip mode.
 *
 * Author: Seagazer
 * Date: 2025/3/6
 */

const TAG = "[PipManager]"
const PIP_SYSCAP = 'SystemCapability.Window.SessionManager'

@SuppressWarnings({ rules: [SuppressWarningsType.SYSCAP] })
export class PipManager implements IPip {
    private pipType: PiPWindow.PiPTemplateType = PiPWindow.PiPTemplateType.VIDEO_PLAY
    private isControllerChanged: boolean = false
    private player: CcPlayer
    private context: Context
    private pipController?: PiPWindow.PiPController = undefined
    private navigationId: string = ''
    private isPipStarted: boolean = false
    private defaultStateChangedListener = (state: PlayerState) => {
        try {
            if (!PlatformSupport.hasSysCap(PIP_SYSCAP) || !this.pipController) {
                return
            }
            if (state === PlayerState.STATE_STARTED) {
                this.pipController.updatePiPControlStatus(PiPWindow.PiPControlType.VIDEO_PLAY_PAUSE, PiPWindow.PiPControlStatus.PLAY)
            } else {
                this.pipController.updatePiPControlStatus(PiPWindow.PiPControlType.VIDEO_PLAY_PAUSE, PiPWindow.PiPControlStatus.PAUSE)
            }
        } catch (e) {
            MediaLogger.attentionE(TAG, "update pip control status error= " + JSON.stringify(e))
        }
    }
    private defaultVideoSizeChangedListener = (w: number, h: number) => {
        if (w <= 0 || h <= 0) {
            MediaLogger.attentionE(TAG, 'The size of video is illegal value, not update the pip size!')
            return
        }
        try {
            if (this.pipController) {
                this.pipController.updateContentSize(w, h)
            }
        } catch (e) {
            MediaLogger.attentionE(TAG, "update pip content size error= " + JSON.stringify(e))
        }
    }
    private pipActionEventListener = (event: PiPWindow.PiPActionEventType, status?: number) => {
        switch (event) {
            case "playbackStateChanged":
                if (status === 0) {
                    this.player.pause();
                } else {
                    this.player.start();
                }
                break;
        }
    }
    private pipStateChangedListeners: Array<(state: PiPWindow.PiPState, reason: string) => void> = []

    constructor(player: CcPlayer, context: Context) {
        this.player = player
        this.context = context
    }

    /**
     * Notify the xComponent controller is changed, must recreate the pipController instance next time.
     */
    notifyControllerChanged() {
        this.isControllerChanged = true
    }

    canUsePip(): boolean {
        if (!PlatformSupport.hasSysCap(PIP_SYSCAP)) {
            return false
        }
        try {
            return PiPWindow.isPiPEnabled()
        } catch (e) {
            MediaLogger.attentionW(TAG, "check pip enabled error= " + JSON.stringify(e))
            return false
        }
    }

    async enablePip(navigationId: string, pipType: PiPWindow.PiPTemplateType): Promise<void> {
        if (!this.canUsePip()) {
            MediaLogger.attentionW(TAG, "The platform is not support pip mode.")
            return
        }
        if (!this.player.getXComponentController()) {
            MediaLogger.attentionE(TAG, "The xComponentController is null, must call #setXComponentController first.")
            return
        }
        if (this.pipController) {
            MediaLogger.attentionW(TAG, "The pip is enabled, can not enable again!")
            return
        }
        MediaLogger.d(TAG, "enable pip")
        this.navigationId = navigationId
        this.pipType = pipType
        try {
            this.pipController = await this.createPipController()
            this.pipController.on("stateChange", (state: PiPWindow.PiPState, reason: string) => {
                MediaLogger.d(TAG, "pip state changed= " + state + ", reason= " + reason)
                this.pipStateChangedListeners.forEach((callback) => {
                    callback(state, reason)
                })
            })
        } catch (e) {
            this.pipController = undefined
            MediaLogger.attentionE(TAG, "enable pip cause error= " + JSON.stringify(e))
        }
    }

    async disablePip() {
        if (this.pipController) {
            MediaLogger.d(TAG, "disable pip")
            await this.stopPip()
            this.releaseControllerEvents()
            this.pipController = undefined
            this.isControllerChanged = false
        }
    }

    /**
     * Release the events of current pip controller, it must be called before the controller is
     * recreated, otherwise the previous window will still hold the callbacks.
     */
    private releaseControllerEvents() {
        if (!this.pipController) {
            return
        }
        try {
            this.pipController.off("controlPanelActionEvent")
            this.pipController.off("stateChange")
        } catch (e) {
            MediaLogger.attentionE(TAG, "release pip controller events error= " + JSON.stringify(e))
        }
    }

    async startPip() {
        if (!this.canUsePip()) {
            MediaLogger.attentionW(TAG, "The platform is not support pip mode.")
            return
        }
        if (!this.pipController) {
            MediaLogger.attentionW(TAG, "The pip is not enabled, call #enablePip first.")
            return
        }
        if (this.isPipStarted) {
            MediaLogger.attentionW(TAG, "The pip is already started.")
            return
        }
        MediaLogger.d(TAG, "start pip")
        try {
            if (this.isControllerChanged) {
                this.releaseControllerEvents()
                this.pipController = await this.createPipController()
            }
            this.isPipStarted = true
            this.player.addOnStateChangedListener(this.defaultStateChangedListener)
            this.player.addOnVideoSizeChangedListener(this.defaultVideoSizeChangedListener)
            await this.pipController.startPiP()
        } catch (e) {
            if (this.isPipStarted) {
                this.isPipStarted = false
                this.player.removeOnStateChangedListener(this.defaultStateChangedListener)
                this.player.removeOnVideoSizeChangedListener(this.defaultVideoSizeChangedListener)
            }
            MediaLogger.attentionE(TAG, "start pip cause error= " + JSON.stringify(e))
        }
    }

    private async createPipController(): Promise<PiPWindow.PiPController> {
        try {
            const pipController = await PiPWindow.create({
                context: this.context,
                componentController: this.player.getXComponentController(),
                navigationId: this.navigationId,
                templateType: this.pipType
            });
            this.isControllerChanged = false;
            pipController.on("controlPanelActionEvent", this.pipActionEventListener)
            MediaLogger.d(TAG, "create pip controller success")
            return pipController
        } catch (e) {
            MediaLogger.attentionE(TAG, "create pip controller error= " + JSON.stringify(e))
            throw new Error("create pip controller failed")
        }
    }

    async stopPip() {
        if (!PlatformSupport.hasSysCap(PIP_SYSCAP)) {
            MediaLogger.attentionW(TAG, "The platform is not support pip mode.")
            return
        }
        if (!this.pipController || !this.isPipStarted) {
            return
        }
        MediaLogger.d(TAG, "stop pip")
        this.isPipStarted = false
        this.player.removeOnStateChangedListener(this.defaultStateChangedListener)
        this.player.removeOnVideoSizeChangedListener(this.defaultVideoSizeChangedListener)
        try {
            await this.pipController.stopPiP()
        } catch (e) {
            MediaLogger.attentionE(TAG, "stop pip cause error= " + JSON.stringify(e))
        }
    }

    async isPipActive(): Promise<boolean> {
        if (!this.pipController || !PlatformSupport.hasSysCap(PIP_SYSCAP) ||
            !PlatformSupport.atLeast(23)) {
            return false
        }
        try {
            return await this.pipController.isPiPActive()
        } catch (e) {
            MediaLogger.attentionE(TAG, "check pip active error= " + JSON.stringify(e))
            return false
        }
    }

    addOnPipStateChangedListener(listener: (state: PiPWindow.PiPState, reason: string) => void) {
        if (this.pipStateChangedListeners.indexOf(listener) < 0) {
            this.pipStateChangedListeners.push(listener)
        }
    }

    removeOnPipStateChangedListener(listener: (state: PiPWindow.PiPState, reason: string) => void) {
        const index = this.pipStateChangedListeners.indexOf(listener)
        if (index >= 0) {
            this.pipStateChangedListeners.splice(index, 1)
        }
    }
}

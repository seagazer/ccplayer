import {
    AspectRatio,
    CcPlayer,
    CcPlayerView,
    MediaSource,
    MediaSourceFactory,
    PlatformSupport,
    PlayerFeature,
    PlayerState
} from '@seagazer/ccplayer';
import { MOCK_SOURCE } from '../Extensions';
import { Logger } from '../Logger';
import { CButton } from './CButton';

const TAG = '[StabilitySample]'

/**
 * A sample to verify the v1.3.5 capabilities: reusable media source, async lifecycle, surface rebind,
 * aspect ratio modes and platform gates.
 */
@Component
export struct StabilitySample {
    private player: CcPlayer = new CcPlayer(this.getUIContext().getHostContext()!)
    private sourceA: MediaSource = MediaSourceFactory.createAssets(MOCK_SOURCE[0][0], MOCK_SOURCE[0][1], MOCK_SOURCE[0][2])
    private sourceB: MediaSource = MediaSourceFactory.createAssets(MOCK_SOURCE[1][0], MOCK_SOURCE[1][1], MOCK_SOURCE[1][2])
    @State ratio: AspectRatio = AspectRatio.AUTO
    @State ratioText: string = 'AUTO'
    @State customRatioValue: number = 0.5625
    @State state: PlayerState = PlayerState.STATE_NOT_INIT
    @State status: string = ''
    private stateChangedListener = (state: PlayerState) => {
        this.state = state
    }
    private errorListener = (code: number, message: string) => {
        Logger.e(TAG, 'play error= ' + code + ', ' + message)
        this.status = 'error: ' + code + ', ' + message
    }

    aboutToAppear(): void {
        this.status = 'api=' + PlatformSupport.apiVersion() +
            ', api26=' + PlatformSupport.atLeast(26) +
            ', preciseSpeed=' + this.player.isFeatureSupported(PlayerFeature.PRECISE_SPEED)
        this.player.addOnStateChangedListener(this.stateChangedListener)
        this.player.addOnErrorListener(this.errorListener)
    }

    aboutToDisappear(): void {
        this.player.removeOnStateChangedListener(this.stateChangedListener)
        this.player.removeOnErrorListener(this.errorListener)
        this.player.releaseAsync().catch((e: Error) => {
            Logger.e(TAG, 'release error= ' + JSON.stringify(e))
        })
    }

    private play(source: MediaSource) {
        this.status = 'set source: ' + source.title
        this.player.setMediaSource(source, () => {
            this.player.start()
        })
    }

    build() {
        NavDestination() {
            Column() {
                Stack() {
                    CcPlayerView({
                        player: this.player,
                        asRatio: this.ratio,
                        customAspectRatioValue: this.customRatioValue
                    })
                }
                .width('100%')
                .height(300)

                Text('state=' + this.state + ' ratio=' + this.ratioText)
                    .width('100%')
                    .fontSize(14)
                    .margin({ top: 12 })
                Text(this.status)
                    .width('100%')
                    .fontSize(12)
                    .fontColor('#ff666666')
                    .margin({ top: 4 })

                Row() {
                    CButton({
                        text: 'playA',
                        onAction: () => {
                            this.play(this.sourceA)
                        }
                    })
                    CButton({
                        text: 'playB',
                        onAction: () => {
                            this.play(this.sourceB)
                        }
                    })
                    CButton({
                        text: 'replayA',
                        onAction: () => {
                            this.play(this.sourceA)
                        }
                    })
                }
                .width('100%')
                .margin({ top: 12 })
                .justifyContent(FlexAlign.SpaceEvenly)

                Row() {
                    CButton({
                        text: 'AUTO',
                        onAction: () => {
                            this.ratio = AspectRatio.AUTO
                            this.ratioText = 'AUTO'
                        }
                    })
                    CButton({
                        text: 'FILL',
                        onAction: () => {
                            this.ratio = AspectRatio.FILL
                            this.ratioText = 'FILL'
                        }
                    })
                    CButton({
                        text: 'STRETCH',
                        onAction: () => {
                            this.ratio = AspectRatio.STRETCH
                            this.ratioText = 'STRETCH'
                        }
                    })
                    CButton({
                        text: '9:16',
                        onAction: () => {
                            this.customRatioValue = 9 / 16
                            this.ratio = AspectRatio.CUSTOM
                            this.ratioText = 'Custom 9:16'
                        }
                    })
                }
                .width('100%')
                .margin({ top: 12 })
                .justifyContent(FlexAlign.SpaceEvenly)

                Row() {
                    CButton({
                        text: 'stopAsync',
                        onAction: async () => {
                            await this.player.stopAsync()
                            this.status = 'stopAsync done'
                        }
                    })
                    CButton({
                        text: 'resetAsync',
                        onAction: async () => {
                            await this.player.resetAsync()
                            this.status = 'resetAsync done'
                        }
                    })
                    CButton({
                        text: 'pipActive',
                        onAction: async () => {
                            const active = await this.player.isPipActive()
                            this.status = 'pip active= ' + active
                        }
                    })
                }
                .width('100%')
                .margin({ top: 12 })
                .justifyContent(FlexAlign.SpaceEvenly)
            }
            .width('100%')
            .height('100%')
            .padding(16)
        }
        .width('100%')
        .height('100%')
        .title('StabilitySample')
    }
}

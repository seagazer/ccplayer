import {
    AspectRatio,
    CcControllerOverlay,
    CcGestureOverlay,
    CcLoadingOverlay,
    CcPlayer,
    CcPlayerView,
    CcTitleBarOverlay,
    GestureType,
    MediaSourceFactory,
    PlayerFeature,
    PlayerState
} from '@seagazer/ccplayer';
import { MOCK_SOURCE, toast } from '../Extensions';
import { Logger } from '../Logger';
import common from '@ohos.app.ability.common';
import wantAgent from '@ohos.app.ability.wantAgent';
import { CButton } from './CButton';
import { PiPWindow, window } from '@kit.ArkUI';

const TAG = '[CcPlayerViewSample]'

@Component
export struct CcPlayerViewSample {
    private player = new CcPlayer(this.getUIContext().getHostContext()!)
    @State ratio: AspectRatio = AspectRatio.AUTO
    @State customRatioValue: number = 1
    @State ratioText: string = "AUTO"
    @State totalDuration: number = 0
    @State navigationId: string = ''
    @State supportedFeatures: string = ''
    private playIndex: number = 0
    private preparedListener = () => {
        this.totalDuration = this.player.getDuration()
        Logger.d(TAG, "prepared= " + this.totalDuration)
    }
    private stateChangedListener = (state: PlayerState) => {
        Logger.d(TAG, "new state= " + state)
    }
    private errorListener = (code: number, message: string) => {
        Logger.e(TAG, "play error= " + code + ", " + message)
        toast("Play error= " + message)
    }
    private pipStateChangedListener = (state: PiPWindow.PiPState, reason: string) => {
        Logger.d(TAG, "pip state= " + state + ', reason= ' + reason)
        if (state === PiPWindow.PiPState.STOPPED) {
            this.player.stopPip()
        }
    }
    private loadingOverlay: CcLoadingOverlay = new CcLoadingOverlay(this.player)
    private gestureOverlay: CcGestureOverlay = new CcGestureOverlay(this.player)
    private controllerOverlay: CcControllerOverlay = new CcControllerOverlay(this.player)
    private titleOverlay: CcTitleBarOverlay = new CcTitleBarOverlay(this.player)
    private playerWindow?: window.Window = undefined
    private controllerHideTimer = -1

    aboutToAppear(): void {
        this.player.setKeepScreenOn(this.getUIContext(), true)
        this.player.addOnPipStateChangedListener(this.pipStateChangedListener)
        this.playerWindow = window.findWindow(this.getUIContext().getWindowName())
        // set the gesture overlay ui config
        this.gestureOverlay.setTextSize(18)
        this.gestureOverlay.setIconSize(20)
        this.gestureOverlay.setTextColor('#ffead981')
        this.loadingOverlay.setLoadingText("loading...")
        // bind av session
        const context = this.getUIContext().getHostContext()! as common.UIAbilityContext
        this.player.bindAvSession(this.getUIContext().getHostContext()!, 'VideoViewSample', 'video', {
            wants: [{
                bundleName: context.abilityInfo.bundleName,
                abilityName: context.abilityInfo.name
            }],
            requestCode: 0x112,
            actionType: wantAgent.OperationType.START_ABILITIES,
            wantAgentFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
        }).then(() => {
            // set background play
            this.player.setBackgroundPlayEnable(true)
        })
        // set the listeners of player
        this.player
            .addOnPreparedListener(this.preparedListener)
            .addOnStateChangedListener(this.stateChangedListener)
            .addOnErrorListener(this.errorListener)
        // 查询并展示当前播放内核支持的能力，不同内核结果不同
        this.supportedFeatures = this.querySupportedFeatures()
    }

    private querySupportedFeatures(): string {
        let features: PlayerFeature[] = [
            PlayerFeature.SUBTITLE,
            PlayerFeature.TRACK_SELECTION,
            PlayerFeature.SUPER_RESOLUTION,
            PlayerFeature.OFFLINE_CACHE,
            PlayerFeature.MEDIA_MUTE,
            PlayerFeature.PRECISE_SPEED,
            PlayerFeature.PLAYBACK_RANGE
        ]
        let supported: string[] = []
        features.forEach((feature: PlayerFeature) => {
            if (this.player.isFeatureSupported(feature)) {
                supported.push(feature)
            }
        })
        return supported.length > 0 ? "supported: " + supported.join(" | ") : "supported: none"
    }

    aboutToDisappear(): void {
        this.player.setKeepScreenOn(this.getUIContext(), false)
        clearTimeout(this.controllerHideTimer)
        this.player
            .removeOnPreparedListener(this.preparedListener)
            .removeOnStateChangedListener(this.stateChangedListener)
            .removeOnErrorListener(this.errorListener)
        this.player.removeOnPipStateChangedListener(this.pipStateChangedListener)
        // 释放并等待画中画、后台任务、播控中心清理完成
        this.player.releaseAsync()
    }

    // 用户自己手动处理手势事件
    private handleGestureAction(type: GestureType, percent: number, isTouchUp: boolean) {
        switch (type) {
            case GestureType.PROGRESS:
                let seekPosition = this.totalDuration * percent
                if (isTouchUp) {
                    this.player.seekTo(seekPosition)
                }
                break
            case GestureType.BRIGHTNESS:
                this.playerWindow?.setWindowBrightness(percent)
                break
            case GestureType.VOLUME:
                this.player.setVolume(percent)
                break
        }
    }

    build() {
        NavDestination() {
            Column() {
                // 展示当前内核支持的能力，用于验证 CcPlayer.isFeatureSupported
                Text(this.supportedFeatures)
                    .fontSize(12)
                    .fontColor('#ff666666')
                    .width("100%")
                    .padding({ left: 16, right: 16, bottom: 8 })

                RelativeContainer() {
                    // video view
                    CcPlayerView({
                        player: this.player,
                        asRatio: this.ratio,
                        renderType: XComponentType.SURFACE,
                        // AspectRatio.Custom时生效，非Custom随便填个正数值即可，由于@link局限性，即时非必填参数必须在此声明
                        customAspectRatioValue: this.customRatioValue,
                        // onGestureAction: (type: GestureType, percent: number, isTouchUp: boolean) => {
                        //     // 用户可以参考下面代码自己手动处理手势事件
                        //     // this.gestureOverlay.setGestureType(type)
                        //     // this.gestureOverlay.setGesturePercent(percent)
                        //     // this.handleGestureAction(type, percent, isTouchUp)
                        // },
                        onSurfaceCreated: () => {
                            this.playIndex = 0
                            let src = MediaSourceFactory.createAssets(MOCK_SOURCE[0][0], MOCK_SOURCE[0][1], MOCK_SOURCE[0][2])
                            this.player.setMediaSource(src, () => {
                                // 模拟1.5s的loading状态，用于展示LoadingOverlay
                                setTimeout(() => {
                                    this.player.start()
                                }, 1500)
                            })
                        }
                    })
                    // default gesture overlay
                    NodeContainer(this.gestureOverlay)
                        .alignRules({
                            center: { anchor: '__container__', align: VerticalAlign.Center },
                            middle: { anchor: '__container__', align: HorizontalAlign.Center },
                        })
                    // default controller overlay
                    NodeContainer(this.controllerOverlay)
                        .alignRules({
                            bottom: { anchor: '__container__', align: VerticalAlign.Bottom },
                        })
                    // default title overlay
                    NodeContainer(this.titleOverlay)
                        .alignRules({
                            top: { anchor: '__container__', align: VerticalAlign.Top },
                        })
                    // default loading overlay
                    NodeContainer(this.loadingOverlay)
                        .alignRules({
                            center: { anchor: '__container__', align: VerticalAlign.Center },
                            middle: { anchor: '__container__', align: HorizontalAlign.Center },
                        })
                }
                .width("100%")
                .height(500)
                .onTouch((ev) => {
                    if (ev.type === TouchType.Down) {
                        clearTimeout(this.controllerHideTimer)
                        this.titleOverlay.setVisible(true)
                        this.controllerOverlay.setVisible(true)
                    }
                    if (ev.type === TouchType.Up) {
                        this.controllerHideTimer = setTimeout(() => {
                            this.titleOverlay.setVisible(false)
                            this.controllerOverlay.setVisible(false)
                        }, 2000)
                    }
                })


                Row() {
                    CButton({
                        text: "start",
                        onAction: () => {
                            this.player.start()
                        }
                    })
                    CButton({
                        text: "pause",
                        onAction: () => {
                            this.player.pause()
                        }
                    })
                    CButton({
                        text: "StartPip",
                        onAction: async () => {
                            await this.player.enablePip(this.navigationId)
                            this.player.startPip()
                        }
                    })
                    CButton({
                        text: "StopPip",
                        onAction: () => {
                            this.player.stopPip()
                        }
                    })
                    CButton({
                        text: "next",
                        onAction: () => {
                            if (this.playIndex === 0) {
                                this.playIndex = 1
                                let src = MediaSourceFactory.createAssets(MOCK_SOURCE[1][0], MOCK_SOURCE[1][1], MOCK_SOURCE[1][2])
                                this.player.setMediaSource(src, () => {
                                    // 模拟1.5s的loading状态，用于展示LoadingOverlay
                                    setTimeout(() => {
                                        this.player.start()
                                    }, 1500)
                                })
                            } else {
                                this.playIndex = 0
                                let src = MediaSourceFactory.createAssets(MOCK_SOURCE[0][0], MOCK_SOURCE[0][1], MOCK_SOURCE[0][2])
                                this.player.setMediaSource(src, () => {
                                    // 模拟1.5s的loading状态，用于展示LoadingOverlay
                                    setTimeout(() => {
                                        this.player.start()
                                    }, 1500)
                                })
                            }
                        }
                    })
                }
                .width("100%")
                .margin({ top: 16 })
                .justifyContent(FlexAlign.SpaceEvenly)

                Text("Video AspectRatio: " + this.ratioText)
                    .width("100%")
                    .textAlign(TextAlign.Start)
                    .margin({ top: 16, bottom: 8 })
                Row() {
                    CButton({
                        text: "AUTO",
                        onAction: () => {
                            this.ratio = AspectRatio.AUTO
                            this.ratioText = "AUTO"
                        }
                    })
                    CButton({
                        text: "21:9",
                        onAction: () => {
                            this.ratio = AspectRatio.W_21_9
                            this.ratioText = "21:9"
                        }
                    })
                    CButton({
                        text: "16:9",
                        onAction: () => {
                            this.ratio = AspectRatio.W_16_9
                            this.ratioText = "16:9"
                        }
                    })
                    CButton({
                        text: "4:3",
                        onAction: () => {
                            this.ratio = AspectRatio.W_4_3
                            this.ratioText = "4:3"
                        }
                    })
                }
                .width("100%")
                .justifyContent(FlexAlign.SpaceEvenly)
                Row() {
                    CButton({
                        text: "FILL",
                        onAction: () => {
                            this.ratio = AspectRatio.FILL
                            this.ratioText = "FILL"
                        }
                    })
                    CButton({
                        text: "STRETCH",
                        onAction: () => {
                            this.ratio = AspectRatio.STRETCH
                            this.ratioText = "STRETCH"
                        }
                    })
                    CButton({
                        text: "Custom",
                        onAction: () => {
                            this.customRatioValue = 1
                            this.ratio = AspectRatio.CUSTOM
                            this.ratioText = "Custom 1:1"
                        }
                    })
                }
                .width("100%")
                .justifyContent(FlexAlign.SpaceEvenly)
            }
            .width("100%")
            .height("100%")
            .padding(16)
            .justifyContent(FlexAlign.Center)
        }
        .width("100%")
        .height("100%")
        .title("CcPlayerViewSample")
    }
}
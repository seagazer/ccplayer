import { BaseOverlayConfig, BaseOverlayController, CcPlayer } from '@seagazer/ccplayer';
import { BuilderNode, FrameNode, UIContext } from '@kit.ArkUI';
import { timeToString } from '../Extensions';
import { AppColor, AppMotion } from '../common/Theme';

const MAX_PROGRESS = 100
const THUMB_SIZE = 14
const TRACK_HEIGHT = 3
const SLIDER_HEIGHT = 28

/**
 * 自定义控制面板示例：继承 BaseOverlayController 并搭配自定义 Builder，
 * 通过 BuilderNode 手动驱动 UI 更新，实现自己的进度条与缓冲条。
 */
export class CustomControlOverlay extends BaseOverlayController<ControlOverlayConfig> {
    private overlayView: WrappedBuilder<[ControlOverlayConfig]> = wrapBuilder(controlOverlay)
    private preparedListener = () => {
        this.config!.totalDuration = this.config!.player.getDuration()
        this.config!.update()
    }
    private progressChangedListener = (position: number) => {
        if (this.config!.isSeeking) {
            return
        }
        this.config!.currentPosition = position
        this.config!.currentProgress = this.getProgress(position)
        this.config!.update()
    }
    private bufferProgressChangedListener = (position: number) => {
        this.config!.bufferProgress = this.getProgress(position)
        this.config!.update()
    }
    private seekChangedListener = (position: number) => {
        this.config!.isSeeking = false
        this.config!.currentPosition = position
        this.config!.currentProgress = this.getProgress(position)
        this.config!.update()
    }
    private mediaChangedListener = () => {
        this.config!.currentPosition = 0
        this.config!.currentProgress = 0
        this.config!.bufferProgress = 0
        this.config!.totalDuration = 0
        this.config!.update()
    }

    private getProgress(position: number): number {
        const total = this.config!.totalDuration
        if (total <= 0) {
            return 0
        }
        const progress = position / total
        return Math.min(Math.max(progress, 0), 1) * MAX_PROGRESS
    }

    constructor(player: CcPlayer) {
        super()
        this.config = new ControlOverlayConfig(player)
        this.config!.updateBlock = () => {
            this.builderNode?.update(this.config!)
        }
    }

    aboutToAppear(): void {
        const player = this.config!.player
        player.addOnPreparedListener(this.preparedListener)
        player.addOnProgressChangedListener(this.progressChangedListener)
        player.addOnBufferProgressChangedListener(this.bufferProgressChangedListener)
        player.addOnSeekChangedListener(this.seekChangedListener)
        player.addOnMediaChangedListener(this.mediaChangedListener)
    }

    aboutToDisappear(): void {
        const player = this.config!.player
        player.removeOnPreparedListener(this.preparedListener)
        player.removeOnProgressChangedListener(this.progressChangedListener)
        player.removeOnBufferProgressChangedListener(this.bufferProgressChangedListener)
        player.removeOnSeekChangedListener(this.seekChangedListener)
        player.removeOnMediaChangedListener(this.mediaChangedListener)
    }

    makeNode(uiContext: UIContext): FrameNode | null {
        if (!this.builderNode) {
            this.builderNode = new BuilderNode(uiContext)
            this.builderNode.build(this.overlayView, this.config!)
        }
        return this.builderNode.getFrameNode()
    }
}

@Builder
function controlOverlay(config: ControlOverlayConfig) {
    Row() {
        Text(timeToString(config.currentPosition))
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColor.onStage)
            .width(42)
        PlayingSlider({
            value: config.currentProgress,
            bufferValue: config.bufferProgress,
            onSliderChange: (value: number, mode: SliderChangeMode) => {
                config.onSliderChange(value, mode)
            }
        })
            .layoutWeight(1)
            .margin({ left: 8, right: 8 })
        Text(timeToString(config.totalDuration))
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColor.onStage)
            .width(42)
            .textAlign(TextAlign.End)
    }
    .width('100%')
    .height('100%')
    .alignItems(VerticalAlign.Bottom)
    .padding({ left: 14, right: 14, bottom: 10 })
    .linearGradient({
        angle: 180,
        colors: [[AppColor.scrimTransparent, 0], ['#99000000', 0.55], ['#CC000000', 1]]
    })
}

class ControlOverlayConfig extends BaseOverlayConfig {
    currentPosition: number = 0
    totalDuration: number = 0
    currentProgress: number = 0
    bufferProgress: number = 0
    isSeeking: boolean = false
    updateBlock?: () => void

    update() {
        this.updateBlock?.()
    }

    onSliderChange(value: number, mode: SliderChangeMode) {
        if (this.totalDuration <= 0) {
            return
        }
        if (mode === SliderChangeMode.Begin) {
            this.isSeeking = true
            this.preview(value)
        } else if (mode === SliderChangeMode.Moving) {
            this.isSeeking = true
            this.preview(value)
        } else if (mode === SliderChangeMode.End) {
            this.seekTo(value)
        } else if (mode === SliderChangeMode.Click) {
            this.seekTo(value)
        }
    }

    private preview(value: number) {
        const progress = Math.min(Math.max(value, 0), MAX_PROGRESS)
        this.currentProgress = progress
        this.currentPosition = this.totalDuration * progress / MAX_PROGRESS
        this.update()
    }

    private seekTo(value: number) {
        const progress = Math.min(Math.max(value, 0), MAX_PROGRESS)
        const position = this.totalDuration * progress / MAX_PROGRESS
        this.currentProgress = progress
        this.currentPosition = position
        this.update()
        // 保持 isSeeking 为 true，等待 seekChanged 回调后再恢复进度更新
        this.isSeeking = true
        this.player.seekTo(position)
    }
}

/**
 * 自定义进度条（状态管理 V2）：支持点击定位、拖动预览与缓冲进度展示。
 * 回调值范围为 0 ~ 100。
 */
@ComponentV2
export struct PlayingSlider {
    @Param value: number = 0
    @Param bufferValue: number = 0
    @Param onSliderChange?: (value: number, mode: SliderChangeMode) => void = undefined
    @Param trackColor: ResourceColor = '#4DFFFFFF'
    @Param bufferColor: ResourceColor = '#80FFFFFF'
    @Param progressColor: ResourceColor = AppColor.accentOnStage
    @Param thumbColor: ResourceColor = '#FFFFFF'
    @Local trackWidth: number = 0
    @Local dragging: boolean = false
    @Local dragValue: number = 0

    private displayValue(): number {
        return Math.min(Math.max(this.dragging ? this.dragValue : this.value, 0), MAX_PROGRESS)
    }

    private innerWidth(): number {
        return Math.max(this.trackWidth - THUMB_SIZE, 0)
    }

    private toWidth(progress: number): number {
        return this.innerWidth() * Math.min(Math.max(progress, 0), MAX_PROGRESS) / MAX_PROGRESS
    }

    private updateFromX(x: number): void {
        const inner = this.innerWidth()
        if (inner <= 0) {
            return
        }
        const ratio = x / inner
        this.dragValue = Math.min(Math.max(ratio, 0), 1) * MAX_PROGRESS
    }

    private emit(mode: SliderChangeMode): void {
        this.onSliderChange?.(this.dragValue, mode)
    }

    build() {
        Stack({ alignContent: Alignment.Start }) {
            // 轨道
            Column()
                .width(this.innerWidth())
                .height(TRACK_HEIGHT)
                .borderRadius(TRACK_HEIGHT / 2)
                .backgroundColor(this.trackColor)
                .position({ x: THUMB_SIZE / 2, y: (SLIDER_HEIGHT - TRACK_HEIGHT) / 2 })

            // 缓冲条
            Column()
                .width(this.toWidth(this.bufferValue))
                .height(TRACK_HEIGHT)
                .borderRadius(TRACK_HEIGHT / 2)
                .backgroundColor(this.bufferColor)
                .position({ x: THUMB_SIZE / 2, y: (SLIDER_HEIGHT - TRACK_HEIGHT) / 2 })

            // 进度条
            Column()
                .width(this.toWidth(this.displayValue()))
                .height(TRACK_HEIGHT)
                .borderRadius(TRACK_HEIGHT / 2)
                .backgroundColor(this.progressColor)
                .position({ x: THUMB_SIZE / 2, y: (SLIDER_HEIGHT - TRACK_HEIGHT) / 2 })

            // 滑块
            Column()
                .width(THUMB_SIZE)
                .height(THUMB_SIZE)
                .borderRadius(THUMB_SIZE / 2)
                .backgroundColor(this.thumbColor)
                .border({ width: 2, color: this.progressColor })
                .position({ x: this.toWidth(this.displayValue()), y: (SLIDER_HEIGHT - THUMB_SIZE) / 2 })
                .scale({ x: this.dragging ? 1.25 : 1, y: this.dragging ? 1.25 : 1 })
                .animation({ duration: AppMotion.fast, curve: Curve.EaseOut })
        }
        .width('100%')
        .height(SLIDER_HEIGHT)
        .onAreaChange((_, newValue: Area) => {
            this.trackWidth = newValue.width as number
        })
        .onTouch((event: TouchEvent) => {
            if (this.innerWidth() <= 0) {
                return
            }
            const touch = event.touches[0]
            if (event.type === TouchType.Down && touch) {
                this.dragging = true
                this.updateFromX(touch.x - THUMB_SIZE / 2)
                this.emit(SliderChangeMode.Begin)
                this.emit(SliderChangeMode.Moving)
            } else if (event.type === TouchType.Move && touch) {
                this.updateFromX(touch.x - THUMB_SIZE / 2)
                this.emit(SliderChangeMode.Moving)
            } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
                this.dragging = false
                this.emit(SliderChangeMode.End)
            }
        })
    }
}

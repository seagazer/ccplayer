import { AppColor, AppFont } from '../common/Theme';

export enum ButtonVariant {
    PRIMARY,
    TONAL,
    OUTLINE
}

/**
 * 统一风格的胶囊按钮，支持图标、三种层级与禁用态。
 */
@Component
export struct SampleButton {
    @Prop label: string = ''
    @Prop icon: Resource = $r('sys.symbol.play_fill')
    @Prop showIcon: boolean = false
    @Prop variant: ButtonVariant = ButtonVariant.TONAL
    @Prop disabled: boolean = false
    onTap: () => void = () => {
    }

    private foreground(): ResourceColor {
        return this.variant === ButtonVariant.PRIMARY ? AppColor.onAccent : AppColor.textPrimary
    }

    private fillColor(): ResourceColor {
        if (this.variant === ButtonVariant.PRIMARY) {
            return AppColor.accent
        }
        if (this.variant === ButtonVariant.OUTLINE) {
            return Color.Transparent
        }
        return AppColor.surfaceAlt
    }

    build() {
        Button({ type: ButtonType.Capsule, stateEffect: true }) {
            Row({ space: 6 }) {
                if (this.showIcon) {
                    SymbolGlyph(this.icon)
                        .fontSize(16)
                        .fontColor([this.foreground()])
                }
                Text(this.label)
                    .fontSize(AppFont.label)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(this.foreground())
                    .maxLines(1)
            }
        }
        .height(40)
        .padding({ left: 16, right: 16 })
        .backgroundColor(this.fillColor())
        .border({ width: this.variant === ButtonVariant.OUTLINE ? 1 : 0, color: AppColor.stroke })
        .enabled(!this.disabled)
        .opacity(this.disabled ? 0.4 : 1)
        .onClick(() => {
            if (!this.disabled) {
                this.onTap()
            }
        })
    }
}

/**
 * 圆形图标按钮，用于播放控制、前后切换等紧凑操作。
 */
@Component
export struct IconButton {
    @Prop icon: Resource = $r('sys.symbol.play_fill')
    @Prop diameter: number = 44
    @Prop iconSize: number = 20
    @Prop primary: boolean = false
    @Prop disabled: boolean = false
    onTap: () => void = () => {
    }

    build() {
        Button({ type: ButtonType.Circle, stateEffect: true }) {
            SymbolGlyph(this.icon)
                .fontSize(this.iconSize)
                .fontColor([this.primary ? AppColor.onAccent : AppColor.textPrimary])
        }
        .width(this.diameter)
        .height(this.diameter)
        .backgroundColor(this.primary ? AppColor.accent : AppColor.surfaceAlt)
        .enabled(!this.disabled)
        .opacity(this.disabled ? 0.4 : 1)
        .onClick(() => {
            if (!this.disabled) {
                this.onTap()
            }
        })
    }
}

import { AppColor, AppFont, AppRadius } from '../common/Theme';

/**
 * 可选项胶囊，用于画面比例、倍速等单选/开关场景。
 */
@Component
export struct ChoiceChip {
    @Prop label: string = ''
    @Prop selected: boolean = false
    @Prop disabled: boolean = false
    onTap: () => void = () => {
    }

    build() {
        Text(this.label)
            .fontSize(AppFont.caption + 1)
            .fontWeight(this.selected ? FontWeight.Medium : FontWeight.Regular)
            .fontColor(this.selected ? AppColor.accent : AppColor.textSecondary)
            .padding({ left: 14, right: 14, top: 8, bottom: 8 })
            .backgroundColor(this.selected ? AppColor.accentSoft : AppColor.surfaceAlt)
            .borderRadius(AppRadius.chip)
            .border({ width: 1, color: this.selected ? AppColor.accent : Color.Transparent })
            .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.94 })
            .opacity(this.disabled ? 0.4 : 1)
            .animation({ duration: 150, curve: Curve.EaseOut })
            .onClick(() => {
                if (!this.disabled) {
                    this.onTap()
                }
            })
    }
}

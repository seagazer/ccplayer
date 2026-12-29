/**
 * 示例工程统一的设计令牌：颜色、圆角、间距、字号集中在此维护。
 * 全站只使用 AppColor.accent 一支强调色，其余为中性灰阶，避免视觉噪音。
 */

export class AppColor {
    static readonly background: string = '#F4F6FA'
    static readonly surface: string = '#FFFFFF'
    static readonly surfaceAlt: string = '#ECF0F7'
    static readonly surfacePressed: string = '#E0E6F0'
    static readonly stroke: string = '#E5EAF2'
    static readonly divider: string = '#EEF1F6'
    static readonly textPrimary: string = '#141A24'
    static readonly textSecondary: string = '#5D6778'
    static readonly textTertiary: string = '#98A2B3'
    static readonly accent: string = '#0A59F7'
    static readonly accentPressed: string = '#0847C6'
    static readonly accentSoft: string = '#E8F0FF'
    static readonly accentOnStage: string = '#7CA8FF'
    static readonly onAccent: string = '#FFFFFF'
    static readonly danger: string = '#E5484D'
    static readonly stage: string = '#0A0C10'
    static readonly stageCard: string = '#11151D'
    static readonly onStage: string = '#FFFFFF'
    static readonly onStageSecondary: string = '#B8FFFFFF'
    static readonly onStageTertiary: string = '#80FFFFFF'
    static readonly scrimTransparent: string = '#00000000'
    static readonly scrimDark: string = '#B3000000'
}

export class AppRadius {
    static readonly card: number = 20
    static readonly inner: number = 14
    static readonly tile: number = 12
    static readonly chip: number = 100
}

export class AppSpace {
    static readonly page: number = 20
    static readonly card: number = 16
    static readonly gap: number = 12
    static readonly section: number = 24
}

export class AppFont {
    static readonly hero: number = 28
    static readonly title: number = 20
    static readonly body: number = 15
    static readonly label: number = 14
    static readonly caption: number = 12
}

export class AppMotion {
    static readonly fast: number = 120
    static readonly normal: number = 200
}

export const CardShadow: ShadowOptions = {
    radius: 20,
    color: '#0A1B3A66',
    offsetX: 0,
    offsetY: 6
}

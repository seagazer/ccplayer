import { GestureType } from '@seagazer/ccplayer-base'

/**
 * The data of a gesture action.
 *
 * It is defined in a standalone file to avoid the circular import between the player and the
 * overlay: the player holds the gesture channel, and the channel holds the gesture event.
 *
 * Author: Seagazer
 * Date: 2025/5/21
 */
export class GestureEvent {
    uiContext: UIContext
    type: GestureType
    percent: number
    isTouchUp: boolean

    constructor(uiContext: UIContext, type: GestureType, percent: number, isTouchUp: boolean) {
        this.uiContext = uiContext
        this.type = type
        this.percent = percent
        this.isTouchUp = isTouchUp
    }
}

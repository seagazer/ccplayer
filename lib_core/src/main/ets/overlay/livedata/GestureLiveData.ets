import { LiveData } from '@seagazer/ccplayer-base';
import { GestureEvent } from './GestureEvent';

/**
 * The liveData to sync value between CcPlayerView and CcGestureOverlay.
 *
 * Each player owns a channel, see {@link CcPlayer#getGestureChannel}, so that the multiple players
 * in the same page will not interfere with each other. The static #getInstance returns the default
 * channel, it is kept for the compatibility of the old version.
 *
 * Author: Seagazer
 * Date: 2025/5/21
 */
export class GestureLiveData {
    private static sInstance = new GestureLiveData()

    private gestureState = new LiveData<GestureEvent>()
    private visibleState = new LiveData<boolean>()
    private doubleClickListeners: Set<() => void> = new Set()

    constructor() {
    }

    /**
     * Get the default channel, it is shared by the views and overlays which are not bound to a
     * player, and it is kept for the compatibility of the old version.
     */
    static getInstance(): GestureLiveData {
        return GestureLiveData.sInstance
    }

    setGestureState(value: GestureEvent) {
        this.gestureState.setValue(value)
    }

    onDoubleClick() {
        this.doubleClickListeners.forEach((listener) => {
            listener()
        })
    }

    addOnDoubleClickListener(listener: () => void) {
        this.doubleClickListeners.add(listener)
    }

    removeOnDoubleClickListener(listener?: () => void) {
        if (listener) {
            this.doubleClickListeners.delete(listener)
        } else {
            this.doubleClickListeners.clear()
        }
    }
    addOnGestureStateChangedListener(listener: (value: GestureEvent) => void) {
        this.gestureState.addOnValueChangedListener(listener)
    }

    removeOnGestureStateChangedListener(listener: (value: GestureEvent) => void) {
        this.gestureState.removeOnValueChangedListener(listener)
    }

    setVisibleState(value: boolean) {
        this.visibleState.setValue(value)
    }

    addOnVisibleStateChangedListener(listener: (value: boolean) => void) {
        this.visibleState.addOnValueChangedListener(listener)
    }

    removeOnVisibleStateChangedListener(listener: (value: boolean) => void) {
        this.visibleState.removeOnValueChangedListener(listener)
    }
}
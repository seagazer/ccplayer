/**
 * The strategy to handle the audio focus event.
 *
 * Author: Seagazer
 * Date: 2026/12/5
 */
export enum AudioFocusStrategy {
    /**
     * The player handles the audio focus event by itself: it will pause when the focus is lost and
     * resume when the focus is gained.
     */
    AUTO = 0,
    /**
     * The player does nothing, the user should handle the event by the listener.
     */
    MANUAL = 1
}

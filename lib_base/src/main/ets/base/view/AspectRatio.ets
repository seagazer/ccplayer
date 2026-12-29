/**
 * AspectRatio mode define.
 *
 * Author: Seagazer
 * Date: 2022/9/14
 */
export enum AspectRatio {
    /**
     * The custom mode, change the view size by user.
     */
    CUSTOM,
    /**
     * Auto
     */
    AUTO,

    /**
     * W16:9
     */
    W_16_9,

    /**
     * W4:3
     */
    W_4_3,

    /**
     * W21:9
     */
    W_21_9,

    /**
     * Stretch to fill view size (ignore the aspect ratio of the video)
     */
    STRETCH,

    /**
     * Keep video aspectRatio and fill view size (the overflow part is cropped)
     */
    FILL,
}
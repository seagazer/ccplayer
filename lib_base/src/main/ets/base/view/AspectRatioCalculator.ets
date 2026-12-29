import { AspectRatio } from './AspectRatio';

/**
 * The measured size of the video surface.
 *
 * Author: Seagazer
 * Date: 2026/12/29
 */
export interface SurfaceSize {
    width: number
    height: number
}

/**
 * Resolve the aspect ratio of the video surface, the behavior is kept the same as the legacy
 * implementation in PlayerViewLogic.
 */
function resolveVideoRatio(viewWidth: number, viewHeight: number, videoWidth: number,
    videoHeight: number, mode: AspectRatio, customRatio?: number): number {
    switch (mode) {
        case AspectRatio.W_16_9:
            return 1.78
        case AspectRatio.W_4_3:
            return 1.33
        case AspectRatio.W_21_9:
            return 2.33
        case AspectRatio.FILL:
            return viewWidth / viewHeight
        case AspectRatio.CUSTOM:
            if (customRatio !== undefined && customRatio > 0) {
                return customRatio
            }
            return 1.78
        case AspectRatio.STRETCH:
        case AspectRatio.AUTO:
        default:
            if (videoHeight > 0) {
                return videoWidth / videoHeight
            }
            return viewWidth / viewHeight
    }
}

/**
 * Calculate the surface size for the view and the given aspect ratio mode.
 *
 * The output is strictly kept the same as the legacy implementation:
 * - FILL: the surface fills the view size.
 * - STRETCH: uses the legacy viewWidth/Height * videoRatio formula.
 * - Others: keep the video aspect ratio inside the view (contain).
 *
 * @param viewWidth The width of the view.
 * @param viewHeight The height of the view.
 * @param videoWidth The width of the video.
 * @param videoHeight The height of the video.
 * @param mode The aspect ratio mode.{@link AspectRatio}
 * @param customRatio The custom aspect ratio when the mode is {@link AspectRatio.CUSTOM}.
 * @returns The measured surface size.{@link SurfaceSize}
 */
export function calculateSurfaceSize(viewWidth: number, viewHeight: number, videoWidth: number,
    videoHeight: number, mode: AspectRatio, customRatio?: number): SurfaceSize {
    if (viewWidth <= 0 || viewHeight <= 0) {
        return { width: 0, height: 0 }
    }
    const videoRatio = resolveVideoRatio(viewWidth, viewHeight, videoWidth, videoHeight, mode, customRatio)
    const parentViewRatio = viewWidth / viewHeight
    let measureWidth = 0
    let measureHeight = 0
    if (videoRatio < parentViewRatio) {
        if (mode === AspectRatio.STRETCH) {
            measureWidth = viewWidth
            measureHeight = Math.ceil(viewWidth * videoRatio)
        } else {
            measureHeight = viewHeight
            measureWidth = Math.ceil(viewWidth * videoRatio / parentViewRatio)
        }
    } else {
        if (mode === AspectRatio.STRETCH) {
            measureHeight = viewHeight
            measureWidth = Math.ceil(viewHeight * videoRatio)
        } else {
            measureWidth = viewWidth
            measureHeight = Math.ceil(viewHeight / videoRatio * parentViewRatio)
        }
    }
    return { width: measureWidth, height: measureHeight }
}

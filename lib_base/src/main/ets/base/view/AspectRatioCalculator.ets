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
 * Resolve the aspect ratio of the video surface.
 *
 * For {@link AspectRatio.AUTO}, the ratio is resolved from the real video size, and returns 0
 * when the video size is not ready yet.
 */
function resolveVideoRatio(videoWidth: number, videoHeight: number, mode: AspectRatio,
    customRatio?: number): number {
    switch (mode) {
        case AspectRatio.W_16_9:
            return 16 / 9
        case AspectRatio.W_4_3:
            return 4 / 3
        case AspectRatio.W_21_9:
            return 21 / 9
        case AspectRatio.CUSTOM:
            if (customRatio !== undefined && customRatio > 0) {
                return customRatio
            }
            return 16 / 9
        case AspectRatio.AUTO:
        case AspectRatio.FILL:
            if (videoWidth > 0 && videoHeight > 0) {
                return videoWidth / videoHeight
            }
            return 0
        default:
            return 0
    }
}

/**
 * Calculate the surface size for the view and the given aspect ratio mode.
 *
 * - AUTO / fixed ratio / CUSTOM: keep the aspect ratio and show the whole video (contain).
 * - FILL: keep the aspect ratio and fill the view size, the overflow part is cropped (cover).
 * - STRETCH: fill the view size directly, ignore the aspect ratio of the video.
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
    if (mode === AspectRatio.STRETCH) {
        return { width: Math.ceil(viewWidth), height: Math.ceil(viewHeight) }
    }
    const videoRatio = resolveVideoRatio(videoWidth, videoHeight, mode, customRatio)
    if (videoRatio <= 0) {
        // The video size is unknown (for example AUTO before the video size is reported), keep
        // the current view size until the next videoSizeChanged callback.
        return { width: Math.ceil(viewWidth), height: Math.ceil(viewHeight) }
    }
    const viewRatio = viewWidth / viewHeight
    if (mode === AspectRatio.FILL) {
        // cover: keep the aspect ratio and crop the overflow part.
        if (videoRatio > viewRatio) {
            return { width: Math.ceil(viewHeight * videoRatio), height: Math.ceil(viewHeight) }
        }
        return { width: Math.ceil(viewWidth), height: Math.ceil(viewWidth / videoRatio) }
    }
    // contain: keep the aspect ratio and show the whole video.
    if (videoRatio > viewRatio) {
        return { width: Math.ceil(viewWidth), height: Math.ceil(viewWidth / videoRatio) }
    }
    return { width: Math.ceil(viewHeight * videoRatio), height: Math.ceil(viewHeight) }
}

import fs from '@ohos.file.fs'
import media from '@ohos.multimedia.media'
import { MediaLogger } from '../../../../../Index'
import { MediaSourceType } from './MediaSourceType'

const TAG = "[MediaSource]"

/**
 * The data source for media.
 *
 * Author: Seagazer
 * Date: 2024/9/18
 */
export class MediaSource {
    type: MediaSourceType
    title: string
    cover?: string | PixelMap
    url?: string = undefined
    rawAssetsPath?: string = undefined
    httpHeaders?: Record<string, string> = undefined
    strategy?: media.PlaybackStrategy = undefined
    /**
     * The file descriptor of a local file source. It is opened by {@link MediaSourceFactory#createFile}
     * and owned by this instance, so it must be closed by {@link release} instead of the caller.
     */
    fd?: number = undefined
    private released = false

    constructor(type: MediaSourceType, title: string, cover?: string | PixelMap, httpHeaders?: Record<string, string>,
        strategy?: media.PlaybackStrategy) {
        this.type = type
        this.title = title
        this.cover = cover
        this.httpHeaders = httpHeaders
        this.strategy = strategy
    }

    /**
     * Bind the file descriptor of this media source, the lifetime of the fd is managed by this instance.
     * @param fd The file descriptor opened by the factory.
     */
    bindFd(fd: number): void {
        this.fd = fd
    }

    /**
     * Whether the resource of this media source is released.
     */
    isReleased(): boolean {
        return this.released
    }

    release(context: Context) {
        if (this.released) {
            return
        }
        // Mark released before closing to avoid closing the same fd twice, because the fd number may
        // be reused by the system after it is closed.
        this.released = true
        try {
            if (this.fd !== undefined) {
                fs.closeSync(this.fd)
                this.fd = undefined
            } else if (this.rawAssetsPath) {
                context.resourceManager.closeRawFdSync(this.rawAssetsPath)
            } else if (this.url && this.url.startsWith("fd://")) {
                // Compatible with the source created before the fd is recorded, the fd is parsed from
                // the url only in this legacy case.
                let legacyFd = Number.parseInt(this.url.split("//")[1])
                if (!Number.isNaN(legacyFd)) {
                    fs.closeSync(legacyFd)
                }
            }
        } catch (e) {
            MediaLogger.attentionE(TAG, "release error= " + JSON.stringify(e))
        }
    }
}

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
    /**
     * The path of the local file source, it is recorded so the source can be reopened after
     * {@link release} is called.
     */
    filePath?: string = undefined
    httpHeaders?: Record<string, string> = undefined
    strategy?: media.PlaybackStrategy = undefined
    /**
     * The file descriptor of a local file source. It is opened by {@link MediaSourceFactory#createFile}
     * or by {@link prepareForUse}, and owned by this instance, so it must be closed by {@link release}
     * instead of the caller.
     */
    fd?: number = undefined
    /**
     * The byte offset of the file descriptor, used by the raw file source.
     */
    fdOffset?: number = undefined
    /**
     * The byte length of the file descriptor, used by the raw file source.
     */
    fdLength?: number = undefined
    private released = false
    private rawFdOpened = false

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

    /**
     * Prepare the resource for playing, the file descriptor or raw file descriptor will be reopened
     * when it was released before, so the same media source can be played again and again.
     *
     * @param context The context of app.
     * @returns True when the resource is ready for playing.
     */
    async prepareForUse(context: Context): Promise<boolean> {
        if (!this.released) {
            if (this.type === MediaSourceType.FILE) {
                if (this.fd !== undefined) {
                    return true
                }
            } else if (this.type === MediaSourceType.ASSETS) {
                if (this.rawFdOpened) {
                    return true
                }
            } else {
                return true
            }
        }
        this.released = false
        try {
            if (this.type === MediaSourceType.FILE) {
                if (!this.filePath) {
                    MediaLogger.attentionE(TAG, "prepareForUse failed, filePath is empty!")
                    this.released = true
                    return false
                }
                const file = await fs.open(this.filePath, fs.OpenMode.READ_ONLY)
                this.fd = file.fd
                this.url = 'fd://' + file.fd
            } else if (this.type === MediaSourceType.ASSETS) {
                if (!this.rawAssetsPath) {
                    MediaLogger.attentionE(TAG, "prepareForUse failed, rawAssetsPath is empty!")
                    this.released = true
                    return false
                }
                const rawFd = context.resourceManager.getRawFdSync(this.rawAssetsPath)
                this.fd = rawFd.fd
                this.fdOffset = rawFd.offset
                this.fdLength = rawFd.length
                this.rawFdOpened = true
            }
            return true
        } catch (e) {
            this.released = true
            MediaLogger.attentionE(TAG, "prepareForUse error= " + JSON.stringify(e))
            return false
        }
    }

    /**
     * Release the resource held by this media source, it is idempotent and the source can be
     * prepared again by {@link prepareForUse}.
     * @param context The context of app.
     */
    release(context: Context) {
        if (this.released) {
            return
        }
        // Mark released before closing to avoid closing the same fd twice, because the fd number may
        // be reused by the system after it is closed.
        this.released = true
        try {
            if (this.type === MediaSourceType.ASSETS) {
                if (this.rawFdOpened && this.rawAssetsPath) {
                    context.resourceManager.closeRawFdSync(this.rawAssetsPath)
                }
            } else if (this.fd !== undefined) {
                fs.closeSync(this.fd)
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
        this.fd = undefined
        this.fdOffset = undefined
        this.fdLength = undefined
        this.rawFdOpened = false
    }
}

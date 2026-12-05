/**
 * The optional feature of a player.
 *
 * Not all the player impl supports all the features, for example the IjkPlayer only supports the
 * media play of network source, so the feature must be checked before it is used.
 *
 * Author: Seagazer
 * Date: 2026/12/5
 */
export enum PlayerFeature {
    /** The external or embedded subtitle. */
    SUBTITLE = 'subtitle',
    /** The selection of the audio track and the subtitle track. */
    TRACK_SELECTION = 'trackSelection',
    /** The super resolution of the video. */
    SUPER_RESOLUTION = 'superResolution',
    /** The offline cache during streaming. */
    OFFLINE_CACHE = 'offlineCache',
    /** The mute of the specified media type, for example mute the audio track only. */
    MEDIA_MUTE = 'mediaMute',
    /** The playback range, for example play a clip of the media. */
    PLAYBACK_RANGE = 'playbackRange',
    /** The precise playback rate, the range is [0.25, 4.0] by step 0.05. */
    PRECISE_SPEED = 'preciseSpeed',
    /** The qoe metrics. */
    QOE_METRICS = 'qoeMetrics'
}

/**
 * The capability of a player.
 *
 * It is a standalone interface instead of the part of {@link IPlayer}, so the user who implements
 * the IPlayer by themself will not be broken.
 */
export interface IPlayerCapability {
    /**
     * Check the feature is supported by current player.
     * @param feature The feature to check.{@link PlayerFeature}
     */
    isFeatureSupported(feature: PlayerFeature): boolean
}

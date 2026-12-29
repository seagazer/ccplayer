import { IPlayer } from './IPlayer';

/**
 * The optional asynchronous lifecycle of a player.
 *
 * It is a standalone interface instead of the part of {@link IPlayer}, so the user who implements
 * the IPlayer by themself will not be broken. The player which implements this interface can be
 * cleaned up and waited by the framework.
 *
 * Author: Seagazer
 * Date: 2026/12/29
 */
export interface IPlayerAsync extends IPlayer {
    /**
     * Stop play and wait until the native player stopped.
     */
    stopAsync(): Promise<void>

    /**
     * Reset the player and wait until the native player reached the idle state.
     */
    resetAsync(): Promise<void>

    /**
     * Release the player and wait until the native player is destroyed.
     */
    releaseAsync(): Promise<void>
}

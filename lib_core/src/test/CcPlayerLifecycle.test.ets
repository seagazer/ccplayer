import { describe, it, expect } from '@ohos/hypium';
import { CcPlayer } from '../main/ets/CcPlayer';
import { CcPlayerPool } from '../main/ets/CcPlayerPool';
import { PlayerFeature, PlayerState } from '@seagazer/ccplayer-base';
import { MockAsyncPlayer, MockCapabilityPlayer, MockPlayer } from './MockPlayer';

function createContext(): Context {
    return {} as Context;
}

export default function ccPlayerLifecycleTest() {
    describe('CcPlayerLifecycle', () => {
        it('stopAsync_waits_async_player', 0, async () => {
            const player = new CcPlayer(createContext());
            const mock = new MockAsyncPlayer();
            player.setPlayer(mock);
            await player.stopAsync();
            expect(mock.asyncStopped).assertTrue();
            expect(mock.syncStopped).assertFalse();
        });

        it('resetAsync_waits_async_player', 0, async () => {
            const player = new CcPlayer(createContext());
            const mock = new MockAsyncPlayer();
            player.setPlayer(mock);
            await player.resetAsync();
            expect(mock.asyncReset).assertTrue();
            expect(mock.syncReset).assertFalse();
        });

        it('releaseAsync_waits_async_player', 0, async () => {
            const player = new CcPlayer(createContext());
            const mock = new MockAsyncPlayer();
            player.setPlayer(mock);
            await player.releaseAsync();
            expect(mock.asyncReleased).assertTrue();
            expect(mock.syncReleased).assertFalse();
        });

        it('stopAsync_fallback_to_sync_player', 0, async () => {
            const player = new CcPlayer(createContext());
            const mock = new MockPlayer();
            player.setPlayer(mock);
            await player.stopAsync();
            expect(mock.syncStopped).assertTrue();
        });

        it('resetAsync_fallback_to_sync_player', 0, async () => {
            const player = new CcPlayer(createContext());
            const mock = new MockPlayer();
            player.setPlayer(mock);
            await player.resetAsync();
            expect(mock.syncReset).assertTrue();
        });

        it('releaseAsync_fallback_to_sync_player', 0, async () => {
            const player = new CcPlayer(createContext());
            const mock = new MockPlayer();
            player.setPlayer(mock);
            await player.releaseAsync();
            expect(mock.syncReleased).assertTrue();
        });

        it('isFeatureSupported_delegate_to_capability_player', 0, () => {
            const player = new CcPlayer(createContext());
            const mock = new MockCapabilityPlayer();
            player.setPlayer(mock);
            mock.supported = true;
            expect(player.isFeatureSupported(PlayerFeature.SUBTITLE)).assertTrue();
            mock.supported = false;
            expect(player.isFeatureSupported(PlayerFeature.SUBTITLE)).assertFalse();
        });

        it('pool_recycle_waits_async_lifecycle', 0, async () => {
            const pool = CcPlayerPool.getInstance();
            pool.init(createContext(), 2);
            const player = pool.get();
            const mock = new MockAsyncPlayer();
            mock.state = PlayerState.STATE_STARTED;
            player.setPlayer(mock);
            await pool.recycle(player);
            expect(mock.asyncStopped).assertTrue();
            expect(mock.asyncReset).assertTrue();
            const reuse = pool.get();
            expect(reuse === player).assertTrue();
            await pool.recycle(reuse);
            await pool.destroy();
            expect(mock.asyncReleased).assertTrue();
        });
    });
}

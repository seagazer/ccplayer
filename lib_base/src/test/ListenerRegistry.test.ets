import { describe, it, expect } from '@ohos/hypium';
import { ListenerRegistry } from '../main/ets/base/util/ListenerRegistry';

export default function listenerRegistryTest() {
    describe('ListenerRegistry', () => {
        it('deduplicate_listeners', 0, () => {
            const registry = new ListenerRegistry<() => void>();
            const listener = () => {
            };
            registry.add(listener);
            registry.add(listener);
            expect(registry.size()).assertEqual(1);
            expect(registry.isEmpty()).assertFalse();
        });

        it('remove_listener', 0, () => {
            const registry = new ListenerRegistry<() => void>();
            const listener = () => {
            };
            registry.add(listener);
            registry.remove(listener);
            expect(registry.size()).assertEqual(0);
            expect(registry.isEmpty()).assertTrue();
        });

        it('forEach_and_clear', 0, () => {
            const registry = new ListenerRegistry<() => void>();
            let count = 0;
            const listener = () => {
                count++;
            };
            registry.add(listener);
            registry.forEach((callback: () => void) => {
                callback();
            });
            expect(count).assertEqual(1);
            registry.clear();
            expect(registry.isEmpty()).assertTrue();
        });
    });
}

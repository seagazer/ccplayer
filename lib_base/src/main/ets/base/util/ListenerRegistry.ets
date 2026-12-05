/**
 * A registry to hold listeners.
 *
 * It is backed by a Set, so a listener can only be registered once, which avoids the duplicated
 * callback when the add method is called more than once by the lifecycle of the page.
 *
 * Author: Seagazer
 * Date: 2026/12/5
 */
export class ListenerRegistry<T> {
    private listeners: Set<T> = new Set()

    add(listener: T): void {
        this.listeners.add(listener)
    }

    remove(listener: T): void {
        this.listeners.delete(listener)
    }

    clear(): void {
        this.listeners.clear()
    }

    isEmpty(): boolean {
        return this.listeners.size === 0
    }

    size(): number {
        return this.listeners.size
    }

    forEach(callback: (listener: T) => void): void {
        this.listeners.forEach(callback)
    }
}

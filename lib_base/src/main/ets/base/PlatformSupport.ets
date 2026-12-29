import { deviceInfo } from '@kit.BasicServicesKit'

/**
 * The helper to check the platform capability at runtime.
 *
 * Some multimedia apis are only available since a specified api version, and some of them are
 * only available on the device which has the system capability, so the api must be guarded by
 * this helper before it is called.
 *
 * Author: Seagazer
 * Date: 2026/12/5
 */
export class PlatformSupport {
    private static sdkApi: number = -1

    /**
     * Get the api version of current device.
     */
    static apiVersion(): number {
        if (PlatformSupport.sdkApi < 0) {
            PlatformSupport.sdkApi = deviceInfo.sdkApiVersion
        }
        return PlatformSupport.sdkApi
    }

    /**
     * Check the current device api version is greater than or equals the given one.
     *
     * On API 26+ devices the check is delegated to {@link deviceInfo.apiAvailable} with the
     * version literal, and on the old devices the sdkApiVersion is used directly.
     * @param api The api version to check.
     */
    static atLeast(api: number): boolean {
        const sdk = PlatformSupport.apiVersion()
        if (api < 26) {
            return sdk >= api
        }
        if (sdk < 26) {
            return false
        }
        if (api === 26) {
            return PlatformSupport.isApi26OrAbove()
        }
        return sdk >= api
    }

    /**
     * Check the api 26 capability at runtime with the apiAvailable version literal.
     */
    private static isApi26OrAbove(): boolean {
        try {
            return deviceInfo.apiAvailable('26.0.0')
        } catch (e) {
            return PlatformSupport.apiVersion() >= 26
        }
    }

    /**
     * Check the system capability is supported by current device.
     * @param syscap The name of system capability, for example 'SystemCapability.Multimedia.Media.AVPlayer'.
     */
    static hasSysCap(syscap: string): boolean {
        return canIUse(syscap)
    }

    /**
     * Check both the api version and the system capability.
     * @param syscap The name of system capability.
     * @param api The api version to check.
     */
    static isSupported(syscap: string, api: number): boolean {
        return PlatformSupport.atLeast(api) && PlatformSupport.hasSysCap(syscap)
    }
}

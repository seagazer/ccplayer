import { hilog } from '@kit.PerformanceAnalysisKit';

const domain = 110

export class Logger {
    private static DEBUG = true
    private static FILTER_NAME = 'ccplayer: '

    static setDebugger(debug: boolean) {
        Logger.DEBUG = debug
    }

    static setFilterName(name: string) {
        Logger.FILTER_NAME = name
    }

    static d(tag: string, message: string) {
        if (!Logger.DEBUG) {
            return
        }
        hilog.debug(domain, Logger.FILTER_NAME, '%{public}s %{public}s', tag, message)
    }

    static w(tag: string, message: string) {
        if (!Logger.DEBUG) {
            return
        }
        hilog.warn(domain, Logger.FILTER_NAME, '%{public}s %{public}s', tag, message)
    }

    static i(tag: string, message: string) {
        if (!Logger.DEBUG) {
            return
        }
        hilog.info(domain, Logger.FILTER_NAME, '%{public}s %{public}s', tag, message)
    }

    static e(tag: string, message: string) {
        if (!Logger.DEBUG) {
            return
        }
        hilog.error(domain, Logger.FILTER_NAME, '%{public}s %{public}s', tag, message)
    }

    static f(tag: string, message: string) {
        if (!Logger.DEBUG) {
            return
        }
        hilog.fatal(domain, Logger.FILTER_NAME, '%{public}s %{public}s', tag, message)
    }
}

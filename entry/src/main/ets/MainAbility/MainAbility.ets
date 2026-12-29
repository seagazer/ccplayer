import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { MediaLogger } from '@seagazer/ccplayer';
import { Logger } from '../Logger';

const TAG = '[MainAbility]'

export default class MainAbility extends UIAbility {
    onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
        MediaLogger.setDebugger(true)
    }

    onWindowStageCreate(windowStage: window.WindowStage): void {
        try {
            windowStage.loadContent('pages/Logo', (err) => {
                if (err.code) {
                    Logger.e(TAG, 'load content error= ' + JSON.stringify(err))
                }
            })
        } catch (e) {
            Logger.e(TAG, 'load content error= ' + JSON.stringify(e))
        }
    }
}

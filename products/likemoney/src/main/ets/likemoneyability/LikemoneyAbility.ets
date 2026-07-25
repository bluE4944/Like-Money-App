import { ConfigurationConstant, UIAbility, abilityAccessCtrl } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { BillRepository, Settings } from '@ohos/common';
import { FloatBallService } from '../utils/FloatBallService';
import { ScreenOcr } from '../utils/ScreenOcr';

const DOMAIN = 0x0000;

export default class LikemoneyAbility extends UIAbility {
  onCreate(): void {
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'Failed to set colorMode. Cause: %{public}s', JSON.stringify(err));
    }
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onCreate');
  }

  async onDestroy(): Promise<void> {
    await FloatBallService.stop();
    await ScreenOcr.release();
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onDestroy');
  }

  async onWindowStageCreate(windowStage: window.WindowStage): Promise<void> {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageCreate');
    // 先完成设置与数据库初始化，再加载页面，避免页面查询时数据库未就绪
    Settings.init(this.context);
    await BillRepository.init(this.context);

    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'testTag', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, 'testTag', 'Succeeded in loading the content.');
      // 系统栏配色与页面底色一致（消除上下黑边，内容保持默认安全区内）
      try {
        const mainWindow = windowStage.getMainWindowSync();
        const barProps: window.SystemBarProperties = {
          statusBarColor: '#E9EDF3',
          navigationBarColor: '#E9EDF3',
          statusBarContentColor: '#000000',
          navigationBarContentColor: '#000000'
        };
        mainWindow.setWindowSystemBarProperties(barProps);
      } catch (e) {
        hilog.error(DOMAIN, 'testTag', 'setWindowSystemBarProperties failed: %{public}s', JSON.stringify(e));
      }
      // 申请闪控球/截屏权限
      this.requestFloatPermissions();
      // 恢复闪控球
      if (Settings.floatBallEnabled) {
        FloatBallService.start(this.context);
      }
    });
  }

  /** 运行时申请闪控球与截屏权限 */
  private requestFloatPermissions(): void {
    try {
      const atManager = abilityAccessCtrl.createAtManager();
      atManager.requestPermissionsFromUser(this.context, [
        'ohos.permission.USE_FLOAT_BALL',
        'ohos.permission.CUSTOM_SCREEN_CAPTURE'
      ]).then(() => {
        if (Settings.floatBallEnabled && !FloatBallService.isShowing()) {
          FloatBallService.start(this.context);
        }
      }).catch((err: Object) => {
        hilog.error(DOMAIN, 'testTag', 'requestPermissions failed: %{public}s', JSON.stringify(err));
      });
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'requestPermissions error: %{public}s', JSON.stringify(err));
    }
  }

  onWindowStageDestroy(): void {
    FloatBallService.stop();
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    // 回到前台时确保闪控球状态正确
    if (Settings.floatBallEnabled && !FloatBallService.isShowing()) {
      FloatBallService.start(this.context);
    }
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onBackground');
  }
}

import { floatingBall } from '@kit.ArkUI';
import { common, Want } from '@kit.AbilityKit';
import { emitter } from '@kit.BasicServicesKit';
import { image } from '@kit.ImageKit';
import { Logger } from '@ohos/common';
import { AppEvents } from './AppEvents';

const logger = new Logger();

const BALL_COLOR = '#8FA8F0';
const BALL_ICON_SIZE = 40;

/**
 * 桌面闪控球服务（基于官方 floatingBall API，API 20+）。
 * 系统级悬浮球，可悬浮在桌面/其他应用之上，点击触发「扫描屏幕自动记账」。
 */
export class FloatBallService {
  private static controller: floatingBall.FloatingBallController | null = null;
  private static appContext: common.UIAbilityContext | null = null;
  /** 启动时加载的球图标（用于摘要展示后恢复默认） */
  private static defaultIcon: image.PixelMap | null = null;
  /** 摘要恢复默认的定时器 */
  private static revertTimer: number | null = null;

  static isShowing(): boolean {
    return FloatBallService.controller !== null;
  }

  /** 生成圆形图标（纯色圆） */
  private static generateBallIcon(): image.PixelMap {
    const size = BALL_ICON_SIZE;
    const buffer = new ArrayBuffer(size * size * 4);
    const pixels = new Uint8Array(buffer);
    const center = size / 2;
    const radius = size / 2 - 2;

    // 解析 BALL_COLOR
    const rr = parseInt(BALL_COLOR.slice(1, 3), 16);
    const gg = parseInt(BALL_COLOR.slice(3, 5), 16);
    const bb = parseInt(BALL_COLOR.slice(5, 7), 16);

    for (let y = 0; y < size; y++) {
      for (let x = 0; x < size; x++) {
        const idx = (y * size + x) * 4;
        const dx = x - center;
        const dy = y - center;
        if (Math.sqrt(dx * dx + dy * dy) <= radius) {
          pixels[idx] = rr;
          pixels[idx + 1] = gg;
          pixels[idx + 2] = bb;
          pixels[idx + 3] = 255;
        }
      }
    }

    const opts: image.InitializationOptions = {
      editable: false,
      pixelFormat: image.PixelMapFormat.RGBA_8888,
      size: { height: size, width: size },
    };
    return image.createPixelMapSync(buffer, opts);
  }

  /** 从应用资源加载闪控球图标（startIcon.png，缩到 128px 以满足 192KB 像素限制） */
  private static async loadBallIcon(context: common.UIAbilityContext): Promise<image.PixelMap | null> {
    try {
      const data = context.resourceManager.getMediaContentSync($r('app.media.startIcon').id);
      const buffer = data.buffer.slice(data.byteOffset, data.byteOffset + data.byteLength);
      const source = image.createImageSource(buffer);
      const pixelMap = await source.createPixelMap();
      const info = await pixelMap.getImageInfo();
      if (info.size.width > 128) {
        const ratio = 128 / info.size.width;
        await pixelMap.scale(ratio, ratio);
      }
      return pixelMap;
    } catch (err) {
      logger.error(`FloatBallService loadBallIcon failed: ${JSON.stringify(err)}`);
      return null;
    }
  }

  /** 启动闪控球（需 ohos.permission.USE_FLOAT_BALL） */
  static async start(context: common.UIAbilityContext): Promise<boolean> {
    if (FloatBallService.controller !== null) {
      return true;
    }
    if (!canIUse('SystemCapability.Window.SessionManager')) {
      logger.error('FloatBallService: SessionManager not supported');
      return false;
    }
    try {
      FloatBallService.appContext = context;
      const config: floatingBall.FloatingBallConfiguration = { context: context };
      const controller = await floatingBall.create(config);

      controller.on('click', () => {
        emitter.emit({ eventId: AppEvents.FLOAT_BALL_CLICK });
      });
      controller.on('stateChange', (state: floatingBall.FloatingBallState) => {
        if (state === floatingBall.FloatingBallState.STOPPED) {
          controller.off('click');
          controller.off('stateChange');
          FloatBallService.controller = null;
          logger.info('FloatBallService: ball stopped by system');
        }
      });

      // 优先使用应用图标，加载失败退回生成的纯色圆
      let icon = await FloatBallService.loadBallIcon(context);
      if (icon === null) {
        icon = FloatBallService.generateBallIcon();
      }
      FloatBallService.defaultIcon = icon;
      const params: floatingBall.FloatingBallParams = {
        template: floatingBall.FloatingBallTemplate.EMPHATIC,
        backgroundColor: BALL_COLOR,
        title: '记',
        icon: icon,
      };
      await controller.startFloatingBall(params);
      FloatBallService.controller = controller;
      logger.info('FloatBallService: ball started');
      return true;
    } catch (err) {
      logger.error(`FloatBallService start failed: ${JSON.stringify(err)}`);
      FloatBallService.controller = null;
      return false;
    }
  }

  /** 停止闪控球 */
  static async stop(): Promise<void> {
    const controller = FloatBallService.controller;
    if (controller === null) {
      return;
    }
    FloatBallService.controller = null;
    FloatBallService.defaultIcon = null;
    if (FloatBallService.revertTimer !== null) {
      clearTimeout(FloatBallService.revertTimer);
      FloatBallService.revertTimer = null;
    }
    try {
      await controller.stopFloatingBall();
    } catch (err) {
      logger.error(`FloatBallService stop failed: ${JSON.stringify(err)}`);
    }
  }

  /** 识别完成后在球上展示摘要（如「💸¥86.00」「餐饮」），5 秒后恢复默认显示 */
  static async updateSummary(title: string, content: string): Promise<void> {
    const controller = FloatBallService.controller;
    if (controller === null) {
      return;
    }
    try {
      const params: floatingBall.FloatingBallParams = {
        template: floatingBall.FloatingBallTemplate.EMPHATIC,
        title: title,
        content: content,
      };
      await controller.updateFloatingBall(params);
      // 5 秒后恢复默认（图标 + 「记」）
      if (FloatBallService.revertTimer !== null) {
        clearTimeout(FloatBallService.revertTimer);
      }
      FloatBallService.revertTimer = setTimeout(() => {
        FloatBallService.revertTimer = null;
        FloatBallService.revertToDefault();
      }, 5000);
    } catch (err) {
      logger.error(`FloatBallService update failed: ${JSON.stringify(err)}`);
    }
  }

  /** 恢复球的默认显示（启动时的图标 + 「记」） */
  private static async revertToDefault(): Promise<void> {
    const controller = FloatBallService.controller;
    if (controller === null) {
      return;
    }
    try {
      const params: floatingBall.FloatingBallParams = {
        template: floatingBall.FloatingBallTemplate.EMPHATIC,
        backgroundColor: BALL_COLOR,
        title: '记',
        content: ''
      };
      if (FloatBallService.defaultIcon !== null) {
        params.icon = FloatBallService.defaultIcon;
      }
      await controller.updateFloatingBall(params);
      logger.info('FloatBallService: reverted to default');
    } catch (err) {
      logger.error(`FloatBallService revert failed: ${JSON.stringify(err)}`);
    }
  }

  /** 恢复主窗口（从桌面点击球时把应用带回前台） */
  static async restoreMainWindow(): Promise<void> {
    const controller = FloatBallService.controller;
    const context = FloatBallService.appContext;
    if (controller === null || context === null) {
      return;
    }
    try {
      const want: Want = {
        bundleName: context.abilityInfo.bundleName,
        abilityName: 'LikemoneyAbility'
      };
      await controller.restoreMainWindow(want);
      logger.info('FloatBallService: restoreMainWindow ok');
    } catch (err) {
      logger.error(`FloatBallService restoreMainWindow failed: ${JSON.stringify(err)}`);
    }
  }
}

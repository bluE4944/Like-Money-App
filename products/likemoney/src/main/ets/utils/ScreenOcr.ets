import { image } from '@kit.ImageKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { screenshot } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { textRecognition } from '@kit.CoreVisionKit';
import { Logger } from '@ohos/common';

const logger = new Logger();

/**
 * 屏幕扫描与 OCR 识别封装。
 * 链路：截屏（需要系统权限，三方应用会失败）→ 自动降级为相册选择付款截图 → OCR 文字识别。
 */
export class ScreenOcr {
  /**
   * 尝试截取当前屏幕。三方应用通常无 CAPTURE_SCREEN 权限，失败返回 null。
   */
  static async captureScreen(): Promise<image.PixelMap | null> {
    try {
      return await screenshot.capture();
    } catch (err) {
      logger.error(`captureScreen failed, will fallback to photo picker: ${JSON.stringify(err)}`);
      return null;
    }
  }

  /** 从相册选择一张付款截图 */
  static async pickImage(context: common.UIAbilityContext): Promise<image.PixelMap | null> {
    try {
      const picker = new photoAccessHelper.PhotoViewPicker();
      const options = new photoAccessHelper.PhotoSelectOptions();
      options.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
      options.maxSelectNumber = 1;
      const result = await picker.select(options);
      if (result.photoUris.length === 0) {
        return null;
      }
      const source = image.createImageSource(result.photoUris[0]);
      return await source.createPixelMap();
    } catch (err) {
      logger.error(`pickImage failed: ${JSON.stringify(err)}`);
      return null;
    }
  }

  /** 对图片做 OCR，返回全文文本；识别不可用或失败返回空串 */
  static async recognize(pixelMap: image.PixelMap): Promise<string> {
    if (!canIUse('SystemCapability.AI.OCR.TextRecognition')) {
      logger.error('OCR capability not available on this device');
      return '';
    }
    try {
      await textRecognition.init();
      const visionInfo: textRecognition.VisionInfo = { pixelMap: pixelMap };
      const configuration: textRecognition.TextRecognitionConfiguration = {
        isDirectionDetectionSupported: true
      };
      const result = await textRecognition.recognizeText(visionInfo, configuration);
      return result.value;
    } catch (err) {
      logger.error(`recognize failed: ${JSON.stringify(err)}`);
      return '';
    }
  }

  /** 释放 OCR 资源（应用退出时调用） */
  static async release(): Promise<void> {
    try {
      await textRecognition.release();
    } catch (err) {
      logger.error(`ocr release failed: ${JSON.stringify(err)}`);
    }
  }

  /**
   * 完整的「扫描屏幕」流程：优先截屏，失败则拉起相册选图。
   * @returns 识别到的全文文本，未获得图片返回 null
   */
  static async scanAndRecognize(context: common.UIAbilityContext): Promise<string | null> {
    let pixelMap = await ScreenOcr.captureScreen();
    if (pixelMap === null) {
      pixelMap = await ScreenOcr.pickImage(context);
    }
    if (pixelMap === null) {
      return null;
    }
    return await ScreenOcr.recognize(pixelMap);
  }
}

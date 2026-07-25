import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { Logger } from './Logger';

const STORE_NAME = 'likemoney_settings';
const KEY_FLOAT_BALL = 'float_ball_enabled';
const KEY_REMIND = 'record_remind_enabled';
const KEY_LEDGER_NAME = 'ledger_name';
const KEY_AI_ENABLED = 'ai_enabled';
const KEY_AI_PROVIDER = 'ai_provider';
const KEY_AI_KEY = 'ai_api_key';
const KEY_AI_MODEL = 'ai_model';
const KEY_AI_BASE_URL = 'ai_base_url';

const logger = new Logger();

/**
 * 应用设置项（preferences 持久化）。
 */
export class Settings {
  private static prefs: preferences.Preferences | null = null;

  static init(context: common.Context): void {
    try {
      Settings.prefs = preferences.getPreferencesSync(context, { name: STORE_NAME });
    } catch (err) {
      logger.error(`Settings init failed: ${JSON.stringify(err)}`);
    }
  }

  static get floatBallEnabled(): boolean {
    if (Settings.prefs === null) {
      return false;
    }
    return Settings.prefs.getSync(KEY_FLOAT_BALL, false) as boolean;
  }

  static set floatBallEnabled(value: boolean) {
    Settings.put(KEY_FLOAT_BALL, value);
  }

  static get remindEnabled(): boolean {
    if (Settings.prefs === null) {
      return false;
    }
    return Settings.prefs.getSync(KEY_REMIND, false) as boolean;
  }

  static set remindEnabled(value: boolean) {
    Settings.put(KEY_REMIND, value);
  }

  static get ledgerName(): string {
    if (Settings.prefs === null) {
      return '默认账本';
    }
    return Settings.prefs.getSync(KEY_LEDGER_NAME, '默认账本') as string;
  }

  /** 是否启用大模型识别截图 */
  static get aiEnabled(): boolean {
    if (Settings.prefs === null) {
      return false;
    }
    return Settings.prefs.getSync(KEY_AI_ENABLED, false) as boolean;
  }

  static set aiEnabled(value: boolean) {
    Settings.put(KEY_AI_ENABLED, value);
  }

  /** 大模型服务商名称（见 AiService.AI_PROVIDERS） */
  static get aiProvider(): string {
    if (Settings.prefs === null) {
      return '智谱 GLM';
    }
    return Settings.prefs.getSync(KEY_AI_PROVIDER, '智谱 GLM') as string;
  }

  static set aiProvider(value: string) {
    Settings.put(KEY_AI_PROVIDER, value);
  }

  static get aiApiKey(): string {
    if (Settings.prefs === null) {
      return '';
    }
    return Settings.prefs.getSync(KEY_AI_KEY, '') as string;
  }

  static set aiApiKey(value: string) {
    Settings.put(KEY_AI_KEY, value);
  }

  /** 模型名，空串表示用服务商默认模型 */
  static get aiModel(): string {
    if (Settings.prefs === null) {
      return '';
    }
    return Settings.prefs.getSync(KEY_AI_MODEL, '') as string;
  }

  static set aiModel(value: string) {
    Settings.put(KEY_AI_MODEL, value);
  }

  /** 自定义接口地址（OpenAI 兼容 chat/completions） */
  static get aiBaseUrl(): string {
    if (Settings.prefs === null) {
      return '';
    }
    return Settings.prefs.getSync(KEY_AI_BASE_URL, '') as string;
  }

  static set aiBaseUrl(value: string) {
    Settings.put(KEY_AI_BASE_URL, value);
  }

  private static put(key: string, value: preferences.ValueType): void {
    if (Settings.prefs === null) {
      return;
    }
    Settings.prefs.putSync(key, value);
    Settings.prefs.flush();
  }
}

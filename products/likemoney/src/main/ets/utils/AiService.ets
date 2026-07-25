import { http } from '@kit.NetworkKit';
import { image } from '@kit.ImageKit';
import { util } from '@kit.ArkTS';
import { BillType, Logger, ParsedBill, Settings } from '@ohos/common';

const logger = new Logger();

export interface AiProviderDef {
  name: string;
  baseUrl: string;
  defaultModel: string;
}

/** 主流多模态大模型（OpenAI 兼容 chat/completions 格式） */
export const AI_PROVIDERS: AiProviderDef[] = [
  {
    name: '智谱 GLM',
    baseUrl: 'https://open.bigmodel.cn/api/paas/v4/chat/completions',
    defaultModel: 'glm-4v-flash'
  },
  {
    name: '通义千问',
    baseUrl: 'https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions',
    defaultModel: 'qwen-vl-max'
  },
  {
    name: 'Kimi',
    baseUrl: 'https://api.moonshot.cn/v1/chat/completions',
    defaultModel: 'moonshot-v1-8k-vision-preview'
  },
  {
    name: 'OpenAI',
    baseUrl: 'https://api.openai.com/v1/chat/completions',
    defaultModel: 'gpt-4o-mini'
  },
  {
    name: '自定义',
    baseUrl: '',
    defaultModel: ''
  }
];

const PROMPT = '识别这张支付/账单截图，只返回 JSON（不要任何其他文字）：' +
  '{"amount":金额数字(元),"merchant":"商户或对方名称","type":"expense或income",' +
  '"category":"支出从 餐饮/购物/日用/交通/蔬菜/水果/零食/运动/娱乐/通讯/服饰/美容/住房/医疗/教育/其他 中选，' +
  '收入从 工资/红包/转账/退款/理财/兼职/报销/其他 中选",' +
  '"note":"商品说明或用途，没有则空字符串"}。如果截图不含账单信息，返回 {"amount":0}';

interface AiImageUrl {
  url: string;
}

interface AiContentPart {
  type: string;
  text?: string;
  image_url?: AiImageUrl;
}

interface AiMessage {
  role: string;
  content: AiContentPart[];
}

interface AiRequestBody {
  model: string;
  messages: AiMessage[];
}

interface AiChatChoice {
  message: AiChatMessage;
}

interface AiChatMessage {
  content: string;
}

interface AiChatResponse {
  choices: AiChatChoice[];
}

interface AiBillJson {
  amount?: number;
  merchant?: string;
  type?: string;
  category?: string;
  note?: string;
}

/**
 * 大模型账单识别：把截图发给多模态大模型（OpenAI 兼容格式），
 * 返回结构化的账单草稿。未配置或失败时返回 null（调用方降级本地 OCR）。
 */
export class AiService {
  static isConfigured(): boolean {
    return Settings.aiEnabled && Settings.aiApiKey.length > 0;
  }

  static currentProvider(): AiProviderDef {
    const found = AI_PROVIDERS.find((p: AiProviderDef) => p.name === Settings.aiProvider);
    return found === undefined ? AI_PROVIDERS[0] : found;
  }

  /** 调用大模型识别账单截图 */
  static async recognizeBill(pixelMap: image.PixelMap): Promise<ParsedBill | null> {
    const provider = AiService.currentProvider();
    const baseUrl = provider.name === '自定义' ? Settings.aiBaseUrl : provider.baseUrl;
    const model = Settings.aiModel.length > 0 ? Settings.aiModel : provider.defaultModel;
    if (baseUrl.length === 0 || model.length === 0) {
      logger.error('AiService: baseUrl/model not configured');
      return null;
    }
    try {
      const base64 = await AiService.pixelMapToBase64(pixelMap);
      const body: AiRequestBody = {
        model: model,
        messages: [
          {
            role: 'user',
            content: [
              { type: 'text', text: PROMPT },
              { type: 'image_url', image_url: { url: `data:image/jpeg;base64,${base64}` } }
            ]
          }
        ]
      };
      const request = http.createHttp();
      try {
        const response = await request.request(baseUrl, {
          method: http.RequestMethod.POST,
          header: {
            'Content-Type': 'application/json',
            'Authorization': `Bearer ${Settings.aiApiKey}`
          },
          extraData: JSON.stringify(body),
          connectTimeout: 15000,
          readTimeout: 60000
        });
        if (response.responseCode !== 200) {
          logger.error(`AiService http ${response.responseCode}: ${JSON.stringify(response.result)}`);
          return null;
        }
        return AiService.parseResponse(response.result as string);
      } finally {
        request.destroy();
      }
    } catch (err) {
      logger.error(`AiService recognizeBill failed: ${JSON.stringify(err)}`);
      return null;
    }
  }

  private static parseResponse(raw: string): ParsedBill | null {
    try {
      const chat = JSON.parse(raw) as AiChatResponse;
      let content = chat.choices[0].message.content.trim();
      // 去掉可能的 markdown 代码围栏
      content = content.replace(/^```(?:json)?/i, '').replace(/```$/, '').trim();
      const json = JSON.parse(content) as AiBillJson;
      if (json.amount === undefined || json.amount <= 0) {
        return null;
      }
      const result: ParsedBill = {
        amount: json.amount,
        merchant: json.merchant === undefined ? '' : json.merchant,
        type: json.type === 'income' ? BillType.INCOME : BillType.EXPENSE,
        category: json.category === undefined ? '其他' : json.category
      };
      return result;
    } catch (err) {
      logger.error(`AiService parseResponse failed: ${JSON.stringify(err)}`);
      return null;
    }
  }

  private static async pixelMapToBase64(pixelMap: image.PixelMap): Promise<string> {
    const packer = image.createImagePacker();
    const data = await packer.packing(pixelMap, { format: 'image/jpeg', quality: 70 });
    const helper = new util.Base64Helper();
    return helper.encodeToStringSync(new Uint8Array(data));
  }
}

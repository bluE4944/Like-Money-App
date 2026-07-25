import { CategoryDef } from '../model/Bill';

/**
 * 记账分类常量，图标使用 Emoji，零资源依赖。
 */
export class BillConstants {
  static readonly EXPENSE_CATEGORIES: CategoryDef[] = [
    { name: '餐饮', icon: '🍚' },
    { name: '购物', icon: '🛍️' },
    { name: '日用', icon: '🧻' },
    { name: '交通', icon: '🚌' },
    { name: '蔬菜', icon: '🥬' },
    { name: '水果', icon: '🍎' },
    { name: '零食', icon: '🍰' },
    { name: '运动', icon: '🏀' },
    { name: '娱乐', icon: '🎮' },
    { name: '通讯', icon: '📞' },
    { name: '服饰', icon: '👕' },
    { name: '美容', icon: '💄' },
    { name: '住房', icon: '🏠' },
    { name: '医疗', icon: '💊' },
    { name: '教育', icon: '📚' },
    { name: '其他', icon: '📦' }
  ];

  static readonly INCOME_CATEGORIES: CategoryDef[] = [
    { name: '工资', icon: '💰' },
    { name: '红包', icon: '🧧' },
    { name: '转账', icon: '💸' },
    { name: '退款', icon: '↩️' },
    { name: '理财', icon: '📈' },
    { name: '兼职', icon: '💼' },
    { name: '报销', icon: '🧾' },
    { name: '其他', icon: '🎁' }
  ];

  static findCategoryIcon(name: string, income: boolean): string {
    const list = income ? BillConstants.INCOME_CATEGORIES : BillConstants.EXPENSE_CATEGORIES;
    const found = list.find((item: CategoryDef) => item.name === name);
    return found ? found.icon : (income ? '🎁' : '📦');
  }
}

/**
 * 全应用共享的导航栈（Navigation 根容器与页面跳转共用）。
 * router 已弃用，统一使用 Navigation + NavPathStack。
 */
export const appNavStack: NavPathStack = new NavPathStack();

/** 无参跳转时的空参数对象（ArkTS 不允许无类型对象字面量） */
interface EmptyParam {
}

/** 跳转到指定页面 */
export function navPush(name: string, param: Object = {} as EmptyParam): void {
  appNavStack.pushDestinationByName(name, param).catch(() => {});
}

/** 返回上一页 */
export function navBack(): void {
  appNavStack.pop();
}

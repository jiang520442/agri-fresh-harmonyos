export class Validator {
  static isBlank(value: string): boolean {
    return value.trim().length === 0;
  }

  static validateLogin(username: string, password: string): string {
    if (Validator.isBlank(username)) return '请输入用户名';
    if (Validator.isBlank(password)) return '请输入密码';
    if (username.trim().length < 3 || username.trim().length > 20) return '用户名需为 3-20 个字符';
    if (password.length < 6) return '密码不能少于 6 位';
    return '';
  }

  static validateRegister(username: string, password: string, phone: string): string {
    const loginError = Validator.validateLogin(username, password);
    if (loginError.length > 0) return loginError;
    if (phone.trim().length > 0 && !Validator.isPhone(phone.trim())) return '手机号格式不正确';
    return '';
  }

  static isPhone(phone: string): boolean {
    return /^1[3-9]\d{9}$/.test(phone.trim());
  }

  static validateOrder(receiver: string, phone: string, address: string): string {
    if (Validator.isBlank(receiver)) return '请输入收货人姓名';
    if (receiver.trim().length > 30) return '收货人姓名不能超过 30 字';
    if (!Validator.isPhone(phone)) return '请输入正确的 11 位手机号';
    if (Validator.isBlank(address)) return '请输入收货地址';
    if (address.trim().length > 120) return '收货地址不能超过 120 字';
    return '';
  }

  static validateComment(content: string, rating: number): string {
    if (Validator.isBlank(content)) return '评论内容不能为空';
    if (content.trim().length > 300) return '评论内容不能超过 300 字';
    if (rating < 1 || rating > 5) return '评分需在 1 至 5 之间';
    return '';
  }

  static positiveInt(text: string): number {
    const value = Number(text.trim());
    if (!Number.isInteger(value) || value <= 0) return 0;
    return value;
  }
}

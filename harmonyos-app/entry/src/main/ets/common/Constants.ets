export class Constants {
  // 模拟器默认走本机回环（需执行 hdc rport tcp:3000 tcp:3000）；真机请在登录页改为电脑局域网 IP
  static readonly DEFAULT_BASE_URL: string = 'http://127.0.0.1:3000';
  static readonly KEY_BASE_URL: string = 'agri_base_url';
  static readonly KEY_TOKEN: string = 'agri_token';
  static readonly KEY_USER_JSON: string = 'agri_user_json';
  static readonly KEY_REMEMBER: string = 'agri_remember';
  static readonly KEY_LAST_USER: string = 'agri_last_user';
  static readonly TAG: string = 'AgriFresh';
}

export class Breakpoint {
  static readonly SM: string = 'sm';
  static readonly MD: string = 'md';
  static readonly LG: string = 'lg';
}

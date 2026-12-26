import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { Constants } from './Constants';
import { UserInfo } from './Types';

export class AuthStore {
  private static store: preferences.Preferences | null = null;

  static async init(context: common.UIAbilityContext): Promise<void> {
    if (AuthStore.store !== null) return;
    AuthStore.store = await preferences.getPreferences(context, 'agri_fresh_prefs');
    const baseUrl = await AuthStore.getString(Constants.KEY_BASE_URL, Constants.DEFAULT_BASE_URL);
    const token = await AuthStore.getString(Constants.KEY_TOKEN, '');
    const userJson = await AuthStore.getString(Constants.KEY_USER_JSON, '');
    const lastUser = await AuthStore.getString(Constants.KEY_LAST_USER, '');
    AppStorage.setOrCreate(Constants.KEY_BASE_URL, baseUrl);
    AppStorage.setOrCreate(Constants.KEY_TOKEN, token);
    AppStorage.setOrCreate(Constants.KEY_USER_JSON, userJson);
    AppStorage.setOrCreate(Constants.KEY_LAST_USER, lastUser);
  }

  private static async getString(key: string, defaultValue: string): Promise<string> {
    if (AuthStore.store === null) return defaultValue;
    return await AuthStore.store.get(key, defaultValue) as string;
  }

  private static async putString(key: string, value: string): Promise<void> {
    if (AuthStore.store === null) return;
    await AuthStore.store.put(key, value);
    await AuthStore.store.flush();
    AppStorage.setOrCreate(key, value);
  }

  static getBaseUrl(): string {
    return AppStorage.get<string>(Constants.KEY_BASE_URL) ?? Constants.DEFAULT_BASE_URL;
  }

  static async setBaseUrl(url: string): Promise<void> {
    const trimmed = url.trim().replace(/\/+$/, '');
    await AuthStore.putString(Constants.KEY_BASE_URL, trimmed.length > 0 ? trimmed : Constants.DEFAULT_BASE_URL);
  }

  static getToken(): string {
    return AppStorage.get<string>(Constants.KEY_TOKEN) ?? '';
  }

  static getUser(): UserInfo | null {
    const json = AppStorage.get<string>(Constants.KEY_USER_JSON) ?? '';
    if (json.length === 0) return null;
    try {
      const obj = JSON.parse(json) as Record<string, Object>;
      const user: UserInfo = {
        id: Number(obj['id'] ?? 0),
        username: String(obj['username'] ?? ''),
        avatarUrl: String(obj['avatarUrl'] ?? ''),
        phone: String(obj['phone'] ?? ''),
        role: String(obj['role'] ?? 'user'),
        createdAt: String(obj['createdAt'] ?? '')
      };
      return user;
    } catch (e) {
      return null;
    }
  }

  static isLoggedIn(): boolean {
    return AuthStore.getToken().length > 0 && AuthStore.getUser() !== null;
  }

  static async saveSession(token: string, user: UserInfo): Promise<void> {
    await AuthStore.putString(Constants.KEY_TOKEN, token);
    await AuthStore.putString(Constants.KEY_USER_JSON, JSON.stringify(user));
    await AuthStore.putString(Constants.KEY_LAST_USER, user.username);
  }

  static async updateUser(user: UserInfo): Promise<void> {
    await AuthStore.putString(Constants.KEY_USER_JSON, JSON.stringify(user));
  }

  static async clearSession(): Promise<void> {
    await AuthStore.putString(Constants.KEY_TOKEN, '');
    await AuthStore.putString(Constants.KEY_USER_JSON, '');
  }

  static getLastUser(): string {
    return AppStorage.get<string>(Constants.KEY_LAST_USER) ?? '';
  }
}

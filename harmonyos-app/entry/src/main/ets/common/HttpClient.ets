import { http } from '@kit.NetworkKit';
import { util } from '@kit.ArkTS';
import { AuthStore } from './AuthStore';
import { Constants } from './Constants';

export interface ApiResult {
  code: number;
  message: string;
  data: Object;
}

export class HttpClient {
  static absolute(pathOrUrl: string): string {
    if (pathOrUrl.startsWith('http://') || pathOrUrl.startsWith('https://') || pathOrUrl.startsWith('file://')) {
      return pathOrUrl;
    }
    const base = AuthStore.getBaseUrl();
    if (pathOrUrl.startsWith('/')) return base + pathOrUrl;
    return base + '/' + pathOrUrl;
  }

  static async request(path: string, method: http.RequestMethod, body?: Object, useToken: boolean = true): Promise<ApiResult> {
    const header: Record<string, string> = {
      'Content-Type': 'application/json; charset=utf-8'
    };
    if (useToken) {
      const token = AuthStore.getToken();
      if (token.length > 0) header['Authorization'] = 'Bearer ' + token;
    }
    const request = http.createHttp();
    try {
      const options: http.HttpRequestOptions = {
        method: method,
        header: header,
        extraData: body === undefined ? undefined : JSON.stringify(body),
        connectTimeout: 10000,
        readTimeout: 15000
      };
      const response = await request.request(HttpClient.absolute(path), options);
      const text: string = typeof response.result === 'string' ? response.result : '';
      if (response.responseCode !== 200 || text.length === 0) {
        return { code: response.responseCode, message: '服务器响应异常(' + response.responseCode + ')', data: new Object() };
      }
      const parsed = JSON.parse(text) as Record<string, Object>;
      const dataValue = parsed['data'];
      return {
        code: Number(parsed['code'] ?? 0),
        message: String(parsed['message'] ?? ''),
        data: dataValue !== undefined && dataValue !== null ? dataValue : new Object()
      };
    } catch (err) {
      console.error(Constants.TAG, 'request error: ' + path + ' ' + JSON.stringify(err));
      return { code: -1, message: '无法连接服务器，请检查服务地址与网络', data: new Object() };
    } finally {
      request.destroy();
    }
  }

  static get(path: string, useToken: boolean = true): Promise<ApiResult> {
    return HttpClient.request(path, http.RequestMethod.GET, undefined, useToken);
  }

  static post(path: string, body: Object, useToken: boolean = true): Promise<ApiResult> {
    return HttpClient.request(path, http.RequestMethod.POST, body, useToken);
  }

  static put(path: string, body: Object, useToken: boolean = true): Promise<ApiResult> {
    return HttpClient.request(path, http.RequestMethod.PUT, body, useToken);
  }

  static del(path: string, useToken: boolean = true): Promise<ApiResult> {
    return HttpClient.request(path, http.RequestMethod.DELETE, undefined, useToken);
  }

  static async downloadBuffer(pathOrUrl: string): Promise<ArrayBuffer> {
    const request = http.createHttp();
    try {
      const options: http.HttpRequestOptions = {
        method: http.RequestMethod.GET,
        connectTimeout: 10000,
        readTimeout: 15000
      };
      const response = await request.request(HttpClient.absolute(pathOrUrl), options);
      if (response.responseCode !== 200) return new ArrayBuffer(0);
      if (response.result instanceof ArrayBuffer) return response.result;
      return new ArrayBuffer(0);
    } catch (err) {
      console.error(Constants.TAG, 'download error: ' + pathOrUrl + ' ' + JSON.stringify(err));
      return new ArrayBuffer(0);
    } finally {
      request.destroy();
    }
  }

  static async uploadImage(path: string, fileBytes: ArrayBuffer, filename: string): Promise<ApiResult> {
    const boundary = '----AgriFreshBoundary' + Date.now().toString();
    const encoder = new util.TextEncoder();
    const head = '--' + boundary + '\r\n' +
      'Content-Disposition: form-data; name="file"; filename="' + filename + '"\r\n' +
      'Content-Type: image/png\r\n\r\n';
    const tail = '\r\n--' + boundary + '--\r\n';
    const headBytes = encoder.encode(head);
    const tailBytes = encoder.encode(tail);
    const body = new Uint8Array(headBytes.length + fileBytes.byteLength + tailBytes.length);
    body.set(headBytes, 0);
    body.set(new Uint8Array(fileBytes), headBytes.length);
    body.set(tailBytes, headBytes.length + fileBytes.byteLength);

    const header: Record<string, string> = {
      'Content-Type': 'multipart/form-data; boundary=' + boundary
    };
    const token = AuthStore.getToken();
    if (token.length > 0) header['Authorization'] = 'Bearer ' + token;
    const request = http.createHttp();
    try {
      const options: http.HttpRequestOptions = {
        method: http.RequestMethod.POST,
        header: header,
        extraData: body.buffer,
        connectTimeout: 10000,
        readTimeout: 20000
      };
      const response = await request.request(HttpClient.absolute(path), options);
      const text: string = typeof response.result === 'string' ? response.result : '';
      if (response.responseCode !== 200 || text.length === 0) {
        return { code: response.responseCode, message: '上传失败(' + response.responseCode + ')', data: new Object() };
      }
      const parsed = JSON.parse(text) as Record<string, Object>;
      const dataValue = parsed['data'];
      return {
        code: Number(parsed['code'] ?? 0),
        message: String(parsed['message'] ?? ''),
        data: dataValue !== undefined && dataValue !== null ? dataValue : new Object()
      };
    } catch (err) {
      console.error(Constants.TAG, 'upload error: ' + JSON.stringify(err));
      return { code: -1, message: '图片上传失败，请检查网络', data: new Object() };
    } finally {
      request.destroy();
    }
  }
}

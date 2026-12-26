import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { fileIo } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';
import { HttpClient } from './HttpClient';
import { Converters } from './Converters';
import { ToastUtil } from './Types';

export interface PickedImage {
  uri: string;
  fileName: string;
  bytes: ArrayBuffer;
}

export class MediaUtil {
  static async pickImage(): Promise<PickedImage | null> {
    try {
      const options = new photoAccessHelper.PhotoSelectOptions();
      options.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
      options.maxSelectNumber = 1;
      const picker = new photoAccessHelper.PhotoViewPicker();
      const result = await picker.select(options);
      if (result.photoUris.length === 0) return null;
      const uri = result.photoUris[0];
      const bytes = MediaUtil.readBytes(uri);
      if (bytes.byteLength === 0) {
        ToastUtil.show('读取所选图片失败');
        return null;
      }
      const idx = uri.lastIndexOf('/');
      const rawName = idx >= 0 ? uri.slice(idx + 1) : 'image.png';
      const fileName = rawName.length > 0 ? rawName : 'image.png';
      return { uri: uri, fileName: fileName, bytes: bytes };
    } catch (err) {
      console.error('pickImage error: ' + JSON.stringify(err));
      return null;
    }
  }

  static readBytes(uri: string): ArrayBuffer {
    try {
      const file = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      try {
        const chunks: Uint8Array[] = [];
        const temp = new ArrayBuffer(65536);
        let total = 0;
        while (true) {
          const readSize = fileIo.readSync(file.fd, temp);
          if (readSize <= 0) break;
          chunks.push(new Uint8Array(temp.slice(0, readSize)));
          total += readSize;
        }
        const result = new Uint8Array(total);
        let offset = 0;
        for (const chunk of chunks) {
          result.set(chunk, offset);
          offset += chunk.length;
        }
        return result.buffer;
      } finally {
        fileIo.closeSync(file.fd);
      }
    } catch (err) {
      console.error('readBytes error: ' + JSON.stringify(err));
      return new ArrayBuffer(0);
    }
  }

  static async uploadPickedImage(image: PickedImage): Promise<string> {
    const res = await HttpClient.uploadImage('/api/upload', image.bytes, image.fileName);
    if (res.code !== 200) {
      ToastUtil.show(res.message.length > 0 ? res.message : '上传失败');
      return '';
    }
    const data = Converters.asRecord(res.data);
    return Converters.str(data, 'url');
  }

  static async downloadToSandbox(url: string, fileName: string, context: common.UIAbilityContext): Promise<string> {
    const bytes = await HttpClient.downloadBuffer(url);
    if (bytes.byteLength === 0) {
      ToastUtil.show('图片下载失败');
      return '';
    }
    try {
      const dir = context.filesDir + '/images';
      fileIo.mkdirSync(dir);
    } catch (err) {
      // 目录已存在时忽略
    }
    const safeName = fileName.replace(/[^A-Za-z0-9._-]/g, '_');
    const localPath = context.filesDir + '/images/' + safeName;
    const file = fileIo.openSync(localPath, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
    try {
      fileIo.writeSync(file.fd, bytes);
    } finally {
      fileIo.closeSync(file.fd);
    }
    return 'file://' + localPath;
  }
}

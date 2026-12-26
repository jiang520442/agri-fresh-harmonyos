import { promptAction } from '@kit.ArkUI';
import { HttpClient, ApiResult } from '../common/HttpClient';
import { AuthStore } from '../common/AuthStore';
import { Converters } from '../common/Converters';
import { MediaUtil, PickedImage } from '../common/MediaUtil';
import {
  UserInfo, BannerInfo, CategoryInfo, Product, CartItem, OrderInfo,
  CommentInfo, ChatResult, AdminOverview
} from '../common/Types';

export interface LoginResult {
  ok: boolean;
  message: string;
  token: string;
  user: UserInfo | null;
}

export class LoginBody {
  username: string = '';
  password: string = '';
}

export class RegisterBody {
  username: string = '';
  password: string = '';
  phone: string = '';
}

export class CartAddBody {
  productId: number = 0;
  quantity: number = 1;
}

export class CartUpdateBody {
  quantity: number = 1;
  selected: boolean = true;
}

export class CommentBody {
  productId: number = 0;
  content: string = '';
  rating: number = 5;
  imageUrl: string = '';
}

export class VoteBody {
  productId: number = 0;
  voteType: string = 'like';
}

export class AvatarBody {
  avatarUrl: string = '';
}

export class ChatBody {
  message: string = '';
  mode: string = 'llm';
}

export class OrderSubmitPayload {
  receiver: string = '';
  phone: string = '';
  address: string = '';
  remark: string = '';
  itemIds: number[] = [];
}

export class ProductPayload {
  categoryId: number = 1;
  name: string = '';
  price: number = 0;
  unit: string = '斤';
  stock: number = 0;
  origin: string = '';
  farmer: string = '';
  harvestDate: string = '';
  imageUrl: string = '/uploads/product-01.svg';
  description: string = '';
}

export class OrderStatusBody {
  status: string = '';
}

export class Repository {
  static async login(username: string, password: string): Promise<LoginResult> {
    const body = new LoginBody();
    body.username = username;
    body.password = password;
    const res = await HttpClient.post('/api/auth/login', body, false);
    if (res.code !== 200) return { ok: false, message: res.message, token: '', user: null };
    const data = Converters.asRecord(res.data);
    const user = Converters.toUser(data['user']);
    return { ok: true, message: res.message, token: Converters.str(data, 'token'), user: user };
  }

  static async register(username: string, password: string, phone: string): Promise<LoginResult> {
    const body = new RegisterBody();
    body.username = username;
    body.password = password;
    body.phone = phone;
    const res = await HttpClient.post('/api/auth/register', body, false);
    if (res.code !== 200) return { ok: false, message: res.message, token: '', user: null };
    const data = Converters.asRecord(res.data);
    return {
      ok: true, message: res.message, token: Converters.str(data, 'token'),
      user: Converters.toUser(data['user'])
    };
  }

  static async fetchBanners(): Promise<BannerInfo[]> {
    const res = await HttpClient.get('/api/banners', false);
    return res.code === 200 ? Converters.toBanners(res.data) : [];
  }

  static async fetchCategories(): Promise<CategoryInfo[]> {
    const res = await HttpClient.get('/api/categories', false);
    return res.code === 200 ? Converters.toCategories(res.data) : [];
  }

  static async fetchProducts(categoryId: number, keyword: string, sort: string): Promise<Product[]> {
    let path = '/api/products?';
    if (categoryId > 0) path += 'categoryId=' + categoryId.toString() + '&';
    if (keyword.trim().length > 0) path += 'keyword=' + encodeURIComponent(keyword.trim()) + '&';
    if (sort.length > 0) path += 'sort=' + sort;
    const res = await HttpClient.get(path, false);
    return res.code === 200 ? Converters.toProducts(res.data) : [];
  }

  static async fetchProduct(id: number): Promise<Product | null> {
    const res = await HttpClient.get('/api/products/' + id.toString(), false);
    return res.code === 200 ? Converters.toProduct(res.data) : null;
  }

  static async fetchCart(): Promise<CartItem[]> {
    const res = await HttpClient.get('/api/cart');
    return res.code === 200 ? Converters.toCartItems(res.data) : [];
  }

  static async addToCart(productId: number, quantity: number): Promise<ApiResult> {
    const body = new CartAddBody();
    body.productId = productId;
    body.quantity = quantity;
    return await HttpClient.post('/api/cart', body);
  }

  static async updateCartItem(id: number, quantity: number, selected: boolean): Promise<ApiResult> {
    const body = new CartUpdateBody();
    body.quantity = quantity;
    body.selected = selected;
    return await HttpClient.put('/api/cart/' + id.toString(), body);
  }

  static async removeCartItem(id: number): Promise<ApiResult> {
    return await HttpClient.del('/api/cart/' + id.toString());
  }

  static async submitOrder(payload: OrderSubmitPayload): Promise<ApiResult> {
    return await HttpClient.post('/api/orders', payload);
  }

  static async fetchOrders(all: boolean): Promise<OrderInfo[]> {
    const path = all ? '/api/orders?all=1' : '/api/orders';
    const res = await HttpClient.get(path);
    return res.code === 200 ? Converters.toOrders(res.data) : [];
  }

  static async updateOrderStatus(id: number, status: string): Promise<ApiResult> {
    const body = new OrderStatusBody();
    body.status = status;
    return await HttpClient.put('/api/orders/' + id.toString() + '/status', body);
  }

  static async fetchComments(productId: number): Promise<CommentInfo[]> {
    const res = await HttpClient.get('/api/comments?productId=' + productId.toString(), false);
    return res.code === 200 ? Converters.toComments(res.data) : [];
  }

  static async postComment(productId: number, content: string, rating: number, imageUrl: string): Promise<ApiResult> {
    const body = new CommentBody();
    body.productId = productId;
    body.content = content;
    body.rating = rating;
    body.imageUrl = imageUrl;
    return await HttpClient.post('/api/comments', body);
  }

  static async deleteComment(id: number): Promise<ApiResult> {
    return await HttpClient.del('/api/comments/' + id.toString());
  }

  static async toggleVote(productId: number): Promise<ApiResult> {
    const body = new VoteBody();
    body.productId = productId;
    return await HttpClient.post('/api/votes', body);
  }

  static async uploadImage(image: PickedImage): Promise<string> {
    return await MediaUtil.uploadPickedImage(image);
  }

  static async uploadAvatar(): Promise<string> {
    const image = await MediaUtil.pickImage();
    if (image === null) return '';
    const url = await MediaUtil.uploadPickedImage(image);
    if (url.length === 0) return '';
    const body = new AvatarBody();
    body.avatarUrl = url;
    const res = await HttpClient.put('/api/auth/avatar', body);
    if (res.code !== 200) {
      promptAction.showToast({ message: res.message, duration: 2000 });
      return '';
    }
    const user = AuthStore.getUser();
    if (user !== null) {
      const updated: UserInfo = {
        id: user.id, username: user.username, avatarUrl: url,
        phone: user.phone, role: user.role, createdAt: user.createdAt
      };
      await AuthStore.updateUser(updated);
    }
    return url;
  }

  static async chat(message: string, mode: string): Promise<ChatResult> {
    const body = new ChatBody();
    body.message = message;
    body.mode = mode;
    const res = await HttpClient.post('/api/agent/chat', body);
    if (res.code !== 200) {
      const result = new ChatResult();
      result.answer = '对话失败：' + res.message;
      result.mode = mode;
      return result;
    }
    return Converters.toChatResult(res.data);
  }

  static async fetchAdminOverview(): Promise<AdminOverview | null> {
    const res = await HttpClient.get('/api/admin/stats');
    return res.code === 200 ? Converters.toAdminOverview(res.data) : null;
  }

  static async createProduct(payload: ProductPayload): Promise<ApiResult> {
    return await HttpClient.post('/api/products', payload);
  }

  static async updateProduct(id: number, payload: ProductPayload): Promise<ApiResult> {
    return await HttpClient.put('/api/products/' + id.toString(), payload);
  }

  static async deleteProduct(id: number): Promise<ApiResult> {
    return await HttpClient.del('/api/products/' + id.toString());
  }
}

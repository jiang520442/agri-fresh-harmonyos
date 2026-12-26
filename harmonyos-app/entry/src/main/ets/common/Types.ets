import { promptAction } from '@kit.ArkUI';

export interface UserInfo {
  id: number;
  username: string;
  avatarUrl: string;
  phone: string;
  role: string;
  createdAt: string;
}

export interface BannerInfo {
  id: number;
  title: string;
  subtitle: string;
  imageUrl: string;
  linkProductId: number;
  sortOrder: number;
}

export interface CategoryInfo {
  id: number;
  name: string;
  icon: string;
  sortOrder: number;
}

export class Product {
  id: number = 0;
  categoryId: number = 0;
  categoryName: string = '';
  name: string = '';
  price: number = 0;
  unit: string = '斤';
  stock: number = 0;
  origin: string = '';
  farmer: string = '';
  harvestDate: string = '';
  imageUrl: string = '';
  description: string = '';
  sales: number = 0;
  status: number = 1;
  voteCount: number = 0;
  commentCount: number = 0;
}

export class CartItem {
  id: number = 0;
  productId: number = 0;
  name: string = '';
  price: number = 0;
  unit: string = '斤';
  stock: number = 0;
  quantity: number = 1;
  selected: boolean = true;
  imageUrl: string = '';
  origin: string = '';
  subtotal: number = 0;
}

export class OrderItem {
  id: number = 0;
  productId: number = 0;
  productName: string = '';
  price: number = 0;
  quantity: number = 0;
  subtotal: number = 0;
}

export class OrderInfo {
  id: number = 0;
  orderNo: string = '';
  userId: number = 0;
  username: string = '';
  totalAmount: number = 0;
  receiver: string = '';
  phone: string = '';
  address: string = '';
  remark: string = '';
  status: string = '';
  createdAt: string = '';
  items: OrderItem[] = [];
}

export class CommentInfo {
  id: number = 0;
  userId: number = 0;
  username: string = '';
  avatarUrl: string = '';
  productId: number = 0;
  content: string = '';
  rating: number = 5;
  imageUrl: string = '';
  createdAt: string = '';
}

export class ToolCallInfo {
  name: string = '';
  summary: string = '';
}

export class ChatResult {
  answer: string = '';
  mode: string = 'llm';
  toolCalls: ToolCallInfo[] = [];
  sources: string[] = [];
}

export class AdminStats {
  products: number = 0;
  orders: number = 0;
  amount: string = '0.00';
  users: number = 0;
  comments: number = 0;
  votes: number = 0;
}

export class CategoryStat {
  id: number = 0;
  name: string = '';
  productCount: number = 0;
}

export class AdminOverview {
  stats: AdminStats = new AdminStats();
  orders: OrderInfo[] = [];
  categories: CategoryStat[] = [];
}

export class ToastUtil {
  static show(message: string): void {
    promptAction.showToast({ message: message, duration: 2200 });
  }
}

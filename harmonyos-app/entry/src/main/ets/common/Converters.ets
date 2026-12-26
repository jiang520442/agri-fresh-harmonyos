import {
  UserInfo, BannerInfo, CategoryInfo, Product, CartItem, OrderInfo, OrderItem,
  CommentInfo, ChatResult, ToolCallInfo, AdminOverview, AdminStats, CategoryStat
} from './Types';

export class Converters {
  static asRecord(value: Object): Record<string, Object> {
    if (value !== null && value !== undefined && !Array.isArray(value)) {
      return value as Record<string, Object>;
    }
    return {} as Record<string, Object>;
  }

  static asArray(value: Object): Object[] {
    if (Array.isArray(value)) return value as Object[];
    return [];
  }

  static str(obj: Record<string, Object>, key: string): string {
    const value = obj[key];
    if (value === undefined || value === null) return '';
    return String(value);
  }

  static num(obj: Record<string, Object>, key: string): number {
    const value = obj[key];
    if (value === undefined || value === null) return 0;
    return Number(value);
  }

  static bool(obj: Record<string, Object>, key: string): boolean {
    return obj[key] === true || obj[key] === 1;
  }

  static toUser(value: Object): UserInfo {
    const o = Converters.asRecord(value);
    return {
      id: Converters.num(o, 'id'),
      username: Converters.str(o, 'username'),
      avatarUrl: Converters.str(o, 'avatarUrl'),
      phone: Converters.str(o, 'phone'),
      role: Converters.str(o, 'role'),
      createdAt: Converters.str(o, 'createdAt')
    };
  }

  static toBanners(value: Object): BannerInfo[] {
    const list: BannerInfo[] = [];
    for (const item of Converters.asArray(value)) {
      const o = Converters.asRecord(item);
      list.push({
        id: Converters.num(o, 'id'),
        title: Converters.str(o, 'title'),
        subtitle: Converters.str(o, 'subtitle'),
        imageUrl: Converters.str(o, 'imageUrl'),
        linkProductId: Converters.num(o, 'linkProductId'),
        sortOrder: Converters.num(o, 'sortOrder')
      });
    }
    return list;
  }

  static toCategories(value: Object): CategoryInfo[] {
    const list: CategoryInfo[] = [];
    for (const item of Converters.asArray(value)) {
      const o = Converters.asRecord(item);
      list.push({
        id: Converters.num(o, 'id'),
        name: Converters.str(o, 'name'),
        icon: Converters.str(o, 'icon'),
        sortOrder: Converters.num(o, 'sortOrder')
      });
    }
    return list;
  }

  static toProducts(value: Object): Product[] {
    const list: Product[] = [];
    for (const item of Converters.asArray(value)) {
      const o = Converters.asRecord(item);
      const p = new Product();
      p.id = Converters.num(o, 'id');
      p.categoryId = Converters.num(o, 'categoryId');
      p.categoryName = Converters.str(o, 'categoryName');
      p.name = Converters.str(o, 'name');
      p.price = Converters.num(o, 'price');
      p.unit = Converters.str(o, 'unit');
      p.stock = Converters.num(o, 'stock');
      p.origin = Converters.str(o, 'origin');
      p.farmer = Converters.str(o, 'farmer');
      p.harvestDate = Converters.str(o, 'harvestDate');
      p.imageUrl = Converters.str(o, 'imageUrl');
      p.description = Converters.str(o, 'description');
      p.sales = Converters.num(o, 'sales');
      p.status = Converters.num(o, 'status');
      p.voteCount = Converters.num(o, 'voteCount');
      p.commentCount = Converters.num(o, 'commentCount');
      list.push(p);
    }
    return list;
  }

  static toProduct(value: Object): Product {
    const list = Converters.toProducts([value]);
    return list.length > 0 ? list[0] : new Product();
  }

  static toCartItems(value: Object): CartItem[] {
    const list: CartItem[] = [];
    for (const item of Converters.asArray(value)) {
      const o = Converters.asRecord(item);
      const c = new CartItem();
      c.id = Converters.num(o, 'id');
      c.productId = Converters.num(o, 'productId');
      c.name = Converters.str(o, 'name');
      c.price = Converters.num(o, 'price');
      c.unit = Converters.str(o, 'unit');
      c.stock = Converters.num(o, 'stock');
      c.quantity = Converters.num(o, 'quantity');
      c.selected = Converters.bool(o, 'selected');
      c.imageUrl = Converters.str(o, 'imageUrl');
      c.origin = Converters.str(o, 'origin');
      c.subtotal = Converters.num(o, 'subtotal');
      list.push(c);
    }
    return list;
  }

  static toOrders(value: Object): OrderInfo[] {
    const list: OrderInfo[] = [];
    for (const item of Converters.asArray(value)) {
      const o = Converters.asRecord(item);
      const order = new OrderInfo();
      order.id = Converters.num(o, 'id');
      order.orderNo = Converters.str(o, 'orderNo');
      order.userId = Converters.num(o, 'userId');
      order.username = Converters.str(o, 'username');
      order.totalAmount = Converters.num(o, 'totalAmount');
      order.receiver = Converters.str(o, 'receiver');
      order.phone = Converters.str(o, 'phone');
      order.address = Converters.str(o, 'address');
      order.remark = Converters.str(o, 'remark');
      order.status = Converters.str(o, 'status');
      order.createdAt = Converters.str(o, 'createdAt');
      const items: OrderItem[] = [];
      for (const raw of Converters.asArray(o['items'])) {
        const io = Converters.asRecord(raw);
        const it = new OrderItem();
        it.id = Converters.num(io, 'id');
        it.productId = Converters.num(io, 'productId');
        it.productName = Converters.str(io, 'productName');
        it.price = Converters.num(io, 'price');
        it.quantity = Converters.num(io, 'quantity');
        it.subtotal = Converters.num(io, 'subtotal');
        items.push(it);
      }
      order.items = items;
      list.push(order);
    }
    return list;
  }

  static toComments(value: Object): CommentInfo[] {
    const list: CommentInfo[] = [];
    for (const item of Converters.asArray(value)) {
      const o = Converters.asRecord(item);
      const c = new CommentInfo();
      c.id = Converters.num(o, 'id');
      c.userId = Converters.num(o, 'userId');
      c.username = Converters.str(o, 'username');
      c.avatarUrl = Converters.str(o, 'avatarUrl');
      c.productId = Converters.num(o, 'productId');
      c.content = Converters.str(o, 'content');
      c.rating = Converters.num(o, 'rating');
      c.imageUrl = Converters.str(o, 'imageUrl');
      c.createdAt = Converters.str(o, 'createdAt');
      list.push(c);
    }
    return list;
  }

  static toChatResult(value: Object): ChatResult {
    const o = Converters.asRecord(value);
    const result = new ChatResult();
    result.answer = Converters.str(o, 'answer');
    result.mode = Converters.str(o, 'mode');
    const calls: ToolCallInfo[] = [];
    for (const raw of Converters.asArray(o['toolCalls'])) {
      const co = Converters.asRecord(raw);
      const call = new ToolCallInfo();
      call.name = Converters.str(co, 'name');
      call.summary = Converters.str(co, 'summary');
      calls.push(call);
    }
    result.toolCalls = calls;
    result.sources = Converters.asArray(o['sources']).map((s: Object): string => String(s));
    return result;
  }

  static toAdminOverview(value: Object): AdminOverview {
    const o = Converters.asRecord(value);
    const overview = new AdminOverview();
    const s = Converters.asRecord(o['stats']);
    const stats = new AdminStats();
    stats.products = Converters.num(s, 'products');
    stats.orders = Converters.num(s, 'orders');
    stats.amount = Converters.str(s, 'amount');
    stats.users = Converters.num(s, 'users');
    stats.comments = Converters.num(s, 'comments');
    stats.votes = Converters.num(s, 'votes');
    overview.stats = stats;
    overview.orders = Converters.toOrders(o['orders']);
    const cats: CategoryStat[] = [];
    for (const raw of Converters.asArray(o['categories'])) {
      const co = Converters.asRecord(raw);
      const cs = new CategoryStat();
      cs.id = Converters.num(co, 'id');
      cs.name = Converters.str(co, 'name');
      cs.productCount = Converters.num(co, 'productCount');
      cats.push(cs);
    }
    overview.categories = cats;
    return overview;
  }
}

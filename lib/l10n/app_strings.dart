import 'package:flutter/material.dart';

enum AppLanguage { zh, en, ja }

extension AppLanguageX on AppLanguage {
  Locale get locale => switch (this) {
    AppLanguage.zh => const Locale('zh'),
    AppLanguage.en => const Locale('en'),
    AppLanguage.ja => const Locale('ja'),
  };

  String get label => switch (this) {
    AppLanguage.zh => '中文',
    AppLanguage.en => 'English',
    AppLanguage.ja => '日本語',
  };

  String get languageCode => switch (this) {
    AppLanguage.zh => 'zh',
    AppLanguage.en => 'en',
    AppLanguage.ja => 'ja',
  };

  static AppLanguage fromLocale(Locale? locale) {
    final code = locale?.languageCode ?? 'zh';
    return switch (code) {
      'en' => AppLanguage.en,
      'ja' => AppLanguage.ja,
      _ => AppLanguage.zh,
    };
  }
}

class AppStrings {
  const AppStrings(this.language);

  final AppLanguage language;

  // ── Auth & tabs ──
  String get login => _t('登录', 'Login', 'ログイン');
  String get signInWithLogto =>
      _t('使用 Logto 登录', 'Sign in with Logto', 'Logto でログイン');
  String get signInWithLogtoHint => _t(
    '将通过 Logto 安全登录，与官网账号互通',
    'Sign in securely with Logto — same account as the web store',
    'Logto で安全にログイン。公式サイトと同じアカウントです',
  );
  String get loginWebViewFailed => _t(
    '登录页面加载失败',
    'Failed to load sign-in page',
    'ログインページの読み込みに失敗しました',
  );
  String get signOut => _t('退出登录', 'Sign out', 'ログアウト');
  String get signOutHint =>
      _t('退出当前账号', 'Sign out of your account', '現在のアカウントからログアウト');
  String get signedOut => _t('已退出登录', 'Signed out', 'ログアウトしました');
  String get email => _t('邮箱', 'Email', 'メール');
  String get password => _t('密码', 'Password', 'パスワード');
  String get emailRequired => _t('请输入邮箱', 'Enter your email', 'メールを入力してください');
  String get passwordRequired =>
      _t('请输入密码', 'Enter your password', 'パスワードを入力してください');
  String loggedInAs(String value) =>
      _t('已登录: $value', 'Signed in: $value', 'ログイン済み: $value');
  String get sessionExpired => _t(
    '登录已失效，请重新登录后再试',
    'Your session expired. Please sign in again.',
    'ログインの有効期限が切れました。再度ログインしてください。',
  );
  String get goLogin => _t('去登录', 'Sign in', 'ログインへ');
  String get cancel => _t('取消', 'Cancel', 'キャンセル');
  String get delete => _t('删除', 'Delete', '削除');
  String get save => _t('保存', 'Save', '保存');
  String get edit => _t('编辑', 'Edit', '編集');
  String get retry => _t('重试', 'Retry', '再試行');

  String get tabProducts => _t('商品', 'Products', '商品');
  String get tabOrders => _t('订单', 'Orders', '注文');
  String get tabSupport => _t('客服', 'Support', 'サポート');
  String get tabProfile => _t('我的', 'Profile', 'マイページ');
  String get titleProducts => _t('电子烟', 'Vape', '電子タバコ');

  String get guestUser => _t('未登录用户', 'Guest', '未ログイン');
  String get loginHint => _t(
    '登录后同步订单、地址和会员信息',
    'Sign in to sync orders, addresses and membership',
    'ログイン後、注文・住所・会員情報を同期します',
  );
  String get syncing => _t('正在同步', 'Syncing', '同期中');
  String get syncingHint =>
      _t('正在读取账号信息...', 'Loading account...', 'アカウント情報を読み込み中...');
  String get accountError => _t('账号状态异常', 'Account error', 'アカウント状態エラー');
  String get refreshOrRelogin =>
      _t('下拉刷新或重新登录', 'Pull to refresh or sign in again', '下に引いて更新、または再ログイン');

  String get selectLanguage => _t('语言', 'Language', '言語');
  String get languageSettings => _t('语言设置', 'Language', '言語設定');
  String get languageSettingsHint =>
      _t('切换应用显示语言', 'Change app language', 'アプリの表示言語を変更');
  String get marketSettings => _t('地区/市场', 'Market', 'マーケット');
  String get marketSettingsHint =>
      _t('切换地区、价格和购物车', 'Change region, prices and cart', '地域・価格・カートを切り替え');
  String get selectMarket => _t('选择地区/市场', 'Select market', 'マーケットを選択');
  String get marketChanged => _t('市场已切换', 'Market changed', 'マーケットを切り替えました');
  String get shippingAddress => _t('收货地址', 'Shipping address', '配送先住所');
  String get shippingAddressHint =>
      _t('管理常用配送地址', 'Manage delivery addresses', 'よく使う配送先を管理');
  String get aboutUs => _t('关于我们', 'About us', '私たちについて');
  String get aboutUsHint =>
      _t('品牌、门店与售后政策', 'Brand, stores and support policy', 'ブランド・店舗・アフターサービス');

  String get reviewRequiresPurchase =>
      _t('请购买商品后再评价', 'Please purchase before reviewing', '購入後にレビューしてください');
  String get consultOrder => _t('咨询此订单', 'Ask about order', '注文について問い合わせ');
  String get orderNumberCopied =>
      _t('订单号已复制', 'Order number copied', '注文番号をコピーしました');

  // ── Products ──
  String get searchProductsHint =>
      _t('搜主机 / 烟弹 / 配件…', 'Search devices, pods, accessories…', 'デバイス / ポッド / 配件を検索…');
  String get loadingProducts => _t('加载商品…', 'Loading products…', '商品を読み込み中…');
  String get noProducts => _t('暂无商品', 'No products', '商品がありません');
  String get productDetail => _t('商品详情', 'Product details', '商品詳細');
  String get productNotFound => _t('商品不存在', 'Product not found', '商品が見つかりません');
  String get loadingDetail => _t('加载详情…', 'Loading details…', '詳細を読み込み中…');
  String get addToCart => _t('加入购物车', 'Add to cart', 'カートに追加');
  String get addedToCart => _t('已加入购物车', 'Added to cart', 'カートに追加しました');
  String get viewCart => _t('查看', 'View', '表示');
  String get addToCartFailed => _t('加入失败', 'Failed to add', '追加に失敗しました');
  String get noPurchasableVariant =>
      _t('该商品暂不可购买', 'Not available for purchase', '現在購入できません');
  String get selectVariant => _t('选择规格', 'Select variant', 'バリエーションを選択');

  // ── Cart & checkout ──
  String get cartTitle => _t('雾化购物车', 'Cart', 'カート');
  String get loadingCart => _t('加载购物车…', 'Loading cart…', 'カートを読み込み中…');
  String get cartEmpty => _t('购物车是空的', 'Your cart is empty', 'カートは空です');
  String get checkout => _t('去结算', 'Checkout', 'レジへ進む');
  String get removeFailed => _t('删除失败', 'Remove failed', '削除に失敗しました');

  String get remove => _t('移除', 'Remove', '削除');
  String get total => _t('合计', 'Total', '合計');
  String get subtotal => _t('小计', 'Subtotal', '小計');
  String get shippingFee => _t('运费', 'Shipping', '送料');
  String addedToCartDetail(String product, String variant) => _t(
    '已加入购物车，请查看: $product $variant',
    'Added to cart: $product $variant',
    'カートに追加: $product $variant',
  );
  String addToCartFailedDetail(String error) =>
      _t('加入失败: $error', 'Failed to add: $error', '追加に失敗: $error');
  String get noAvailableVariant =>
      _t('该商品无可售变体', 'No purchasable variant', '購入可能なバリエーションがありません');

  // ── Orders ──
  String get loadingOrders => _t('加载订单…', 'Loading orders…', '注文を読み込み中…');
  String get noOrders => _t('暂无订单', 'No orders yet', '注文がありません');
  String get ordersLoginRequired =>
      _t('订单数据需要登录 Staff 账号', 'Staff login required for orders', '注文表示には Staff ログインが必要です');
  String get orderDetail => _t('订单详情', 'Order details', '注文詳細');
  String get orderNotFound => _t('订单不存在', 'Order not found', '注文が見つかりません');
  String get loadingOrder => _t('加载订单…', 'Loading order…', '注文を読み込み中…');
  String get orderItems => _t('商品明细', 'Items', '商品明細');
  String get shippingInfo => _t('收货地址', 'Shipping address', '配送先');
  String get orderEvents => _t('订单事件', 'Order events', '注文イベント');
  String get paid => _t('已支付', 'Paid', '支払済');
  String get unpaid => _t('未支付', 'Unpaid', '未払い');
  String customerLabel(String email) => _t('客户: $email', 'Customer: $email', '顧客: $email');
  String createdLabel(String date) => _t('创建: $date', 'Created: $date', '作成: $date');
  String paymentLabel(String status) => _t('支付: $status', 'Payment: $status', '支払: $status');
  String get guest => _t('访客', 'Guest', 'ゲスト');
  String orderItemSummary(int count, String total) =>
      _t('$count 件商品 · $total', '$count items · $total', '商品 $count 点 · $total');
  String get loginToConsultOrder =>
      _t('请先登录后再咨询订单', 'Sign in to ask about an order', '注文の問い合わせにはログインが必要です');
  String orderSyncedToSupport(String number) => _t(
    '订单 #$number 信息已同步给客服，请补充问题后发送',
    'Order #$number synced to support — add your question and send',
    '注文 #$number をサポートに同期しました。質問を追記して送信してください',
  );
  String consultFailed(String error) =>
      _t('发起咨询失败: $error', 'Failed to start inquiry: $error', '問い合わせ開始に失敗: $error');
  String get anonymousUser => _t('匿名用户', 'Anonymous', '匿名');

  // ── Checkout ──
  String get checkoutTitle => _t('结算', 'Checkout', 'レジ');
  String get cartCleared => _t('购物车已清空', 'Cart is empty', 'カートは空です');
  String get orderTotal => _t('订单合计', 'Order total', '注文合計');
  String get street => _t('街道', 'Street', '番地');
  String get state => _t('州', 'State', '州');
  String get requiredField => _t('必填', 'Required', '必須');
  String get shippingMethod => _t('配送方式', 'Shipping method', '配送方法');
  String paymentGatewaysLabel(String names) =>
      _t('支付: $names', 'Payment: $names', '支払: $names');
  String get startPayment => _t('发起支付', 'Pay now', '支払いを開始');
  String get paymentResult => _t('支付结果', 'Payment result', '支払結果');
  String get confirm => _t('确定', 'OK', 'OK');
  String orderCreated(String number) =>
      _t('订单 #$number 已创建', 'Order #$number created', '注文 #$number を作成しました');
  String paymentStatusMessage(String status) =>
      _t('支付状态: $status', 'Payment status: $status', '支払状態: $status');
  String get paymentSubmitted =>
      _t('支付已提交，请在 Payment App 中完成后续步骤', 'Payment submitted — complete in Payment App', '支払いを送信しました。Payment App で続行してください');
  String get selectAddress => _t('选择收货地址', 'Select address', '配送先を選択');
  String get noAddressForCheckout =>
      _t('还没有收货地址，请先添加', 'No address yet — add one to continue', '住所がありません。追加してください');
  String get changeAddress => _t('更换地址', 'Change address', '住所を変更');
  String get paymentMethod => _t('支付方式', 'Payment method', '支払方法');
  String get checkoutItems => _t('商品清单', 'Order items', '商品一覧');
  String get loadingShipping =>
      _t('正在获取配送方式…', 'Loading shipping options…', '配送方法を取得中…');
  String get noShippingMethods =>
      _t('暂无可用配送方式', 'No shipping methods available', '利用可能な配送方法がありません');
  String get noPaymentMethods =>
      _t('暂无可用支付方式', 'No payment methods available', '利用可能な支払方法がありません');
  String get checkoutLoginHint =>
      _t('登录后可选择已保存的收货地址', 'Sign in to use saved addresses', 'ログイン後、保存済み住所を利用できます');
  String quantityLabel(int qty) => _t('× $qty', '× $qty', '× $qty');

  // ── Address ──
  String get addressTitle => _t('收货地址', 'Shipping addresses', '配送先住所');
  String get addressLoginHint =>
      _t('登录后可管理收货地址', 'Sign in to manage addresses', 'ログイン後に住所を管理できます');
  String get loadingAddresses => _t('加载地址…', 'Loading addresses…', '住所を読み込み中…');
  String get noAddresses => _t('还没有收货地址', 'No addresses yet', '住所がまだありません');
  String get addAddress => _t('新增地址', 'Add address', '住所を追加');
  String get editAddress => _t('编辑地址', 'Edit address', '住所を編集');
  String get saveAddress => _t('保存地址', 'Save address', '住所を保存');
  String get deleteAddress => _t('删除地址', 'Delete address', '住所を削除');
  String get deleteAddressConfirm =>
      _t('确定要删除这条收货地址吗？', 'Delete this address?', 'この住所を削除しますか？');
  String get setDefaultAddress => _t('设为默认', 'Set default', 'デフォルトに設定');
  String get defaultAddress => _t('默认', 'Default', 'デフォルト');
  String get addressDeleted => _t('地址已删除', 'Address deleted', '住所を削除しました');
  String get defaultAddressSet => _t('已设为默认地址', 'Default address updated', 'デフォルト住所を更新しました');
  String get firstName => _t('名', 'First name', '名');
  String get lastName => _t('姓', 'Last name', '姓');
  String get streetAddress => _t('详细地址', 'Street address', '住所');
  String get city => _t('城市', 'City', '市区町村');
  String get stateProvince => _t('省/州', 'State / Province', '都道府県');
  String get stateProvinceHint =>
      _t('如：江西省', 'e.g. Jiangxi', '例：江西省');
  String get postalCode => _t('邮编', 'Postal code', '郵便番号');
  String get phone => _t('手机号', 'Phone', '電話番号');
  String get dialCode => _t('区号', 'Dial code', '国番号');
  String get phoneHint =>
      _t('无需输入区号', 'Number without country code', '国番号は入力不要');
  String get firstNameRequired => _t('请输入名', 'Enter first name', '名を入力してください');
  String get lastNameRequired => _t('请输入姓', 'Enter last name', '姓を入力してください');
  String get streetRequired => _t('请输入详细地址', 'Enter street address', '住所を入力してください');
  String get cityRequired => _t('请输入城市', 'Enter city', '市区町村を入力してください');
  String get phoneRequired => _t('请输入手机号', 'Enter phone number', '電話番号を入力してください');
  String get addressInvalid => _t(
    '地址格式不正确：请检查区号、手机号、省/市与邮编',
    'Invalid address: check dial code, phone, state and postal code',
    '住所形式が正しくありません。国番号・電話・都道府県・郵便番号を確認してください',
  );
  String get postalInvalid =>
      _t('邮编格式不正确', 'Invalid postal code', '郵便番号が正しくありません');
  String get recipient => _t('收货人', 'Recipient', '受取人');

  // ── Profile ──
  String get profileTitle => _t('个人信息', 'Profile', 'プロフィール');
  String get profileLoginHint =>
      _t('登录后可查看和编辑个人信息', 'Sign in to view and edit profile', 'ログイン後にプロフィールを編集できます');
  String get loadingProfile => _t('加载资料…', 'Loading profile…', 'プロフィールを読み込み中…');
  String get profileNotFound => _t('未找到账号信息', 'Account not found', 'アカウント情報が見つかりません');
  String get saveProfile => _t('保存资料', 'Save profile', 'プロフィールを保存');
  String get profileSaved => _t('资料已保存', 'Profile saved', 'プロフィールを保存しました');

  String get buyNow => _t('立即购买', 'Buy now', '今すぐ購入');
  String get cityHint =>
      _t('填市或县，如：寻乌县', 'City or county, e.g. Xunwu County', '市区町村（例：尋烏県）');
  String get addressFillGuide => _t(
    '填写提示：城市填市/县，省/州填省；详细地址写街道/村/门牌；邮编 6 位；手机号只填 11 位本地号码。',
    'Tips: City = county/city; State = province; Street = address line; 6-digit postal code; phone without country code.',
    'ヒント：市区町村・都道府県・住所・郵便番号6桁・電話番号（国番号なし）を正しく入力してください。',
  );
  String get reviewProductUnavailable =>
      _t('该订单暂无可评价商品', 'No reviewable product in this order', 'この注文にレビュー可能な商品がありません');

  // ── Reviews ──
  String get writeReview => _t('写评价', 'Write review', 'レビューを書く');
  String get reviewTitle => _t('写评价', 'Write a review', 'レビューを書く');
  String get rating => _t('评分', 'Rating', '評価');
  String get reviewContent => _t('评价内容', 'Review', 'レビュー内容');
  String get reviewHint =>
      _t('分享一下使用感受…', 'Share your experience…', '使用感を共有してください…');
  String get submitReview => _t('提交评价', 'Submit review', 'レビューを送信');
  String get reviewSubmitted => _t('评价已提交，审核通过后会展示', 'Review submitted for approval', 'レビューを送信しました。承認後に表示されます');
  String get reviewSubmitFailed => _t('提交失败', 'Submit failed', '送信に失敗しました');
  String get reviewContentRequired =>
      _t('请填写评价内容', 'Enter review content', 'レビュー内容を入力してください');
  String get userReviews => _t('用户评价', 'Reviews', 'ユーザーレビュー');
  String get noReviews => _t('还没有评价', 'No reviews yet', 'レビューはまだありません');
  String get reviewsLoadFailed =>
      _t('评论暂时无法加载', 'Reviews unavailable', 'レビューを読み込めません');
  String reviewCount(int count) => _t('$count 条评价', '$count reviews', 'レビュー $count 件');

  // ── About ──
  String get aboutTitle => _t('关于我们', 'About us', '私たちについて');
  String get brandFallback => _t('电子烟商城', 'Vape Store', 'VAPE ストア');
  String get brandDescription => _t(
    '专注设备、烟弹与配件选购，提供订单追踪、售后咨询与会员服务。',
    'Devices, pods and accessories with order tracking and support.',
    'デバイス・ポッド・配件の販売、注文追跡、サポートを提供します。',
  );
  String get brandPromise => _t('品牌承诺', 'Our promise', 'ブランド約束');
  String get contactUs => _t('联系我们', 'Contact us', 'お問い合わせ');

  // ── Chat ──
  String get chatTitle => _t('客服', 'Support', 'サポート');
  String get chatLoginRequired => _t('登录后可与客服聊天', 'Sign in to chat with support', 'ログイン後にチャットできます');
  String get connectingSupport => _t('正在连接客服...', 'Connecting to support…', 'サポートに接続中…');
  String get refresh => _t('刷新', 'Refresh', '更新');
  String get addQuestionBeforeSend =>
      _t('请补充具体问题后再发送', 'Add your question before sending', '具体的な質問を追記してから送信してください');
  String get inquirySent =>
      _t('咨询已发送，客服将尽快回复', 'Inquiry sent — support will reply soon', '問い合わせを送信しました');
  String sendFailed(String error) =>
      _t('发送失败: $error', 'Send failed: $error', '送信に失敗: $error');
  String consultOrderDraft(String number) =>
      _t('咨询订单 #$number', 'Inquiry for order #$number', '注文 #$number の問い合わせ');
  String get addYourQuestion => _t('补充您的问题…', 'Add your question…', '質問を追記…');
  String get sending => _t('发送中…', 'Sending…', '送信中…');
  String get sendToSupport => _t('发送到客服', 'Send to support', 'サポートに送信');
  String get chatLoadFailed => _t('加载客服页面失败', 'Failed to load support page', 'サポートページの読み込みに失敗');
  String chatUnavailable(String code) =>
      _t('客服服务不可用 (HTTP $code)', 'Support unavailable (HTTP $code)', 'サポート利用不可 (HTTP $code)');

  // ── Settings ──
  String get settingsTitle => _t('设置', 'Settings', '設定');
  String get settingsSaved => _t('设置已保存', 'Settings saved', '設定を保存しました');
  String get resetDefaults => _t('恢复默认', 'Reset defaults', 'デフォルトに戻す');
  String get apiConfig => _t('API 配置', 'API configuration', 'API 設定');
  String get graphqlEndpoint => _t('GraphQL 端点', 'GraphQL endpoint', 'GraphQL エンドポイント');
  String get chatMiddlewareUrl =>
      _t('客服中间服务地址', 'Support middleware URL', 'サポート中間サービス URL');

  // ── Categories ──
  String get loadingCategories => _t('加载分类…', 'Loading categories…', 'カテゴリを読み込み中…');
  String get noCategories => _t('暂无分类', 'No categories', 'カテゴリがありません');
  String categoryProductCount(int count) =>
      _t('$count 件雾化装备', '$count products', '商品 $count 点');

  String get pleaseLogin => _t('请先登录', 'Please sign in first', '先にログインしてください');

  // ── About items ──
  String get authenticTitle => _t('正品保障', 'Authentic products', '正規品保証');
  String get authenticDesc => _t(
    '商品信息同步 Saleor 后台，库存与价格实时更新',
    'Inventory and prices synced from Saleor',
    'Saleor と在庫・価格を同期',
  );
  String get shippingTitle => _t('配送服务', 'Delivery', '配送サービス');
  String get shippingDesc => _t(
    '支持订单查询与物流跟踪，售后问题可联系在线客服',
    'Order tracking and online support',
    '注文追跡とオンラインサポート',
  );
  String get complianceTitle => _t('合规提醒', 'Compliance', 'コンプライアンス');
  String get complianceDesc => _t(
    '电子烟商品仅面向符合当地法规的合法年龄用户',
    'For legal-age users per local regulations',
    '現地法規に基づく法定年齢以上の方のみ',
  );
  String get officialWebsite => _t('官方网站', 'Website', '公式サイト');
  String get onlineSupport => _t('在线客服', 'Online support', 'オンラインサポート');
  String get onlineSupportDesc => _t(
    'App 内「客服」Tab，7×24 小时响应',
    'Support tab in app, 24/7',
    'アプリ内サポートタブ、24時間対応',
  );
  String get techPlatform => _t('技术平台', 'Platform', 'プラットフォーム');
  String get techPlatformDesc => _t(
    '基于 Saleor 电商系统构建',
    'Built on Saleor commerce',
    'Saleor コマース基盤',
  );

  String _t(String zh, String en, String ja) => switch (language) {
    AppLanguage.zh => zh,
    AppLanguage.en => en,
    AppLanguage.ja => ja,
  };
}

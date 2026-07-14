# Saleor ↔ Chatwoot Bridge

中间服务负责把 Saleor 和 Chatwoot 双向打通：

- Saleor 订单/用户事件 → Chatwoot 联系人、会话、私有备注
- Chatwoot 客户消息 → 匹配 Saleor 用户/订单 → 写回私有备注
- Flutter App → `GET /app/chat-config` → 打开 Chatwoot 客服

## 启动

```bash
cd middleware
cp .env.example .env
npm install
npm run migrate
npm start
```

本地默认 `http://localhost:8787`

## 关键接口

| 路径 | 说明 |
|------|------|
| `GET /health` | 健康检查 |
| `GET /setup` | 返回 Webhook 配置 URL |
| `GET /app/chat-config` | App 获取 Chatwoot 配置 |
| `GET /app/products/:productId/reviews` | App 获取商品已审核评论 |
| `POST /app/products/:productId/reviews` | 登录用户提交商品评论 |
| `GET /admin/reviews` | 管理员查看评论 |
| `PATCH /admin/reviews/:id` | 管理员审核评论 |
| `DELETE /admin/reviews/:id` | 管理员删除评论 |
| `POST /webhooks/saleor` | Saleor Webhook |
| `POST /webhooks/chatwoot` | Chatwoot Webhook |

## `.env` 必填

```env
SALEOR_API_URL=https://lynkhex.top/graphql/
SALEOR_APP_TOKEN=你的_App_Token
CHATWOOT_BASE_URL=https://chat.lynkhex.top
CHATWOOT_ACCOUNT_ID=2
CHATWOOT_API_ACCESS_TOKEN=你的_API_Token
CHATWOOT_INBOX_ID=1
CHATWOOT_WEBSITE_TOKEN=收件箱脚本里的_websiteToken
CHATWOOT_WEBSITE_TOKEN_SECRET=可选_身份签名密钥
DATABASE_URL=postgres://postgres:postgres@localhost:5432/saleor_app
REVIEWS_ADMIN_SECRET=评论审核接口密钥
```

`CHATWOOT_WEBSITE_TOKEN` 从 Chatwoot **收件箱 → 设置 → 脚本** 复制。

### Chatwoot 收件箱配置注意

1. **允许的域名**：留空即可；不要粘贴 `<script>` 代码进去。
2. **身份验证**：若开启，`CHATWOOT_WEBSITE_TOKEN_SECRET` 必须与后台「密钥」完全一致，App 才能用同一账号恢复聊天记录。

## Flutter App

1. 启动中间服务 `npm start`
2. App 设置里「客服中间服务地址」填 `http://localhost:8787`
3. 登录后打开「客服」Tab

不要把 `CHATWOOT_API_ACCESS_TOKEN` 或 `SALEOR_APP_TOKEN` 写进 Flutter App。

## 商品评论

评论数据保存在 Postgres 的 `product_reviews` 表里。首次启用前执行：

```bash
cd middleware
npm run migrate
```

前台流程：

1. 商品详情页调用 `GET /app/products/:productId/reviews`
2. 登录用户提交评论时，App 用 Saleor access token 调用 `POST /app/products/:productId/reviews`
3. 新评论默认 `pending`
4. App 只展示 `approved` 评论

后台管理推荐先用 NocoDB 或 Appsmith 直接连接 Postgres，管理 `product_reviews` 表：

- `pending`：待审核
- `approved`：前台可见
- `rejected`：已拒绝

也可以用接口审核：

```bash
curl -X PATCH http://localhost:8787/admin/reviews/<review_id> \
  -H 'content-type: application/json' \
  -H 'x-reviews-admin-secret: 你的_REVIEWS_ADMIN_SECRET' \
  -d '{"status":"approved"}'
```

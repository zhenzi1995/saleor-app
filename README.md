# Saleor App

基于 Flutter 的 Saleor GraphQL 移动端客户端。

## 功能

- **商品浏览** — 分页列表、搜索、详情
- **订单管理** — 需登录
- **在线客服** — 通过中间服务接入 Chatwoot
- **个人中心** — 收货地址、关于我们、语言设置
- **多语言** — 中文简体 / English / 日本語

## 快速开始

```bash
flutter pub get
flutter run
```

## 客服中间服务

```bash
cd middleware
cp .env.example .env   # 首次配置
npm install
npm start
```

App 默认连接 `http://localhost:8787`，可在设置页修改「客服中间服务地址」。

详细配置见 [middleware/README.md](middleware/README.md)。

## 默认配置

- GraphQL: `http://lynkhex.top/graphql/`
- Channel: `default-channel`
- 中间服务: `http://localhost:8787`
# saleor-app

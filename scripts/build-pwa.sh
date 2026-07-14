#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

BASE_HREF="${BASE_HREF:-/}"
# 部署域名（Logto / 一门免签填写的网址须与此一致）
PWA_ORIGIN="${PWA_ORIGIN:-https://app.lynkvape.com}"

echo "==> Building PWA for iOS Web Clip (base-href: $BASE_HREF)"
flutter build web \
  --release \
  --base-href "$BASE_HREF" \
  --pwa-strategy offline-first \
  --no-wasm-dry-run

echo ""
echo "==> Output: $ROOT/build/web"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  部署 + 一门免签 (https://iosmianqian.yimenapp.com/)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "【1】上传 build/web/ 到 HTTPS 服务器"
echo "    推荐域名: $PWA_ORIGIN"
echo "    Nginx 参考: deploy/nginx-pwa.conf"
echo ""
echo "【2】Logto 控制台 → Redirect URI 添加:"
echo "    ${PWA_ORIGIN}/logto-callback"
echo "    （若一门用 CNAME 别名域名，也要加别名/logto-callback）"
echo ""
echo "【3】Saleor GraphQL 开启 CORS:"
echo "    Access-Control-Allow-Origin: ${PWA_ORIGIN}"
echo ""
echo "【4】一门免签打包 → 立即创建"
echo "    名称:  LYNK VAPE"
echo "    网址:  ${PWA_ORIGIN}"
echo "    LOGO:  assets/images/app_icon.png (512×512 更佳)"
echo "    证书:  有 SSL 可选「SSL证书绿标」(约10元档)"
echo "    全屏:  需要隐藏网址栏可开「高级全屏」(付费)"
echo ""
echo "【5】生成二维码 / 描述文件 → 发给 iPhone 客户扫码安装"
echo ""
echo "自测: 部署后在 Safari 打开 ${PWA_ORIGIN}，确认登录/商品/客服正常后再一门打包"

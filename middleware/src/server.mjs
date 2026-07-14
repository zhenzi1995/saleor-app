import crypto from "node:crypto";
import express from "express";

import { BridgeService } from "./bridge.mjs";
import { ChatwootClient } from "./chatwoot.mjs";
import { config } from "./config.mjs";
import { Database } from "./db.mjs";
import { createReviewsRouter } from "./reviews.mjs";
import { SaleorClient } from "./saleor.mjs";
import { JsonStore } from "./store.mjs";

function timingSafeEqual(a, b) {
  if (!a || !b) return false;
  const left = Buffer.from(String(a));
  const right = Buffer.from(String(b));
  return left.length === right.length && crypto.timingSafeEqual(left, right);
}

function verifySharedSecret(req, secret) {
  if (!secret) return true;
  const header =
    req.get("x-bridge-secret") ||
    req.get("x-webhook-secret") ||
    req.query.secret;
  return timingSafeEqual(header, secret);
}

function signChatwootIdentity(identifier) {
  if (!config.chatwoot.websiteTokenSecret) return undefined;
  return crypto
    .createHmac("sha256", config.chatwoot.websiteTokenSecret)
    .update(identifier)
    .digest("hex");
}

const HIDE_CHATWOOT_BRANDING_CSS = [
  ".woot-widget--footer__powered-by,",
  "a[href*='chatwoot'], [class*='branding'], .footer, .powered-by,",
  "[class*='Branding'], .footer-wrap, .chat-footer--branding,",
  "[class*='powered']",
  "{ display: none !important; visibility: hidden !important;",
  "height: 0 !important; pointer-events: none !important; }",
].join(" ");

function buildChatEmbedHtml({
  baseUrl,
  websiteToken,
  identifier,
  email,
  name,
  identifierHash,
}) {
  const user = {
    ...(email ? { email } : {}),
    ...(name ? { name } : {}),
    ...(identifierHash ? { identifier_hash: identifierHash } : {}),
  };

  const baseUrlJs = JSON.stringify(baseUrl.replace(/\/+$/, ""));
  const tokenJs = JSON.stringify(websiteToken);
  const identifierJs = JSON.stringify(identifier || "");
  const userJs = JSON.stringify(user);
  const brandingCssJs = JSON.stringify(HIDE_CHATWOOT_BRANDING_CSS);

  return `<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <link rel="preconnect" href=${baseUrlJs} />
  <link rel="dns-prefetch" href=${baseUrlJs} />
  <style>
    html, body { margin: 0; padding: 0; height: 100%; background: #fff; overflow: hidden; }
    #status { padding: 24px; text-align: center; color: #667085; font-family: sans-serif; }
  </style>
</head>
<body>
  <div id="status">正在连接客服...</div>
  <script>
    var BASE_URL = ${baseUrlJs};
    var TOKEN = ${tokenJs};
    var IDENTIFIER = ${identifierJs};
    var USER = ${userJs};
    var BRANDING_CSS = ${brandingCssJs};
    var ready = false;

    function notify(msg) {
      try {
        if (window.FlutterChat && window.FlutterChat.postMessage) {
          window.FlutterChat.postMessage(msg);
        }
      } catch (e) {}
    }

    function injectBrandingCss(doc) {
      if (!doc || doc.getElementById("cw-hide-branding")) return;
      var style = doc.createElement("style");
      style.id = "cw-hide-branding";
      style.textContent = BRANDING_CSS;
      (doc.head || doc.documentElement).appendChild(style);
    }

    function polishWidget() {
      injectBrandingCss(document);
      var frames = document.querySelectorAll("iframe");
      for (var i = 0; i < frames.length; i++) {
        try {
          var doc = frames[i].contentDocument;
          if (doc) injectBrandingCss(doc);
        } catch (e) {}
      }
      if (!document.getElementById("cw-custom-style")) {
        var holderStyle = document.createElement("style");
        holderStyle.id = "cw-custom-style";
        holderStyle.textContent = [
          "#cw-widget-holder, #cw-widget-holder.woot-widget-holder,",
          "#chatwoot_live_chat_widget",
          "{ position: fixed !important; inset: 0 !important;",
          "width: 100vw !important; height: 100vh !important;",
          "max-width: none !important; border: 0 !important;",
          "border-radius: 0 !important; box-shadow: none !important;",
          "z-index: 2147483647 !important; }",
          "#cw-widget-holder iframe { width: 100% !important; height: 100% !important; }",
          ".woot--bubble-holder, .woot-widget-bubble { display: none !important; }",
        ].join(" ");
        document.head.appendChild(holderStyle);
      }
    }

    function bindAndOpen() {
      if (ready || !window.$chatwoot || !IDENTIFIER) return;
      ready = true;
      var status = document.getElementById("status");
      if (status) status.style.display = "none";
      try {
        window.$chatwoot.setUser(IDENTIFIER, USER);
      } catch (e) {
        notify("setuser_error");
      }
      setTimeout(function () {
        if (!window.$chatwoot) return;
        window.$chatwoot.toggle("open");
        polishWidget();
        notify("ready");
      }, 400);
    }

    window.chatwootSettings = {
      position: "right",
      type: "standard",
      launcherTitle: "",
      hideMessageBubble: true,
    };
    window.addEventListener("chatwoot:ready", bindAndOpen);

    var polishTimer = setInterval(polishWidget, 600);
    setTimeout(function () { clearInterval(polishTimer); }, 12000);

    (function (d, t) {
      var g = d.createElement(t);
      g.src = BASE_URL + "/packs/js/sdk.js";
      g.async = true;
      g.onerror = function () {
        var status = document.getElementById("status");
        if (status) status.textContent = "客服脚本加载失败";
        notify("sdk_error");
      };
      (d.head || d.documentElement).appendChild(g);
      g.onload = function () {
        window.chatwootSDK.run({ websiteToken: TOKEN, baseUrl: BASE_URL });
        setTimeout(function () {
          if (!ready && window.$chatwoot) bindAndOpen();
        }, 1200);
      };
    })(document, "script");
  </script>
</body>
</html>`;
}

async function validateWebsiteToken(token) {
  if (!token) return { valid: false, reason: "missing_website_token" };

  const now = Date.now();
  if (
    tokenValidationCache.token === token &&
    now - tokenValidationCache.checkedAt < TOKEN_VALIDATION_TTL_MS
  ) {
    return tokenValidationCache.result;
  }

  try {
    const response = await fetch(
      `${config.chatwoot.baseUrl}/widget?website_token=${encodeURIComponent(token)}`,
    );
    const body = await response.text();
    if (body.includes("web widget does not exist")) {
      const result = {
        valid: false,
        reason:
          "website_token_invalid: Chatwoot 未找到该 Website Token，请从收件箱「设置→脚本」复制 websiteToken",
      };
      tokenValidationCache = { token, checkedAt: now, result };
      return result;
    }
    if (response.ok && body.includes("chatwootWebChannel")) {
      const result = { valid: true };
      tokenValidationCache = { token, checkedAt: now, result };
      return result;
    }
    if (response.status === 429) {
      const cached = tokenValidationCache.token === token
        ? tokenValidationCache.result
        : null;
      if (cached?.valid) return cached;
      const result = {
        valid: true,
        rateLimited: true,
        reason: "website_token_rate_limited",
      };
      tokenValidationCache = { token, checkedAt: now, result };
      return result;
    }
    const result = {
      valid: false,
      reason: `website_token_check_failed: HTTP ${response.status}`,
    };
    tokenValidationCache = { token, checkedAt: now, result };
    return result;
  } catch (error) {
    const cached = tokenValidationCache.token === token
      ? tokenValidationCache.result
      : null;
    if (cached?.valid) return cached;
    return { valid: false, reason: error.message };
  }
}

const TOKEN_VALIDATION_TTL_MS = 15 * 60 * 1000;
let tokenValidationCache = { token: null, checkedAt: 0, result: { valid: false } };

const store = new JsonStore(config.storeFile);
await store.load();

const chatwootClient = new ChatwootClient(config.chatwoot);
const saleorClient = new SaleorClient(config.saleor);
const reviewsDb = new Database({
  databaseUrl: config.reviews.databaseUrl,
});

const bridge = new BridgeService({
  store,
  chatwoot: chatwootClient,
  saleor: saleorClient,
});

async function validateApiAccessToken() {
  try {
    await chatwootClient.request("/api/v1/profile");
    console.log("Chatwoot API token OK");
  } catch (error) {
    console.warn("⚠️  CHATWOOT_API_ACCESS_TOKEN 无效，服务端联系人同步已禁用。");
    console.warn(`   ${error.message}`);
    console.warn(
      "   请到 Chatwoot → 左下角头像 → 个人设置 → 访问令牌，复制新 Token 写入 middleware/.env 后重启。",
    );
  }
}

void validateApiAccessToken();
void validateWebsiteTokenAtStartup();

async function validateWebsiteTokenAtStartup() {
  const token = config.chatwoot.websiteToken;
  if (!token) {
    console.warn("⚠️  CHATWOOT_WEBSITE_TOKEN 未配置，App 客服不可用。");
    return;
  }
  const check = await validateWebsiteToken(token);
  if (check.valid) {
    console.log("Chatwoot website token OK");
    return;
  }
  console.warn(`⚠️  Chatwoot website token 校验失败: ${check.reason}`);
}

const app = express();
app.use(express.json({ limit: "2mb" }));
app.use(
  createReviewsRouter({
    db: reviewsDb,
    saleor: saleorClient,
    adminSecret: config.reviews.adminSecret,
  }),
);

app.get("/health", (_req, res) => {
  res.json({ ok: true, service: "saleor-chatwoot-bridge" });
});

app.get("/setup", (_req, res) => {
  res.json({
    saleorWebhookUrl: `${config.publicBaseUrl}/webhooks/saleor`,
    chatwootWebhookUrl: `${config.publicBaseUrl}/webhooks/chatwoot`,
    appChatConfigUrl: `${config.publicBaseUrl}/app/chat-config`,
  });
});

app.post("/webhooks/saleor", async (req, res, next) => {
  try {
    if (!verifySharedSecret(req, config.saleor.webhookSecret)) {
      return res.status(401).json({ error: "invalid_secret" });
    }
    const result = await bridge.handleSaleorWebhook(req.body);
    res.json({ ok: true, result });
  } catch (error) {
    next(error);
  }
});

app.post("/webhooks/chatwoot", async (req, res, next) => {
  try {
    if (!verifySharedSecret(req, config.bridgeWebhookSecret)) {
      return res.status(401).json({ error: "invalid_secret" });
    }
    const result = await bridge.handleChatwootWebhook(req.body);
    res.json({ ok: true, result });
  } catch (error) {
    next(error);
  }
});

app.get("/app/channels", async (_req, res, next) => {
  try {
    const channels = await saleorClient.fetchChannels();
    res.json({ channels });
  } catch (error) {
    next(error);
  }
});

app.get("/app/chat-config", async (req, res, next) => {
  try {
    const email = String(req.query.email || "").trim().toLowerCase();
    const saleorUserId = String(req.query.saleorUserId || "").trim();
    const name = String(req.query.name || "").trim();
    // 用邮箱作 identifier，便于 Chatwoot 跨会话识别同一用户
    const identifier = email || saleorUserId;

    let conversationId;
    let sessionWarning;
    if (identifier && email && config.chatwoot.websiteToken) {
      try {
        const session = await bridge.ensureCustomerChat({
          identifier,
          email,
          name,
        });
        conversationId = session.conversationId;
      } catch (error) {
        sessionWarning = error.message;
        console.warn("ensureCustomerChat failed:", error.message);
      }
    }

    const websiteToken = config.chatwoot.websiteToken;
    const widgetUrl = websiteToken
      ? `${config.chatwoot.baseUrl}/widget?website_token=${websiteToken}`
      : undefined;
    const embedParams = new URLSearchParams();
    if (email) embedParams.set("email", email);
    if (saleorUserId) embedParams.set("saleorUserId", saleorUserId);
    if (name) embedParams.set("name", name);
    const chatEmbedUrl = embedParams.toString()
      ? `${config.publicBaseUrl}/app/chat-embed?${embedParams}`
      : undefined;
    res.json({
      chatwootBaseUrl: config.chatwoot.baseUrl,
      accountId: config.chatwoot.accountId,
      websiteToken,
      widgetValid: Boolean(websiteToken),
      widgetUrl,
      chatEmbedUrl,
      conversationId,
      sessionWarning,
      launcherUrl: config.chatwoot.launcherUrl,
      user: {
        identifier,
        email,
        name: name || undefined,
        identifierHash: identifier
          ? signChatwootIdentity(identifier)
          : undefined,
      },
    });
  } catch (error) {
    return next(error);
  }
});

app.post("/app/order-inquiry", async (req, res, next) => {
  try {
    const orderId = String(req.body?.orderId || "").trim();
    const email = String(req.body?.email || "").trim().toLowerCase();
    const name = String(req.body?.name || "").trim();
    if (!orderId || !email) {
      return res.status(400).json({ error: "order_id_and_email_required" });
    }
    const result = await bridge.prepareOrderInquiry({ orderId, email, name });
    res.json({ ok: true, ...result });
  } catch (error) {
    next(error);
  }
});

app.post("/app/order-inquiry/message", async (req, res, next) => {
  try {
    const email = String(req.body?.email || "").trim().toLowerCase();
    const conversationId = req.body?.conversationId;
    const content = String(req.body?.content || "");
    if (!email || !content.trim()) {
      return res.status(400).json({ error: "email_and_content_required" });
    }
    const result = await bridge.sendInquiryMessage({
      email,
      conversationId,
      content,
    });
    res.json({ ok: true, ...result });
  } catch (error) {
    next(error);
  }
});

app.get("/app/chat-embed", async (req, res, next) => {
  try {
    const email = String(req.query.email || "").trim().toLowerCase();
    const saleorUserId = String(req.query.saleorUserId || "").trim();
    const name = String(req.query.name || "").trim();
    const identifier = email || saleorUserId;
    const websiteToken = config.chatwoot.websiteToken;
    if (!websiteToken) {
      return res.status(503).send("CHATWOOT_WEBSITE_TOKEN 未配置");
    }
    const html = buildChatEmbedHtml({
      baseUrl: config.chatwoot.baseUrl,
      websiteToken,
      identifier,
      email,
      name,
      identifierHash: identifier ? signChatwootIdentity(identifier) : undefined,
    });
    res.type("html").send(html);
  } catch (error) {
    next(error);
  }
});

app.use((error, _req, res, _next) => {
  console.error(error);
  res.status(error.status || 500).json({ error: error.message || "internal_error" });
});

app.listen(config.port, () => {
  console.log(`Saleor Chatwoot bridge listening on :${config.port}`);
});

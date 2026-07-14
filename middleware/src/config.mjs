import dotenv from "dotenv";
import { fileURLToPath } from "node:url";
import path from "node:path";

const envPath = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  "../.env",
);

dotenv.config({ path: envPath });

function required(name) {
  const value = process.env[name];
  if (!value) throw new Error(`Missing required env: ${name}`);
  return value;
}

function optional(name, fallback = "") {
  return process.env[name] || fallback;
}

export const config = {
  port: Number(optional("PORT", "8787")),
  publicBaseUrl: optional("PUBLIC_BASE_URL", "http://localhost:8787").replace(
    /\/+$/,
    "",
  ),
  storeFile: optional("STORE_FILE", ".data/bridge-store.json"),
  saleor: {
    apiUrl: required("SALEOR_API_URL"),
    appToken: required("SALEOR_APP_TOKEN"),
    webhookSecret: optional("SALEOR_WEBHOOK_SECRET"),
  },
  chatwoot: {
    baseUrl: optional("CHATWOOT_BASE_URL", "https://chatwoot.lynkvape.com").replace(
      /\/+$/,
      "",
    ),
    accountId: required("CHATWOOT_ACCOUNT_ID"),
    apiAccessToken: required("CHATWOOT_API_ACCESS_TOKEN"),
    inboxId: required("CHATWOOT_INBOX_ID"),
    websiteToken: optional(
      "CHATWOOT_WEBSITE_TOKEN",
      "5KvJ1Mq5d57VFpsUsh5KP6w4",
    ),
    websiteTokenSecret: optional("CHATWOOT_WEBSITE_TOKEN_SECRET"),
    launcherUrl: optional(
      "CHATWOOT_LAUNCHER_URL",
      "https://chatwoot.lynkvape.com/app/accounts/2/conversations",
    ),
  },
  bridgeWebhookSecret: optional("BRIDGE_WEBHOOK_SECRET"),
  reviews: {
    databaseUrl: optional("DATABASE_URL"),
    adminSecret: optional(
      "REVIEWS_ADMIN_SECRET",
      optional("BRIDGE_WEBHOOK_SECRET"),
    ),
  },
};

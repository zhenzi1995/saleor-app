import fs from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";

import { config } from "./config.mjs";
import { Database } from "./db.mjs";

const db = new Database({ databaseUrl: config.reviews.databaseUrl });
const rootDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const migrationsDir = path.join(rootDir, "migrations");

if (!db.enabled) {
  throw new Error("DATABASE_URL 未配置，无法执行评论表迁移");
}

const files = (await fs.readdir(migrationsDir))
  .filter((file) => file.endsWith(".sql"))
  .sort();

for (const file of files) {
  const sql = await fs.readFile(path.join(migrationsDir, file), "utf8");
  await db.query(sql);
  console.log(`Applied ${file}`);
}

await db.client().end();

import pg from "pg";

export class Database {
  constructor({ databaseUrl }) {
    this.databaseUrl = databaseUrl;
    this.pool = null;
  }

  get enabled() {
    return Boolean(this.databaseUrl);
  }

  client() {
    if (!this.databaseUrl) {
      throw new Error("DATABASE_URL 未配置，无法使用评论功能");
    }
    if (!this.pool) {
      this.pool = new pg.Pool({
        connectionString: this.databaseUrl,
      });
    }
    return this.pool;
  }

  query(sql, params = []) {
    return this.client().query(sql, params);
  }
}

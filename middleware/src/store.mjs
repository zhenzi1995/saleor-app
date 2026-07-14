import fs from "node:fs/promises";
import path from "node:path";

export class JsonStore {
  constructor(filePath) {
    this.filePath = filePath;
    this.data = { contacts: {}, conversations: {} };
  }

  async load() {
    try {
      await fs.mkdir(path.dirname(this.filePath), { recursive: true });
      const raw = await fs.readFile(this.filePath, "utf8");
      this.data = JSON.parse(raw);
    } catch (error) {
      if (error.code !== "ENOENT") throw error;
    }
  }

  async save() {
    await fs.mkdir(path.dirname(this.filePath), { recursive: true });
    await fs.writeFile(this.filePath, JSON.stringify(this.data, null, 2));
  }

  async setContact(identifier, value) {
    this.data.contacts[identifier] = {
      ...(this.data.contacts[identifier] || {}),
      ...value,
    };
    await this.save();
  }

  getContact(identifier) {
    return this.data.contacts[identifier];
  }

  async setConversation(identifier, value) {
    this.data.conversations[identifier] = {
      ...(this.data.conversations[identifier] || {}),
      ...value,
    };
    await this.save();
  }

  getConversation(identifier) {
    return this.data.conversations[identifier];
  }
}

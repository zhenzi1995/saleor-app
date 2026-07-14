export class ChatwootClient {
  constructor({ baseUrl, accountId, apiAccessToken, inboxId }) {
    this.baseUrl = baseUrl;
    this.accountId = accountId;
    this.apiAccessToken = apiAccessToken;
    this.inboxId = Number(inboxId);
  }

  async request(path, { method = "GET", body } = {}) {
    const response = await fetch(`${this.baseUrl}${path}`, {
      method,
      headers: {
        api_access_token: this.apiAccessToken,
        "content-type": "application/json",
      },
      body: body ? JSON.stringify(body) : undefined,
    });

    const text = await response.text();
    let data = null;
    if (text) {
      try {
        data = JSON.parse(text);
      } catch {
        const preview = text.slice(0, 80).replace(/\s+/g, " ");
        throw new Error(
          `Chatwoot ${method} ${path} returned non-JSON (HTTP ${response.status}): ${preview}`,
        );
      }
    }

    if (!response.ok) {
      const message =
        data?.message || data?.error || text || response.statusText;
      if (response.status === 401 || response.status === 403) {
        throw new Error(
          `Chatwoot ${method} ${path} failed: ${message}. ` +
            "请确认 CHATWOOT_API_ACCESS_TOKEN 是 Chatwoot 个人设置里的 Access Token，且 CHATWOOT_ACCOUNT_ID 与该用户可访问的账号一致。",
        );
      }
      throw new Error(`Chatwoot ${method} ${path} failed: ${message}`);
    }

    return data;
  }

  async searchContacts(query) {
    const data = await this.request(
      `/api/v1/accounts/${this.accountId}/contacts/search?q=${encodeURIComponent(query)}`,
    );
    return data?.payload || data || [];
  }

  async findContactByIdentifier(identifier, email) {
    const contacts = await this.searchContacts(identifier || email);
    return contacts.find(
      (contact) =>
        contact.identifier === identifier ||
        contact.email?.toLowerCase() === email?.toLowerCase(),
    );
  }

  async createContact(profile) {
    const data = await this.request(
      `/api/v1/accounts/${this.accountId}/contacts`,
      {
        method: "POST",
        body: profile,
      },
    );
    return data?.payload?.contact || data?.payload || data;
  }

  async updateContact(contactId, profile) {
    const data = await this.request(
      `/api/v1/accounts/${this.accountId}/contacts/${contactId}`,
      {
        method: "PATCH",
        body: profile,
      },
    );
    return data?.payload?.contact || data?.payload || data;
  }

  async upsertContact({
    identifier,
    email,
    name,
    phone,
    customAttributes = {},
  }) {
    const profile = {
      identifier,
      email,
      name: name || email || identifier,
      phone_number: phone,
      custom_attributes: customAttributes,
    };

    const existing = await this.findContactByIdentifier(identifier, email);
    if (existing?.id) {
      return this.updateContact(existing.id, profile);
    }
    return this.createContact(profile);
  }

  async createConversation({ contactId, sourceId, customAttributes = {} }) {
    const data = await this.request(
      `/api/v1/accounts/${this.accountId}/conversations`,
      {
        method: "POST",
        body: {
          inbox_id: this.inboxId,
          contact_id: contactId,
          source_id: sourceId,
          custom_attributes: customAttributes,
          status: "open",
        },
      },
    );
    return data?.payload || data;
  }

  async sendMessage(
    conversationId,
    { content, privateNote = false, messageType = "outgoing" },
  ) {
    return this.request(
      `/api/v1/accounts/${this.accountId}/conversations/${conversationId}/messages`,
      {
        method: "POST",
        body: {
          content,
          private: privateNote,
          message_type: messageType,
        },
      },
    );
  }

  async sendPrivateNote(conversationId, content) {
    return this.sendMessage(conversationId, { content, privateNote: true });
  }

  async sendIncomingMessage(conversationId, content) {
    return this.sendMessage(conversationId, {
      content,
      messageType: "incoming",
      privateNote: false,
    });
  }
}

function compact(value) {
  return Object.fromEntries(
    Object.entries(value).filter(
      ([, item]) => item !== undefined && item !== null && item !== "",
    ),
  );
}

function fullName(entity = {}) {
  return [entity.firstName, entity.lastName].filter(Boolean).join(" ").trim();
}

function contactIdentifierFromSaleor({ user, email }) {
  return email?.toLowerCase() || user?.id;
}

function formatMoney(money) {
  if (!money) return "";
  const amount = Number(money.amount || 0).toFixed(2);
  return `${amount} ${money.currency || ""}`.trim();
}

function formatAddress(address = {}) {
  return [
    fullName(address),
    address.phone,
    address.streetAddress1,
    address.streetAddress2,
    address.city,
    address.postalCode,
    address.country?.country,
  ]
    .filter(Boolean)
    .join(" / ");
}

function orderLinesSummary(lines = []) {
  return lines
    .map((line) => {
      const variant = line.variantName ? ` - ${line.variantName}` : "";
      const price = formatMoney(line.unitPrice?.gross);
      return `- ${line.productName}${variant} x ${line.quantity}${price ? ` (${price})` : ""}`;
    })
    .join("\n");
}

function extractOrderNumber(content = "") {
  const match =
    content.match(/订单\s*#?\s*([A-Z0-9-]{3,})/i) ||
    content.match(/order\s*#?\s*([A-Z0-9-]{3,})/i) ||
    content.match(/#([A-Z0-9-]{3,})/i);
  return match?.[1];
}

function customerSummary(user) {
  if (!user) return "";
  return [
    "Saleor 用户匹配",
    `用户 ID: ${user.id}`,
    `邮箱: ${user.email}`,
    fullName(user) ? `姓名: ${fullName(user)}` : null,
    `状态: ${user.isActive ? "启用" : "停用"}`,
    user.orders?.totalCount !== undefined
      ? `订单数: ${user.orders.totalCount}`
      : null,
    user.defaultShippingAddress?.city
      ? `城市: ${user.defaultShippingAddress.city}`
      : null,
    user.defaultShippingAddress?.phone
      ? `电话: ${user.defaultShippingAddress.phone}`
      : null,
  ]
    .filter(Boolean)
    .join("\n");
}

function orderSummary(order) {
  if (!order) return "";
  return [
    "Saleor 订单匹配",
    `订单号: #${order.number}`,
    `订单 ID: ${order.id}`,
    `状态: ${order.status}`,
    `支付: ${order.isPaid ? "已支付" : "未支付"} / ${order.paymentStatus || "-"}`,
    order.total?.gross ? `金额: ${formatMoney(order.total.gross)}` : null,
    order.userEmail ? `邮箱: ${order.userEmail}` : null,
    formatAddress(order.shippingAddress)
      ? `收货: ${formatAddress(order.shippingAddress)}`
      : null,
    order.lines?.length ? `商品:\n${orderLinesSummary(order.lines)}` : null,
  ]
    .filter(Boolean)
    .join("\n");
}

export class BridgeService {
  constructor({ chatwoot, saleor, store }) {
    this.chatwoot = chatwoot;
    this.saleor = saleor;
    this.store = store;
  }

  async ensureCustomerChat({ identifier, email, name }) {
    if (!identifier || !email) {
      throw new Error("identifier_and_email_required");
    }

    const contact = await this.chatwoot.upsertContact({
      identifier,
      email,
      name: name || email,
      customAttributes: compact({
        saleor_user_id: identifier,
        saleor_email: email,
      }),
    });

    await this.store.setContact(identifier, {
      chatwootContactId: contact.id,
      saleorUserId: identifier,
      email,
    });

    let conversation = this.store.getConversation(identifier);
    if (!conversation?.chatwootConversationId) {
      const created = await this.chatwoot.createConversation({
        contactId: contact.id,
        sourceId: `app:${identifier}`,
        customAttributes: {
          saleor_user_id: identifier,
          saleor_email: email,
        },
      });
      conversation = { chatwootConversationId: created.id };
      await this.store.setConversation(identifier, conversation);
    }

    return {
      contactId: contact.id,
      conversationId: conversation.chatwootConversationId,
    };
  }

  async syncSaleorUser(payload) {
    const user = payload?.user || payload;
    const email = user?.email?.toLowerCase();
    if (!email) return { skipped: true, reason: "missing_email" };

    const identifier = contactIdentifierFromSaleor({ user, email });
    const contact = await this.chatwoot.upsertContact({
      identifier,
      email,
      name: fullName(user) || email,
      customAttributes: compact({
        saleor_user_id: user.id,
        saleor_email: email,
      }),
    });

    await this.store.setContact(identifier, {
      chatwootContactId: contact.id,
      saleorUserId: user.id,
      email,
    });

    return { contactId: contact.id, identifier };
  }

  async syncSaleorOrder(payload) {
    const orderId = payload?.order?.id || payload?.id;
    if (!orderId) return { skipped: true, reason: "missing_order_id" };

    const order = await this.saleor.fetchOrder(orderId);
    if (!order) return { skipped: true, reason: "order_not_found" };

    const email = order.userEmail?.toLowerCase();
    if (!email) return { skipped: true, reason: "missing_order_email" };

    const identifier = email;
    const contact = await this.chatwoot.upsertContact({
      identifier,
      email,
      name: email,
      customAttributes: compact({
        saleor_email: email,
        last_order_number: order.number,
      }),
    });

    await this.store.setContact(identifier, {
      chatwootContactId: contact.id,
      email,
    });

    let conversation = this.store.getConversation(identifier);
    if (!conversation?.chatwootConversationId) {
      const created = await this.chatwoot.createConversation({
        contactId: contact.id,
        sourceId: `saleor:${order.id}`,
        customAttributes: compact({
          saleor_order_id: order.id,
          saleor_order_number: order.number,
        }),
      });
      conversation = { chatwootConversationId: created.id };
      await this.store.setConversation(identifier, conversation);
    }

    await this.chatwoot.sendPrivateNote(
      conversation.chatwootConversationId,
      orderSummary(order),
    );

    return {
      contactId: contact.id,
      conversationId: conversation.chatwootConversationId,
    };
  }

  async handleChatwootWebhook(body) {
    const event = body?.event;
    if (event !== "message_created") {
      return { skipped: true, reason: "ignored_event" };
    }

    const message = body?.message;
    if (!message || message.message_type !== "incoming") {
      return { skipped: true, reason: "not_incoming_message" };
    }

    const conversationId = message.conversation?.id;
    const contact =
      body?.contact ||
      message?.sender ||
      message?.conversation?.meta?.sender ||
      body?.conversation?.contact_inbox?.contact ||
      body?.conversation?.meta?.sender;

    const identifier = contact?.identifier;
    const email = contact?.email?.toLowerCase();
    if (!conversationId || (!identifier && !email)) {
      return { skipped: true, reason: "missing_contact" };
    }

    const key = identifier || email;
    let user = null;
    if (identifier?.startsWith("VXNlcjo")) {
      user = await this.saleor.fetchUserById(identifier);
    }
    if (!user && email) {
      user = await this.saleor.fetchUserByEmail(email);
    }

    const notes = [];
    if (user) notes.push(customerSummary(user));

    const orderNumber = extractOrderNumber(message.content || "");
    if (orderNumber) {
      notes.push(`客户提及订单号 #${orderNumber}，请在 Saleor 后台核对。`);
    }

    if (!notes.length) {
      return { skipped: true, reason: "no_context" };
    }

    await this.chatwoot.sendPrivateNote(conversationId, notes.join("\n\n"));
    await this.store.setContact(key, {
      chatwootContactId: contact.id,
      saleorUserId: user?.id,
      email: email || user?.email,
    });

    return { conversationId, matched: Boolean(user) };
  }

  async prepareOrderInquiry({ orderId, email, name }) {
    if (!orderId || !email) {
      throw new Error("order_id_and_email_required");
    }

    const normalizedEmail = email.toLowerCase();
    const order = await this.saleor.fetchOrder(orderId);
    if (!order) {
      throw new Error("order_not_found");
    }

    const session = await this.ensureCustomerChat({
      identifier: normalizedEmail,
      email: normalizedEmail,
      name: name || normalizedEmail,
    });

    const noteParts = [orderSummary(order)];
    const orderEmail = order.userEmail?.toLowerCase();
    if (orderEmail && orderEmail !== normalizedEmail) {
      noteParts.push(`下单客户邮箱: ${order.userEmail}`);
    }
    await this.chatwoot.sendPrivateNote(
      session.conversationId,
      noteParts.join("\n\n"),
    );

    return {
      orderId: order.id,
      orderNumber: order.number,
      conversationId: session.conversationId,
      draftText: `我想咨询订单 #${order.number}，问题是：`,
    };
  }

  async sendInquiryMessage({ email, conversationId, content }) {
    const trimmed = String(content || "").trim();
    if (!trimmed) {
      throw new Error("content_required");
    }

    const normalizedEmail = email?.toLowerCase();
    let convId = conversationId;
    if (!convId && normalizedEmail) {
      convId = this.store.getConversation(normalizedEmail)?.chatwootConversationId;
    }
    if (!convId) {
      throw new Error("conversation_not_found");
    }

    await this.chatwoot.sendIncomingMessage(convId, trimmed);
    return { conversationId: convId };
  }

  async handleSaleorWebhook(body) {
    const eventType = body?.event || body?.__typename || body?.type;
    const payload = body?.payload || body;

    if (eventType?.includes("ORDER")) {
      return this.syncSaleorOrder(payload);
    }
    if (eventType?.includes("CUSTOMER")) {
      return this.syncSaleorUser(payload);
    }

    return { skipped: true, reason: "ignored_event", eventType };
  }
}

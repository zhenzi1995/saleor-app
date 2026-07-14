export class SaleorClient {
  constructor({ apiUrl, appToken }) {
    this.apiUrl = apiUrl;
    this.appToken = appToken;
  }

  async query(document, variables = {}, token = this.appToken) {
    const response = await fetch(this.apiUrl, {
      method: "POST",
      headers: {
        "content-type": "application/json",
        authorization: `Bearer ${token}`,
      },
      body: JSON.stringify({ query: document, variables }),
    });

    const payload = await response.json();
    if (!response.ok || payload.errors?.length) {
      const message =
        payload.errors?.map((e) => e.message).join("; ") ||
        response.statusText;
      throw new Error(`Saleor query failed: ${message}`);
    }
    return payload.data;
  }

  async fetchMe(accessToken) {
    const data = await this.query(
      `query Me {
        me {
          id
          email
          firstName
          lastName
          isActive
        }
      }`,
      {},
      accessToken,
    );
    return data.me;
  }

  async fetchOrder(id) {
    const data = await this.query(
      `query Order($id: ID!) {
        order(id: $id) {
          id
          number
          status
          isPaid
          paymentStatus
          userEmail
          total { gross { amount currency } }
          shippingAddress {
            firstName lastName phone streetAddress1 streetAddress2 city postalCode
            country { country }
          }
          lines {
            productName variantName quantity
            unitPrice { gross { amount currency } }
          }
        }
      }`,
      { id },
    );
    return data.order;
  }

  async fetchUserByEmail(email) {
    const data = await this.query(
      `query Users($email: String!) {
        customers(first: 1, filter: { search: $email }) {
          edges {
            node {
              id
              email
              firstName
              lastName
              isActive
              orders(first: 1) { totalCount }
              defaultShippingAddress {
                city phone
              }
            }
          }
        }
      }`,
      { email },
    );
    return data.customers?.edges?.[0]?.node || null;
  }

  /// 检查用户是否购买过指定商品（使用 staff token 跨用户查询）
  async hasUserPurchasedProduct(userId, productId) {
    const query = `
      query CheckPurchase($userId: ID!, $productId: ID!) {
        orders(first: 100, filter: { customer: $userId }) {
          edges {
            node {
              lines {
                variant {
                  product { id }
                }
              }
            }
          }
        }
      }
    `;
    const data = await this.query(query, { userId, productId });
    const orders = data.orders?.edges || [];
    return orders.some(({ node }) =>
      (node.lines || []).some(
        (line) => line.variant?.product?.id === productId,
      ),
    );
  }

  async fetchUserById(id) {
    const data = await this.query(
      `query User($id: ID!) {
        user(id: $id) {
          id
          email
          firstName
          lastName
          isActive
          orders(first: 1) { totalCount }
          defaultShippingAddress {
            city phone
          }
        }
      }`,
      { id },
    );
    return data.user;
  }

  async fetchChannels() {
    const data = await this.query(
      `query Channels {
        channels {
          id
          name
          slug
          isActive
          currencyCode
          defaultCountry {
            code
          }
        }
      }`,
    );
    return (data.channels || []).filter((channel) => channel.isActive !== false);
  }
}

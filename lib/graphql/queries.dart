// Saleor GraphQL 查询
// 参考: https://docs.saleor.io/api-reference

const shopQuery = r'''
query Shop {
  shop {
    name
    description
    headerText
    domain { host url }
  }
}
''';

const channelsQuery = r'''
query Channels {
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
}
''';

const meQuery = r'''
query Me {
  me {
    id
    email
    firstName
    lastName
    isStaff
    isActive
    avatar { url alt }
    userPermissions { code name }
    addresses {
      id
      firstName
      lastName
      companyName
      streetAddress1
      streetAddress2
      city
      postalCode
      phone
      countryArea
      isDefaultShippingAddress
      isDefaultBillingAddress
      country { code country }
    }
  }
}
''';

const productsQuery = r'''
query Products($first: Int!, $after: String, $channel: String!, $filter: ProductFilterInput, $languageCode: LanguageCodeEnum!) {
  products(first: $first, after: $after, channel: $channel, filter: $filter) {
    edges {
      node {
        id
        name
        translation(languageCode: $languageCode) {
          name
          description
        }
        slug
        description
        isAvailable
        thumbnail(size: 512) { url alt }
        category {
          id
          name
          slug
          translation(languageCode: $languageCode) { name }
        }
        pricing {
          priceRange {
            start { gross { amount currency } }
            stop { gross { amount currency } }
          }
        }
        variants {
          id
          name
          translation(languageCode: $languageCode) { name }
          sku
          quantityAvailable
          pricing { price { gross { amount currency } } }
        }
      }
      cursor
    }
    pageInfo { hasNextPage endCursor }
    totalCount
  }
}
''';

const productDetailQuery = r'''
query ProductDetail($slug: String!, $channel: String!, $languageCode: LanguageCodeEnum!) {
  product(slug: $slug, channel: $channel) {
    id
    name
    translation(languageCode: $languageCode) {
      name
      description
    }
    slug
    description
    isAvailable
    thumbnail(size: 1024) { url alt }
    category {
      name
      slug
      translation(languageCode: $languageCode) { name }
    }
    media { url alt type }
    variants {
      id
      name
      translation(languageCode: $languageCode) { name }
      sku
      quantityAvailable
      pricing { price { gross { amount currency } } }
    }
    pricing {
      priceRange {
        start { gross { amount currency } }
        stop { gross { amount currency } }
      }
    }
  }
}
''';

const myOrdersQuery = r'''
query MyOrders($first: Int!, $after: String) {
  me {
    orders(first: $first, after: $after) {
      edges {
        node {
          id
          number
          status
          created
          userEmail
          isPaid
          paymentStatus
          total { gross { amount currency } }
          lines {
            id
            productName
            variantName
            quantity
            unitPrice { gross { amount currency } }
            variant {
              product { id slug name }
            }
          }
          shippingAddress {
            firstName
            lastName
            streetAddress1
            city
            country { code country }
          }
        }
        cursor
      }
      pageInfo { hasNextPage endCursor }
      totalCount
    }
  }
}
''';

const ordersQuery = r'''
query Orders($first: Int!, $after: String) {
  orders(first: $first, after: $after, sortBy: { field: CREATED_AT, direction: DESC }) {
    edges {
      node {
        id
        number
        status
        created
        userEmail
        isPaid
        paymentStatus
        total { gross { amount currency } }
        lines {
          id
          productName
          variantName
          quantity
          unitPrice { gross { amount currency } }
          variant {
            product { id slug name }
          }
        }
        shippingAddress {
          firstName
          lastName
          streetAddress1
          city
          country { code country }
        }
      }
      cursor
    }
    pageInfo { hasNextPage endCursor }
    totalCount
  }
}
''';

const orderDetailQuery = r'''
query OrderDetail($id: ID!) {
  order(id: $id) {
    id
    number
    status
    created
    userEmail
    isPaid
    paymentStatus
    subtotal { gross { amount currency } }
    shippingPrice { gross { amount currency } }
    total { gross { amount currency } }
    lines {
      id
      productName
      variantName
      quantity
      unitPrice { gross { amount currency } }
      thumbnail { url alt }
	      variant {
	        product { id slug name }
	      }
	    }
    shippingAddress {
      firstName
      lastName
      streetAddress1
      streetAddress2
      city
      postalCode
      country { code country }
      phone
    }
    billingAddress {
      firstName
      lastName
      streetAddress1
      city
      country { code country }
    }
    events {
      date
      type
      message
    }
  }
}
''';

const customersQuery = r'''
query Customers($first: Int!, $after: String, $search: String) {
  customers(first: $first, after: $after, filter: { search: $search }) {
    edges {
      node {
        id
        email
        firstName
        lastName
        isActive
        dateJoined
        lastLogin
        orders { totalCount }
        defaultShippingAddress {
          city
          country { country }
        }
      }
      cursor
    }
    pageInfo { hasNextPage endCursor }
    totalCount
  }
}
''';

const categoriesQuery = r'''
query Categories($first: Int!) {
  categories(first: $first) {
    edges {
      node {
        id
        name
        slug
        products { totalCount }
        backgroundImage { url alt }
      }
    }
  }
}
''';

const checkoutQuery = r'''
query Checkout($id: ID!) {
  checkout(id: $id) {
    id
    email
    isShippingRequired
    subtotalPrice { gross { amount currency } }
    shippingPrice { gross { amount currency } }
    totalPrice { gross { amount currency } }
    deliveryMethod { ... on ShippingMethod { id name } }
    availablePaymentGateways { id name }
    shippingMethods { id name active price { amount currency } }
    lines {
      id
      quantity
      unitPrice { gross { amount currency } }
      totalPrice { gross { amount currency } }
      variant {
        id
        name
        product { name thumbnail { url } }
      }
    }
  }
}
''';

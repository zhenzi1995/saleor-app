// Saleor GraphQL 变更
// 参考: https://docs.saleor.io/api-usage/authentication

const tokenCreateMutation = r'''
mutation TokenCreate($email: String!, $password: String!) {
  tokenCreate(email: $email, password: $password) {
    token
    refreshToken
    csrfToken
    user {
      id
      email
      firstName
      lastName
      isStaff
    }
    errors {
      field
      message
      code
    }
  }
}
''';

const tokenRefreshMutation = r'''
mutation TokenRefresh($refreshToken: String!) {
  tokenRefresh(refreshToken: $refreshToken) {
    token
    refreshToken
    errors { field message code }
  }
}
''';

const accountUpdateMutation = r'''
mutation AccountUpdate($input: AccountInput!) {
  accountUpdate(input: $input) {
    user {
      id
      email
      firstName
      lastName
    }
    errors { field message code }
  }
}
''';

const accountAddressCreateMutation = r'''
mutation AccountAddressCreate($input: AddressInput!, $type: AddressTypeEnum) {
  accountAddressCreate(input: $input, type: $type) {
    address {
      id
      firstName
      lastName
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
    errors { field message code }
  }
}
''';

const accountAddressUpdateMutation = r'''
mutation AccountAddressUpdate($id: ID!, $input: AddressInput!) {
  accountAddressUpdate(id: $id, input: $input) {
    address {
      id
      firstName
      lastName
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
    errors { field message code }
  }
}
''';

const accountAddressDeleteMutation = r'''
mutation AccountAddressDelete($id: ID!) {
  accountAddressDelete(id: $id) {
    address { id }
    errors { field message code }
  }
}
''';

const accountSetDefaultAddressMutation = r'''
mutation AccountSetDefaultAddress($id: ID!, $type: AddressTypeEnum!) {
  accountSetDefaultAddress(id: $id, type: $type) {
    user { id }
    errors { field message code }
  }
}
''';

const checkoutFragment = r'''
fragment CheckoutFields on Checkout {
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
''';

const checkoutCreateMutation =
    r'''
mutation CheckoutCreate($input: CheckoutCreateInput!) {
  checkoutCreate(input: $input) {
    checkout { ...CheckoutFields }
    errors { field message code }
  }
}
''' +
    checkoutFragment;

const checkoutLinesAddMutation =
    r'''
mutation CheckoutLinesAdd($id: ID!, $lines: [CheckoutLineInput!]!) {
  checkoutLinesAdd(id: $id, lines: $lines) {
    checkout { ...CheckoutFields }
    errors { field message code }
  }
}
''' +
    checkoutFragment;

const checkoutLinesUpdateMutation =
    r'''
mutation CheckoutLinesUpdate($id: ID!, $lines: [CheckoutLineUpdateInput!]!) {
  checkoutLinesUpdate(id: $id, lines: $lines) {
    checkout { ...CheckoutFields }
    errors { field message code }
  }
}
''' +
    checkoutFragment;

const checkoutLinesDeleteMutation =
    r'''
mutation CheckoutLinesDelete($id: ID!, $linesIds: [ID!]!) {
  checkoutLinesDelete(id: $id, linesIds: $linesIds) {
    checkout { ...CheckoutFields }
    errors { field message code }
  }
}
''' +
    checkoutFragment;

const checkoutEmailUpdateMutation =
    r'''
mutation CheckoutEmailUpdate($id: ID!, $email: String!) {
  checkoutEmailUpdate(id: $id, email: $email) {
    checkout { ...CheckoutFields }
    errors { field message code }
  }
}
''' +
    checkoutFragment;

const checkoutShippingAddressUpdateMutation =
    r'''
mutation CheckoutShippingAddressUpdate($id: ID!, $address: AddressInput!) {
  checkoutShippingAddressUpdate(id: $id, shippingAddress: $address) {
    checkout { ...CheckoutFields }
    errors { field message code }
  }
}
''' +
    checkoutFragment;

const checkoutBillingAddressUpdateMutation =
    r'''
mutation CheckoutBillingAddressUpdate($id: ID!, $address: AddressInput!) {
  checkoutBillingAddressUpdate(id: $id, billingAddress: $address) {
    checkout { ...CheckoutFields }
    errors { field message code }
  }
}
''' +
    checkoutFragment;

const checkoutDeliveryMethodUpdateMutation =
    r'''
mutation CheckoutDeliveryMethodUpdate($id: ID!, $deliveryMethodId: ID!) {
  checkoutDeliveryMethodUpdate(id: $id, deliveryMethodId: $deliveryMethodId) {
    checkout { ...CheckoutFields }
    errors { field message code }
  }
}
''' +
    checkoutFragment;

const transactionInitializeMutation = r'''
mutation TransactionInitialize($id: ID!, $gatewayId: String!) {
  transactionInitialize(
    id: $id
    paymentGateway: { id: $gatewayId, data: {} }
  ) {
    transaction { id }
    transactionEvent { type message }
    errors { field message code }
  }
}
''';

const checkoutCompleteMutation = r'''
mutation CheckoutComplete($id: ID!) {
  checkoutComplete(id: $id) {
    order { id number status }
    errors { field message code }
  }
}
''';

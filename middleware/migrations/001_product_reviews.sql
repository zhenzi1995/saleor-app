create table if not exists product_reviews (
  id text primary key,
  product_id text not null,
  product_slug text,
  product_name text,
  user_id text not null,
  user_email text not null,
  user_name text,
  order_id text,
  rating integer not null check (rating between 1 and 5),
  content text not null check (char_length(trim(content)) between 1 and 2000),
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  reject_reason text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists product_reviews_product_status_idx
  on product_reviews(product_id, status, created_at desc);

create index if not exists product_reviews_status_idx
  on product_reviews(status, created_at desc);

create unique index if not exists product_reviews_unique_user_product_order_idx
  on product_reviews(user_id, product_id, coalesce(order_id, ''));

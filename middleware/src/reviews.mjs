import crypto from "node:crypto";
import express from "express";

function clampLimit(value) {
  const parsed = Number(value || 20);
  if (!Number.isFinite(parsed)) return 20;
  return Math.min(Math.max(Math.floor(parsed), 1), 50);
}

function parseOffset(value) {
  const parsed = Number(value || 0);
  if (!Number.isFinite(parsed)) return 0;
  return Math.max(Math.floor(parsed), 0);
}

function extractBearer(req) {
  const header = req.get("authorization") || "";
  const match = header.match(/^Bearer\s+(.+)$/i);
  return match?.[1] || req.get("x-saleor-token") || "";
}

function displayName(user) {
  return [user?.firstName, user?.lastName].filter(Boolean).join(" ").trim();
}

function requireAdmin(req, adminSecret) {
  if (!adminSecret) return false;
  const provided =
    req.get("x-reviews-admin-secret") ||
    req.get("x-bridge-secret") ||
    req.query.secret;
  return provided === adminSecret;
}

function rowToReview(row) {
  return {
    id: row.id,
    productId: row.product_id,
    productSlug: row.product_slug,
    productName: row.product_name,
    userId: row.user_id,
    userEmail: row.user_email,
    userName: row.user_name,
    orderId: row.order_id,
    rating: row.rating,
    content: row.content,
    status: row.status,
    rejectReason: row.reject_reason,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

async function requireUser(req, saleor) {
  const token = extractBearer(req);
  if (!token) {
    const error = new Error("login_required");
    error.status = 401;
    throw error;
  }

  const user = await saleor.fetchMe(token);
  if (!user?.id || !user?.email) {
    const error = new Error("invalid_saleor_token");
    error.status = 401;
    throw error;
  }
  if (user.isActive === false) {
    const error = new Error("account_disabled");
    error.status = 403;
    throw error;
  }
  return user;
}

export function createReviewsRouter({ db, saleor, adminSecret }) {
  const router = express.Router();

  router.get("/app/products/:productId/reviews", async (req, res, next) => {
    try {
      const productId = req.params.productId;
      const limit = clampLimit(req.query.first);
      const offset = parseOffset(req.query.offset);

      const [reviews, summary] = await Promise.all([
        db.query(
          `select *
             from product_reviews
            where product_id = $1 and status = 'approved'
            order by created_at desc
            limit $2 offset $3`,
          [productId, limit, offset],
        ),
        db.query(
          `select count(*)::int as count,
                  coalesce(round(avg(rating)::numeric, 1), 0)::float as average_rating
             from product_reviews
            where product_id = $1 and status = 'approved'`,
          [productId],
        ),
      ]);

      const totalCount = summary.rows[0]?.count || 0;
      res.json({
        reviews: reviews.rows.map(rowToReview),
        summary: {
          totalCount,
          averageRating: summary.rows[0]?.average_rating || 0,
        },
        pageInfo: {
          limit,
          offset,
          hasNextPage: offset + reviews.rows.length < totalCount,
        },
      });
    } catch (error) {
      next(error);
    }
  });

  router.post("/app/products/:productId/reviews", async (req, res, next) => {
    try {
      const user = await requireUser(req, saleor);
      const productId = req.params.productId;
      const rating = Number(req.body?.rating);
      const content = String(req.body?.content || "").trim();
      const productSlug = String(req.body?.productSlug || "").trim() || null;
      const productName = String(req.body?.productName || "").trim() || null;
      const orderId = String(req.body?.orderId || "").trim() || null;

      if (!productId) {
        return res.status(400).json({ error: "product_id_required" });
      }
      if (!Number.isInteger(rating) || rating < 1 || rating > 5) {
        return res.status(400).json({ error: "rating_must_be_1_to_5" });
      }
      if (!content || content.length > 2000) {
        return res.status(400).json({ error: "content_length_invalid" });
      }

      // 验证用户是否购买过该商品
      const purchased = await saleor.hasUserPurchasedProduct(user.id, productId);
      if (!purchased) {
        return res.status(403).json({ error: "purchase_required" });
      }

      const id = crypto.randomUUID();
      const inserted = await db.query(
        `insert into product_reviews (
           id, product_id, product_slug, product_name,
           user_id, user_email, user_name, order_id,
           rating, content, status
         )
         values ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, 'pending')
         returning *`,
        [
          id,
          productId,
          productSlug,
          productName,
          user.id,
          user.email.toLowerCase(),
          displayName(user) || user.email,
          orderId,
          rating,
          content,
        ],
      );

      res.status(201).json({ review: rowToReview(inserted.rows[0]) });
    } catch (error) {
      if (error.code === "23505") {
        return res.status(409).json({ error: "review_already_exists" });
      }
      next(error);
    }
  });

  router.get("/admin/reviews", async (req, res, next) => {
    try {
      if (!requireAdmin(req, adminSecret)) {
        return res.status(401).json({ error: "invalid_admin_secret" });
      }

      const status = String(req.query.status || "").trim();
      const productId = String(req.query.productId || "").trim();
      const limit = clampLimit(req.query.first);
      const offset = parseOffset(req.query.offset);
      const filters = [];
      const params = [];

      if (status) {
        params.push(status);
        filters.push(`status = $${params.length}`);
      }
      if (productId) {
        params.push(productId);
        filters.push(`product_id = $${params.length}`);
      }

      params.push(limit, offset);
      const where = filters.length ? `where ${filters.join(" and ")}` : "";
      const result = await db.query(
        `select *
           from product_reviews
          ${where}
          order by created_at desc
          limit $${params.length - 1} offset $${params.length}`,
        params,
      );

      res.json({ reviews: result.rows.map(rowToReview) });
    } catch (error) {
      next(error);
    }
  });

  router.patch("/admin/reviews/:id", async (req, res, next) => {
    try {
      if (!requireAdmin(req, adminSecret)) {
        return res.status(401).json({ error: "invalid_admin_secret" });
      }

      const status = String(req.body?.status || "").trim();
      const rejectReason =
        String(req.body?.rejectReason || "").trim() || null;
      if (!["pending", "approved", "rejected"].includes(status)) {
        return res.status(400).json({ error: "invalid_status" });
      }

      const result = await db.query(
        `update product_reviews
            set status = $2,
                reject_reason = $3,
                updated_at = now()
          where id = $1
          returning *`,
        [req.params.id, status, rejectReason],
      );
      if (!result.rows[0]) return res.status(404).json({ error: "not_found" });
      res.json({ review: rowToReview(result.rows[0]) });
    } catch (error) {
      next(error);
    }
  });

  router.delete("/admin/reviews/:id", async (req, res, next) => {
    try {
      if (!requireAdmin(req, adminSecret)) {
        return res.status(401).json({ error: "invalid_admin_secret" });
      }
      const result = await db.query(
        "delete from product_reviews where id = $1 returning id",
        [req.params.id],
      );
      if (!result.rows[0]) return res.status(404).json({ error: "not_found" });
      res.json({ ok: true });
    } catch (error) {
      next(error);
    }
  });

  return router;
}

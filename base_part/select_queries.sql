-- 1. доступные блюда не дороже 500 рублей из ресторанов, принимающих заказы.
SELECT r.restaurant_name AS restaurant, c.category_name, b.dish_name, b.current_price
FROM dish b
JOIN restaurant r ON r.restaurant_id = b.restaurant_id
JOIN category c ON c.category_id = b.category_id
WHERE b.is_available = TRUE
    AND r.accepts_orders = TRUE
    AND b.current_price <= 500
ORDER BY b.current_price, b.dish_id;

-- 2. состав заказа №1: блюда, количество, цены и стоимость каждой позиции.
SELECT z.order_id, r.restaurant_name AS restaurant, b.dish_name, s.quantity, s.unit_price_at_order, s.quantity * s.unit_price_at_order AS line_total
FROM "order" z
JOIN restaurant r ON r.restaurant_id = z.restaurant_id
JOIN order_contents s ON s.order_id = z.order_id
JOIN dish b ON b.dish_id = s.dish_id
WHERE z.order_id = 1
ORDER BY s.order_item_id;

-- 3. оплаченные заказы, которые ещё нужно доставить.
SELECT z.order_id, c.full_name AS customer, z.order_status, p.payment_method, d.delivery_status, d.courier_id
FROM "order" z
JOIN client c ON c.customer_id = z.customer_id
JOIN payment p ON p.order_id = z.order_id
LEFT JOIN delivery d ON d.order_id = z.order_id
WHERE p.payment_status = 'оплачена' AND z.order_status IN ('принят', 'готовится', 'в пути') AND d.delivered_at IS NULL
ORDER BY z.placed_at, z.order_id;

-- 4. клиенты с двумя и более оплаченными доставленными заказами.
SELECT c.customer_id, c.full_name, COUNT(z.order_id) AS order_count, SUM(p.payment_amount) AS total_paid
FROM client c
JOIN "order" z ON z.customer_id = c.customer_id
JOIN payment p ON p.order_id = z.order_id
WHERE z.order_status = 'доставлен' AND p.payment_status = 'оплачена'
GROUP BY c.customer_id, c.full_name
HAVING COUNT(z.order_id) >= 2
ORDER BY total_paid DESC, c.customer_id;

-- 5. десять блюд с наибольшим количеством порций в доставленных заказах.
SELECT r.restaurant_name AS restaurant, b.dish_name, SUM(s.quantity) AS servings_sold
FROM order_contents s
JOIN dish b ON b.dish_id = s.dish_id
JOIN "order" z ON z.order_id = s.order_id
JOIN restaurant r ON r.restaurant_id = b.restaurant_id
WHERE z.order_status = 'доставлен'
GROUP BY b.dish_id, b.dish_name, r.restaurant_name
ORDER BY servings_sold DESC, b.dish_id
LIMIT 10;

-- 6. число отзывов и средняя оценка по всем ресторанам.
SELECT r.restaurant_id, r.restaurant_name, COUNT(v.review_id) AS review_count, AVG(v.rating) AS average_rating
FROM restaurant r
LEFT JOIN review v ON v.restaurant_id = r.restaurant_id
GROUP BY r.restaurant_id, r.restaurant_name
ORDER BY review_count DESC, average_rating DESC, r.restaurant_id;

-- 7. сколько доставок в пути у каждого курьера на смене.
SELECT k.courier_id, k.full_name, k.transport_type, COUNT(d.delivery_id) AS deliveries_in_transit
FROM courier k
LEFT JOIN delivery d ON d.courier_id = k.courier_id AND d.delivery_status = 'в пути'
WHERE k.is_on_shift = TRUE
GROUP BY k.courier_id, k.full_name, k.transport_type
ORDER BY deliveries_in_transit, k.courier_id;

-- 8. акции, доступные 5 декабря 2026 года для заказа на 1200 руб.
SELECT r.restaurant_name AS restaurant, a.promotion_name, a.discount_percent, a.min_order_amount
FROM promotion a
JOIN restaurant r ON r.restaurant_id = a.restaurant_id
WHERE a.is_active = TRUE
    AND r.accepts_orders = TRUE
    AND DATE '2026-12-05' BETWEEN a.start_date AND a.end_date
    AND a.min_order_amount <= 1200
ORDER BY a.discount_percent DESC, a.promotion_id;

-- 9. доставленные заказы с суммой выше среднего по доставленным заказам.
SELECT z.order_id, z.placed_at, r.restaurant_name AS restaurant, z.total_amount
FROM "order" z
JOIN restaurant r ON r.restaurant_id = z.restaurant_id
WHERE z.order_status = 'доставлен'
    AND z.total_amount > (
        SELECT AVG(total_amount)
        FROM "order"
        WHERE order_status = 'доставлен'
    )
ORDER BY z.total_amount DESC, z.order_id;

-- 10. доступные блюда дороже средней цены доступных блюд своей категории.
SELECT c.category_name, r.restaurant_name AS restaurant, b.dish_name, b.current_price
FROM dish b
JOIN category c ON c.category_id = b.category_id
JOIN restaurant r ON r.restaurant_id = b.restaurant_id
WHERE b.is_available = TRUE
    AND b.current_price > (
        SELECT AVG(s.current_price)
        FROM dish s
        WHERE s.category_id = b.category_id AND s.is_available = TRUE
    )
ORDER BY c.display_order, b.current_price DESC, b.dish_id;

-- 11. рестораны, которые сейчас принимают заказы и у которых пока нет ни одного доставленного заказа.
SELECT r.restaurant_id, r.restaurant_name, r.restaurant_address
FROM restaurant r
WHERE r.accepts_orders = TRUE
    AND NOT EXISTS (
        SELECT 1
        FROM "order" z
        WHERE z.restaurant_id = r.restaurant_id AND z.order_status = 'доставлен'
    )
ORDER BY r.restaurant_id;

-- 12. позиции доставленных заказов, цена которых отличается от текущей цены.
SELECT z.order_id, z.placed_at, b.dish_name, s.unit_price_at_order, b.current_price, b.current_price - s.unit_price_at_order AS price_change
FROM order_contents s
JOIN "order" z ON z.order_id = s.order_id
JOIN dish b ON b.dish_id = s.dish_id
WHERE z.order_status = 'доставлен' AND s.unit_price_at_order <> b.current_price
ORDER BY z.placed_at, z.order_id, s.order_item_id;

-- 13. до трёх самых популярных блюд каждого ресторана.
WITH sales AS (
    SELECT b.restaurant_id, b.dish_id, b.dish_name, SUM(s.quantity) AS servings_sold
    FROM dish b
    JOIN order_contents s ON s.dish_id = b.dish_id
    JOIN "order" z ON z.order_id = s.order_id
    WHERE z.order_status = 'доставлен'
    GROUP BY b.restaurant_id, b.dish_id, b.dish_name
),
ranked_dishes AS (
    SELECT
        p.restaurant_id,
        p.dish_name,
        p.servings_sold,
        ROW_NUMBER() OVER (
            PARTITION BY p.restaurant_id
            ORDER BY p.servings_sold DESC, p.dish_id
        ) AS dish_rank
    FROM sales p
)
SELECT r.restaurant_name AS restaurant, t.dish_name, t.servings_sold, t.dish_rank
FROM ranked_dishes t
JOIN restaurant r ON r.restaurant_id = t.restaurant_id
WHERE t.dish_rank <= 3
ORDER BY r.restaurant_id, t.dish_rank;

-- 14. накопленная сумма успешных оплат по заказам каждого ресторана.
SELECT
    r.restaurant_name AS restaurant,
    z.order_id,
    p.paid_at,
    p.payment_amount,
    SUM(p.payment_amount) OVER (
        PARTITION BY r.restaurant_id
        ORDER BY p.paid_at, p.payment_id
    ) AS running_total
FROM payment p
JOIN "order" z ON z.order_id = p.order_id
JOIN restaurant r ON r.restaurant_id = z.restaurant_id
WHERE p.payment_status = 'оплачена'
ORDER BY r.restaurant_id, p.paid_at, p.payment_id;

-- 15. как изменился чек клиента относительно его предыдущего доставленного заказа.
WITH order_totals AS (
    SELECT
        z.customer_id,
        z.order_id,
        z.placed_at,
        z.total_amount,
        LAG(z.total_amount) OVER (
            PARTITION BY z.customer_id
            ORDER BY z.placed_at, z.order_id
        ) AS previous_total
    FROM "order" z
    WHERE z.order_status = 'доставлен'
)
SELECT
    c.full_name,
    q.order_id,
    q.placed_at,
    q.total_amount,
    q.previous_total,
    q.total_amount - q.previous_total AS total_change
FROM order_totals q
JOIN client c ON c.customer_id = q.customer_id
WHERE q.previous_total IS NOT NULL
ORDER BY c.customer_id, q.placed_at, q.order_id;
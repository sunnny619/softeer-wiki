-- W1M3 Sakila 비즈니스 지표와 검증
-- 실행: mysql -u <사용자> -p sakila < mission.sql   (표로 보려면 -t 추가)
-- 환경: MySQL 8.4, sakila DB에 SELECT 권한만 있는 실습 사용자
-- 각 쿼리 앞의 SELECT '[번호]' 는 결과에서 문제를 구분하기 위한 표시다.

USE sakila;

-- ============================================================
-- 0. 데이터 확인
-- ============================================================

-- [0-1] 질문: 필요한 테이블 8개가 모두 있는가?
-- 테이블: information_schema.tables
SELECT '[0-1] tables' AS question;
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'sakila'
  AND table_name IN ('customer', 'rental', 'payment', 'inventory',
                     'film', 'film_category', 'category', 'store')
ORDER BY table_name;

-- [0-2] 질문: 테이블별 행 수는 몇인가?
-- 테이블: 위 8개
SELECT '[0-2] row counts' AS question;
SELECT 'customer' AS table_name, COUNT(*) AS row_count FROM customer
UNION ALL SELECT 'rental',        COUNT(*) FROM rental
UNION ALL SELECT 'payment',       COUNT(*) FROM payment
UNION ALL SELECT 'inventory',     COUNT(*) FROM inventory
UNION ALL SELECT 'film',          COUNT(*) FROM film
UNION ALL SELECT 'film_category', COUNT(*) FROM film_category
UNION ALL SELECT 'category',      COUNT(*) FROM category
UNION ALL SELECT 'store',         COUNT(*) FROM store;

-- [0-3] 질문: 연결 컬럼과 날짜 컬럼 중 NULL이 있는 컬럼은 무엇인가?
-- 테이블: 위 8개 (last_update 제외)
SELECT '[0-3] null counts' AS question;
SELECT 'customer.store_id' AS column_name, SUM(store_id IS NULL) AS null_count, COUNT(*) AS total_rows FROM customer
UNION ALL SELECT 'customer.address_id',       SUM(address_id IS NULL),           COUNT(*) FROM customer
UNION ALL SELECT 'customer.create_date',      SUM(create_date IS NULL),          COUNT(*) FROM customer
UNION ALL SELECT 'rental.inventory_id',       SUM(inventory_id IS NULL),         COUNT(*) FROM rental
UNION ALL SELECT 'rental.customer_id',        SUM(customer_id IS NULL),          COUNT(*) FROM rental
UNION ALL SELECT 'rental.staff_id',           SUM(staff_id IS NULL),             COUNT(*) FROM rental
UNION ALL SELECT 'rental.rental_date',        SUM(rental_date IS NULL),          COUNT(*) FROM rental
UNION ALL SELECT 'rental.return_date',        SUM(return_date IS NULL),          COUNT(*) FROM rental
UNION ALL SELECT 'payment.customer_id',       SUM(customer_id IS NULL),          COUNT(*) FROM payment
UNION ALL SELECT 'payment.staff_id',          SUM(staff_id IS NULL),             COUNT(*) FROM payment
UNION ALL SELECT 'payment.rental_id',         SUM(rental_id IS NULL),            COUNT(*) FROM payment
UNION ALL SELECT 'payment.payment_date',      SUM(payment_date IS NULL),         COUNT(*) FROM payment
UNION ALL SELECT 'inventory.film_id',         SUM(film_id IS NULL),              COUNT(*) FROM inventory
UNION ALL SELECT 'inventory.store_id',        SUM(store_id IS NULL),             COUNT(*) FROM inventory
UNION ALL SELECT 'film.language_id',          SUM(language_id IS NULL),          COUNT(*) FROM film
UNION ALL SELECT 'film.original_language_id', SUM(original_language_id IS NULL), COUNT(*) FROM film
UNION ALL SELECT 'film_category.film_id',     SUM(film_id IS NULL),              COUNT(*) FROM film_category
UNION ALL SELECT 'film_category.category_id', SUM(category_id IS NULL),          COUNT(*) FROM film_category
UNION ALL SELECT 'store.manager_staff_id',    SUM(manager_staff_id IS NULL),     COUNT(*) FROM store
UNION ALL SELECT 'store.address_id',          SUM(address_id IS NULL),           COUNT(*) FROM store;

-- [0-4] 쓰기 권한 확인 (에러가 나면 파일 실행이 멈추므로 주석으로 둔다)
-- MySQL CLI에서 따로 실행하면 두 문장 모두 ERROR 1142 (command denied)가 난다.
-- INSERT INTO category (name) VALUES ('test');
-- DELETE FROM payment WHERE payment_id = 1;

-- ============================================================
-- STEP 0. 진단 문제
-- ============================================================

-- [S0-1] 질문: 현재 활성 고객은 누구인가? (성, 이름 순)
-- 테이블: customer
SELECT '[S0-1] active customers' AS question;
SELECT customer_id, last_name, first_name
FROM customer
WHERE active = 1
ORDER BY last_name, first_name;

-- [S0-2] 질문: 대여료가 4 이상인 영화의 제목과 등급은?
-- 테이블: film
SELECT '[S0-2] rental_rate >= 4' AS question;
SELECT title, rating
FROM film
WHERE rental_rate >= 4
ORDER BY title;

-- [S0-3] 질문: 등급별 영화 수와 평균 대여료는?
-- 테이블: film
SELECT '[S0-3] films by rating' AS question;
SELECT rating,
       COUNT(*)                   AS film_count,
       ROUND(AVG(rental_rate), 2) AS avg_rental_rate
FROM film
GROUP BY rating
ORDER BY rating;

-- [S0-4] 질문: 고객은 각각 어느 매장 소속인가?
-- 테이블: customer, store
SELECT '[S0-4] customer and store' AS question;
SELECT c.first_name, c.last_name, c.email, s.store_id
FROM customer AS c
JOIN store AS s ON s.store_id = c.store_id
ORDER BY s.store_id, c.last_name, c.first_name;

-- [S0-5] 질문: 평균보다 대여료가 비싼 영화는?
-- 테이블: film
SELECT '[S0-5] above average rental_rate' AS question;
SELECT title, rental_rate
FROM film
WHERE rental_rate > (SELECT AVG(rental_rate) FROM film)
ORDER BY rental_rate DESC, title;

-- ============================================================
-- STEP 1. 다중 JOIN과 집계
-- ============================================================

-- [1-1] 질문: 어떤 카테고리가 많이 대여되고 매출이 높은가?
-- 테이블: category, film_category, inventory, rental, payment
-- JOIN 결과의 한 행: 대여 1건 (결제와 1:1) / 최종 한 행: 카테고리 1개
-- 결제가 없는 대여도 건수에 남도록 payment는 LEFT JOIN 한다.
SELECT '[1-1] category sales' AS question;
SELECT cat.name                    AS category_name,
       COUNT(DISTINCT r.rental_id) AS rental_count,
       SUM(p.amount)               AS total_sales
FROM category AS cat
JOIN film_category AS fc ON fc.category_id = cat.category_id
JOIN inventory AS i      ON i.film_id = fc.film_id
JOIN rental AS r         ON r.inventory_id = i.inventory_id
LEFT JOIN payment AS p   ON p.rental_id = r.rental_id
GROUP BY cat.category_id, cat.name
ORDER BY total_sales DESC;

-- [1-2] 질문: 한 번도 대여하지 않은 고객은 누구인가?
-- 테이블: customer, rental
SELECT '[1-2] customers without rental (0 rows expected)' AS question;
SELECT c.customer_id, c.first_name, c.last_name, c.email
FROM customer AS c
LEFT JOIN rental AS r ON r.customer_id = c.customer_id
WHERE r.rental_id IS NULL
ORDER BY c.customer_id;

-- [1-2 확인 A] 질문: 전체 고객 수와 대여 이력이 있는 고객 수가 같은가?
-- 테이블: customer, rental
SELECT '[1-2 check A] customer coverage' AS question;
SELECT (SELECT COUNT(*) FROM customer)                  AS all_customers,
       (SELECT COUNT(DISTINCT customer_id) FROM rental) AS customers_with_rental;

-- [1-2 확인 B] 질문: 같은 LEFT JOIN + IS NULL 패턴이 누락을 실제로 찾아내는가?
-- 테이블: film, inventory (재고가 하나도 없는 영화)
SELECT '[1-2 check B] same pattern on film/inventory' AS question;
SELECT COUNT(*) AS films_without_inventory
FROM film AS f
LEFT JOIN inventory AS i ON i.film_id = f.film_id
WHERE i.inventory_id IS NULL;

-- [1-3] 질문: 30회 이상 대여한 단골 고객은 누구이고 얼마를 결제했는가?
-- 테이블: customer, rental, payment
-- JOIN 결과의 한 행: 대여 1건 / 최종 한 행: 고객 1명
SELECT '[1-3] customers with 30+ rentals' AS question;
SELECT c.customer_id, c.first_name, c.last_name,
       COUNT(DISTINCT r.rental_id) AS rental_count,
       SUM(p.amount)               AS total_paid
FROM customer AS c
JOIN rental AS r       ON r.customer_id = c.customer_id
LEFT JOIN payment AS p ON p.rental_id = r.rental_id
GROUP BY c.customer_id, c.first_name, c.last_name
HAVING COUNT(DISTINCT r.rental_id) >= 30
ORDER BY rental_count DESC, total_paid DESC;

-- [1-4] 질문: 매장별 활성 고객 수, 전체 대여 건수, 총 매출은?
-- 테이블: store, customer, rental, payment
-- 매장 기준: 고객이 소속된 매장 (customer.store_id)
-- JOIN 결과의 한 행: 대여 1건 / 최종 한 행: 매장 1개
-- 대여와 매출에는 비활성 고객의 과거 거래도 포함한다.
SELECT '[1-4] store metrics (customer store)' AS question;
SELECT s.store_id,
       COUNT(DISTINCT CASE WHEN c.active = 1 THEN c.customer_id END) AS active_customers,
       COUNT(DISTINCT r.rental_id)                                   AS rental_count,
       SUM(p.amount)                                                 AS total_sales
FROM store AS s
LEFT JOIN customer AS c ON c.store_id = s.store_id
LEFT JOIN rental AS r   ON r.customer_id = c.customer_id
LEFT JOIN payment AS p  ON p.rental_id = r.rental_id
GROUP BY s.store_id
ORDER BY s.store_id;

-- [1-4 비교 A] 질문: DISTINCT 없이 활성 고객을 세면 얼마나 부풀려지는가?
-- 테이블: store, customer, rental, payment
SELECT '[1-4 compare A] without DISTINCT' AS question;
SELECT s.store_id,
       COUNT(CASE WHEN c.active = 1 THEN c.customer_id END)          AS without_distinct,
       COUNT(DISTINCT CASE WHEN c.active = 1 THEN c.customer_id END) AS with_distinct
FROM store AS s
LEFT JOIN customer AS c ON c.store_id = s.store_id
LEFT JOIN rental AS r   ON r.customer_id = c.customer_id
LEFT JOIN payment AS p  ON p.rental_id = r.rental_id
GROUP BY s.store_id
ORDER BY s.store_id;

-- [1-4 비교 B] 질문: 재고가 있는 매장 기준이면 대여와 매출이 어떻게 달라지는가?
-- 테이블: inventory, rental, payment
SELECT '[1-4 compare B] inventory store' AS question;
SELECT i.store_id,
       COUNT(DISTINCT r.rental_id) AS rental_count,
       SUM(p.amount)               AS total_sales
FROM inventory AS i
JOIN rental AS r       ON r.inventory_id = i.inventory_id
LEFT JOIN payment AS p ON p.rental_id = r.rental_id
GROUP BY i.store_id
ORDER BY i.store_id;

-- [1-4 비교 C] 질문: 소속 매장과 재고 매장이 다른 대여는 얼마나 되는가?
-- 테이블: rental, customer, inventory
SELECT '[1-4 compare C] customer store x inventory store' AS question;
SELECT c.store_id AS customer_store,
       i.store_id AS inventory_store,
       COUNT(*)   AS rental_count
FROM rental AS r
JOIN customer AS c  ON c.customer_id = r.customer_id
JOIN inventory AS i ON i.inventory_id = r.inventory_id
GROUP BY c.store_id, i.store_id
ORDER BY c.store_id, i.store_id;

-- ============================================================
-- STEP 2. 서브쿼리, CTE, 조건부 로직
-- ============================================================

-- [2-1] 질문: 고객이 평소보다 많이 결제한 내역은?
-- 테이블: payment
-- 최종 한 행: 결제 1건. 평균은 반올림하지 않은 값으로 비교하고 표시할 때만 반올림한다.
SELECT '[2-1] payments above customer average' AS question;
WITH customer_avg AS (          -- 한 행: 고객 1명
    SELECT customer_id, AVG(amount) AS avg_amount
    FROM payment
    GROUP BY customer_id
)
SELECT p.customer_id, p.payment_id, p.payment_date, p.amount,
       ROUND(ca.avg_amount, 2) AS customer_avg_amount
FROM payment AS p
JOIN customer_avg AS ca ON ca.customer_id = p.customer_id
WHERE p.amount > ca.avg_amount
ORDER BY p.customer_id, p.payment_date, p.payment_id;

-- [2-2] 질문: VIP / NORMAL / LIGHT 고객은 몇 명이고 매출은 얼마인가?
-- 테이블: customer, payment
-- 결제가 없는 고객은 0원으로 보고 LIGHT에 넣는다.
SELECT '[2-2] customer tiers' AS question;
WITH customer_total AS (        -- 한 행: 고객 1명
    SELECT c.customer_id, COALESCE(SUM(p.amount), 0) AS total_paid
    FROM customer AS c
    LEFT JOIN payment AS p ON p.customer_id = c.customer_id
    GROUP BY c.customer_id
),
customer_tier AS (              -- 한 행: 고객 1명
    SELECT customer_id, total_paid,
           CASE
               WHEN total_paid >= 150 THEN 'VIP'
               WHEN total_paid >= 75  THEN 'NORMAL'
               ELSE 'LIGHT'
           END AS tier
    FROM customer_total
)
SELECT tier,
       COUNT(*)        AS customer_count,
       SUM(total_paid) AS total_sales
FROM customer_tier
GROUP BY tier
ORDER BY FIELD(tier, 'VIP', 'NORMAL', 'LIGHT');

-- [2-3a] 질문: 월별 매출은 전월보다 얼마나 늘거나 줄었는가? (LAG 기본형)
-- 테이블: payment
-- month_gap이 1이 아니면 LAG가 가져온 값은 전월이 아니라 "결제가 있던 직전 달" 매출이다.
SELECT '[2-3a] monthly sales, plain LAG' AS question;
WITH monthly_sales AS (         -- 한 행: 결제가 있는 월 1개
    SELECT DATE_FORMAT(payment_date, '%Y-%m-01') AS month_start,
           SUM(amount)                           AS sales
    FROM payment
    GROUP BY DATE_FORMAT(payment_date, '%Y-%m-01')
)
SELECT LEFT(month_start, 7)                                          AS sales_month,
       sales,
       LAG(sales) OVER (ORDER BY month_start)                        AS prev_row_sales,
       sales - LAG(sales) OVER (ORDER BY month_start)                AS diff,
       TIMESTAMPDIFF(MONTH, LAG(month_start) OVER (ORDER BY month_start), month_start) AS month_gap
FROM monthly_sales
ORDER BY month_start;

-- [2-3b] 질문: 결제가 없는 달까지 채우면 전월 대비 증감액은? (최종 지표)
-- 테이블: payment
-- 달력 CTE로 빈 달을 만들고 매출 0으로 채운다. 첫 달의 전월 값은 NULL로 둔다.
SELECT '[2-3b] monthly sales, calendar filled' AS question;
WITH RECURSIVE monthly_sales AS (   -- 한 행: 결제가 있는 월 1개
    SELECT CAST(DATE_FORMAT(payment_date, '%Y-%m-01') AS DATE) AS month_start,
           SUM(amount)                                         AS sales
    FROM payment
    GROUP BY CAST(DATE_FORMAT(payment_date, '%Y-%m-01') AS DATE)
),
calendar AS (                       -- 한 행: 첫 달부터 마지막 달까지의 월 1개
    SELECT MIN(month_start) AS month_start, MAX(month_start) AS last_month
    FROM monthly_sales
    UNION ALL
    SELECT month_start + INTERVAL 1 MONTH, last_month
    FROM calendar
    WHERE month_start < last_month
),
filled AS (                         -- 한 행: 월 1개
    SELECT cal.month_start,
           COALESCE(ms.sales, 0)  AS sales,
           ms.month_start IS NULL AS is_empty_month
    FROM calendar AS cal
    LEFT JOIN monthly_sales AS ms ON ms.month_start = cal.month_start
)
SELECT DATE_FORMAT(month_start, '%Y-%m')              AS sales_month,
       sales,
       LAG(sales) OVER (ORDER BY month_start)         AS prev_month_sales,
       sales - LAG(sales) OVER (ORDER BY month_start) AS diff,
       is_empty_month
FROM filled
ORDER BY month_start;

CREATE TABLE client (
    customer_id INT PRIMARY KEY,
    full_name VARCHAR(150) NOT NULL,
    phone VARCHAR(20) NOT NULL,
    email VARCHAR(250),
    registration_date DATE NOT NULL,
    bonus_points INT NOT NULL CHECK (bonus_points >= 0)
);

CREATE TABLE restaurant (
    restaurant_id INT PRIMARY KEY,
    restaurant_name VARCHAR(150) NOT NULL,
    restaurant_address VARCHAR(250) NOT NULL,
    phone VARCHAR(20) NOT NULL,
    restaurant_rating NUMERIC(3,2) CHECK (restaurant_rating BETWEEN 1 AND 5),
    opening_time TIME NOT NULL,
    closing_time TIME NOT NULL,
    accepts_orders BOOLEAN NOT NULL
);

CREATE TABLE category (
    category_id INT PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL,
    category_description VARCHAR(500),
    display_order INT NOT NULL CHECK (display_order > 0)
);

CREATE TABLE courier (
    courier_id INT PRIMARY KEY,
    full_name VARCHAR(150) NOT NULL,
    phone VARCHAR(20) NOT NULL,
    transport_type VARCHAR(50) NOT NULL,
    courier_rating NUMERIC(3,2) CHECK (courier_rating BETWEEN 1 AND 5),
    is_on_shift BOOLEAN NOT NULL,
    hire_date DATE NOT NULL
);

CREATE TABLE address (
    address_id INT PRIMARY KEY,
    customer_id INT NOT NULL REFERENCES client (customer_id),
    city VARCHAR(100) NOT NULL,
    street VARCHAR(150) NOT NULL,
    house_number VARCHAR(30) NOT NULL,
    apartment_number VARCHAR(12),
    entrance VARCHAR(12),
    floor INT,
    intercom_code VARCHAR(30)
);

CREATE TABLE review (
    review_id INT PRIMARY KEY,
    customer_id INT NOT NULL REFERENCES client (customer_id),
    restaurant_id INT NOT NULL REFERENCES restaurant (restaurant_id),
    rating INT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    review_text VARCHAR(2000),
    published_at TIMESTAMP NOT NULL
);

CREATE TABLE promotion (
    promotion_id INT PRIMARY KEY,
    restaurant_id INT NOT NULL REFERENCES restaurant (restaurant_id),
    promotion_name VARCHAR(150) NOT NULL,
    promotion_terms VARCHAR(1000) NOT NULL,
    discount_percent NUMERIC(5,2) NOT NULL CHECK (discount_percent > 0 AND discount_percent <= 100),
    min_order_amount NUMERIC(10,2) NOT NULL CHECK (min_order_amount >= 0),
    start_date DATE NOT NULL,
    end_date DATE NOT NULL CHECK (end_date >= start_date),
    is_active BOOLEAN NOT NULL
);

CREATE TABLE "order" (
    order_id INT PRIMARY KEY,
    customer_id INT NOT NULL REFERENCES client (customer_id),
    restaurant_id INT NOT NULL REFERENCES restaurant (restaurant_id),
    placed_at TIMESTAMP NOT NULL,
    order_status VARCHAR(30) NOT NULL,
    items_subtotal NUMERIC(10,2) NOT NULL CHECK (items_subtotal >= 0),
    discount_amount NUMERIC(10,2) NOT NULL CHECK (discount_amount BETWEEN 0 AND items_subtotal),
    total_amount NUMERIC(10,2) NOT NULL CHECK (total_amount >= 0),
    cutlery_set_count INT NOT NULL CHECK (cutlery_set_count >= 0)
);

CREATE TABLE dish (
    dish_id INT PRIMARY KEY,
    restaurant_id INT NOT NULL REFERENCES restaurant (restaurant_id),
    category_id INT NOT NULL REFERENCES category (category_id),
    dish_name VARCHAR(150) NOT NULL,
    ingredients VARCHAR(1000),
    weight_grams INT NOT NULL CHECK (weight_grams > 0),
    calories_kcal INT CHECK (calories_kcal >= 0),
    current_price NUMERIC(10,2) NOT NULL CHECK (current_price >= 0),
    previous_price NUMERIC(10,2) CHECK (previous_price >= 0),
    price_change_date DATE,
    is_available BOOLEAN NOT NULL
);

CREATE TABLE order_contents (
    order_item_id INT PRIMARY KEY,
    order_id INT NOT NULL REFERENCES "order" (order_id),
    dish_id INT NOT NULL REFERENCES dish (dish_id),
    quantity INT NOT NULL CHECK (quantity > 0),
    unit_price_at_order NUMERIC(10,2) NOT NULL CHECK (unit_price_at_order >= 0)
);

CREATE TABLE delivery (
    delivery_id INT PRIMARY KEY,
    order_id INT NOT NULL UNIQUE REFERENCES "order" (order_id),
    courier_id INT REFERENCES courier (courier_id),
    address_id INT NOT NULL REFERENCES address (address_id),
    delivery_status VARCHAR(30) NOT NULL,
    delivery_fee NUMERIC(10,2) NOT NULL CHECK (delivery_fee >= 0),
    courier_assigned_at TIMESTAMP,
    delivered_at TIMESTAMP CHECK (delivered_at >= courier_assigned_at),
    delivery_instructions VARCHAR(500)
);

CREATE TABLE payment (
    payment_id INT PRIMARY KEY,
    order_id INT NOT NULL UNIQUE REFERENCES "order" (order_id),
    payment_method VARCHAR(30) NOT NULL,
    payment_amount NUMERIC(10,2) NOT NULL CHECK (payment_amount >= 0),
    payment_status VARCHAR(30) NOT NULL,
    paid_at TIMESTAMP,
    transaction_id VARCHAR(100)
);
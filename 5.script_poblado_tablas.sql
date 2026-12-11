-- 1. Usuarios (contraseña VARCHAR(9) -> máximo 9 caracteres)
-- ---------------------------------------------------------------------
INSERT INTO usuarios (email, contraseña) VALUES
('ana@mail.com',      'Bigotes1'),   -- 1 cliente  (E1, E3, E5)
('pablo@mail.com',    'Firulais'),   -- 2 cliente  (E2, E4)
('marta@mail.com',    'Michina7'),   -- 3 cliente
('lucia@mail.com',    'Pelusa22'),   -- 4 cliente
('javier@mail.com',   'Toby2026'),   -- 5 cliente
('luis@petgoo.com',   'Canela99'),   -- 6 empleado (E1)
('carmen@petgoo.com', 'Luna4ever');  -- 7 empleado

-- ---------------------------------------------------------------------
-- 2. Clientes (RI-6.1.2: nombre, apellido, teléfono)
-- ---------------------------------------------------------------------
INSERT INTO clientes (usuarioId, nombre, apellido, telefono) VALUES
(1, 'Ana',    'García',  '600111222'),
(2, 'Pablo',  'Ruiz',    '611222333'),
(3, 'Marta',  'López',   '622333444'),
(4, 'Lucía',  'Ortega',  '633444555'),
(5, 'Javier', 'Romero',  '644555666');

-- ---------------------------------------------------------------------
-- 3. Empleados
-- ---------------------------------------------------------------------
INSERT INTO empleados (usuarioId, codigo) VALUES
(6, 'EMP-01'),  -- Luis Pérez
(7, 'EMP-02');  -- Carmen Vidal

-- ---------------------------------------------------------------------
-- 4. Direcciones
-- Ana tiene 3 direcciones con CP 41004: justo en el límite de RN-004
-- Javier tiene direcciones en dos ciudades distintas (PA-6.4.6)
-- ---------------------------------------------------------------------
INSERT INTO direcciones (calle, codigo_postal, provincia, ciudad, clienteId) VALUES
('Calle Sierpes, 10',              '41004', 'Sevilla', 'Sevilla', 1), -- 1 (E1)
('Calle Cuna, 22',                 '41004', 'Sevilla', 'Sevilla', 1), -- 2
('Plaza del Salvador, 3',          '41004', 'Sevilla', 'Sevilla', 1), -- 3
('Calle Betis, 5',                 '41010', 'Sevilla', 'Sevilla', 2), -- 4 (E2)
('Avenida de la Constitución, 18', '41001', 'Sevilla', 'Sevilla', 3), -- 5
('Calle Feria, 40',                '41003', 'Sevilla', 'Sevilla', 4), -- 6
('Avenida de la Palmera, 12',      '41012', 'Sevilla', 'Sevilla', 5), -- 7
('Calle Ancha, 8',                 '11001', 'Cádiz',   'Cádiz',   5); -- 8

-- ---------------------------------------------------------------------
-- 5. Categorías: alimentación, accesorios e higiene (apdo. 1) con subcategorías
-- ---------------------------------------------------------------------
INSERT INTO categorias (nombre, descripcion, categoria_padre_id) VALUES
('Alimentación',      'Comida para perros, gatos y otras mascotas', NULL), -- 1 (E6)
('Accesorios',        'Juguetes, collares y correas',               NULL), -- 2
('Higiene',           'Cuidado e higiene de la mascota',            NULL), -- 3
('Pienso seco',       'Pienso en saco para todas las edades',       1),    -- 4 (E1, E6)
('Comida húmeda',     'Latas y patés',                              1),    -- 5 (E6)
('Snacks',            'Premios y chucherías',                       1),    -- 6
('Juguetes',          'Para morder, perseguir y jugar',             2),    -- 7 (E2)
('Collares y correas','Paseo seguro y cómodo',                      2),    -- 8
('Champús y cepillos','Baño y cuidado del pelo',                    3),    -- 9 (E3)
('Antiparasitarios',  'Protección contra pulgas y garrapatas',      3);    -- 10 (E4)

-- ---------------------------------------------------------------------
-- 6. Productos (RI-1.1.1; imagen opcional -> PA-1.1.2 / PA-3.1.3)
-- ---------------------------------------------------------------------
INSERT INTO productos (nombre, descripcion, precio, imagen, stock, categoria_id) VALUES
('Pienso seco adulto',            'Saco de 12 kg para perro adulto',          45.90, 'img/pienso_adulto.jpg', 10, 4),  -- 1  (E1)
('Pienso Pequeños Mordiscos',     'Pienso para cachorros de raza pequeña',    32.50, 'img/pienso_cachorro.jpg',15, 4), -- 2
('Latas de pollo',                'Lata de 400 g de pollo con arroz',          1.80, NULL,                    50, 5),  -- 3  (E6)
('Paté de salmón para gatos',     'Tarrina de 85 g',                           2.40, 'img/pate_salmon.jpg',   60, 5),  -- 4
('Huesitos de cordero',           'Bolsa de premios masticables',              4.95, NULL,                    40, 6),  -- 5
('Juguete mordedor',              'Mordedor de caucho resistente',            10.00, 'img/mordedor.jpg',      20, 7),  -- 6  (E2)
('Ratón de catnip',               'Ratón de tela relleno de hierba gatera',    3.50, NULL,                    35, 7),  -- 7
('Pelota chillona',               'Pelota de látex que suena al morderla',     5.25, 'img/pelota.jpg',        25, 7),  -- 8
('Correa extensible 5 m',         'Correa retráctil para perros hasta 25 kg', 18.90, 'img/correa.jpg',         8, 8),  -- 9
('Collar reflectante',            'Collar ajustable con banda reflectante',    9.95, NULL,                    12, 8),  -- 10
('Champú de avena',               'Champú suave para pieles sensibles',        7.80, 'img/champu.jpg',        30, 9),  -- 11
('Cepillo para perros',           'Cepillo de púas para pelo largo',          15.00, NULL,                    12, 9),  -- 12 (E3)
('Collar antipulgas',             'Protección de 8 meses',                    12.00, 'img/antipulgas.jpg',     3, 10), -- 13 (E4, poco stock)
('Pipetas antiparasitarias (x3)', 'Pack de 3 pipetas para perro mediano',     21.00, NULL,                     0, 10); -- 14 (sin stock)

-- ---------------------------------------------------------------------
-- 7. Pedidos
-- Se insertan PAGADOS y sin fecha_envio (el trigger RN-003 exige fecha_pago).
-- Los enviados se marcan después con UPDATE para que salte RN-005.
-- Cada pedido: una sola categoría (RN-002) y ≤ 100 €/mes por cliente (RN-003).
-- precio_total = suma de cantidad × precio_unitario (PA-2.1.3).
-- estado_enum es columna generada: NO se inserta.
-- ---------------------------------------------------------------------
INSERT INTO pedidos (fecha_envio, fecha_pago, fecha_cancelacion, metodo_pago, precio_total, empleado_id, direccion_id) VALUES
(NULL, '2026-10-20 10:00:00', NULL,                  'tarjeta',       91.80, 1, 1), -- 1  Ana    E1 (Pienso seco)
(NULL, '2026-10-21 12:30:00', NULL,                  'paypal',        30.00, 1, 4), -- 2  Pablo  E2 (Juguetes)
(NULL, '2026-09-05 18:15:00', NULL,                  'Bizum',         31.20, 2, 2), -- 3  Ana    (Champús y cepillos)
(NULL, '2026-11-03 09:45:00', '2026-11-04 11:00:00', 'tarjeta',       28.85, 2, 3), -- 4  Ana    CANCELADO (PA-2.3.3)
(NULL, '2026-11-10 17:20:00', NULL,                  'transferencia', 29.70, 1, 1), -- 5  Ana    (Snacks)
(NULL, '2026-11-18 20:05:00', NULL,                  'paypal',        67.20, 2, 5), -- 6  Marta  (Comida húmeda)
(NULL, '2026-12-02 13:40:00', NULL,                  'Bizum',         24.50, 1, 6), -- 7  Lucía  (Juguetes)
(NULL, '2026-12-05 16:10:00', NULL,                  'tarjeta',       24.00, 2, 7), -- 8  Javier (Antiparasitarios)
(NULL, '2026-11-25 11:25:00', NULL,                  'tarjeta',       65.00, 1, 8), -- 9  Javier (Pienso seco, Cádiz)
(NULL, '2026-12-09 19:00:00', NULL,                  'Bizum',         72.00, 2, 4); -- 10 Pablo  (Comida húmeda)

-- ---------------------------------------------------------------------
-- 8. Líneas de pedido (RI-2.1.2)
-- ---------------------------------------------------------------------
INSERT INTO linea_pedidos (pedido_id, producto_id, cantidad, precio_unitario) VALUES
(1,  1,  2, 45.90),  -- E1: 2 sacos de pienso         -> 91.80 (Ana oct: 91.80 €)
(2,  6,  3, 10.00),  -- E2: 3 juguetes mordedores     -> 30.00
(3, 11,  4,  7.80),  -- Champú de avena x4            -> 31.20
(4,  9,  1, 18.90),  -- Correa extensible
(4, 10,  1,  9.95),  -- Collar reflectante            -> 28.85 (cancelado, no cuenta)
(5,  5,  6,  4.95),  -- Huesitos de cordero x6        -> 29.70
(6,  3, 24,  1.80),  -- Latas de pollo x24
(6,  4, 10,  2.40),  -- Paté de salmón x10            -> 67.20
(7,  7,  4,  3.50),  -- Ratón de catnip x4
(7,  8,  2,  5.25),  -- Pelota chillona x2            -> 24.50
(8, 13,  2, 12.00),  -- Collar antipulgas x2 (stock 3)-> 24.00
(9,  2,  2, 32.50),  -- Pienso cachorro x2            -> 65.00
(10, 4, 30,  2.40);  -- Paté de salmón x30            -> 72.00

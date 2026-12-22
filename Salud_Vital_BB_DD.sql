BEGIN;

CREATE TABLE paciente (
    id_paciente SERIAL PRIMARY KEY,
    identificacion_paciente VARCHAR(20) NOT NULL UNIQUE
        CHECK (TRIM(identificacion_paciente) <> ''),
    nombre VARCHAR(70) NOT NULL CHECK (TRIM(nombre) <> ''),
    apellidos VARCHAR(80) NOT NULL CHECK (TRIM(apellidos) <> ''),
    fecha_nacimiento DATE NOT NULL CHECK (fecha_nacimiento<=CURRENT_DATE),
    direccion_paciente VARCHAR(160),
    correo_paciente VARCHAR(150)
);

CREATE TABLE telefono_paciente (
    id_paciente INTEGER REFERENCES paciente ON DELETE CASCADE,
    telefono VARCHAR(20) CHECK (TRIM(telefono) <> ''),
    PRIMARY KEY(id_paciente,telefono)
);

CREATE TABLE aseguradora (
    id_aseguradora SERIAL PRIMARY KEY,
    nombre VARCHAR(120) NOT NULL UNIQUE CHECK (TRIM(nombre) <> '')
);

CREATE TABLE afiliado (
    id_paciente INTEGER PRIMARY KEY REFERENCES paciente ON DELETE CASCADE,
    id_aseguradora INTEGER NOT NULL REFERENCES aseguradora,
    regimen VARCHAR(40) NOT NULL CHECK (TRIM(regimen) <> ''),
    numero_afiliacion VARCHAR(40) NOT NULL CHECK (TRIM(numero_afiliacion) <> '')
);

CREATE TABLE particular (
    id_paciente INTEGER PRIMARY KEY REFERENCES paciente ON DELETE CASCADE,
    metodo_pago_habitual VARCHAR(40),
    observaciones VARCHAR(300)
);

CREATE TABLE convenio (
    id_convenio SERIAL PRIMARY KEY,
    empresa VARCHAR(120) NOT NULL CHECK (TRIM(empresa) <> ''),
    porcentaje_descuento NUMERIC(5,2)
        CHECK (porcentaje_descuento BETWEEN 0 AND 100)
);

CREATE TABLE beneficio_convenio (
    id_convenio INTEGER REFERENCES convenio ON DELETE CASCADE,
    beneficio VARCHAR(180) CHECK (TRIM(beneficio) <> ''),
    PRIMARY KEY(id_convenio,beneficio)
);

CREATE TABLE paciente_convenio (
    id_paciente INTEGER PRIMARY KEY REFERENCES paciente ON DELETE CASCADE,
    id_convenio INTEGER NOT NULL REFERENCES convenio,
    codigo_empresa VARCHAR(40) NOT NULL CHECK (TRIM(codigo_empresa) <> ''),
    cargo VARCHAR(80)
);

CREATE TABLE especialidad (
    id_especialidad SERIAL PRIMARY KEY,
    nombre_especialidad VARCHAR(100) NOT NULL UNIQUE
        CHECK (TRIM(nombre_especialidad) <> '')
);

CREATE TABLE medico (
    id_medico SERIAL PRIMARY KEY,
    identificacion_medico VARCHAR(20) NOT NULL UNIQUE
        CHECK (TRIM(identificacion_medico) <> ''),
    nombre VARCHAR(70) NOT NULL CHECK (TRIM(nombre) <> ''),
    apellidos VARCHAR(80) NOT NULL CHECK (TRIM(apellidos) <> ''),
    registro_medico VARCHAR(35) NOT NULL UNIQUE
        CHECK (TRIM(registro_medico) <> ''),
    telefono_medico VARCHAR(20),
    id_especialidad INTEGER NOT NULL REFERENCES especialidad
);

CREATE TABLE horario (
    id_medico INTEGER REFERENCES medico,
    dia_semana SMALLINT CHECK (dia_semana BETWEEN 1 AND 7),
    hora_inicio TIME(0),
    fecha_inicio_vigencia DATE,
    hora_fin TIME(0) NOT NULL,
    fecha_fin_vigencia DATE,
    PRIMARY KEY(id_medico,dia_semana,hora_inicio,fecha_inicio_vigencia),
    CHECK (hora_inicio<hora_fin),
    CHECK (fecha_fin_vigencia>=fecha_inicio_vigencia)
);

CREATE TABLE tipo_consulta (
    id_tipo_consulta SERIAL PRIMARY KEY,
    nombre_tipo VARCHAR(40) NOT NULL UNIQUE CHECK (TRIM(nombre_tipo) <> ''),
    precio_vigente NUMERIC(12,2) CHECK (precio_vigente BETWEEN 0 AND 9999999999.99)
);

CREATE TABLE consulta (
    id_consulta SERIAL PRIMARY KEY,
    id_paciente INTEGER NOT NULL REFERENCES paciente,
    id_medico INTEGER NOT NULL REFERENCES medico,
    id_tipo_consulta INTEGER NOT NULL REFERENCES tipo_consulta,
    fecha_consulta DATE NOT NULL,
    hora_consulta TIME(0) NOT NULL,
    duracion_minutos SMALLINT NOT NULL CHECK (duracion_minutos BETWEEN 1 AND 1440),
    modalidad_consulta VARCHAR(8) NOT NULL
        CHECK (modalidad_consulta IN ('cita','turno')),
    estado_consulta VARCHAR(12) NOT NULL CHECK (estado_consulta IN
    ('programada','en curso','cancelada','finalizada')),
    fecha_hora_registro TIMESTAMPTZ(0) NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE servicio_adicional (
    id_servicio_ad SERIAL PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL UNIQUE CHECK (TRIM(nombre) <> ''),
    descripcion VARCHAR(300) NOT NULL CHECK (TRIM(descripcion) <> ''),
    precio NUMERIC(12,2) NOT NULL CHECK (precio BETWEEN 0 AND 9999999999.99)
);

CREATE TABLE cargo_adicional (
    id_cargo SERIAL PRIMARY KEY,
    id_consulta INTEGER NOT NULL REFERENCES consulta,
    id_servicio_ad INTEGER NOT NULL REFERENCES servicio_adicional,
    fecha_hora_cargo TIMESTAMPTZ(0) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    cantidad INTEGER NOT NULL CHECK (cantidad>0),
    precio_cobrado NUMERIC(12,2) NOT NULL
        CHECK (precio_cobrado BETWEEN 0 AND 9999999999.99)
);

CREATE TABLE factura (
    numero_factura SERIAL PRIMARY KEY,
    id_consulta INTEGER NOT NULL UNIQUE REFERENCES consulta,
    fecha_emision TIMESTAMPTZ(0) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    valor_consulta NUMERIC(12,2) NOT NULL
        CHECK (valor_consulta BETWEEN 0 AND 9999999999.99),
    descuento NUMERIC(12,2) NOT NULL
        CHECK (descuento BETWEEN 0 AND valor_consulta),
    estado_factura VARCHAR(10) NOT NULL
        CHECK (estado_factura IN ('pendiente','pagada'))
);

CREATE TABLE pago (
    id_pago SERIAL PRIMARY KEY,
    numero_factura INTEGER NOT NULL REFERENCES factura,
    fecha_pago TIMESTAMPTZ(0) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    monto_pagado NUMERIC(12,2) NOT NULL
        CHECK (monto_pagado BETWEEN 0.01 AND 9999999999.99),
    metodo_pago VARCHAR(40) NOT NULL CHECK (TRIM(metodo_pago) <> '')
);

CREATE TABLE cubre (
    id_pago INTEGER REFERENCES pago,
    id_cargo INTEGER REFERENCES cargo_adicional,
    monto_aplicado NUMERIC(12,2) NOT NULL
        CHECK (monto_aplicado BETWEEN 0.01 AND 9999999999.99),
    PRIMARY KEY(id_pago,id_cargo)
);

CREATE TABLE usuario (
    id_usuario SERIAL PRIMARY KEY,
    cuenta VARCHAR(60) NOT NULL UNIQUE CHECK (TRIM(cuenta) <> ''),
    clave_hash VARCHAR(255) NOT NULL,
    perfil VARCHAR(16) NOT NULL
        CHECK (perfil IN ('administracion','recepcion','direccion')),
    activo BOOLEAN NOT NULL DEFAULT TRUE
);

COMMIT;

BEGIN;
SET LOCAL search_path TO public;
SET LOCAL TIME ZONE 'America/Bogota';

INSERT INTO especialidad(nombre_especialidad) VALUES ('Medicina general'),('Odontología'),('Pediatría'),('Urgencias');
INSERT INTO medico(identificacion_medico,nombre,apellidos,registro_medico,telefono_medico,id_especialidad)
VALUES ('M01','Laura','Ríos','RM001','314 6389841',1),('M02','Samuel','Luna','RM002','318 5071747',2),
('M03','Elena','Gil','RM003','315 2767843',3),('M04','Martín','Rojas','RM004','321 7457261',4);
INSERT INTO convenio(empresa,porcentaje_descuento) VALUES ('Café del Valle',10),('Andes',NULL);
INSERT INTO beneficio_convenio VALUES (1,'Orientación telefónica');
INSERT INTO aseguradora(nombre) VALUES ('Salud de ejemplo');
INSERT INTO tipo_consulta(nombre_tipo,precio_vigente) VALUES ('General',80000),
('Especializada',130000),('Odontológica',95000),('Urgencias',110000);
INSERT INTO servicio_adicional(nombre,descripcion,precio) VALUES
('Laboratorio','Hemograma',15000),('Rayos X','Radiografía simple',45000),
('Fisioterapia','Sesión individual',35000),('Vacunación','Aplicación',20000);
INSERT INTO paciente(identificacion_paciente,nombre,apellidos,fecha_nacimiento,correo_paciente)
VALUES ('1001','Ana','Torres','2000-03-12','anatorres9684@gmail.com'),('1002','Daniel','Paz','1998-10-06','danielpaz1966@hotmail.com');
INSERT INTO paciente_convenio VALUES(1,1,'CV01','Analista');
INSERT INTO particular VALUES(2,'Efectivo',NULL);

INSERT INTO horario
    (id_medico, dia_semana, hora_inicio, fecha_inicio_vigencia, hora_fin)
VALUES
    (1, 1, '07:00', CURRENT_DATE - 30, '20:00'),
    (1, 2, '07:00', CURRENT_DATE - 30, '20:00'),
    (1, 3, '07:00', CURRENT_DATE - 30, '20:00'),
    (1, 4, '07:00', CURRENT_DATE - 30, '20:00'),
    (1, 5, '07:00', CURRENT_DATE - 30, '20:00'),
    (1, 6, '07:00', CURRENT_DATE - 30, '20:00'),
    (1, 7, '07:00', CURRENT_DATE - 30, '20:00'),
    (2, 1, '07:00', CURRENT_DATE - 30, '20:00'),
    (2, 2, '07:00', CURRENT_DATE - 30, '20:00'),
    (2, 3, '07:00', CURRENT_DATE - 30, '20:00'),
    (2, 4, '07:00', CURRENT_DATE - 30, '20:00'),
    (2, 5, '07:00', CURRENT_DATE - 30, '20:00'),
    (2, 6, '07:00', CURRENT_DATE - 30, '20:00'),
    (2, 7, '07:00', CURRENT_DATE - 30, '20:00'),
    (3, 1, '07:00', CURRENT_DATE - 30, '20:00'),
    (3, 2, '07:00', CURRENT_DATE - 30, '20:00'),
    (3, 3, '07:00', CURRENT_DATE - 30, '20:00'),
    (3, 4, '07:00', CURRENT_DATE - 30, '20:00'),
    (3, 5, '07:00', CURRENT_DATE - 30, '20:00'),
    (3, 6, '07:00', CURRENT_DATE - 30, '20:00'),
    (3, 7, '07:00', CURRENT_DATE - 30, '20:00'),
    (4, 1, '07:00', CURRENT_DATE - 30, '20:00'),
    (4, 2, '07:00', CURRENT_DATE - 30, '20:00'),
    (4, 3, '07:00', CURRENT_DATE - 30, '20:00'),
    (4, 4, '07:00', CURRENT_DATE - 30, '20:00'),
    (4, 5, '07:00', CURRENT_DATE - 30, '20:00'),
    (4, 6, '07:00', CURRENT_DATE - 30, '20:00'),
    (4, 7, '07:00', CURRENT_DATE - 30, '20:00');

INSERT INTO public.usuario(cuenta, clave_hash, perfil)
VALUES ('administracion',
    'scrypt:32768:8:1$h5enFr7Q05ERQODG$59c2570bde681b3585d3303052' ||
    '3b8aa858d07e0be5fbb580b866b826e58fea5910d65183149deb38431ea3' ||
    'c13400693193fe6e8014984fe0d4448934a4118a40',
    'administracion');

INSERT INTO public.usuario(cuenta, clave_hash, perfil)
VALUES ('recepcion',
    'scrypt:32768:8:1$C2BaF2rDvIUPrjRv$ac1122d9a2c37a43b3badb2a9a' ||
    '9dfeb45b5eb52936a92e78a8a94e4686fe110867af18de61c79e4057afd2' ||
    '72b559a26746a98143e7f31cf13c383f475c559b10',
    'recepcion');

INSERT INTO public.usuario(cuenta, clave_hash, perfil)
VALUES ('direccion',
    'scrypt:32768:8:1$O6DzX3jO4PdUwtAm$5c42a4552c1d28a46788313282' ||
    '64b6014351dcc2243a3203884a3f5bba029b12b41aed416f2301fcadd600' ||
    '9104a3ffb9760df6eafd791b3be63263b98bcafd59',
    'direccion');


INSERT INTO aseguradora (nombre) VALUES ('Bienestar Demo'),('Protección Vital Demo');
INSERT INTO convenio (empresa, porcentaje_descuento) VALUES ('Horizonte Demo',15.00);
INSERT INTO beneficio_convenio VALUES (2,'Recordatorio de citas'),(3,'Atención preferente');

INSERT INTO paciente (identificacion_paciente, nombre, apellidos, fecha_nacimiento, direccion_paciente, correo_paciente) VALUES
('2001', 'Laura Sofia', 'Avila Garzon', '2001-06-12', 'Dirección de prueba 2001', 'lauraavila8038@gmail.com'),
('2002', 'Juan Jose', 'Quevedo Piedrahita', '1999-12-02', 'Dirección de prueba 2002', 'juanquevedo2326@gmail.com'),
('2003', 'Evelin Sofia', 'Portillo Bravo', '2003-04-21', 'Dirección de prueba 2003', 'evelinportillo5080@gmail.com'),
('2004', 'Cristiano Ronaldo', 'Dos Santos', '1997-08-23', 'Dirección de prueba 2004', 'cristianodos4311@gmail.com'),
('2005', 'Lionel Andres', 'Messi', '1996-03-11', 'Dirección de prueba 2005', 'lionelmessi2431@hotmail.com'),
('2006', 'Juan Alejandro', 'Marin Cabezon', '2002-07-16', 'Dirección de prueba 2006', 'juanmarin6738@gmail.com'),
('2007', 'David', 'Cordoba Garzon', '1998-05-08', 'Dirección de prueba 2007', 'davidcordoba9495@hotmail.com'),
('2008', 'Maria Valentina', 'Ospina Espinosa', '2000-10-18', 'Dirección de prueba 2008', 'mariaospina5629@hotmail.com'),
('2009', 'Valerin', 'Duque Savedra', '2004-01-25', 'Dirección de prueba 2009', 'valerinduque6411@hotmail.com'),
('2010', 'Karen', 'Solis Arango', '2002-09-14', 'Dirección de prueba 2010', 'karensolis6857@hotmail.com'),
('2011', 'Danny Santiago', 'Rodriguez', '1995-11-07', 'Dirección de prueba 2011', 'dannyrodriguez5776@hotmail.com'),
('2012', 'Jesus David', 'Cordoba', '2001-02-24', 'Dirección de prueba 2012', 'jesuscordoba2029@gmail.com');

INSERT INTO telefono_paciente VALUES
(1,'311 7908688'),(2,'302 1828257'),(3,'310 4634952'),(4,'301 7286128'),
(5,'317 5716639'),(6,'300 5915834'),(7,'313 9595213'),(8,'304 6516766'),
(9,'312 4554933'),(10,'323 9506239'),(11,'351 3949854'),(12,'322 5819420'),
(13,'316 6184987'),(14,'350 5807873');

INSERT INTO afiliado VALUES
(3,1,'Contributivo','DEMO-A2001'),(6,2,'Subsidiado','DEMO-A2004'),
(9,3,'Contributivo','DEMO-A2007'),(12,1,'Subsidiado','DEMO-A2010');

INSERT INTO particular VALUES
(5,'Efectivo',NULL),(8,'Tarjeta',NULL),(11,'Transferencia',NULL),(14,'Efectivo',NULL);

INSERT INTO paciente_convenio VALUES
(4,1,'DEMO-C2002','Analista'),(7,2,'DEMO-C2005','Auxiliar'),
(10,3,'DEMO-C2008','Asistente'),(13,1,'DEMO-C2011','Coordinador');

INSERT INTO consulta (id_paciente,id_medico,id_tipo_consulta,fecha_consulta,hora_consulta,duracion_minutos,modalidad_consulta,estado_consulta) VALUES
(3,1,1,CURRENT_DATE,'08:00:00',30,'cita','finalizada'),
(4,2,3,CURRENT_DATE,'09:30:00',30,'cita','finalizada'),
(5,1,1,CURRENT_DATE,'10:30:00',30,'cita','finalizada'),
(6,4,4,CURRENT_DATE,'11:30:00',30,'turno','finalizada'),
(7,2,3,CURRENT_DATE,'14:00:00',30,'cita','cancelada'),
(8,1,1,CURRENT_DATE,'17:00:00',30,'cita','programada'),
(9,2,3,CURRENT_DATE,'18:00:00',30,'cita','programada'),
(10,1,1,CURRENT_DATE + 1,'09:30:00',30,'cita','programada'),
(11,2,3,CURRENT_DATE + 1,'11:00:00',30,'cita','programada'),
(12,1,1,CURRENT_DATE + 1,'14:30:00',30,'cita','programada'),
(13,4,4,CURRENT_DATE + 2,'08:30:00',30,'cita','programada'),
(14,1,1,CURRENT_DATE + 2,'10:00:00',30,'cita','programada');

INSERT INTO cargo_adicional (id_consulta,id_servicio_ad,cantidad,precio_cobrado) VALUES
(1,1,2,15000.00),(2,2,1,45000.00),(3,3,1,35000.00),(4,1,1,15000.00);

INSERT INTO factura (id_consulta,valor_consulta,descuento,estado_factura) VALUES
(1,80000.00,0.00,'pagada'),(2,95000.00,9500.00,'pagada'),
(3,80000.00,0.00,'pendiente'),(4,110000.00,0.00,'pagada');

INSERT INTO pago (numero_factura,monto_pagado,metodo_pago) VALUES
(1,110000.00,'Efectivo'),(2,130500.00,'Tarjeta'),(3,25000.00,'Transferencia'),(4,125000.00,'Efectivo');

INSERT INTO cubre VALUES
(1,1,30000.00),(2,2,45000.00),(3,3,25000.00),(4,4,15000.00);

COMMIT;

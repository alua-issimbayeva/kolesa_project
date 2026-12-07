-- =====================================================================
-- Project. Part 0 — Database Implementation
-- Kolesa Group database | IT3-2301 Alua Issimbayeva, Alina Zhumabek
-- Creates the 12 tables of the project and fills them with sample data.
-- =====================================================================

CREATE TABLE Payment_Methods (
Method_ID INT PRIMARY KEY,
Method_Name VARCHAR(50) NOT NULL
);

create table FuelType (
FuelType_ID INT primary key,
Type_Name VARCHAR(50) not NULL
);

create table Manufacturers (
Manufacturer_ID INT primary key,
Name VARCHAR(100) not null,
Country VARCHAR(100) not null
);

create table Dealerships (
Dealership_ID INT primary key,
Name VARCHAR(100) not null,
Location VARCHAR(255) not null,
ContactInfo VARCHAR(100) not null
);

create table Users (
User_ID INT primary key,
Name VARCHAR(50) not null,
Email VARCHAR(100) unique not null,
Phone VARCHAR(50) unique not null,
Role VARCHAR(10) check (Role in ('Buyer', 'Seller', 'Admin'))
);

CREATE TABLE Vehicles (
Vehicle_ID INT PRIMARY KEY,
Make
VARCHAR(50) NOT NULL,
Model
VARCHAR(50) NOT NULL,
Year
INT
NOT NULL,
Price
DECIMAL(10,2) NOT NULL CHECK (Price > 0),
Mileage
INT,

FuelType_ID INT NOT NULL,
Seller_ID INT NOT NULL,
CONSTRAINT fk_vehicles_fueltype
FOREIGN KEY (FuelType_ID) REFERENCES FuelType (FuelType_ID),
CONSTRAINT fk_vehicles_seller
FOREIGN KEY (Seller_ID) REFERENCES Users (User_ID)
);

CREATE TABLE Transactions (
Transaction_ID INT PRIMARY KEY,
Buyer_ID
INT NOT NULL,
Seller_ID
INT NOT NULL,
Vehicle_ID
INT NOT NULL,
Sale_Price
DECIMAL(10,2) NOT NULL CHECK (Sale_Price > 0),
Date
DATE NOT NULL,
CONSTRAINT fk_tx_buyer FOREIGN KEY (Buyer_ID) REFERENCES Users (User_ID),
CONSTRAINT fk_tx_seller FOREIGN KEY (Seller_ID) REFERENCES Users (User_ID),
CONSTRAINT fk_tx_vehicle FOREIGN KEY (Vehicle_ID) REFERENCES Vehicles (Vehicle_ID),
-- a user cannot buy from themselves
CONSTRAINT chk_buyer_not_seller CHECK (Buyer_ID <> Seller_ID)
);

CREATE TABLE Payments (
Payment_ID
INT PRIMARY KEY,
Transaction_ID INT NOT NULL,
Method_ID
INT NOT NULL,
Amount
DECIMAL(10,2) NOT NULL CHECK (Amount > 0),
Status
VARCHAR(20) CHECK (Status IN ('Pending', 'Completed', 'Failed')),
CONSTRAINT fk_pay_tx FOREIGN KEY (Transaction_ID) REFERENCES Transactions (Transaction_ID),
CONSTRAINT fk_pay_method FOREIGN KEY (Method_ID)
REFERENCES Payment_Methods (Method_ID)
);

CREATE TABLE Reviews (
Review_ID INT PRIMARY KEY,
User_ID INT NOT NULL,
Vehicle_ID INT NOT NULL,
Rating
INT CHECK (Rating BETWEEN 1 AND 5),
Comment VARCHAR(255),
CONSTRAINT fk_rev_user FOREIGN KEY (User_ID) REFERENCES Users (User_ID),
CONSTRAINT fk_rev_vehicle FOREIGN KEY (Vehicle_ID) REFERENCES Vehicles (Vehicle_ID)
);

CREATE TABLE Advertisements (
Ad_ID
INT PRIMARY KEY,
Vehicle_ID INT NOT NULL,
Created_Date DATE NOT NULL,
Expiry_Date DATE NOT NULL,
Status
VARCHAR(20) CHECK (Status IN ('Active', 'Expired')),
CONSTRAINT fk_ad_vehicle FOREIGN KEY (Vehicle_ID) REFERENCES Vehicles (Vehicle_ID),
CONSTRAINT chk_ad_dates CHECK (Expiry_Date >= Created_Date)
);

CREATE TABLE Inventory (
Inventory_ID INT PRIMARY KEY,
Dealership_ID INT NOT NULL,
Vehicle_ID INT NOT NULL,
Quantity
INT CHECK (Quantity >= 0),
CONSTRAINT fk_inv_dealership FOREIGN KEY (Dealership_ID) REFERENCES Dealerships (Dealership_ID),
CONSTRAINT fk_inv_vehicle FOREIGN KEY (Vehicle_ID) REFERENCES Vehicles (Vehicle_ID)
);

CREATE TABLE Support_Tickets (
Ticket_ID
INT PRIMARY KEY,
User_ID
INT NOT NULL,
Issue_Description VARCHAR(255) NOT NULL,
Status
VARCHAR(20) CHECK (Status IN ('Open', 'In Progress', 'Resolved')),
Created_Date
DATE NOT NULL,
CONSTRAINT fk_ticket_user FOREIGN KEY (User_ID) REFERENCES Users (User_ID)
);

-- ---------------------------------------------------------------------
-- Sample data
-- ---------------------------------------------------------------------

INSERT INTO Payment_Methods (Method_ID, Method_Name) VALUES
(1, 'Cash'),
(2, 'Credit Card'),
(3, 'Bank Transfer'),
(4, 'Kaspi QR');

INSERT INTO FuelType (FuelType_ID, Type_Name) VALUES
(1, 'Petrol'),
(2, 'Diesel'),
(3, 'Electric'),
(4, 'Hybrid');

INSERT INTO Manufacturers (Manufacturer_ID, Name, Country) VALUES
(1, 'Toyota', 'Japan'),
(2, 'Hyundai', 'South Korea'),
(3, 'BMW',
'Germany'),
(4, 'Chevrolet', 'USA');

INSERT INTO Dealerships (Dealership_ID, Name, Location, ContactInfo) VALUES

(1, 'Kolesa Auto Almaty', 'Almaty, Rozybakiev St 247', '+7 727 111 22 33'),
(2, 'Astana Motors',
'Astana, Turan Ave 55',
'+7 717 244 55 66'),
(3, 'Mercur Auto',
'Almaty, Al-Farabi Ave 120', '+7 727 377 88 99');

INSERT INTO Users (User_ID, Name, Email, Phone, Role) VALUES
(1, 'Alina Zhumabek', 'alina@example.com', '+77771234567', 'Admin'),
(2, 'Arman Bekov',
'arman@example.com', '+77012345678', 'Seller'),
(3, 'Dana Serik',
'dana@example.com', '+77784561230', 'Buyer'),
(4, 'Yerlan Tulegenov', 'yerlan@example.com', '+77029876543', 'Seller'),
(5, 'Aigerim Nurlan', 'aigerim@example.com', '+77475557788', 'Buyer');

INSERT INTO Vehicles (Vehicle_ID, Make, Model, Year, Price, Mileage, FuelType_ID, Seller_ID) VALUES
(1, 'Toyota', 'Camry', 2020, 15500.00, 60000, 1, 2),
(2, 'Hyundai', 'Elantra', 2019, 11000.00, 85000, 1, 4),
(3, 'BMW',
'X5',
2021, 42000.00, 30000, 2, 2),
(4, 'Chevrolet', 'Nexia', 2018, 6500.00, 120000, 1, 4),
(5, 'Toyota', 'RAV4', 2022, 28000.00, 15000, 4, 2);

INSERT INTO Transactions (Transaction_ID, Buyer_ID, Seller_ID, Vehicle_ID, Sale_Price, Date) VALUES
(1, 3, 2, 1, 15000.00, '2025-03-10'),
(2, 5, 4, 2, 10500.00, '2025-04-02'),
(3, 3, 2, 3, 41000.00, '2025-05-21');

INSERT INTO Payments (Payment_ID, Transaction_ID, Method_ID, Amount, Status) VALUES
(1, 1, 2, 15000.00, 'Completed'),
(2, 2, 4, 10500.00, 'Completed'),
(3, 3, 3, 41000.00, 'Pending');

INSERT INTO Reviews (Review_ID, User_ID, Vehicle_ID, Rating, Comment) VALUES
(1, 3, 1, 5, 'Excellent condition, smooth deal.'),
(2, 5, 2, 4, 'Good value for the price.'),
(3, 3, 3, 5, 'Powerful SUV, very satisfied.');

INSERT INTO Advertisements (Ad_ID, Vehicle_ID, Created_Date, Expiry_Date, Status) VALUES
(1, 1, '2025-03-01', '2025-04-01', 'Active'),
(2, 4, '2025-02-15', '2025-03-15', 'Expired'),
(3, 5, '2025-05-01', '2025-06-01', 'Active');

INSERT INTO Inventory (Inventory_ID, Dealership_ID, Vehicle_ID, Quantity) VALUES
(1, 1, 4, 3),
(2, 2, 5, 2),
(3, 1, 2, 1);

INSERT INTO Support_Tickets (Ticket_ID, User_ID, Issue_Description, Status, Created_Date) VALUES
(1, 3, 'Cannot upload vehicle photos.',
'Open',
'2025-03-05'),
(2, 5, 'Payment not reflected in my account.', 'In Progress', '2025-04-03'),
(3, 2, 'My listing is not visible in search.', 'Resolved', '2025-02-20');

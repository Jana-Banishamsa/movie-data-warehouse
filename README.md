# Movie Rental Data Warehouse Design
**Course:** Data Warehousing / Data Architecture  
**Assignment:** High-Level Data Warehouse Design from an OLTP Movie Rental System

---

## Table of Contents
1. [Introduction](#1-introduction)
2. [Business Questions](#2-business-questions)
3. [Dimensional Model Design](#3-dimensional-model-design)
4. [Dimensional Model Diagram](#4-dimensional-model-diagram)
5. [ETL Design](#5-etl-design)
6. [Data Quality Considerations](#6-data-quality-considerations)
7. [Conclusion](#7-conclusion)

---

## 1. Introduction

The source database we are working with is the **Sakila** database, which is a MySQL schema for a movie rental business. It handles things like adding customers, renting films, processing payments, and managing stores and staff.

The problem with using Sakila directly for reporting is that it is very normalized — meaning data is split across many tables. For example, just to get a customer's full location you need to join 4 tables: `customer`, `address`, `city`, and `country`. This is fine for daily operations but makes analytical queries slow and complicated.

So the goal of this assignment is to redesign the data into a **Data Warehouse** using a **Star Schema**. The idea is to flatten and simplify the tables so that business managers can easily run reports and answer questions like "which store made the most money this month?" without writing very complex SQL.

The main differences between the two systems:

| | OLTP (Sakila) | Data Warehouse (Our Design) |
|---|---|---|
| Purpose | Daily operations | Reporting and analysis |
| Design | Normalized (many tables) | Denormalized (flat dimensions) |
| Speed | Fast for writes | Fast for reads/aggregation |
| Users | Staff, systems | Managers, analysts |

---

## 2. Business Questions

Before designing anything, we first thought about what questions the business actually needs to answer. We picked 10 questions that cover the most important areas:

| # | Question | Why it matters |
|---|----------|----------------|
| 1 | Which films are rented most often? | Helps decide which films to buy more copies of |
| 2 | Which film categories make the most revenue? | Guides what type of films to focus on |
| 3 | Which stores have the most rentals and revenue? | Shows which branches are performing well |
| 4 | Which customers spend the most money? | Useful for loyalty programs or special offers |
| 5 | How does rental activity change by month or season? | Helps plan promotions and staffing |
| 6 | Which staff members handle the most rentals? | Useful for performance reviews |
| 7 | Which cities/countries have the most customers? | Helps with location-based decisions |
| 8 | Which films are returned late most often? | Might mean we need to adjust rental duration or fees |
| 9 | What is the average rental duration per category? | Helps set appropriate rental periods |
| 10 | How does total revenue change by quarter or year? | Important for financial planning |

---

## 3. Dimensional Model Design

### 3.1 Selected Business Processes

Looking at the Sakila schema, we identified two main business processes that need to be tracked analytically:

1. **Film Rentals** — when a customer rents a film from a store
2. **Payments** — when a customer pays for a rental

Each of these becomes a **Fact Table** in the warehouse.

### 3.2 Fact Tables

#### Fact_Rental

This table records every rental transaction.

| Property | Detail |
|----------|--------|
| Business Process | Customer rents a film |
| Grain | One row per rental (one rental_id) |
| Source Tables | `rental`, `inventory`, `film` |

Measures stored:

| Column | Description |
|--------|-------------|
| `rental_count` | Always 1 — used for counting rentals |
| `actual_duration` | How many days the film was kept |
| `is_late` | 1 if returned late, 0 if on time |

---

#### Fact_Payment

This table records every payment made.

| Property | Detail |
|----------|--------|
| Business Process | Customer pays for a rental |
| Grain | One row per payment (one payment_id) |
| Source Tables | `payment`, `rental`, `inventory` |

Measures stored:

| Column | Description |
|--------|-------------|
| `payment_amount` | How much the customer paid |

---

### 3.3 Dimension Tables

We decided to use a **Star Schema** because it is simpler and faster for queries. We flattened related OLTP tables into single flat dimensions.

#### Dim_Date
Generated programmatically — not taken from Sakila directly.

| Column | Example |
|--------|---------|
| date_key | 20050624 |
| full_date | 2005-06-24 |
| day_of_week | Friday |
| month_name | June |
| quarter | 2 |
| year | 2005 |

**Purpose:** Lets us analyze data by day, month, quarter, and year.

---

#### Dim_Customer
Flattened from: `customer` + `address` + `city` + `country`

| Column | Notes |
|--------|-------|
| customer_key | Surrogate key (new ID for the warehouse) |
| customer_id | Original ID from Sakila |
| full_name | Combined first + last name |
| email | Customer email |
| active_status | "Active" or "Inactive" |
| city | From address/city tables |
| country | From country table |

**Purpose:** Customer behavior and geographic analysis.

---

#### Dim_Film
Flattened from: `film` + `film_category` + `category` + `language`

| Column | Notes |
|--------|-------|
| film_key | Surrogate key |
| film_id | Original ID |
| title | Film title |
| release_year | Year released |
| rental_rate | Cost per rental |
| rental_duration | Allowed rental days |
| length | Minutes |
| rating | G, PG, R, etc. |
| category_name | Genre (Action, Comedy, etc.) |
| language_name | English, etc. |

**Purpose:** Film popularity, revenue by genre, late return analysis.

---

#### Dim_Store_Staff
Flattened from: `staff` + `store` + `address` + `city` + `country`

| Column | Notes |
|--------|-------|
| store_staff_key | Surrogate key |
| staff_id | Original ID |
| staff_full_name | Combined first + last name |
| store_id | Which store |
| store_city | Store location |
| store_country | Store country |

**Purpose:** Store and staff performance analysis.

---

**Why Star Schema?**  
We chose Star Schema over Snowflake because it gives simpler queries with fewer JOINs and is easier for BI tools to work with. The slight duplication in the flat dimensions is acceptable at this scale.

Both fact tables share the same four dimensions (Dim_Date, Dim_Customer, Dim_Film, Dim_Store_Staff), which makes this a **constellation schema**.

---

## 4. Dimensional Model Diagram

```
                    +--------------+
                    |   Dim_Date   |
                    |--------------|
                    | date_key  PK |
                    | full_date    |
                    | day_of_week  |
                    | month_name   |
                    | quarter      |
                    | year         |
                    +------+-------+
                           |
+---------------+   +------+-----------+   +----------------+
| Dim_Customer  |   |  Fact_Rental     |   |   Dim_Film     |
|---------------|   |------------------|   |----------------|
| customer_key  +---| customer_key  FK |   | film_key    PK |
| customer_id   |   | film_key      FK +---| film_id        |
| full_name     |   | store_staff_key  |   | title          |
| email         |   | rental_date_key  |   | rental_rate    |
| active_status |   | rental_count     |   | rental_duration|
| city          |   | actual_duration  |   | category_name  |
| country       |   | is_late          |   | language_name  |
+---------------+   +------+-----------+   +----------------+
        |                  |                       |
        |           +------+-----------+           |
        |           |  Fact_Payment    |           |
        +-----------| customer_key  FK |           |
                    | film_key      FK +-----------+
                    | store_staff_key  |
                    | payment_date_key |
                    | payment_amount   |
                    +------+-----------+
                           |
                    +------+----------+
                    | Dim_Store_Staff |
                    |-----------------|
                    | store_staff_key |
                    | staff_id        |
                    | staff_full_name |
                    | store_id        |
                    | store_city      |
                    | store_country   |
                    +-----------------+
```

---

## 5. ETL Design

### 5.1 Extract

We need to pull data from these Sakila tables:

| Table | Why we need it |
|-------|----------------|
| `rental` | Main source for Fact_Rental |
| `payment` | Main source for Fact_Payment |
| `customer` | Customer names and status |
| `address` | Customer and store addresses |
| `city` | City names |
| `country` | Country names |
| `film` | Film details (title, rate, duration) |
| `film_category` | Links films to categories |
| `category` | Category/genre names |
| `language` | Language names |
| `inventory` | Links rentals to specific films and stores |
| `store` | Store IDs and location |
| `staff` | Staff names and store assignment |

We decided **not** to include `actor` and `film_actor` because actor-level analysis is not in our business questions, and it would complicate the design without adding clear value.

---

### 5.2 Transform

Several things need to be done before we can load the data:

**Joining tables:** We JOIN multiple OLTP tables to build each dimension. For example, Dim_Customer is built by joining `customer → address → city → country`.

**Name combining:** We combine `first_name` and `last_name` into a single `full_name` column for both customers and staff.

**Status conversion:** The `active` column in Sakila is 0 or 1. We convert it to `'Active'` or `'Inactive'` for readability.

**Missing return dates:** Some rentals have no `return_date` because the film has not been returned yet. We handle this by using the current date for duration calculation and flagging it.

**Late return detection:** We calculate `actual_duration = return_date - rental_date`, then compare it to `film.rental_duration`. If actual > allowed, `is_late = 1`.

**Date key generation:** We convert dates like `2005-06-24` into integer keys like `20050624` to reference Dim_Date. We also pre-generate Dim_Date to cover all dates in the data.

**Surrogate keys:** We replace Sakila's operational IDs with new auto-increment keys in the warehouse. This separates the warehouse from any changes in the source system.

**Film-category many-to-many:** Sakila allows one film to have multiple categories. For simplicity, we keep the first category per film. A bridge table could be added later if needed.

---

### 5.3 Load

**Loading order matters.** We always load dimensions before facts, because fact tables have foreign keys that reference dimension surrogate keys. If the dimensions are not loaded first, the load will fail.

Our loading order:
1. `Dim_Date` — no dependencies
2. `Dim_Customer` — no dependencies  
3. `Dim_Film` — no dependencies
4. `Dim_Store_Staff` — no dependencies
5. `Fact_Rental` — needs all 4 dimensions above
6. `Fact_Payment` — needs all 4 dimensions above

**Surrogate keys** are generated using AUTO_INCREMENT. During fact loading, we look up the source ID (e.g., `customer_id = 5`) and find the matching `customer_key` in Dim_Customer, then store that key in the fact table.

**New records** are inserted using INSERT. We track the last load timestamp so we only pull records that changed since the last run (delta loading).

**Changed records** are handled with SCD Type 1 — we overwrite the old value with the new one and do not keep history. This is simple and good enough for this use case.

**Data quality checks** are run before loading. Any rows that fail are logged to an error table and skipped.

---

## 6. Data Quality Considerations

These are the main rules we check during ETL to make sure bad data does not get into the warehouse:

| # | Rule | Table | What happens if it fails |
|---|------|--------|--------------------------|
| 1 | `payment_amount` must be greater than 0 | Fact_Payment | Row is rejected and logged |
| 2 | `return_date` must be after `rental_date` when not null | Fact_Rental | is_late calculation is skipped |
| 3 | No duplicate `rental_id` | Fact_Rental | Duplicates removed before load |
| 4 | No duplicate `payment_id` | Fact_Payment | Duplicates removed before load |
| 5 | Every `customer_id` in the fact must exist in Dim_Customer | Both facts | Orphan rows are rejected |
| 6 | Every `film_id` in the fact must exist in Dim_Film | Both facts | Orphan rows are rejected |
| 7 | `rental_date_key` must exist in Dim_Date | Both facts | Dim_Date must be pre-populated |
| 8 | Customer email should match a valid format | Dim_Customer | Flagged, loaded as NULL |

---

## 7. Conclusion

In this assignment, we designed a data warehouse for the Sakila movie rental system using a Star Schema. The warehouse has two fact tables (Fact_Rental and Fact_Payment) and four shared dimension tables (Dim_Date, Dim_Customer, Dim_Film, Dim_Store_Staff).

The main design choice was to flatten the OLTP tables into simple flat dimensions, which makes queries easier to write and faster to run. We chose Star Schema over Snowflake because it is simpler and more practical for this dataset.

The ETL process extracts from 13 Sakila tables, transforms the data (joining tables, cleaning, generating surrogate keys, detecting late returns), and loads everything in the correct order so foreign key relationships work properly.

With this design, business managers can easily get answers about film popularity, store revenue, customer behavior, and time-based trends — things that would have required very complex queries in the original OLTP database.

---

## Repository Files

| File | Description |
|------|-------------|
| `README.md` | This report (all 7 sections) |
| `create_tables.sql` | SQL script to create the warehouse schema and tables |
| `etl_script.py` | Python ETL pipeline: Extract → Transform → Load |

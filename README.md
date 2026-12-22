# Employee Management and Workforce Analysis

**Portfolio project — Ayush Verma**

Database: MySQL

## About this project

I designed a small relational database for a fictional company's Human Resources department. The purpose is to organise employee records and answer practical management questions about staffing, salary, leave, attendance, performance and promotions.

The reporting period is 1 January to 31 December 2025. There are 60 fictional employees across six departments. All records are made up for practice, and salaries are in Indian rupees.

## Business questions

- How many employees are active, and how many joined or left?
- What is the monthly salary budget, and how has salary changed?
- How much leave has been taken and how much remains?
- Which leave applications and performance reviews are pending?
- How does attendance vary throughout the year?
- How many employees were promoted?
- What should management see in a department-level report?

## Project files

| File | Purpose |
|---|---|
| [01_Create_Database.sql](01_Create_Database.sql) | Creates tables, constraints, indexes, sample records and views. |
| [02_HR_Analysis.sql](02_HR_Analysis.sql) | Contains 28 business questions and commented SQL queries. |
| [03_Data_Quality_Checks.sql](03_Data_Quality_Checks.sql) | Checks relationships, dates, balances and consistency. |
| [SUMMARY.md](SUMMARY.md) | Explains each query, its purpose, results and business use. |

## Database structure

| Table | Records | Information stored |
|---|---:|---|
| departments | 6 | Department names |
| employees | 60 | Employee names, department, joining and exit dates, employment type |
| salary_history | 85 | Salary and job title changes |
| leave_allowances | 180 | Leave entitlement by employee and category |
| leave_requests | 461 | Leave dates, working days and approval status |
| attendance_monthly | 657 | Scheduled days, presence, approved leave and other absence |
| performance_reviews | 105 | Review dates, ratings and comments |
| promotions | 12 | Promotion dates, old and new positions, reasons |

Each employee belongs to one department. The employee identifier connects the employee table with the remaining records. A promotion is also connected to its corresponding salary history entry.

## Main findings

| Measure | Result |
|---|---:|
| Opening headcount | 52 |
| Employees hired during 2025 | 8 |
| Employees who exited | 5 |
| Active employees at year-end | 55 |
| Annual turnover rate | 9.35% |
| Current monthly base salary cost | ₹29,68,500 |
| Average monthly base salary | ₹53,972.73 |
| Approved leave days in 2025 | 640 |
| Pending leave requests | 11 |
| Employees promoted in 2025 | 12 |
| December review completion | 94.44% |

The salary cost is the current monthly commitment, not the actual payroll paid in 2025. The example leave policy and review rules are fictional assumptions.

## Running the project

Use MySQL Community Server 8.0.16 or later (including MySQL 8.4) and a client such as MySQL Workbench. The files use MySQL syntax and the InnoDB storage engine.

1. Connect to your MySQL server using an account with permission to create a database and its objects.
2. Open and execute 01_Create_Database.sql once. It creates the database named employee_management, eight tables, three views and sample records. If this database already exists, stop rather than running the setup again. The script does not delete existing data.
3. Refresh the schema list and select employee_management, or execute USE employee_management.
4. Open 02_HR_Analysis.sql and execute each numbered query to see its results separately.
5. Open 03_Data_Quality_Checks.sql. The table checks should report OK and each of the twelve exception queries should return no rows.

The first SQL file contains all the sample data, so there is no separate download or import required.

## Validation

The converted query calculations and exception checks were compared with the original tested dataset using an equivalent local SQL test. A live MySQL server was not available for end-to-end execution of the MySQL scripts. The values in the summary are expected results for the included records.

MySQL reference: [table constraints](https://dev.mysql.com/doc/refman/8.0/en/create-table-check-constraints.html), [common table expressions](https://dev.mysql.com/doc/refman/8.0/en/with.html), and [date functions](https://dev.mysql.com/doc/refman/8.0/en/date-and-time-functions.html).

## Conclusion

This project shows how a Human Resources team can organise data and retrieve useful information through SQL rather than compiling several reports manually. A detailed explanation of the analysis is available in the summary.

All data and policies are synthetic. The analysis is for reporting and planning, not automated employee decisions.

# Employee Management and Workforce Analysis — Project Summary

**Portfolio project — Ayush Verma**

Database: MySQL

## 1. Why I designed this database

Imagine a company where the Human Resources team keeps employee information in several different files. One contains salaries, another contains leaves, and others contain attendance, performance ratings and promotions. When management asks a question, the team has to match this information manually. It is easy to count the wrong employees, use an outdated salary or deduct leave that has not yet been approved.

My objective is to bring these details together in one structured database and answer practical questions using Structured Query Language (SQL). I wanted the project to be straightforward: maintain the information correctly, analyse it, and explain what management can learn.

The project uses 60 fictional employee profiles and six departments: Operations, Finance, Human Resources, Sales, Information Technology and Customer Support. The reporting year is 2025, with 31 December as the year-end date. The names, salaries, ratings, leave requests and policies are fictional.

## 2. How I organised the database

I separated information into eight tables because one employee can have many salary changes, leave requests, attendance records and reviews. In one large table the employee's name and department would be repeated many times, making it difficult to calculate totals correctly.

| Table | What one row represents | Records |
|---|---|---:|
| departments | One department | 6 |
| employees | One person's employment record | 60 |
| salary_history | One salary and job title effective from a date | 85 |
| leave_allowances | One employee's allowance for a leave category | 180 |
| leave_requests | One leave application | 461 |
| attendance_monthly | One employee's attendance for one month | 657 |
| performance_reviews | One employee's review on a particular date | 105 |
| promotions | One promotion event | 12 |

### Relationships

A primary key uniquely identifies a row. A foreign key connects that row to a record in another table. Each employee belongs to one department, and each department can have many employees. The employee identifier connects employee information to salary history, leave allowances, leave requests, attendance, reviews and promotions. A promotion is also connected to its salary history entry on the same effective date.

Composite primary keys use more than one column to identify a record, such as employee identifier and effective date in the salary history. I kept salary history separate rather than overwriting old salaries, so previous salaries and increments are still available.

The tables contain basic restrictions. For example, salary must be positive, ratings must be between 1 and 5, and scheduled working days must equal present days plus approved leave days plus other absence days. I used MySQL indexes to support searches involving departments, leave dates and review dates. The foreign keys and unique constraints also have suitable supporting indexes. I chose DATE for dates, VARCHAR for text, INT for counts and DECIMAL(12, 2) for salary so that money can be stored precisely.

### Reusable views

A view is a saved query that simplifies retrieving information without duplicating the data.

- **employee_snapshot:** Selects the latest salary and job title as of 31 December 2025, with the employee and department details. ROW_NUMBER numbers salary records within each employee in descending date order; the first one is the latest salary. It also identifies whether an employee is active or has exited.
- **leave_balance_2025:** Subtracts approved leave from the allowance for each category. Pending and rejected applications do not reduce the balance.
- **attendance_summary_2025:** Adds the monthly attendance figures for each employee to give annual totals.

These views prevent me from having to write the same calculations repeatedly.

## 3. Assumptions

- Salary means gross monthly base salary in Indian rupees before deductions, excluding bonuses, benefits, contributions and taxes.
- The exit date is the first day someone is no longer employed. Active means employed on 31 December 2025.
- The fictional company provides 18 annual, 8 sick and 5 personal leave days per employee for the sample year. These are not legal entitlements. Allowances are not prorated for joining or exit dates and no carryover is modelled.
- Scheduled workdays are Monday through Friday. Public holidays are not modelled. Each example leave request starts and finishes in one month.
- Approved requests are treated as leave taken; pending and rejected requests are excluded from leave consumption.
- Attendance is recorded for the months an employee was employed.
- Reviews occur on 30 June and 31 December. Employees must be employed on the review date and have at least 90 days of service to be due for that review.
- The fictional rating scale runs from 1 to 5. A rating of 3 means meeting agreed responsibilities, 4 means above that level, and 5 means exceeding objectives. Missing reviews are not scored zero.
- Employees remain in the same department throughout the period. Promotion records describe historical events, not recommendations for individuals.

## 4. Explanation of all 28 queries

The numbering matches the queries in 02_HR_Analysis.sql. I begin with basic filters and counts, followed by calculations and relationships between tables.

### Employee and workforce analysis

**Query 1 — List all active employees**

I used SELECT to choose the columns, FROM to retrieve the employee snapshot, WHERE to keep only active employees and ORDER BY to sort names alphabetically. This produces 55 active employees and helps Human Resources maintain a current employee list.

**Query 2 — Total number of employees**

COUNT(*) counts all employee records. CASE WHEN assigns 1 when the specified condition is met and 0 otherwise. SUM adds those values to count active and exited employees separately. There are 60 employee records: 55 active and 5 exited. Counting all 60 as current employees would be incorrect.

**Query 3 — Active employees by department**

I used WHERE to filter active records, GROUP BY to group employees by department and COUNT to obtain the number of employees in each group. Human Resources has 10 active employees, and each of the other five departments has 9. This helps management understand its staffing distribution.

**Query 4 — Permanent and contract employees**

I grouped active employees by employment type. There are 47 permanent and 8 contract employees. The purpose is to understand the staffing mix. The database does not record contract expiration dates.

**Query 5 — New employees who joined during 2025**

BETWEEN filters hire dates to the reporting year. DATE_FORMAT extracts the year and month; GROUP BY then counts new hires month by month. Eight employees joined during 2025, and the output shows the eight months in which hiring occurred. Months without hires are not displayed.

**Query 6 — Employee exits by department**

I joined employees and departments using LEFT JOIN so that a department with no exits is still included. COUNT(employee_id) counts the matched records for the exit date range. Five departments had one exit each; Human Resources had none. This gives management a starting point for replacement hiring or investigating exit reasons, which are not stored here.

**Query 7 — Employee turnover rate**

I used a common table expression (WITH) to calculate the opening headcount, hires, exits and closing headcount before calculating the percentage.

- Opening headcount: 52
- Hires: 8
- Exits: 5
- Closing headcount: 52 + 8 − 5 = 55
- Average headcount: (52 + 55) / 2 = 53.5
- Turnover rate: (5 / 53.5) × 100 = 9.35%

I used ROUND to present two decimal places and NULLIF to protect against dividing by zero. This uses the simple average of opening and closing headcount rather than a monthly or daily average. Without a historical or external comparison, I cannot describe 9.35% as high or low.

**Query 8 — Length of service**

DATEDIFF calculates the number of days between two dates. I used the reporting date and joining date, divided the difference by 365.25 and rounded to one decimal place. Dhruv Sethi has approximately 4.9 years of service. This helps with experience and workforce planning; tenure is not a performance rating.

### Salary analysis

**Query 9 — Current monthly salary commitment**

I used SUM to combine all active employees' current base salaries and AVG to find their average. The 55 active employees have a monthly base salary commitment of ₹29,68,500 and an average monthly salary of ₹53,972.73. Multiplying the monthly total by 12 gives an annualised estimate of ₹3,56,22,000. This is a budget estimate assuming current pay and headcount remain constant, not actual salary paid in 2025.

**Query 10 — Salary cost by department**

I grouped employees by department and used COUNT, SUM and AVG. Information Technology has nine active employees and the highest monthly salary commitment, ₹6,29,500. Its average monthly salary is ₹69,944.44. Comparing totals alongside headcount helps explain departmental costs. Differences do not establish market pay or salary fairness.

**Query 11 — Five highest monthly salaries**

ORDER BY monthly_salary DESC sorts salaries from highest to lowest, and LIMIT 5 selects the first five rows. I used the employee identifier as a secondary sort if salaries are equal. Sakshi Dubey, a Technology Manager, has the highest example monthly base salary of ₹1,44,500. This information could support confidential internal salary reporting.

**Query 12 — Different salary ranges**

CASE assigns each employee to one of four non-overlapping salary ranges. A common table expression assigns the range first, then GROUP BY counts employees in each range.

| Monthly base salary | Active employees |
|---|---:|
| Below ₹40,000 | 15 |
| ₹40,000–₹59,999 | 24 |
| ₹60,000–₹79,999 | 11 |
| ₹80,000 and above | 5 |

This shows the pay distribution for budget planning. It does not establish whether individual salaries are appropriate for their roles.

**Query 13 — Salary changes during 2025**

LAG is a window function that looks at the previous record in an ordered group. PARTITION BY employee_id keeps salary histories separate; ORDER BY effective_date puts them in chronological order. I calculate the previous salary before filtering to 2025, so earlier records remain available. The increment is new salary minus previous salary. The increment percentage is the difference divided by previous salary, multiplied by 100. Aditi Bhat's salary changed from ₹1,22,000 to ₹1,29,500, an increase of ₹7,500 or 6.15%. There are 25 salary changes: 13 annual salary adjustments and 12 promotion-related increases.

### Leave management

**Query 14 — Applications by approval status**

I grouped leave requests by status. COUNT tells me the number of requests and SUM tells me the requested working days. There were 405 approved, 45 rejected and 11 pending applications. These are requests, not unique employees.

**Query 15 — Approved leave by category**

Using WHERE, I kept only approved requests and grouped them by leave type. The totals are 390 annual leave days, 147 sick leave days and 103 personal leave days, making 640 approved days in total. This helps understand the approved leave taken rather than counting rejected or undecided requests.

**Query 16 — Leave applications waiting for a decision**

I used JOIN to display the employee name and department for each request, with WHERE to keep pending requests. There are 11 pending requests covering 11 requested working days. Human Resources can follow up without assuming the requests should automatically be approved or rejected.

**Query 17 — Leave approval percentage**

I filtered out pending requests because they have not been decided. COUNT and conditional SUM count the 450 decided requests and the 405 approvals.

Approval percentage = (405 / 450) × 100 = 90%.

NULLIF prevents dividing by zero if there are no decided requests. This describes application processing, not employee conduct.

**Query 18 — Remaining leave balances**

I joined the leave balance view with the employee snapshot. The view calculates remaining days as allowed days minus approved days. Aarav Sharma has 18 annual leave days, has used 5 and has 13 remaining. The output has 165 balances across 55 active employees and three leave categories. The information is useful for answering leave enquiries and planning future leave.

**Query 19 — Low remaining leave balances**

I filtered the leave balance with WHERE remaining_days <= 2. There are 25 category balances at or below two days. Since each employee has three categories, this is not necessarily 25 different employees. Human Resources can check available entitlements. Approved leave, including sick leave, should not be treated as a performance problem.

**Query 20 — Approved leave by month**

Using DATE_FORMAT to extract the year and month and SUM to add approved workdays, I calculated monthly totals. March had the highest total of 79 approved leave days, compared with 34 days in January. This helps managers plan staffing coverage. The approach works because requests in this dataset stay within one month; a larger system must allocate cross-month requests to their actual days.

### Attendance

**Query 21 — Attendance by department**

I joined the annual attendance summary and employee snapshot, used SUM to calculate scheduled, present, approved leave and other absence days, then calculated presence percentage from total present days divided by total scheduled days. This is preferable to averaging individual attendance percentages. Customer Support had 2,195 scheduled days, 2,050 present days, 113 approved leave days and 32 other absence days, giving 93.39% presence. This describes available staffing. Approved leave is reported separately and is not misconduct.

**Query 22 — Monthly other absence trends**

I grouped monthly records and divided other absence days by scheduled days. September had the highest other absence rate of 2.07%, and October had the lowest at 0.95%. Management can explore monthly trends, but the database does not explain why someone was absent. No disciplinary conclusion should be drawn.

### Performance and promotion analysis

**Query 23 — December performance review status**

LEFT JOIN keeps employees even if a December review is missing. CASE classifies each as review recorded, review pending, or not due. Reema Ansari joined on 1 November and was not due under the example 90-day rule. This avoids incorrectly treating a new joiner as having an overdue review.

**Query 24 — December performance rating distribution**

I grouped the actual recorded December reviews by rating. There were 2 ratings of 2, 20 ratings of 3, 21 ratings of 4 and 8 ratings of 5. This gives 51 recorded reviews. Missing reviews are not rated zero, and there are no recorded ratings of 1 in December. The distribution can support discussions about employee development, but ratings alone do not describe overall performance.

**Query 25 — Promotions and associated salary changes**

I joined promotion records with employee information and salary history using both the employee identifier and effective date. LAG retrieves the salary before the promotion. On 1 March, Pranav Deshmukh moved from Software Developer to Senior Software Developer, and his monthly salary increased from ₹58,500 to ₹68,500, or 17.09%. The query records 12 promotions and links career progression to salary history.

**Query 26 — Promotion rate by department**

I counted distinct employees promoted and divided this by the distinct employee population employed at any point during 2025. COUNT(DISTINCT) prevents counting one person twice if there are multiple promotions. Each department had 2 employees promoted out of 10 employed during the year, giving 20%. The equal rates are part of the fictional data and do not prove promotion fairness.

**Query 27 — December review completion**

I used LEFT JOIN to retain employees without reviews and filtered active employees to those with at least 90 days of service. There were 54 employees due for a review, 51 recorded and 3 pending.

Completion percentage = (51 / 54) × 100 = 94.44%.

This helps managers follow up on the three outstanding reviews without including the new joiner who was not due.

### Combined management report

**Query 28 — Department summary**

I used three common table expressions (WITH) to aggregate workforce and salary, approved leave, and promotions separately. LEFT JOIN then connects these results to every department. COALESCE substitutes zero for missing totals.

I calculated each source separately because an employee may have several leave requests and reviews. If I joined all records directly, the same salary could appear multiple times, giving an incorrect total.

| Department | Active employees | Monthly salary (rupees) | Approved leave days in 2025 | Employees promoted in 2025 |
|---|---:|---:|---:|---:|
| Customer Support | 9 | 3,01,000 | 113 | 2 |
| Finance | 9 | 5,44,500 | 102 | 2 |
| Human Resources | 10 | 5,33,000 | 105 | 2 |
| Information Technology | 9 | 6,29,500 | 85 | 2 |
| Operations | 9 | 5,04,000 | 116 | 2 |
| Sales | 9 | 4,56,500 | 119 | 2 |
| Total | 55 | 29,68,500 | 640 | 12 |

Salary and active employee totals use the year-end population, whereas leave and promotions cover the full year, including employees who subsequently left.

## 5. What the results mean for management

If I were presenting this analysis to the Human Resources manager, I would make the following suggestions:

1. **Workforce planning:** The workforce increased from 52 to 55 after eight hires and five exits. Understand each department's needs and investigate the reasons for exits before planning replacement hiring.
2. **Salary budget:** Start with the current monthly base salary commitment of ₹29,68,500. Separately budget for recruitment, increments, benefits, employer contributions and other costs.
3. **Leave administration:** Follow up on 11 pending requests and help employees understand their leave balances. Use leave trends to plan coverage.
4. **Attendance:** Review other absence patterns alongside operational requirements. Keep approved leave separate and understand individual circumstances before drawing conclusions.
5. **Employee development:** Ensure the three overdue December reviews are completed. Managers should provide meaningful feedback rather than relying on a score alone.
6. **Career progression:** Maintain records of promotions and salary adjustments and review future promotion criteria with appropriate human oversight.

## 6. SQL commands and functions used

| SQL concept | Why I used it |
|---|---|
| CREATE TABLE | Defines the columns and rules for storing information. |
| INSERT INTO | Adds fictional sample records. |
| PRIMARY KEY and FOREIGN KEY | Identify records and connect related tables. |
| NOT NULL, UNIQUE and CHECK | Prevent missing required data, duplicate keys and certain invalid values. |
| CREATE INDEX | Supports lookups on frequently searched columns. |
| SELECT, FROM and WHERE | Retrieve particular information and filter it. |
| ORDER BY and LIMIT | Sort and limit results. |
| COUNT, SUM and AVG | Calculate counts, totals and averages. |
| GROUP BY | Calculate results for each department, category or month. |
| JOIN | Match related records. |
| LEFT JOIN | Keep records even where related data is missing. |
| CASE WHEN | Classify rows or count based on conditions. |
| BETWEEN and IN | Filter ranges or lists of values. |
| DATE_FORMAT and DATEDIFF | Extract months or calculate date differences in MySQL. |
| DATE_ADD and WEEKDAY | Generate and check working days in the validation queries. |
| WITH RECURSIVE | Generate dates and months for checking attendance and leave. |
| ROUND, NULLIF and COALESCE | Round results, prevent division by zero and replace missing totals. |
| WITH | Name an intermediate query to simplify a calculation. |
| ROW_NUMBER and LAG | Select the latest row or compare successive salary records. |
| COUNT(DISTINCT ...) | Count an employee once when multiple related records exist. |
| CREATE VIEW | Save commonly used queries for reuse. |
| CREATE DATABASE and USE | Create and select the named MySQL database. |
| START TRANSACTION and COMMIT | Insert the example records together in a transaction; schema changes are separate. |
| CHECK TABLE | Ask MySQL to check table-level status. |

I chose MySQL because it is a relational database system suited to organising connected tables and running business queries. The setup script creates the database and loads the example records on a MySQL server. I used InnoDB so the relationships and transaction rules are enforced. MySQL Workbench can be used to write and run the queries.

## 7. Data validation

I included a separate data quality script. MySQL CHECK TABLE should report OK for the eight tables, and the twelve exception queries should return no rows. The source data and equivalent query calculations were checked locally, with matching results. I was unable to execute the MySQL-specific scripts against a live MySQL server in the available environment. The figures described here are expected results based on the included sample records.

The checks cover salary dates, starting salaries, leave allowance and approved leave consistency, workday calculations, employment dates, attendance, overlapping approved leave, review dates and promotion records. Passing these checks does not guarantee that every possible rule of a real Human Resources system has been implemented.

## 8. Limitations and future improvement

This is a fictional fixed-period portfolio project. A real company would also need secure access permissions, audit history, public holiday calendars, prorated leave allowances, contract dates, department transfers, payroll payments and deductions, privacy safeguards and human approval for employment decisions.

I kept the example small so that each calculation could be followed directly in the SQL files. No private employee contact information, bank details or actual salary data are included.

## 9. Conclusion

This exercise demonstrates the complete process of designing a relational database, inserting sample records, validating data, asking business questions and interpreting the results. Rather than simply displaying information, I used SQL to support workforce planning, salary budgeting, leave administration, attendance reporting, performance tracking and promotion history.

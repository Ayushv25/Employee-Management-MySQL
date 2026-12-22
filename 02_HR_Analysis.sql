-- Employee Management and Workforce Analysis
-- 28 business questions, with short explanations.
-- Reporting period: calendar year 2025. Run 01_Create_Database.sql first
-- on a MySQL server. Each SELECT can be run separately.
-- Currency: Indian rupees; monthly salary means gross base salary.
-- Active means employed at 31 December 2025. Exits are first non-employed dates.

USE employee_management;

-- Q01 | Who are the active employees?
-- WHERE filters the reusable employee snapshot; ORDER BY makes the list readable.
SELECT employee_id, employee_name, department_name, job_title, employment_type
FROM employee_snapshot
WHERE employee_status = 'Active'
ORDER BY employee_name;

-- Q02 | What is the workforce size at the end of the year?
-- Conditional counting separates active employees from those who exited.
SELECT COUNT(*) AS employee_records,
       SUM(CASE WHEN employee_status = 'Active' THEN 1 ELSE 0 END) AS active_employees,
       SUM(CASE WHEN employee_status = 'Exited' THEN 1 ELSE 0 END) AS exited_employees
FROM employee_snapshot;

-- Q03 | How many active employees work in each department?
-- GROUP BY collects people into departments; COUNT measures each group.
SELECT department_name, COUNT(*) AS active_employees
FROM employee_snapshot
WHERE employee_status = 'Active'
GROUP BY department_name
ORDER BY active_employees DESC, department_name;

-- Q04 | How are permanent and contract employees distributed?
-- Group by employment type so the workload mix is visible.
SELECT employment_type, COUNT(*) AS active_employees
FROM employee_snapshot
WHERE employee_status = 'Active'
GROUP BY employment_type
ORDER BY active_employees DESC, employment_type;

-- Q05 | How many employees joined each month in 2025?
-- DATE_FORMAT extracts the year and month from the date; months with no hires are not listed.
SELECT DATE_FORMAT(hire_date, '%Y-%m') AS hire_month, COUNT(*) AS hires
FROM employees
WHERE hire_date BETWEEN '2025-01-01' AND '2025-12-31'
GROUP BY hire_month
ORDER BY hire_month;

-- Q06 | How many employees exited each department in 2025?
-- JOIN supplies the department name; left join keeps departments with no exits.
SELECT d.department_name, COUNT(e.employee_id) AS exits
FROM departments d
LEFT JOIN employees e ON d.department_id = e.department_id
    AND e.exit_date BETWEEN '2025-01-01' AND '2025-12-31'
GROUP BY d.department_name
ORDER BY exits DESC, d.department_name;

-- Q07 | What is the annual employee turnover rate?
-- Use exits divided by average opening and closing headcount, not current headcount alone.
WITH totals AS (
    SELECT
        SUM(CASE WHEN hire_date < '2025-01-01'
                  AND (exit_date IS NULL OR exit_date >= '2025-01-01')
                 THEN 1 ELSE 0 END) AS opening_headcount,
        SUM(CASE WHEN hire_date BETWEEN '2025-01-01' AND '2025-12-31'
                 THEN 1 ELSE 0 END) AS annual_hires,
        SUM(CASE WHEN exit_date BETWEEN '2025-01-01' AND '2025-12-31'
                 THEN 1 ELSE 0 END) AS annual_exits,
        SUM(CASE WHEN hire_date <= '2025-12-31'
                  AND (exit_date IS NULL OR exit_date > '2025-12-31')
                 THEN 1 ELSE 0 END) AS closing_headcount
    FROM employees
)
SELECT opening_headcount, annual_hires, annual_exits, closing_headcount,
       ROUND((opening_headcount + closing_headcount) / 2.0, 2) AS average_headcount,
       ROUND(100.0 * annual_exits /
          NULLIF((opening_headcount + closing_headcount) / 2.0, 0), 2) AS turnover_percent
FROM totals;

-- Q08 | How long have active employees worked here?
-- DATEDIFF calculates the difference between two dates; 365.25 approximates years.
SELECT employee_name, department_name, hire_date,
       ROUND((DATEDIFF('2025-12-31', hire_date)) / 365.25, 1) AS years_of_service
FROM employee_snapshot
WHERE employee_status = 'Active'
ORDER BY years_of_service DESC, employee_name;

-- Q09 | What is the current monthly salary cost?
-- SUM gives the monthly base salary commitment, not historical payments.
SELECT COUNT(*) AS active_employees,
       SUM(monthly_salary) AS monthly_base_salary_cost,
       ROUND(AVG(monthly_salary), 2) AS average_monthly_salary,
       SUM(monthly_salary) * 12 AS annualised_base_salary_cost
FROM employee_snapshot
WHERE employee_status = 'Active';

-- Q10 | What are salary costs and average salaries by department?
-- Grouped SUM and AVG compare budget exposure and pay levels.
SELECT department_name, COUNT(*) AS employees,
       SUM(monthly_salary) AS monthly_salary_cost,
       ROUND(AVG(monthly_salary), 2) AS average_monthly_salary
FROM employee_snapshot
WHERE employee_status = 'Active'
GROUP BY department_name
ORDER BY monthly_salary_cost DESC, department_name;

-- Q11 | Who holds the five highest monthly salaries?
-- Sorting descending and LIMIT returns five rows; employee ID resolves ties consistently.
SELECT employee_name, department_name, job_title, monthly_salary
FROM employee_snapshot
WHERE employee_status = 'Active'
ORDER BY monthly_salary DESC, employee_id
LIMIT 5;

-- Q12 | How are active employees distributed across monthly salary ranges?
-- CASE assigns each employee to a non-overlapping salary band.
WITH salary_bands AS (
    SELECT CASE WHEN monthly_salary < 40000 THEN 'Below 40,000'
                WHEN monthly_salary < 60000 THEN '40,000 to 59,999'
                WHEN monthly_salary < 80000 THEN '60,000 to 79,999'
                ELSE '80,000 and above' END AS salary_band,
           CASE WHEN monthly_salary < 40000 THEN 1
                WHEN monthly_salary < 60000 THEN 2
                WHEN monthly_salary < 80000 THEN 3 ELSE 4 END AS band_order
    FROM employee_snapshot
    WHERE employee_status = 'Active'
)
SELECT salary_band, COUNT(*) AS employee_count
FROM salary_bands
GROUP BY salary_band, band_order
ORDER BY band_order;

-- Q13 | Which employees received a salary change in 2025?
-- LAG looks at the preceding salary record for the same employee.
-- Filter to 2025 after computing LAG, so older starting salaries are not lost.
WITH changes AS (
    SELECT employee_id, effective_date, change_reason, monthly_salary,
           LAG(monthly_salary) OVER (
               PARTITION BY employee_id ORDER BY effective_date
           ) AS previous_salary
    FROM salary_history
)
SELECT e.employee_name, c.effective_date, c.change_reason,
       c.previous_salary, c.monthly_salary AS new_salary,
       c.monthly_salary - c.previous_salary AS increase_amount,
       ROUND(100.0 * (c.monthly_salary - c.previous_salary) /
             NULLIF(c.previous_salary, 0), 2) AS increase_percent
FROM changes c
JOIN employees e ON c.employee_id = e.employee_id
WHERE c.effective_date BETWEEN '2025-01-01' AND '2025-12-31'
  AND c.previous_salary IS NOT NULL
ORDER BY c.effective_date, e.employee_name;

-- Q14 | How many leave requests were approved, rejected or pending?
-- Count requests and total requested working days; statuses must stay separate.
SELECT request_status, COUNT(*) AS request_count,
       SUM(requested_workdays) AS requested_days
FROM leave_requests
WHERE start_date BETWEEN '2025-01-01' AND '2025-12-31'
GROUP BY request_status
ORDER BY request_count DESC;

-- Q15 | How many leave days were taken by category?
-- Only approved requests count as leave taken.
SELECT leave_type, COUNT(*) AS approved_requests,
       SUM(requested_workdays) AS approved_days
FROM leave_requests
WHERE request_status = 'Approved'
  AND start_date >= '2025-01-01' AND end_date <= '2025-12-31'
GROUP BY leave_type
ORDER BY approved_days DESC, leave_type;

-- Q16 | Which leave requests need a decision?
-- Filter for pending requests; leave balance has not been deducted.
SELECT e.employee_name, s.department_name, r.leave_type,
       r.start_date, r.end_date, r.requested_workdays
FROM leave_requests r
JOIN employees e ON r.employee_id = e.employee_id
JOIN employee_snapshot s ON r.employee_id = s.employee_id
WHERE r.request_status = 'Pending'
ORDER BY r.start_date, e.employee_name;

-- Q17 | What percentage of decided leave requests were approved?
-- Pending requests are excluded because no decision has been made.
SELECT COUNT(*) AS decided_requests,
       SUM(CASE WHEN request_status = 'Approved' THEN 1 ELSE 0 END) AS approved_requests,
       ROUND(100.0 * SUM(CASE WHEN request_status = 'Approved' THEN 1 ELSE 0 END)
             / NULLIF(COUNT(*), 0), 2) AS approval_percent
FROM leave_requests
WHERE request_status IN ('Approved', 'Rejected')
  AND start_date BETWEEN '2025-01-01' AND '2025-12-31';

-- Q18 | What are the remaining leave balances of active employees?
-- Join the snapshot to the leave balance view to get names and balances by type.
SELECT s.employee_name, s.department_name, b.leave_type,
       b.allowed_days, b.approved_days, b.remaining_days
FROM leave_balance_2025 b
JOIN employee_snapshot s ON b.employee_id = s.employee_id
WHERE s.employee_status = 'Active'
ORDER BY s.employee_name, b.leave_type;

-- Q19 | Which leave categories have two days or less remaining?
-- This is a leave-planning check only, never a performance judgement.
SELECT s.employee_name, s.department_name, b.leave_type, b.remaining_days
FROM leave_balance_2025 b
JOIN employee_snapshot s ON b.employee_id = s.employee_id
WHERE s.employee_status = 'Active'
  AND b.remaining_days <= 2
ORDER BY b.remaining_days, s.employee_name, b.leave_type;

-- Q20 | How many approved leave days occurred each month?
-- All sample requests start and end in one month, so grouping by start month is valid.
SELECT DATE_FORMAT(start_date, '%Y-%m') AS leave_month,
       SUM(requested_workdays) AS approved_leave_days
FROM leave_requests
WHERE request_status = 'Approved'
  AND start_date >= '2025-01-01' AND end_date <= '2025-12-31'
GROUP BY leave_month
ORDER BY leave_month;

-- Q21 | What is the attendance breakdown by department?
-- Use totals to calculate a weighted rate. Approved leave is shown separately.
SELECT s.department_name,
       SUM(a.scheduled_days) AS scheduled_days,
       SUM(a.present_days) AS present_days,
       SUM(a.approved_leave_days) AS approved_leave_days,
       SUM(a.other_absence_days) AS other_absence_days,
       ROUND(100.0 * SUM(a.present_days) / NULLIF(SUM(a.scheduled_days), 0), 2)
           AS presence_percent
FROM attendance_summary_2025 a
JOIN employee_snapshot s ON a.employee_id = s.employee_id
GROUP BY s.department_name
ORDER BY s.department_name;

-- Q22 | How does monthly absence compare during the year?
-- The absence rate uses only other absence days, never approved leave.
SELECT attendance_month,
       SUM(scheduled_workdays) AS scheduled_days,
       SUM(approved_leave_days) AS approved_leave_days,
       SUM(other_absence_days) AS other_absence_days,
       ROUND(100.0 * SUM(other_absence_days) /
             NULLIF(SUM(scheduled_workdays), 0), 2) AS other_absence_percent
FROM attendance_monthly
GROUP BY attendance_month
ORDER BY attendance_month;

-- Q23 | Which active employees have completed their December review?
-- LEFT JOIN keeps employees with no review, and CASE distinguishes missing reviews
-- from a new-hire review that is not due under the fictional 90-day policy.
SELECT s.employee_name, s.department_name,
       CASE WHEN DATEDIFF('2025-12-31', s.hire_date) < 90 THEN 'Not due'
            WHEN p.review_id IS NULL THEN 'Review pending'
            ELSE 'Review recorded' END AS review_status,
       p.rating
FROM employee_snapshot s
LEFT JOIN performance_reviews p ON s.employee_id = p.employee_id
    AND p.review_date = '2025-12-31'
WHERE s.employee_status = 'Active'
ORDER BY review_status, s.employee_name;

-- Q24 | What is the distribution of recorded December ratings?
-- Count actual reviews only. A missing review is not a zero rating.
SELECT p.rating, COUNT(*) AS reviews
FROM performance_reviews p
JOIN employee_snapshot s ON p.employee_id = s.employee_id
WHERE p.review_date = '2025-12-31' AND s.employee_status = 'Active'
GROUP BY p.rating
ORDER BY p.rating;

-- Q25 | Who received a promotion in 2025 and how did salary change?
-- Match the promotion date to the effective salary and use LAG for the prior salary.
WITH salary_changes AS (
    SELECT employee_id, effective_date, monthly_salary,
           LAG(monthly_salary) OVER (
               PARTITION BY employee_id ORDER BY effective_date
           ) AS previous_salary
    FROM salary_history
)
SELECT e.employee_name, p.promotion_date, p.previous_title, p.new_title,
       s.previous_salary, s.monthly_salary AS new_salary,
       ROUND(100.0 * (s.monthly_salary - s.previous_salary) /
             NULLIF(s.previous_salary, 0), 2) AS increase_percent
FROM promotions p
JOIN employees e ON p.employee_id = e.employee_id
JOIN salary_changes s ON p.employee_id = s.employee_id
    AND p.promotion_date = s.effective_date
WHERE p.promotion_date BETWEEN '2025-01-01' AND '2025-12-31'
ORDER BY p.promotion_date, e.employee_name;

-- Q26 | How frequently were employees promoted by department?
-- Denominator includes everyone employed for any portion of 2025.
-- COUNT(DISTINCT) avoids double-counting a person if future data has multiple promotions.
SELECT d.department_name,
       COUNT(DISTINCT e.employee_id) AS employees_during_year,
       COUNT(DISTINCT p.employee_id) AS employees_promoted,
       ROUND(100.0 * COUNT(DISTINCT p.employee_id) /
             NULLIF(COUNT(DISTINCT e.employee_id), 0), 2) AS promoted_percent
FROM departments d
LEFT JOIN employees e ON d.department_id = e.department_id
    AND e.hire_date <= '2025-12-31'
    AND (e.exit_date IS NULL OR e.exit_date > '2025-01-01')
LEFT JOIN promotions p ON e.employee_id = p.employee_id
    AND p.promotion_date BETWEEN '2025-01-01' AND '2025-12-31'
GROUP BY d.department_name
ORDER BY employees_promoted DESC, d.department_name;

-- Q27 | What is the December performance review completion rate?
-- Only active employees with 90 or more days of service are due for a review.
SELECT COUNT(*) AS reviews_due,
       COUNT(p.review_id) AS reviews_recorded,
       COUNT(*) - COUNT(p.review_id) AS reviews_pending,
       ROUND(100.0 * COUNT(p.review_id) / NULLIF(COUNT(*), 0), 2) AS completion_percent
FROM employee_snapshot s
LEFT JOIN performance_reviews p ON s.employee_id = p.employee_id
    AND p.review_date = '2025-12-31'
WHERE s.employee_status = 'Active'
  AND DATEDIFF('2025-12-31', s.hire_date) >= 90;

-- Q28 | What should a department-level human resources summary contain?
-- Aggregate each source separately before joining, avoiding multiplication of
-- salary rows by leave requests or review events. This is a monitoring report.
WITH workforce AS (
    SELECT department_name, COUNT(*) AS active_employees,
           SUM(monthly_salary) AS monthly_salary_cost
    FROM employee_snapshot
    WHERE employee_status = 'Active'
    GROUP BY department_name
),
leave_totals AS (
    SELECT s.department_name, SUM(r.requested_workdays) AS approved_leave_days
    FROM leave_requests r
    JOIN employee_snapshot s ON r.employee_id = s.employee_id
    WHERE r.request_status = 'Approved'
      AND r.start_date >= '2025-01-01' AND r.end_date <= '2025-12-31'
    GROUP BY s.department_name
),
promotion_totals AS (
    SELECT s.department_name, COUNT(DISTINCT p.employee_id) AS employees_promoted
    FROM promotions p
    JOIN employee_snapshot s ON p.employee_id = s.employee_id
    WHERE p.promotion_date BETWEEN '2025-01-01' AND '2025-12-31'
    GROUP BY s.department_name
)
SELECT d.department_name, COALESCE(w.active_employees, 0) AS active_employees,
       COALESCE(w.monthly_salary_cost, 0) AS monthly_salary_cost,
       COALESCE(l.approved_leave_days, 0) AS approved_leave_days_2025,
       COALESCE(p.employees_promoted, 0) AS employees_promoted_2025
FROM departments d
LEFT JOIN workforce w ON d.department_name = w.department_name
LEFT JOIN leave_totals l ON d.department_name = l.department_name
LEFT JOIN promotion_totals p ON d.department_name = p.department_name
ORDER BY d.department_name;

-- Data quality checks. Use after loading the MySQL database.
-- CHECK TABLE reports table-level status. The 12 numbered exception queries
-- should return no rows for the fictional sample data.

USE employee_management;

CHECK TABLE departments, employees, salary_history, leave_allowances,
            leave_requests, attendance_monthly, performance_reviews, promotions;

-- Check 1: Salary records must occur during employment.
SELECT s.*
FROM salary_history s JOIN employees e USING (employee_id)
WHERE s.effective_date < e.hire_date
   OR (e.exit_date IS NOT NULL AND s.effective_date >= e.exit_date);

-- Check 2: Every employee must have a starting salary on their hire date.
SELECT e.employee_id, e.employee_name
FROM employees e LEFT JOIN salary_history s
    ON e.employee_id = s.employee_id
   AND e.hire_date = s.effective_date
   AND s.change_reason = 'Starting salary'
WHERE s.employee_id IS NULL;

-- Check 3: Leave requests must fall in the employment period and sample year.
SELECT r.*
FROM leave_requests r JOIN employees e USING (employee_id)
WHERE r.start_date < e.hire_date
   OR (e.exit_date IS NOT NULL AND r.end_date >= e.exit_date)
   OR r.start_date < '2025-01-01' OR r.end_date > '2025-12-31'
   OR DATE_FORMAT(r.start_date, '%Y-%m') <> DATE_FORMAT(r.end_date, '%Y-%m');

-- Check 4: No overlapping leave requests for the same employee.
SELECT a.request_id, b.request_id AS conflicting_request
FROM leave_requests a
JOIN leave_requests b ON a.employee_id = b.employee_id AND a.request_id < b.request_id
    AND a.start_date <= b.end_date AND b.start_date <= a.end_date;

-- Check 5: Weekday counts in request date ranges agree with requested working days.
WITH RECURSIVE request_days AS (
    SELECT request_id, start_date AS work_date, end_date FROM leave_requests
    UNION ALL
    SELECT request_id, DATE_ADD(work_date, INTERVAL 1 DAY), end_date
    FROM request_days WHERE work_date < end_date
),
counts AS (
    SELECT request_id,
           SUM(CASE WHEN WEEKDAY(work_date) < 5 THEN 1 ELSE 0 END) AS weekdays
    FROM request_days GROUP BY request_id
)
SELECT r.request_id, r.requested_workdays, c.weekdays
FROM leave_requests r JOIN counts c USING (request_id)
WHERE r.requested_workdays <> c.weekdays;

-- Check 6: No approved leave balance goes below zero.
SELECT * FROM leave_balance_2025 WHERE remaining_days < 0;

-- Check 7: Each expected employee-month has one attendance row and no extra row.
WITH RECURSIVE months(month_start) AS (
    SELECT CAST('2025-01-01' AS DATE)
    UNION ALL
    SELECT DATE_ADD(month_start, INTERVAL 1 MONTH) FROM months WHERE month_start < '2025-12-01'
),
expected AS (
    SELECT e.employee_id, m.month_start
    FROM employees e CROSS JOIN months m
    WHERE e.hire_date <= m.month_start
      AND (e.exit_date IS NULL OR e.exit_date > m.month_start)
)
SELECT e.employee_id, e.month_start, 'Missing attendance' AS problem
FROM expected e LEFT JOIN attendance_monthly a
    ON a.employee_id = e.employee_id AND a.attendance_month = e.month_start
WHERE a.employee_id IS NULL
UNION ALL
SELECT a.employee_id, a.attendance_month, 'Unexpected attendance'
FROM attendance_monthly a LEFT JOIN expected e
    ON a.employee_id = e.employee_id AND a.attendance_month = e.month_start
WHERE e.employee_id IS NULL;

-- Check 8: Attendance days add up and approved leave matches request totals.
WITH approved AS (
    SELECT employee_id, CAST(DATE_FORMAT(start_date, '%Y-%m-01') AS DATE) AS attendance_month,
           SUM(requested_workdays) AS leave_days
    FROM leave_requests WHERE request_status = 'Approved'
    GROUP BY employee_id, CAST(DATE_FORMAT(start_date, '%Y-%m-01') AS DATE)
)
SELECT a.*
FROM attendance_monthly a
LEFT JOIN approved r USING (employee_id, attendance_month)
WHERE a.scheduled_workdays <> a.present_days + a.approved_leave_days + a.other_absence_days
   OR a.approved_leave_days <> COALESCE(r.leave_days, 0);

-- Check 9: Scheduled days are weekdays within each sample attendance month.
WITH RECURSIVE dates(work_date) AS (
    SELECT CAST('2025-01-01' AS DATE)
    UNION ALL SELECT DATE_ADD(work_date, INTERVAL 1 DAY) FROM dates WHERE work_date < '2025-12-31'
),
month_days AS (
    SELECT CAST(DATE_FORMAT(work_date, '%Y-%m-01') AS DATE) AS attendance_month,
           SUM(CASE WHEN WEEKDAY(work_date) < 5 THEN 1 ELSE 0 END) AS weekdays
    FROM dates GROUP BY CAST(DATE_FORMAT(work_date, '%Y-%m-01') AS DATE)
)
SELECT a.employee_id, a.attendance_month, a.scheduled_workdays, m.weekdays
FROM attendance_monthly a JOIN month_days m USING (attendance_month)
WHERE a.scheduled_workdays <> m.weekdays;

-- Check 10: Promotions must match role change and a higher effective salary.
WITH salary_changes AS (
    SELECT sh.*, LAG(job_title) OVER (
        PARTITION BY employee_id ORDER BY effective_date
    ) AS old_title,
    LAG(monthly_salary) OVER (
        PARTITION BY employee_id ORDER BY effective_date
    ) AS old_salary
    FROM salary_history sh
)
SELECT p.*
FROM promotions p LEFT JOIN salary_changes s
    ON p.employee_id = s.employee_id AND p.promotion_date = s.effective_date
WHERE s.employee_id IS NULL OR s.old_title IS NULL
   OR s.old_title <> p.previous_title OR s.job_title <> p.new_title
   OR s.change_reason <> 'Promotion' OR s.monthly_salary <= s.old_salary;

-- Check 11: Every salary marked as a promotion must have a corresponding event.
SELECT s.*
FROM salary_history s LEFT JOIN promotions p
    ON s.employee_id = p.employee_id AND s.effective_date = p.promotion_date
WHERE s.change_reason = 'Promotion' AND p.promotion_id IS NULL;

-- Check 12: Reviews must occur during employment and after 90 days of service.
SELECT r.*
FROM performance_reviews r JOIN employees e USING (employee_id)
WHERE r.review_date < e.hire_date
   OR DATEDIFF(r.review_date, e.hire_date) < 90
   OR (e.exit_date IS NOT NULL AND r.review_date >= e.exit_date);

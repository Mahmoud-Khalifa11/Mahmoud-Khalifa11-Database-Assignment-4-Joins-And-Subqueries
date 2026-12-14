USE LmsTrainingLab;
GO

-- Task 01
SELECT
    c.Code                            AS Code,
    UPPER(c.Title)                    AS Title,
    d.Name                            AS DepartmentName,
    c.CreditHours                     AS CreditHours,
    CAST(c.Price AS DECIMAL(10, 2))   AS Price
FROM academic.Courses AS c
INNER JOIN academic.Departments AS d
    ON d.Id = c.DepartmentId
WHERE c.IsActive = 1
ORDER BY c.Price DESC, c.Code ASC;
GO

-- Task 02
SELECT
    d.Code                                      AS DeptCode,
    d.Name                                      AS Department,
    c.Code                                      AS CourseCode,
    ISNULL(c.Title, N'No Courses Available')    AS Course
FROM academic.Departments AS d
LEFT JOIN academic.Courses AS c
    ON c.DepartmentId = d.Id
ORDER BY d.Name ASC, c.Title ASC;
GO

-- Task 03
SELECT
    sp.StudentNumber                                            AS StudentNo,
    CONCAT(u.FirstName, N' ', u.LastName)                       AS FullName,
    u.Email                                                     AS Email,
    ISNULL(NULLIF(LTRIM(RTRIM(u.PhoneNumber)), N''),
           N'Not Provided')                                     AS Phone,
    sp.AdmissionDate                                            AS Admitted,
    DATEDIFF(DAY, sp.AdmissionDate,
             CAST(SYSUTCDATETIME() AS DATE))                    AS DaysSinceAdmission,
    CAST(sp.CurrentGpa AS DECIMAL(4, 2))                        AS Gpa
FROM [identity].StudentProfiles AS sp
INNER JOIN [identity].Users AS u
    ON u.Id = sp.UserId
ORDER BY sp.AdmissionDate DESC, sp.StudentNumber ASC;
GO

-- Task 04
SELECT
    c.Code                            AS Code,
    c.Title                           AS Course,
    CAST(c.CreditHours AS INT)        AS CreditHours,
    CAST(c.Price AS DECIMAL(10, 2))   AS Price
FROM academic.Courses AS c
LEFT JOIN content.CourseModules AS m
    ON m.CourseId = c.Id
WHERE c.IsActive = 1
  AND m.Id IS NULL
ORDER BY c.CreditHours DESC, c.Title ASC;
GO

-- Task 05
SELECT
    sp.StudentNumber                                          AS StudentNo,
    i.InvoiceNumber                                           AS Invoice,
    CAST(i.TotalAmount AS DECIMAL(12, 2))                     AS Total,
    CAST(i.PaidAmount AS DECIMAL(12, 2))                      AS Paid,
    CAST(i.TotalAmount - i.PaidAmount AS DECIMAL(12, 2))      AS Remaining,
    CONVERT(VARCHAR(16), i.DueAtUtc, 120)                     AS DueUtc,
    DATEDIFF(DAY, SYSUTCDATETIME(), i.DueAtUtc)               AS DaysUntilDue
FROM finance.Invoices AS i
INNER JOIN [identity].StudentProfiles AS sp
    ON sp.Id = i.StudentId
WHERE i.TotalAmount - i.PaidAmount > 0
ORDER BY i.TotalAmount - i.PaidAmount DESC, i.InvoiceNumber ASC;
GO

-- Task 06
SELECT
    i.InvoiceNumber                                           AS Invoice,
    CAST(i.TotalAmount AS DECIMAL(12, 2))                     AS InvoiceTotal,
    CAST(ISNULL(p.Amount, 0) AS DECIMAL(12, 2))               AS Payment,
    CONVERT(VARCHAR(16), p.PaidAtUtc, 120)                    AS PaidAtUtc,
    CASE
        WHEN p.Id IS NULL THEN N'No Qualifying Payment'
        ELSE N'Payment Recorded'
    END                                                       AS Status
FROM finance.Invoices AS i
LEFT JOIN finance.Payments AS p
    ON p.InvoiceId = i.Id
   AND p.Amount >= 500
ORDER BY i.InvoiceNumber ASC, p.PaidAtUtc DESC;
GO

-- Task 07
SELECT
    c.Title                                   AS Course,
    c.Code + N'-' + s.SectionCode             AS Section,
    t.Name                                    AS Term,
    s.Capacity                                AS Seats,
    DATEDIFF(DAY, t.StartDate, t.EndDate)     AS TermLengthDays
FROM delivery.Sections AS s
INNER JOIN academic.Courses AS c
    ON c.Id = s.CourseId
INNER JOIN delivery.AcademicTerms AS t
    ON t.Id = s.TermId
WHERE c.IsActive = 1
ORDER BY t.StartDate DESC, Section ASC;
GO

-- Task 08
SELECT
    sp.StudentNumber                                              AS StudentNo,
    CONCAT(u.FirstName, N' ', u.LastName)                         AS FullName,
    s.SectionCode                                                 AS Section,
    CONVERT(VARCHAR(16), e.EnrolledAtUtc, 120)                    AS EnrolledAtUtc,
    CAST(e.FinalScore AS DECIMAL(6, 2))                           AS FinalScore,
    COALESCE(NULLIF(LTRIM(RTRIM(e.FinalGrade)), N''), N'Pending') AS Grade
FROM delivery.Enrollments AS e
INNER JOIN [identity].StudentProfiles AS sp
    ON sp.Id = e.StudentId
INNER JOIN [identity].Users AS u
    ON u.Id = sp.UserId
INNER JOIN delivery.Sections AS s
    ON s.Id = e.SectionId
ORDER BY e.FinalScore DESC, sp.StudentNumber ASC;
GO

-- Task 09
SELECT
    c.Title                              AS Course,
    m.Title                              AS Module,
    l.Title                              AS Lesson,
    ISNULL(l.EstimatedMinutes, 0)        AS Minutes,
    CASE
        WHEN m.Id IS NULL          THEN N'Module Missing'
        WHEN l.Id IS NULL          THEN N'Lesson Missing'
        WHEN l.IsPublished = 1     THEN N'Ready'
        ELSE N'Draft'
    END                                  AS Status
FROM academic.Courses AS c
LEFT JOIN content.CourseModules AS m
    ON m.CourseId = c.Id
LEFT JOIN content.Lessons AS l
    ON l.ModuleId = m.Id
ORDER BY c.Title ASC, c.Id ASC,
         m.SortOrder ASC, m.Id ASC,
         l.SortOrder ASC, l.Id ASC;
GO

-- Task 10
SELECT
    ip.EmployeeNumber                                           AS EmployeeNo,
    CONCAT(u.FirstName, N' ', u.LastName)                       AS Instructor,
    ip.AcademicTitle                                            AS Title,
    c.Title                                                     AS Course,
    s.SectionCode                                               AS Section,
    DATEDIFF(MONTH, ip.HireDate,
             CAST(SYSUTCDATETIME() AS DATE))                    AS MonthsOfService,
    CASE
        WHEN si.IsPrimary = 1 THEN N'Lead Instructor'
        WHEN si.IsPrimary = 0 THEN N'Supporting Instructor'
    END                                                         AS Responsibility
FROM [identity].InstructorProfiles AS ip
INNER JOIN [identity].Users AS u
    ON u.Id = ip.UserId
LEFT JOIN delivery.SectionInstructors AS si
    ON si.InstructorId = ip.Id
LEFT JOIN delivery.Sections AS s
    ON s.Id = si.SectionId
LEFT JOIN academic.Courses AS c
    ON c.Id = s.CourseId
ORDER BY ip.HireDate ASC,
         CONCAT(u.FirstName, N' ', u.LastName) ASC,
         ip.Id ASC,
         c.Title ASC,
         s.SectionCode ASC;
GO

-- Task 11
USE LmsTrainingLab;
GO
SELECT
    sp.StudentNumber                                          AS StudentNo,
    CONCAT(u.FirstName, N' ', u.LastName)                     AS Name,
    c.Code                                                    AS Code,
    c.Title                                                   AS Course,
    s.SectionCode                                             AS Section,
    CAST(c.PassingScore AS DECIMAL(6, 2))                     AS PassMark,
    CAST(e.FinalScore AS DECIMAL(6, 2))                       AS Score,
    CAST(e.FinalScore - c.PassingScore AS DECIMAL(6, 2))      AS Difference,
    CASE
        WHEN e.FinalScore IS NULL              THEN N'Pending'
        WHEN e.FinalScore >= c.PassingScore    THEN N'Passed'
        ELSE N'Failed'
    END                                                       AS Result
FROM delivery.Enrollments AS e
INNER JOIN [identity].StudentProfiles AS sp
    ON sp.Id = e.StudentId
INNER JOIN [identity].Users AS u
    ON u.Id = sp.UserId
INNER JOIN delivery.Sections AS s
    ON s.Id = e.SectionId
INNER JOIN academic.Courses AS c
    ON c.Id = s.CourseId
ORDER BY c.Title ASC, c.Id ASC,
         e.FinalScore DESC,
         sp.StudentNumber ASC, e.Id ASC;
GO

-- Task 12
SELECT
    c.Title                                                         AS Course,
    s.SectionCode                                                   AS Section,
    s.Capacity                                                      AS Capacity,
    COUNT(*)                                                        AS SeatsTaken,
    s.Capacity - COUNT(*)                                           AS SeatsLeft,
    CAST(100.0 * COUNT(*) / NULLIF(s.Capacity, 0) AS DECIMAL(8, 2)) AS OccupancyPercent
FROM delivery.Enrollments AS e
INNER JOIN ref.EnrollmentStatuses AS es
    ON es.Id = e.EnrollmentStatusId
INNER JOIN delivery.Sections AS s
    ON s.Id = e.SectionId
INNER JOIN academic.Courses AS c
    ON c.Id = s.CourseId
WHERE c.IsActive = 1
  AND es.CountsTowardCapacity = 1
GROUP BY s.Id, s.SectionCode, s.Capacity, c.Title
HAVING COUNT(*) >= 20
ORDER BY OccupancyPercent DESC, s.SectionCode ASC, c.Title ASC, s.Id ASC;
GO

-- Task 13
SELECT
    c.Code                                                      AS Code,
    c.Title                                                     AS Course,
    COUNT(*)                                                    AS Graded,
    CAST(MAX(e.FinalScore) AS DECIMAL(6, 2))                    AS Highest,
    CAST(MIN(e.FinalScore) AS DECIMAL(6, 2))                    AS Lowest,
    CAST(AVG(e.FinalScore) AS DECIMAL(6, 2))                    AS Average,
    SUM(CASE WHEN e.FinalScore >= c.PassingScore THEN 1 ELSE 0 END) AS Passed,
    SUM(CASE WHEN e.FinalScore <  c.PassingScore THEN 1 ELSE 0 END) AS Failed
FROM delivery.Enrollments AS e
INNER JOIN delivery.Sections AS s
    ON s.Id = e.SectionId
INNER JOIN academic.Courses AS c
    ON c.Id = s.CourseId
WHERE c.IsActive = 1
  AND e.FinalScore IS NOT NULL
GROUP BY c.Id, c.Code, c.Title, c.PassingScore
HAVING COUNT(*) >= 10
   AND AVG(e.FinalScore) >= 85
ORDER BY Average DESC, c.Code ASC;
GO

-- Task 14
SELECT
    YEAR(e.EnrolledAtUtc)                         AS Year,
    MONTH(e.EnrolledAtUtc)                        AS MonthNumber,
    CHOOSE(MONTH(e.EnrolledAtUtc),
           N'January', N'February', N'March', N'April',
           N'May', N'June', N'July', N'August',
           N'September', N'October', N'November', N'December')
                                                  AS Month,
    COUNT(*)                                      AS Enrollments,
    COUNT(DISTINCT e.StudentId)                   AS Students,
    COUNT(DISTINCT s.CourseId)                    AS Courses
FROM delivery.Enrollments AS e
INNER JOIN delivery.Sections AS s
    ON s.Id = e.SectionId
WHERE e.EnrolledAtUtc >= DATEFROMPARTS(YEAR(SYSUTCDATETIME()), 1, 1)
  AND e.EnrolledAtUtc <  DATEFROMPARTS(YEAR(SYSUTCDATETIME()) + 1, 1, 1)
GROUP BY YEAR(e.EnrolledAtUtc), MONTH(e.EnrolledAtUtc)
HAVING COUNT(*) >= 20
ORDER BY YEAR(e.EnrolledAtUtc) ASC, MONTH(e.EnrolledAtUtc) ASC;
GO

-- Task 15
SELECT
    c.Code                            AS Code,
    c.Title                           AS Title,
    CAST(c.Price AS DECIMAL(10, 2))   AS Price
FROM academic.Courses AS c
WHERE c.IsActive = 1
  AND c.Price > (
        SELECT AVG(a.Price)
        FROM academic.Courses AS a
        WHERE a.IsActive = 1
      )
ORDER BY c.Price DESC, c.Code ASC;
GO

-- Task 16
SELECT
    c.Code                            AS Code,
    c.Title                           AS Course,
    CAST(c.CreditHours AS INT)        AS CreditHours,
    CAST(c.Price AS DECIMAL(10, 2))   AS Price
FROM academic.Courses AS c
WHERE c.IsActive = 1
  AND c.CreditHours IN (
        SELECT DISTINCT TOP 2 a.CreditHours
        FROM academic.Courses AS a
        WHERE a.IsActive = 1
        ORDER BY a.CreditHours DESC
      )
ORDER BY c.CreditHours DESC, c.Price DESC, c.Code ASC;
GO

-- Task 17
SELECT
    c.Code                            AS Code,
    c.Title                           AS Course,
    CAST(c.CreditHours AS INT)        AS CreditHours,
    CAST(c.Price AS DECIMAL(10, 2))   AS Price
FROM academic.Courses AS c
WHERE c.IsActive = 1
  AND c.Price = (
        SELECT MAX(a.Price)
        FROM academic.Courses AS a
        WHERE a.IsActive = 1
          AND a.Price < (
                SELECT MAX(b.Price)
                FROM academic.Courses AS b
                WHERE b.IsActive = 1
              )
      )
ORDER BY c.CreditHours DESC, c.Title ASC, c.Code ASC;
GO

-- Task 18
SELECT
    UPPER(d.Name)                     AS Department,
    c.Code                            AS Code,
    c.Title                           AS Course,
    CAST(c.Price AS DECIMAL(10, 2))   AS Price
FROM academic.Courses AS c
INNER JOIN academic.Departments AS d
    ON d.Id = c.DepartmentId
WHERE c.IsActive = 1
  AND c.Price IS NOT NULL
  AND NOT EXISTS (
        SELECT 1
        FROM academic.Courses AS o
        WHERE o.DepartmentId = c.DepartmentId
          AND o.IsActive = 1
          AND o.Price > c.Price
      )
ORDER BY d.Name ASC, c.Title ASC, c.Code ASC;
GO


-- Task 19
SELECT
    d.Name                                         AS Department,
    COUNT(*)                                       AS GradedCourses,
    CAST(AVG(ca.CourseAverage) AS DECIMAL(6, 2))   AS DepartmentAverage
FROM (
        SELECT
            s.CourseId,
            AVG(e.FinalScore) AS CourseAverage
        FROM delivery.Enrollments AS e
        INNER JOIN delivery.Sections AS s
            ON s.Id = e.SectionId
        WHERE e.FinalScore IS NOT NULL
        GROUP BY s.CourseId
     ) AS ca
INNER JOIN academic.Courses AS c
    ON c.Id = ca.CourseId
INNER JOIN academic.Departments AS d
    ON d.Id = c.DepartmentId
GROUP BY d.Id, d.Name
ORDER BY DepartmentAverage DESC, d.Name ASC, d.Id ASC;
GO

-- Task 20
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

-- Developer A
SELECT DISTINCT
    s.Id,
    s.StudentNumber
FROM [identity].StudentProfiles AS s
INNER JOIN delivery.Enrollments AS e
    ON e.StudentId = s.Id
ORDER BY s.StudentNumber, s.Id;
GO

-- Developer B
SELECT
    s.Id,
    s.StudentNumber
FROM [identity].StudentProfiles AS s
WHERE EXISTS
(
    SELECT 1
    FROM delivery.Enrollments AS e
    WHERE e.StudentId = s.Id
)
ORDER BY s.StudentNumber, s.Id;
GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO


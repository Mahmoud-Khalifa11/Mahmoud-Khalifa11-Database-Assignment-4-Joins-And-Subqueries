# Task 20 — Developer A vs. Developer B

## 1. Same result?

Rows returned by A: 419,597 Rows returned by B: 419,597 How I proved they are identical: I ran `A EXCEPT B` and `B EXCEPT A` on (Id, StudentNumber). Both returned 0 rows, so each query returns exactly the rows of the other. Also, the number of rows equals the number of students in `identity.StudentProfiles` (every student has at least one enrollment).

## 2. Actual execution plans

![Developer A plan](screenshots/01-dev-a-actual-plan.png)
![Developer B plan](screenshots/02-dev-b-actual-plan.png)

## 3. Operators (every operator: what it does, why SQL Server chose it)

Both plans have the same shape (read from right to left):

| Operator                                                        | Logical        | Physical                  | What it does and why SQL Server chose it                                                                                                                                                          |
| --------------------------------------------------------------- | -------------- | ------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Index Scan on `StudentProfiles` (unique index on StudentNumber) | Index Scan     | Index Scan (NonClustered) | Reads all 419,597 students. The index already contains `Id` and `StudentNumber`, so it covers the query and no lookup is needed.                                                                  |
| Index Scan on `Enrollments` (UQ_Enrollment... index)            | Index Scan     | Index Scan (NonClustered) | Reads all 2,038,870 enrollments. Only `StudentId` is needed, so a narrow index is cheaper than the whole table. This branch was actually used.                                                    |
| Index Seek on `Enrollments` (IX_Enrollment... index)            | Index Seek     | Index Seek (NonClustered) | The nested-loops alternative of the Adaptive Join. Actual rows = 0, so it was never used in this run.                                                                                             |
| Adaptive Join                                                   | Left Semi Join | Adaptive Join             | Chooses between Hash Match and Nested Loops at run time. With this many rows it used the scan branch (hash style). A semi join returns a student once if at least one matching enrollment exists. |
| Sort                                                            | Sort           | Sort                      | Needed for `ORDER BY StudentNumber, Id`, because the hash-style join does not return sorted rows.                                                                                                 |
| Parallelism                                                     | Gather Streams | Parallelism               | The plan runs in parallel (scan count 13). This operator merges the parallel streams into one stream.                                                                                             |
| SELECT                                                          | –              | –                         | Root of the plan. Returns the rows to the client.                                                                                                                                                 |

Logical operator = what the query means (Left Semi Join, Gather Streams). Physical operator = how SQL Server actually does it (Adaptive Join, Parallelism). The only visible difference between the two plans is the estimated row count of the unused Index Seek (1,473,390 in A, 419,597 in B).

## 4. Duplicate enrollments (where each plan removes them)

- **Developer B:** `EXISTS` is a semi join by design. A student is returned once, as soon as one enrollment matches. This happens in the Adaptive Join (Left Semi Join).
- **Developer A:** The query is `DISTINCT` + `INNER JOIN`, but the plan has no Distinct Sort and no Aggregate operator. Because `s.Id` is a unique key and it is in the SELECT list, SQL Server knows `DISTINCT` only removes the duplicates created by the join. It rewrote the query into the same Left Semi Join. So duplicates are removed in the same operator in both plans.

## 5. Seek / Scan / Sort / Aggregate (which ones, on which table)

- **Index Scan:** `identity.StudentProfiles` and `delivery.Enrollments`.
- **Index Seek:** `delivery.Enrollments` (IX_Enrollment... index), present in the plan but not executed (0 rows).
- **Table Scan:** none.
- **Sort:** one, at the end, for `ORDER BY` (419,597 rows).
- **Aggregate:** none in either plan, not even for Developer A's `DISTINCT`.

## 6. STATISTICS IO and TIME

![Developer A statistics](screenshots/03-dev-a-statistics-io-time.png)
![Developer B statistics](screenshots/04-dev-b-statistics-io-time.png)

Single run (as shown above): A: logical reads 17,919 (Enrollments) + 2,343 (StudentProfiles), physical reads 1 + 3, CPU 1279 ms, elapsed 2159 ms. B: logical reads 17,919 + 2,343, physical reads 1 + 2, CPU 1076 ms, elapsed 1894 ms. Logical reads are identical.

## 7. Five runs after warm-up

Each query was run once as warm-up. Then 5 rounds, alternating the order. Results discarded in SSMS, actual execution plan off. Screenshot: `screenshots/05-five-runs-results.png`.

![Five runs](screenshots/05-five-runs-results.png)

| Run | Order | A elapsed (ms) | B elapsed (ms) |
| --- | ----- | -------------- | -------------- |
| 1   | A → B | 1587           | 1464           |
| 2   | B → A | 1448           | 1631           |
| 3   | A → B | 1605           | 1558           |
| 4   | B → A | 1557           | 1547           |
| 5   | A → B | 1981           | 1641           |
| Avg |       | 1635.6         | 1568.2         |

## 8. Comparison

| Metric                    | Developer A                                                 | Developer B                                                          |
| ------------------------- | ----------------------------------------------------------- | -------------------------------------------------------------------- |
| Returned rows             | 419,597                                                     | 419,597                                                              |
| Logical reads             | 20,262 (17,919 + 2,343)                                     | 20,262 (17,919 + 2,343)                                              |
| Physical reads            | 4 (1 + 3)                                                   | 3 (1 + 2)                                                            |
| Average CPU time (ms)     | 2919.2                                                      | 2618.8                                                               |
| Average elapsed time (ms) | 1635.6                                                      | 1568.2                                                               |
| Main logical operators    | Index Scan, Left Semi Join, Sort, Gather Streams            | Index Scan, Left Semi Join, Sort, Gather Streams                     |
| Main physical operators   | Index Scan (NonClustered), Adaptive Join, Sort, Parallelism | Index Scan (NonClustered), Adaptive Join, Sort, Parallelism          |
| Estimated subtree cost    | <<A COST>>                                                  | <<B COST>>                                                           |
| Final conclusion          | Same plan, same reads. Practically equal.                   | Same plan, same reads. About 4% faster on average, within the noise. |

Note: the average CPU and elapsed come from the 5-run script (CPU from `sys.dm_exec_requests`, which adds the CPU of all parallel threads). They are not comparable with the single-run numbers of STATISTICS TIME in section 6. A and B were compared with the same method.

## 9. Conclusion

**Which one is faster?** Developer B was faster on average: 1568.2 ms vs 1635.6 ms elapsed (about 4%), and 2618.8 ms vs 2919.2 ms CPU. But the difference is small and not reliable. A alone varied between 1448 and 1981 ms. In 4 of the 5 rounds the query that ran second was the faster one, so the order of execution explains part of the gap. The measurements that matter most are identical: the same execution plan, the same operators, and exactly the same logical reads (20,262).

**Why are they the same?** SQL Server rewrites `SELECT DISTINCT ... INNER JOIN` into a Left Semi Join, because `s.Id` is a unique key included in the output. So Developer A's `DISTINCT` does no extra work here, and both queries are executed as an `EXISTS`.

**Could the answer flip?** Yes, if the conditions change:

- If the `DISTINCT` list did not contain a unique key of `StudentProfiles` (for example only a non-unique column), SQL Server could not remove the duplicates inside a semi join. Developer A would join all matching enrollments first (about 2 million rows) and then need an Aggregate or Distinct Sort, so it would be slower.
- If indexes change (for example dropping the narrow indexes on `Enrollments.StudentId`) or statistics are out of date (the optimizer estimated 116,375 rows and 419,597 came back), the optimizer may choose a different plan. For the same reason Developer B's `EXISTS` stays safe, since it never creates duplicates.
- If the data grows, the Adaptive Join threshold may change the choice between hash and nested loops, but it affects both queries in the same way as long as the rewrite applies.

So `EXISTS` (B) is the safer choice, because it does not depend on the optimizer noticing the rewrite, even though today the two perform the same.

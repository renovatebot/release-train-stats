.mode markdown
-- Queries for a specific major version (release train)
-- Replace <MAJOR_VERSION> with the version you want (e.g., 41)

-- Total commits in release train
SELECT COUNT(*) as total_commits 
FROM commits 
WHERE major_version = <MAJOR_VERSION>;

-- Total releases
SELECT COUNT(*) as total_releases 
FROM releases 
WHERE major_version = <MAJOR_VERSION>;

-- Total minor releases
SELECT COUNT(*) as minor_releases 
FROM releases 
WHERE major_version = <MAJOR_VERSION> AND is_minor = 1;

-- Commits by type (all)
SELECT type, COUNT(*) as count
FROM commits
WHERE major_version = <MAJOR_VERSION> AND type IS NOT NULL
GROUP BY type
ORDER BY count DESC;

-- Commits by type (excluding dependency updates)
SELECT type, COUNT(*) as count
FROM commits
WHERE major_version = <MAJOR_VERSION> AND type IS NOT NULL AND is_dependency_update = 0
GROUP BY type
ORDER BY count DESC;

-- Top 10 scopes
SELECT scope, COUNT(*) as count
FROM commits
WHERE major_version = <MAJOR_VERSION> AND scope IS NOT NULL AND is_dependency_update = 0
GROUP BY scope
ORDER BY count DESC
LIMIT 10;

-- Dates with most releases
SELECT release_date as date, COUNT(*) as num_releases
FROM releases
WHERE major_version = <MAJOR_VERSION>
GROUP BY release_date
ORDER BY num_releases DESC
LIMIT 3;

-- Find longest stream of consecutive commit days
WITH RECURSIVE commit_dates AS (
  SELECT DISTINCT commit_date 
  FROM commits 
  WHERE major_version = <MAJOR_VERSION>
  ORDER BY commit_date
),
date_gaps AS (
  SELECT 
    commit_date,
    LAG(commit_date) OVER (ORDER BY commit_date) as prev_date,
    julianday(commit_date) - julianday(LAG(commit_date) OVER (ORDER BY commit_date)) as day_diff
  FROM commit_dates
),
streak_groups AS (
  SELECT 
    commit_date,
    SUM(CASE WHEN day_diff > 1 OR day_diff IS NULL THEN 1 ELSE 0 END) OVER (ORDER BY commit_date) as streak_id
  FROM date_gaps
),
streaks AS (
  SELECT 
    streak_id,
    MIN(commit_date) as start_date,
    MAX(commit_date) as end_date,
    julianday(MAX(commit_date)) - julianday(MIN(commit_date)) + 1 as days
  FROM streak_groups
  GROUP BY streak_id
)
SELECT 
  days,
  start_date,
  end_date
FROM streaks
ORDER BY days DESC
LIMIT 1;

# Release Train Statistics

Generate statistics for Renovate release trains based on commit and release data.

## Setup

1. **Create the database:**
   ```bash
   sqlite3 release_train_stats.db < schema.sql
   ```

2. **Insert your data** using the Ruby script:
   ```ruby
   require_relative 'insert_data'
   
   db = get_db
   
   # Insert commits
   commits = [
     { 
       sha: 'abc123', 
       date: '2025-06-19', 
       message: 'feat(presets): add new preset for monorepos',
       release_tag: '41.0.0'
     },
     # ... more commits
   ]
   insert_commits_batch(db, commits)
   
   # Insert releases
   releases = [
     { tag: '41.0.0', date: '2025-06-19', is_minor: true },
     { tag: '41.0.1', date: '2025-06-20', is_minor: false },
     # ... more releases
   ]
   insert_releases_batch(db, releases)
   ```

3. **Run queries** to generate stats:
   ```bash
   # Run all queries
   sqlite3 release_train_stats.db < queries.sql
   
   # Or run specific queries
   sqlite3 release_train_stats.db "SELECT type, COUNT(*) FROM commits GROUP BY type;"
   ```

## Database Schema

### `commits` table
- `sha`: Unique commit hash
- `commit_date`: Date of the commit
- `message`: Full commit message
- `type`: Conventional commit type (feat, fix, chore, etc.)
- `scope`: Conventional commit scope
- `is_dependency_update`: Boolean flag for dependency updates
- `release_tag`: Associated release tag (e.g., '41.0.0')

### `releases` table
- `tag`: Release tag (e.g., '41.0.0')
- `release_date`: Date of the release
- `is_minor`: Boolean flag for minor releases (vs patch)

## Inserting Data

### From Git Commands (Recommended)

Pipe git output directly into the script:

**Insert commits from a release train:**
```bash
# For commits in version 41.x
git log --pretty=format:"%H|%cd|%s" --date=short --grep="^41\." | ruby insert_data.rb

# Or for commits between tags
git log 41.0.0..41.999.0 --pretty=format:"%H|%cd|%s" --date=short | ruby insert_data.rb
```

**Insert releases:**
```bash
# For all 41.x tags
git tag -l "41.*" --format="%(refname:short)|%(creatordate:short)" | ruby insert_data.rb --tags
```

### From Ruby Code

The script also provides helper functions for programmatic use:

```ruby
require_relative 'insert_data'

db = get_db

# Single commit
insert_commit(db,
  sha: 'abc123',
  date: '2025-06-19',
  message: 'feat(presets): add new preset',
  release_tag: '41.0.0'
)

# Batch commits
commits = [
  { sha: 'abc123', date: '2025-06-19', message: 'feat: new feature' },
  { sha: 'def456', date: '2025-06-20', message: 'fix: bug fix' }
]
insert_commits_batch(db, commits)

# Batch releases
releases = [
  { tag: '41.0.0', date: '2025-06-19', is_minor: true },
  { tag: '41.0.1', date: '2025-06-20', is_minor: false }
]
insert_releases_batch(db, releases)
```

## Notes

- Conventional commit parsing is automatic (extracts type and scope)
- Dependency updates are auto-detected based on common patterns
- Minor releases are determined by semantic versioning (X.Y.0)

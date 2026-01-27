#!/usr/bin/env ruby
# frozen_string_literal: true

require 'sqlite3'
require 'date'

# Helper script to insert commit and release data into the database
# Usage:
#   git log --pretty=format:"%H|%cd|%s" --date=short | ruby insert_data.rb
#   git tag -l "41.*" --format="%(refname:short)|%(creatordate:short)" | ruby insert_data.rb --tags

DB_FILE = 'release_train_stats.db'

def get_db
  SQLite3::Database.new(DB_FILE)
end

def parse_conventional_commit(message)
  # Parse conventional commit format: type(scope): message
  # or type: message
  match = message.match(/^(\w+)(?:\(([^)]+)\))?:\s*(.+)/)
  
  if match
    {
      type: match[1],
      scope: match[2],
      subject: match[3]
    }
  else
    {
      type: nil,
      scope: nil,
      subject: message
    }
  end
end

def is_dependency_update?(message)
  # Common patterns for dependency updates
  message.match?(/^(chore|build)\(deps\)|update dependency|bump .+ from|^chore: lock file maintenance/i)
end

def insert_commit(db, sha:, date:, message:, release_tag: nil)
  parsed = parse_conventional_commit(message)
  is_dep = is_dependency_update?(message)
  
  db.execute(
    'INSERT OR IGNORE INTO commits (sha, commit_date, message, type, scope, is_dependency_update, release_tag) VALUES (?, ?, ?, ?, ?, ?, ?)',
    [sha, date, message, parsed[:type], parsed[:scope], is_dep ? 1 : 0, release_tag]
  )
end

def insert_release(db, tag:, date:, is_minor: false)
  db.execute(
    'INSERT OR IGNORE INTO releases (tag, release_date, is_minor) VALUES (?, ?, ?)',
    [tag, date, is_minor ? 1 : 0]
  )
end

def insert_commits_batch(db, commits)
  # commits should be an array of hashes with keys: sha, date, message, release_tag (optional)
  db.transaction do
    commits.each do |commit|
      insert_commit(db, **commit)
    end
  end
end

def insert_releases_batch(db, releases)
  # releases should be an array of hashes with keys: tag, date, is_minor
  db.transaction do
    releases.each do |release|
      insert_release(db, **release)
    end
  end
end

def is_minor_release?(tag)
  # Check if tag ends with .0 (e.g., 41.0.0, 41.1.0)
  parts = tag.split('.')
  parts.length >= 3 && parts[2].split('-')[0] == '0'
end

def parse_git_log_line(line)
  # Expected format: SHA|DATE|MESSAGE
  parts = line.split('|', 3)
  return nil if parts.length < 3
  
  {
    sha: parts[0],
    date: parts[1],
    message: parts[2]
  }
end

def parse_git_tag_line(line)
  # Expected format: TAG|DATE
  parts = line.split('|', 2)
  return nil if parts.length < 2
  
  {
    tag: parts[0],
    date: parts[1],
    is_minor: is_minor_release?(parts[0])
  }
end

# Main script
if __FILE__ == $0
  db = get_db
  
  if ARGV.include?('--tags')
    # Parse tag data from stdin
    count = 0
    releases = []
    
    STDIN.each_line do |line|
      line = line.strip
      next if line.empty?
      
      release_data = parse_git_tag_line(line)
      next unless release_data
      
      releases << release_data
    end
    
    unless releases.empty?
      insert_releases_batch(db, releases)
      puts "Inserted #{releases.length} releases"
    end
    
  else
    # Parse commit data from stdin
    count = 0
    commits = []
    
    STDIN.each_line do |line|
      line = line.strip
      next if line.empty?
      
      commit_data = parse_git_log_line(line)
      next unless commit_data
      
      commits << commit_data
    end
    
    unless commits.empty?
      insert_commits_batch(db, commits)
      puts "Inserted #{commits.length} commits"
    end
  end
end

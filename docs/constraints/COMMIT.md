# Commit Constraints

## Format

`<type>(<scope>): <description>`

## Rules

- Commits must be atomic: a single commit may touch multiple files, but every commit must be independently buildable when checked out.
- Commit atomically as you go; once a verifiable atomic change is complete, commit immediately. Never leave uncommitted diffs as a deliverable state.

## Archive Commits

无特殊规则。

#!/usr/bin/env bash

# Synchronize host branches and master from a Git checkout. Defaults are the
# origin remote and the nixdev and whitetower branches. This can commit every
# pending change, switch branches, create merge commits, and push to the remote.
# A failed Git operation stops the sequence. Earlier pushes stay published,
# and a merge conflict can leave the checkout on the branch being merged.

# Default remote and space-separated host branch list.
DEFAULT_REMOTE="origin"
DEFAULT_BRANCHES="nixdev whitetower"

# Parse overrides and serve --help before running Git operations.
REMOTE="$DEFAULT_REMOTE"
BRANCHES_STRING="$DEFAULT_BRANCHES"

while [[ $# -gt 0 ]]; do
  case $1 in
    --remote)
      REMOTE="$2"
      shift 2
      ;;
    --branches)
      BRANCHES_STRING="$2"
      shift 2
      ;;
    -h|--help)
      echo "Usage: $0 [--remote REMOTE_NAME] [--branches \"branch1 branch2 ...\"]"
      echo "  --remote    : Remote repository name (default: $DEFAULT_REMOTE)"
      echo "  --branches  : Space-separated list of branches to merge (default: $DEFAULT_BRANCHES)"
      exit 0
      ;;
    *)
      echo "Unknown option: $1"
      echo "Use -h or --help for usage information"
      exit 1
      ;;
  esac
done

# Split the supplied list into the ordered set of branches to synchronize.
read -ra BRANCHES <<< "$BRANCHES_STRING"

# Write a timestamped progress or failure message to standard output.
log() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1"
}

# Remember the branch to restore after the complete synchronization succeeds.
current_branch=$(git rev-parse --abbrev-ref HEAD)
if [ -z "$current_branch" ]; then
  log "Error: Could not determine current branch. Exiting."
  exit 1
fi
log "Current branch is $current_branch"

# Stage all changes, including new files and deletions. If the index is dirty,
# create the generic merge commit and publish the starting branch first.
log "Adding and committing any pending changes in current branch"
git add -A
if git diff --cached --quiet; then
  log "No changes to commit in current branch"
else
  git commit -m "merge" || { log "Error: Failed to commit pending changes"; exit 1; }
  log "Pushing current branch to ensure remote is up to date"
  git push -u $REMOTE "$current_branch" || { log "Error: Failed to push $current_branch"; exit 1; }
fi


# Confirm this is a Git work tree before fetching the remote branch data.
if ! git rev-parse --is-inside-work-tree > /dev/null 2>&1; then
  log "Error: Not in a Git repository. Exiting."
  exit 1
fi

# Fetch latest remote data
log "Fetching latest data from $REMOTE remote"
git fetch $REMOTE || { log "Error: Failed to fetch from $REMOTE"; exit 1; }

# Bring local master up to date or create it from the remote tracking branch.
log "Setting up local master to track $REMOTE/master"
if git show-ref --quiet refs/heads/master; then
  log "Local master already exists, pulling updates"
  git checkout master || { log "Error: Failed to checkout master"; exit 1; }
  git pull $REMOTE master || { log "Error: Failed to pull $REMOTE/master"; exit 1; }
else
  git checkout -b master $REMOTE/master || { log "Error: Failed to track $REMOTE/master"; exit 1; }
fi

# Update or create each local host branch before using it as a merge input.
for branch in "${BRANCHES[@]}"; do
  log "Setting up local branch $branch to track $REMOTE/$branch"
  if git show-ref --quiet refs/heads/"$branch"; then
    log "Local branch $branch already exists, pulling updates"
    git checkout "$branch" || { log "Error: Failed to checkout $branch"; exit 1; }
    git pull $REMOTE "$branch" || { log "Error: Failed to pull $REMOTE/$branch"; exit 1; }
  else
    git checkout -b "$branch" $REMOTE/"$branch" || { log "Error: Failed to track $REMOTE/$branch"; exit 1; }
  fi
done

# Merge the host branches into master in the requested order, then publish it.
log "Switching to master"
git checkout master || { log "Error: Failed to checkout master"; exit 1; }

for branch in "${BRANCHES[@]}"; do
  log "Merging $branch into master"
  git merge --no-edit "$branch" || { log "Error: Merge conflict or failure for $branch. Please resolve manually."; exit 1; }
done

log "Pushing updated master to $REMOTE/master"
git push $REMOTE master || { log "Error: Failed to push to $REMOTE/master"; exit 1; }

# Propagate the combined master history to each host branch and publish each.
for branch in "${BRANCHES[@]}"; do
  log "Switching to $branch"
  git checkout "$branch" || { log "Error: Failed to checkout $branch"; exit 1; }
  
  log "Merging master into $branch"
  git merge --no-edit master || { log "Error: Merge conflict or failure for $branch. Please resolve manually."; exit 1; }
  
  log "Pushing updated $branch to $REMOTE/$branch"
  git push $REMOTE "$branch" || { log "Error: Failed to push to $REMOTE/$branch"; exit 1; }
done

log "All merges and pushes completed successfully"

# Return to the original branch after all merges and pushes have succeeded.
log "Switching back to original branch: $current_branch"
git checkout "$current_branch" || { log "Error: Failed to checkout $current_branch"; exit 1; }

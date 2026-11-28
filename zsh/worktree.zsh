# Git worktrees, one convention for every repo under ~/Projects:
#
#   <repo>/.claude/worktrees/<slug>   on branch jared/<slug>
#
# That is the directory Claude Code itself uses for `claude -w`, subagent
# `isolation: "worktree"`, and EnterWorktree, so hand-made and Claude-made
# worktrees land in one place. `.claude/worktrees/` is in the global git ignore.
#
#   wt new <slug> [base]   create one from base (default HEAD) and cd into it
#   wt ls                  every worktree across ~/Projects, with PR state
#   wt prune [--yes]       remove worktrees whose PR merged, and [gone] branches
#
# prune is a dry run without --yes, and never touches a worktree that is dirty
# or has commits its PR does not.

WT_PROJECTS="${WT_PROJECTS:-$HOME/Projects}"

# Main checkouts only: a linked worktree has a .git file, not a directory.
_wt_repos() {
  local d
  for d in "$WT_PROJECTS"/*(N/); do
    [[ -d "$d/.git" ]] && print -r -- "${d:A}"
  done
}

# "<path>\t<branch>" for each linked worktree of a repo (main checkout skipped).
_wt_linked() {
  git -C "$1" worktree list --porcelain | awk -v main="$1" '
    /^worktree / { path = substr($0, 10) }
    /^branch /   { b = substr($0, 8); sub("refs/heads/", "", b)
                   if (path != main) print path "\t" b }'
}

_wt_pr_state() {  # _wt_pr_state <repo> <branch>
  (cd "$1" && gh pr list --head "$2" --state all --limit 1 \
    --json number,state --jq '.[0] // empty | "#\(.number) \(.state)"' 2>/dev/null)
}

_wt_pr_oid() {  # _wt_pr_oid <repo> <branch>: head commit of the branch's latest PR
  (cd "$1" && gh pr list --head "$2" --state all --limit 1 \
    --json headRefOid --jq '.[0].headRefOid // empty' 2>/dev/null)
}

# Empty when clean and nothing local is unshared, else a short reason. Given a
# merged PR's head commit, that commit is the reference: GitHub deletes the
# remote branch on merge, so the upstream is gone by the time prune runs.
_wt_unsafe() {  # _wt_unsafe <worktree-path> [pr-head-oid]
  local dirty ahead
  dirty=$(git -C "$1" status --porcelain | wc -l | tr -d ' ')
  (( dirty )) && { print "$dirty uncommitted"; return; }
  if [[ -n "$2" ]]; then
    ahead=$(git -C "$1" rev-list --count "$2..HEAD" 2>/dev/null) \
      || { print "HEAD is not the PR's head"; return; }
    (( ahead )) && print "$ahead commits not in the PR"
    return
  fi
  git -C "$1" rev-parse -q --verify '@{u}' >/dev/null || { print "no upstream"; return; }
  ahead=$(git -C "$1" rev-list --count '@{u}..HEAD')
  (( ahead )) && print "$ahead unpushed"
}

wt() {
  local cmd="${1:-ls}"; (( $# )) && shift
  case "$cmd" in
    new)
      local slug="$1" base="${2:-HEAD}" root
      [[ -n "$slug" ]] || { print "usage: wt new <slug> [base]" >&2; return 1; }
      # The main checkout, even when run from inside another worktree.
      root=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null) \
        || { print "wt: not in a git repo" >&2; return 1; }
      root="${root%/.git}"
      git -C "$root" worktree add -b "jared/$slug" "$root/.claude/worktrees/$slug" "$base" \
        && cd "$root/.claude/worktrees/$slug"
      ;;
    ls)
      local repo wt_path branch
      for repo in $(_wt_repos); do
        _wt_linked "$repo" | while IFS=$'\t' read -r wt_path branch; do
          printf '%-60s %-40s %-14s %s\n' "${wt_path#$WT_PROJECTS/}" "$branch" \
            "$(_wt_pr_state "$repo" "$branch")" "$(_wt_unsafe "$wt_path")"
        done
      done
      ;;
    prune)
      local yes=0 repo wt_path branch pr why
      [[ "$1" == "--yes" ]] && yes=1
      (( yes )) || print "(dry run; pass --yes to act)"
      for repo in $(_wt_repos); do
        git -C "$repo" fetch -q --prune
        git -C "$repo" worktree prune
        _wt_linked "$repo" | while IFS=$'\t' read -r wt_path branch; do
          pr=$(_wt_pr_state "$repo" "$branch")
          [[ "$pr" == *MERGED ]] || continue
          why=$(_wt_unsafe "$wt_path" "$(_wt_pr_oid "$repo" "$branch")")
          if [[ -n "$why" ]]; then
            print "keep    ${wt_path#$WT_PROJECTS/} ($pr, but $why)"
            continue
          fi
          print "remove  ${wt_path#$WT_PROJECTS/} [$branch] ($pr)"
          (( yes )) && git -C "$repo" worktree remove "$wt_path" \
            && git -C "$repo" branch -D "$branch" >/dev/null
        done
        # Squash merges leave the local branch unmerged by ancestry, so its
        # deleted remote is the signal. Skips branches checked out somewhere.
        git -C "$repo" for-each-ref --format='%(refname:short)%09%(upstream:track)%09%(worktreepath)' refs/heads \
          | awk -F'\t' '$2 == "[gone]" && $3 == "" { print $1 }' \
          | while read -r branch; do
              print "delete  ${repo#$WT_PROJECTS/}: $branch (remote gone)"
              (( yes )) && git -C "$repo" branch -D "$branch" >/dev/null
            done
      done
      ;;
    *)
      print "usage: wt new <slug> [base] | wt ls | wt prune [--yes]" >&2
      return 1
      ;;
  esac
}

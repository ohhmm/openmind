#!/usr/bin/env bash
set -euo pipefail

usage() {
    echo "Usage: $0 [--draft]"
    echo "Open or reuse a PR for a clean, single-commit feature branch and watch CI."
}

main() (
    local draft=()
    case ${1:-} in
        --draft) draft=(--draft); shift ;;
        --help|-h) usage; return 0 ;;
    esac
    if (( $# )); then
        usage >&2
        return 2
    fi

    cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
    local branch status count
    branch=$(git symbolic-ref --quiet --short HEAD) || {
        echo "Check out a feature branch with one commit above origin/HEAD." >&2
        return 1
    }
    status=$(git status --porcelain)
    if [[ -n $status ]]; then
        echo "Commit the intended changes on a clean feature branch." >&2
        return 1
    fi

    local base pr owner account email login lease title duplicate
    local push_options=()
    git fetch origin
    base=$(git symbolic-ref --short refs/remotes/origin/HEAD)
    count=$(git rev-list --count origin/HEAD..HEAD)
    if [[ $branch == "${base#origin/}" || $count != 1 ]]
    then
        echo "Use a feature branch with exactly one commit above origin/HEAD." >&2
        return 1
    fi

    account=$(./gh.sh api user --jq '.login + " " + (.id | tostring)')
    login=${account%% *}
    email=$(git log -1 --format=%ae)
    if [[ $email != "${account#* }+$login@users.noreply.github.com" &&
          $email != "$login@users.noreply.github.com" ]]
    then
        echo "Amend the commit with your GitHub noreply author email." >&2
        return 1
    fi

    title=$(git log -1 --format=%s)
    pr=$(./gh.sh pr list --state open --head "$branch" --json url,isCrossRepository \
        --jq '[.[] | select(.isCrossRepository | not)][0].url // empty')
    if [[ -n $pr ]]; then
        owner=$(./gh.sh pr view "$pr" --json author,baseRefName \
            --jq '.author.login + " " + .baseRefName')
        if [[ $owner != "$login ${base#origin/}" ]]; then
            echo "Use a PR you opened against ${base#origin/}." >&2
            return 1
        fi
        lease=$(./gh.sh pr view "$pr" --json headRefOid --jq '.headRefOid')
        push_options=("--force-with-lease=refs/heads/$branch:$lease")
    else
        duplicate=$(./gh.sh pr list --state open --base "${base#origin/}" \
            --search "$title in:title" --json url --jq '.[0].url // empty')
        if [[ -n $duplicate ]]; then
            echo "Review the matching open PR before publishing: $duplicate" >&2
            return 1
        fi
    fi

    echo "Post-push checklist: confirm PR head, watch CI, verify one commit and mergeability."
    git pull --rebase --autostash origin HEAD
    git rebase origin/HEAD
    count=$(git rev-list --count origin/HEAD..HEAD)
    if [[ $count != 1 ]] || ! git merge-base --is-ancestor origin/HEAD HEAD
    then
        echo "Rebase to exactly one commit on top of origin/HEAD." >&2
        return 1
    fi
    git push -u ${push_options[@]+"${push_options[@]}"} origin "HEAD:refs/heads/$branch"

    if [[ -z $pr ]]; then
        local body
        body=$(git log -1 --format=%b)
        pr=$(./gh.sh pr create --base "${base#origin/}" --head "$branch" \
            --title "$title" --body "$body" ${draft[@]+"${draft[@]}"})
    fi
    echo "$pr"

    local revision check_state attempt
    revision=$(git rev-parse HEAD)
    # Wait for GitHub to publish the new PR head and register its checks.
    for ((attempt = 0; attempt < 12; ++attempt)); do
        check_state=$(./gh.sh pr view "$pr" --json headRefOid,statusCheckRollup \
            --jq '[.headRefOid, (.statusCheckRollup | length > 0)] | join(" ")')
        if [[ $check_state == "$revision true" ]]; then
            break
        fi
        sleep 10
    done
    if [[ $check_state != "$revision true" ]]; then
        echo "Waiting for GitHub to publish checks for $revision. Rerun $0 to verify." >&2
        return 1
    fi
    if ! ./gh.sh pr checks "$pr" --watch --fail-fast; then
        echo "Inspect the check logs for $revision, fix the cause, amend, and rerun $0." >&2
        return 1
    fi

    git fetch origin
    local pr_state merge_state
    pr_state=$(./gh.sh pr view "$pr" --json headRefOid,commits,mergeable,mergeStateStatus \
        --jq '[.headRefOid, (.commits | length), .mergeable, .mergeStateStatus] | join(" ")')
    merge_state=${pr_state##* }
    if [[ ${pr_state% *} == "$revision 1 MERGEABLE" && $(git rev-parse HEAD) == "$revision" ]] &&
        [[ $(git rev-parse HEAD^) == "$(git rev-parse origin/HEAD)" ]]
    then
        echo "Verified one commit, passing checks, and a conflict-free PR for $revision."
        echo "GitHub merge state: $merge_state"
    else
        echo "Verify the latest PR revision and merge state: $pr_state" >&2
        return 1
    fi
)

main "$@"

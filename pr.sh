#!/bin/sh
SCRIPT_DIR=`dirname "$0"`

usage() {
    echo "Usage: $0 [--draft]"
    echo "Open or reuse a PR for a clean, single-commit feature branch and watch CI."
}

main() {
    local draft=false
    case ${1:-} in
        --draft) draft=true; shift ;;
        --help|-h) usage; return 0 ;;
    esac
    if (( $# )); then
        usage >&2
        return 2
    fi

    cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
    local branch
    branch=$(git symbolic-ref --quiet --short HEAD) || {
        printf 'Check out a feature branch with one commit above origin/main.\n' >&2
        return 1
    }
    if [[ $branch == main || -n $(git status --porcelain) ]]; then
        printf 'Use a clean feature branch; stage and commit only the intended changes first.\n' >&2
        return 1
    fi
    ./gh.sh auth status
    git fetch origin
    if [[ $(git rev-list --count origin/main..HEAD) != 1 ]]; then
        printf 'The branch must contain exactly one commit above origin/main.\n' >&2
        return 1
    fi

    local pr owner login
    pr=$(./gh.sh pr list --state open --head "$branch" --base main --json url --jq '.[0].url // empty')
    if [[ -n $pr ]]; then
        owner=$(./gh.sh pr view "$pr" --json author --jq '.author.login')
        login=$(./gh.sh api user --jq '.login')
        if [[ $owner != "$login" ]]; then
            printf 'This PR belongs to another author; update your own branch instead.\n' >&2
            return 1
        fi
    fi

    echo 'Post-push checklist: verify one commit, verify remote HEAD, watch PR checks.'
    "$SCRIPT_DIR"/update.sh
    if [[ $(git rev-list --count origin/main..HEAD) != 1 ]] || ! git merge-base --is-ancestor origin/main HEAD; then
        printf 'The branch must contain exactly one commit on top of origin/main.\n' >&2
        return 1
    fi
    git push -u origin "$branch"

    if [[ -z $pr ]]; then
        local body
        body=$(git log -1 --format=%b)
        body="${body:+$body

}$(printf '\360\237\244\226') Generated with [Claude Code](https://claude.com/claude-code)"
        set -- --base main --head "$branch" --title "$(git log -1 --format=%s)" --body "$body"
        if [[ $draft == true ]]; then
            set -- "$@" --draft
        fi
        pr=$(./gh.sh pr create "$@")
    fi
    printf '%s\n' "$pr"
    local revision
    revision=$(git rev-parse HEAD)
    if [[ $(./gh.sh pr view "$pr" --json headRefOid --jq '.headRefOid') != "$revision" ]]; then
        printf 'The PR revision differs from local HEAD; inspect it before proceeding.\n' >&2
        return 1
    fi
    if ! ./gh.sh pr checks "$pr" --watch --fail-fast; then
        printf 'PR checks did not pass. Inspect the checks and logs before merging.\n' >&2
        return 1
    fi
    if [[ $(git rev-list --count origin/main..HEAD) != 1 || $(./gh.sh pr view "$pr" --json headRefOid --jq '.headRefOid') != "$revision" ]]; then
        printf 'The revision changed during verification; inspect the latest PR checks.\n' >&2
        return 1
    fi
    printf 'Verified one commit and passing checks for %s.\n' "$revision"
}

main "$@"

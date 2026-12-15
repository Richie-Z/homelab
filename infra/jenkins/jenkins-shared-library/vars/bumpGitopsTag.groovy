def call(Map config = [:]) {
    def repoUrl = config.repoUrl ?: "https://github.com/Richie-Z/homelab.git"
    def branch = config.branch ?: 'master'
    def filePath = config.filePath ?: error('bumpGitopsTag: filePath is required')
    def tag = config.tag ?: error('bumpGitopsTag: tag is required')
    def key = config.key ?: 'tag'
    def credentialsId = config.credentialsId ?: error('bumpGitopsTag: credentialsId is required')
    def userName = config.userName ?: 'JenkinsCI'
    def userEmail = config.userEmail ?: 'jenkins-ci@dreadwrym.my.id'
    def scope = config.scope ?: 'gitops'

    if (tag == 'latest') {
        echo "bumpGitopsTag: tag is 'latest', nothing to pin"
        return false
    }

    if (!(tag ==~ /^[A-Za-z0-9._-]+$/)) {
        error("bumpGitopsTag: unsafe tag '${tag}'")
    }

    if (!(key ==~ /^[A-Za-z0-9_-]+$/)) {
        error("bumpGitopsTag: unsafe key '${key}'")
    }

    if (
        filePath.startsWith('-') ||
        filePath.startsWith('/') ||
        filePath.contains('\\') ||
        !filePath.contains('image.yaml') ||
        filePath.split('/').any { it == '..' || it == '.' || it == '' }
    ) {
        error("bumpGitopsTag: unsafe filePath '${filePath}'")
    }

    if (!(branch ==~ /^[A-Za-z0-9._\/-]+$/) ||
        branch.startsWith('-') ||
        branch.contains('..') ||
        branch.endsWith('/') ||
        branch.endsWith('.')) {
        error("bumpGitopsTag: unsafe branch '${branch}'")
    }

    if (!(scope ==~ /^[A-Za-z0-9._-]+$/)) {
        error("bumpGitopsTag: unsafe scope '${scope}'")
    }

    def changed = false

    withEnv([
        "BUMP_REPO=${repoUrl}",
        "BUMP_BRANCH=${branch}",
        "BUMP_FILE=${filePath}",
        "BUMP_TAG=${tag}",
        "BUMP_KEY=${key}",
        "BUMP_NAME=${userName}",
        "BUMP_EMAIL=${userEmail}",
        "BUMP_SCOPE=${scope}"
    ]) {
        withCredentials([
            gitUsernamePassword(credentialsId: credentialsId)
        ]) {
            script {
                def rc = sh(
                    returnStatus: true,
                    script: '''
                        set -eu

                        repo="$(mktemp -d)"
                        askpass="$(mktemp)"
                        trap 'rm -rf "$repo" "$askpass"' EXIT

                        [ -n "${GIT_USERNAME:-}" ] && [ -n "${GIT_PASSWORD:-}" ] || {
                            echo 'bumpGitopsTag: GIT_USERNAME/GIT_PASSWORD not set' >&2
                            exit 1
                        }

                        {
                            echo '#!/bin/sh'
                            echo 'case "$1" in'
                            echo 'Username*) echo "$GIT_USERNAME";;'
                            echo 'Password*) echo "$GIT_PASSWORD";;'
                            echo 'esac'
                        } > "$askpass"
                        chmod 700 "$askpass"
                        export GIT_ASKPASS="$askpass"

                        export GIT_TERMINAL_PROMPT=0

                        askpass_user="$("$askpass" 'Username:')"
                        askpass_pass="$("$askpass" 'Password:')"
                        echo "bumpGitopsTag: askpass username length=${#askpass_user} password length=${#askpass_pass}"
                        { echo 'protocol=https'; echo 'host=github.com'; echo; } | git credential fill | grep '^username=' || echo 'bumpGitopsTag: git credential fill returned no username'

                        git clone --depth 1 --branch "$BUMP_BRANCH" \
                            -- "$BUMP_REPO" "$repo"

                        cd "$repo"

                        git config user.name "$BUMP_NAME"
                        git config user.email "$BUMP_EMAIL"

                        [ -d "$(dirname "$BUMP_FILE")" ] || {
                            echo "GitOps dirname not found: $BUMP_FILE" >&2
                            exit 1
                        }

                        for attempt in 1 2 3; do
                            echo "GitOps update attempt $attempt"

                            # Always start from the latest remote branch.
                            git fetch origin "$BUMP_BRANCH"
                            git reset --hard FETCH_HEAD

                            qq='"'
                            {
                                echo "deployment:"
                                echo "  image:"
                                echo "    ${BUMP_KEY}: ${qq}${BUMP_TAG}${qq}"
                            } > "$BUMP_FILE"

                            if git cat-file -e "HEAD:${BUMP_FILE}" 2>/dev/null &&
                               git diff --quiet -- "$BUMP_FILE"; then
                                echo "GitOps already uses $BUMP_TAG"
                                exit 0
                            fi

                            git add "$BUMP_FILE"

                            git commit -m \
                                "chore($BUMP_SCOPE): bump image tag to $BUMP_TAG"

                            if git push origin "HEAD:$BUMP_BRANCH"; then
                                echo "Successfully updated GitOps to $BUMP_TAG"
                                exit 10
                            fi

                            echo "Push failed, retrying..."
                        done

                        echo "Failed to update GitOps after 3 attempts" >&2
                        exit 1
                    '''
                )
                if (rc != 0 && rc != 10) {
                    error("bumpGitopsTag: updating ${filePath} failed with exit code ${rc}")
                }
                changed = (rc == 10)
            }
        }
    }

    return changed
}

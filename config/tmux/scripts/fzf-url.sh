function main {
    # grab the whole scrollback of the current pane (-J joins wrapped lines so long URLs stay intact)
    local urls="$(
        tmux capture-pane -J -p -S - |
            grep -oE "(https?|ftp|file)://[^[:space:]<>\"'\`]+" |
            sed -E 's/[.,;:!?)}>]+$//; s/\]+$//' |
            awk '{ lines[NR] = $0 } END { for (i = NR; i > 0; i--) if (!seen[lines[i]]++) print lines[i] }'
    )"

    if [[ -z "$urls" ]]; then
        tmux display-message 'No URLs found in buffer'
        return 0
    fi

    # most recent URL first
    echo "$urls" |
        fzf --wrap --multi \
            --bind 'ctrl-y:execute-silent(printf "%s\n" {+} | pbcopy)+abort' \
            --bind 'ctrl-a:toggle-all' \
            --header $':: \e[93mCTRL-Y\e[0m to copy, \e[93mCTRL-A\e[0m to select all' |
        while read -r url; do
            open "$url"
        done
}

main $@

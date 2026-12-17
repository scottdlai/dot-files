function main {
    # grab the whole scrollback of the current pane (-J joins wrapped lines so long URLs stay intact)
    # matches: scheme URLs, localhost, IPv4 addresses, www.* and bare domains (known TLDs only, so
    # file names like main.py or README.md are ignored), each with an optional :port and /path
    local urls="$(
        tmux capture-pane -J -p -S - |
            perl -ne '
                my $tld = "com|org|net|io|dev|app|ai|co|edu|gov|me|info|xyz|tech|cloud|to|fm|tv|us|uk|ca|de|fr|jp|nl|au|br|eu|biz|page|run|site|online|blog|wiki|gg|ly";
                my $octet = "25[0-5]|2[0-4]\\d|1?\\d?\\d";
                my $rest = "[^\\s<>\\x22\\x27\\x60]";
                while (/(?<![\w@.\/:-])((?:(?:https?|ftp|file):\/\/$rest+|(?:localhost|(?:$octet)(?:\.(?:$octet)){3}|(?:[a-z0-9-]+\.)+(?:$tld))(?::\d+)?(?:\/$rest*)?)(?![\w@-]|\.\w))/gi) { print "$1\n" }
            ' |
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
            # add a scheme when the match has none: http for localhost / IPs, https otherwise
            case "$url" in
                *://*) ;;
                localhost* | [0-9]*.[0-9]*.[0-9]*.[0-9]*) url="http://$url" ;;
                *) url="https://$url" ;;
            esac
            open "$url"
        done
}

main $@

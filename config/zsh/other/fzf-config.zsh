# Set up fzf key bindings and fuzzy completion
command -v fzf >/dev/null && source <(fzf --zsh)

_gen_fzf_color_scheme() {
    echo -n "--color=bg+:#3c3836,border:#928374,spinner:#d8a657,hl:#a9b665,fg:#d4be98,header:#928374,info:#89b482,pointer:#7daea3,marker:#d8a657,fg+:#d4be98,prompt:#e78a4e,hl+:#89b482,label:white"
}

export FZF_DEFAULT_OPTS="$(_gen_fzf_color_scheme) \
    --border none \
    --input-border none \
    --header-border none \
    --list-border top \
    --preview-border top \
    --layout reverse \
    --height 80% \
    --tmux center,60%,80%,border-native \
    --preview-label ' Preview ' \
    --highlight-line"

export FZF_ALT_C_OPTS="\
    --walker-skip .git,node_modules,build,dist,target,Library \
    --bind 'ctrl-/:toggle-preview' \
    --preview 'ls -AF1 --color=always {}' \
    --preview-window 'down,50%'"

export FZF_CTRL_R_OPTS="\
    --wrap \
    --bind 'ctrl-y:execute-silent(echo -n {2..} | pbcopy)+abort' \
    --header ':: Press CTRL-Y to copy command into clipboard'"

# Map Ctrl-p to launch fzf cd widget
bindkey '^p' fzf-cd-widget

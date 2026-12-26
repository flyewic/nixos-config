function fgb
    set -l b (git branch --all | fzf --with-shell='sh -c' --preview 'git log --oneline --graph --color=always $(echo {} | sed "s/^[* ]*//; s/[+ ]//g; s|remotes/origin/||")' | sed 's/^[* ]*//; s/[+ ]//g; s|remotes/origin/||')
    and test -n "$b"
    and git checkout $b
end

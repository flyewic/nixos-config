function fh
    set -l cmd (history | fzf)
    and test -n "$cmd"
    and eval $cmd
end

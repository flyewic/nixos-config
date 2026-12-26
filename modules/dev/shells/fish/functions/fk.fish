function fk
    set -l p (ps -ef | fzf --with-shell='sh -c' --preview 'ps -o pid,user,%cpu,%mem,cmd -p $(echo {} | awk "{print \$2}")' | awk '{print $2}')
    and test -n "$p"
    and kill $p
end

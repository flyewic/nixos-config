function fport
    set -l p (ss -tlnp | fzf --with-shell='sh -c' --preview 'pid=$(echo {} | grep -oP "pid=\K[0-9]+"); [ -n "$pid" ] && ps -p "$pid" -o pid,user,%cpu,%mem,cmd --no-headers' | grep -oP 'pid=\K[0-9]+')
    and test -n "$p"
    and kill $p
end

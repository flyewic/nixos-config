function tree --wraps=erd --description 'Directory tree via erdtree'
    erd --icons --human --layout inverted --dir-order first --sort name $argv
end

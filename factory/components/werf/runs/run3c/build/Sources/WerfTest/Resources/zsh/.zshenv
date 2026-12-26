# The start file of Werf for a terminal tab. It gives zsh its own start folder back, loads the user's
# own files as always, and adds a small listener: the shell goes to the folder of the active pane.
if [[ -n ${WERF_USER_ZDOTDIR+x} ]]; then
    export ZDOTDIR=$WERF_USER_ZDOTDIR
    unset WERF_USER_ZDOTDIR
else
    unset ZDOTDIR
fi
if [[ -o interactive && -n $WERF_FOLLOW ]]; then
    typeset -g _werf_channel=$WERF_FOLLOW
    typeset -gi _werf_file=-1
    # A path comes as data, ended by a zero byte. It is never run and never typed.
    _werf_follow() {
        emulate -L zsh
        local folder= next=
        while IFS= builtin read -r -u $_werf_file -t 0 -d $'\0' next; do folder=$next; done
        # With text on the line, or in the middle of a command, the shell stays where it is.
        [[ -n $folder && -z $BUFFER && -z $PREBUFFER && $CONTEXT == start && $folder != $PWD ]] || return 0
        builtin cd -- $folder 2>/dev/null || return 0
        local f
        for f in precmd $precmd_functions; do (( $+functions[$f] )) && $f; done
        builtin zle reset-prompt
    }
    # After all start files of the user, just before the first prompt.
    _werf_start() {
        emulate -L zsh
        precmd_functions=(${precmd_functions:#_werf_start})
        zmodload zsh/system 2>/dev/null || return 0
        sysopen -rw -o cloexec -u _werf_file -- $_werf_channel 2>/dev/null || return 0
        # As a widget it can see the line that is being typed.
        zmodload zsh/zle && builtin zle -N _werf_follow && builtin zle -F -w $_werf_file _werf_follow
        unfunction _werf_start
    }
    typeset -ga precmd_functions
    precmd_functions+=(_werf_start)
fi
unset WERF_FOLLOW
if [[ -o rcs && -r ${ZDOTDIR:-$HOME}/.zshenv ]]; then source "${ZDOTDIR:-$HOME}/.zshenv"; fi

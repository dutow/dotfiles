[[ -f ~/.profile ]] && . ~/.profile
# some distro .profile files already source .bashrc
[[ $- == *i* && -z ${_dotfiles_bashrc-} && -f ~/.bashrc ]] && . ~/.bashrc

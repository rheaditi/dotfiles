# Shell completions generated from installed CLIs.
#
# Must be sourced BEFORE oh-my-zsh (which runs compinit) so the completion
# directory is already on fpath when the completion system initialises.
# https://docs.docker.com/engine/cli/completion/

ZSH_GENERATED_COMPLETIONS="$HOME/.zsh/completions"
[[ -d "$ZSH_GENERATED_COMPLETIONS" ]] || mkdir -p "$ZSH_GENERATED_COMPLETIONS"
fpath=("$ZSH_GENERATED_COMPLETIONS" $fpath)

# Docker: (re)generate when missing or when the docker binary is newer than
# the script, so completions stay in sync after a Docker upgrade.
if (( $+commands[docker] )); then
  _docker_completion="$ZSH_GENERATED_COMPLETIONS/_docker"
  if [[ ! -f "$_docker_completion" || "$commands[docker]" -nt "$_docker_completion" ]]; then
    docker completion zsh > "$_docker_completion" 2>/dev/null || rm -f "$_docker_completion"
  fi
  unset _docker_completion
fi

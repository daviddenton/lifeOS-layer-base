#!/bin/sh
input=$(cat)

cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // empty')
repo=$(echo "$input" | jq -r '.workspace.repo | if . then .owner + "/" + .name else empty end')
branch=$(echo "$input" | jq -r '.worktree.branch // empty')
model=$(echo "$input" | jq -r '.model.display_name // empty')
remaining=$(echo "$input" | jq -r '.context_window.remaining_percentage // empty')

# Resolve git branch if not in a worktree session
if [ -z "$branch" ] && [ -n "$cwd" ]; then
  branch=$(git -C "$cwd" --no-optional-locks symbolic-ref --short HEAD 2>/dev/null)
fi

# Format directory: shorten home prefix
home="$HOME"
display_dir="${cwd/#$home/~}"

# Build status line
parts=""

user=$(whoami)
host=$(hostname -s)
parts="${user}@${host}"

# The Active Loadout: what new sessions are wired to.
loadout=$(cat "$HOME/.tackOS/loadouts/active" 2>/dev/null)
if [ -n "$loadout" ]; then
  parts="${parts} {${loadout}}"
fi

# When the recap and the Retro last ran, as month-day: each file starts with an ISO date.
recap=$(head -c 10 "$HOME/.tackOS/recapped" 2>/dev/null | cut -c6-)
retro=$(head -c 10 "$HOME/.tackOS/retro-since" 2>/dev/null | cut -c6-)
parts="${parts} recap ${recap:-never} · retro ${retro:-never}"

parts="${parts} ${display_dir}"

if [ -n "$branch" ]; then
  parts="${parts} (${branch})"
fi

if [ -n "$repo" ]; then
  parts="${parts} [${repo}]"
fi

if [ -n "$model" ]; then
  parts="${parts} | ${model}"
fi

if [ -n "$remaining" ]; then
  printf_remaining=$(printf "%.0f" "$remaining")
  parts="${parts} ctx:${printf_remaining}%"
fi

printf "%s\n" "$parts"

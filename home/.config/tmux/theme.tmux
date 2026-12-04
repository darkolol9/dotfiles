# Paint the style options from the @thm_* palette the active theme just set.
#
# Two kinds of option, two treatments:
#
#   * Formats (status-left/right, window-status-*format, and the mode
#     indicator's @options, which it pastes into status-right) reference
#     #{@thm_*} directly in ~/.tmux.conf. tmux expands them on every redraw, so
#     a theme switch needs nothing here for them -- and status-right in
#     particular must never be re-set at runtime, because tmux-continuum
#     injected its autosave job into it at startup.
#
#   * Styles are not expanded at draw time, so they are set with -F, which
#     expands #{@thm_*} once, now. tmux-theme re-sources this file after every
#     switch.

set -gF  clock-mode-colour           '#{@thm_accent}'
setw -gF mode-style                  'fg=#{@thm_bg},bg=#{@thm_accent}'

set -gF  pane-border-style           'fg=#{@thm_surface}'
set -gF  pane-active-border-style    'fg=#{@thm_accent}'

set -gF  status-style                'fg=#{@thm_fg},bg=#{@thm_bg}'
# The active tab draws its own pill; its base must be the bar, so the
# rounded caps sit on the bar colour.
setw -gF window-status-current-style 'fg=#{@thm_fg},bg=#{@thm_bg}'
setw -gF window-status-style         'fg=#{@thm_muted},bg=#{@thm_bg}'
setw -gF window-status-bell-style    'fg=#{@thm_alert},bg=#{@thm_bg},bold'

set -gF  message-style               'fg=#{@thm_fg},bg=#{@thm_surface}'
set -gF  message-command-style       'fg=#{@thm_fg},bg=#{@thm_surface}'

set -gF  menu-style                  'fg=#{@thm_fg},bg=#{@thm_bg}'
set -gF  menu-selected-style         'fg=#{@thm_bg},bg=#{@thm_accent}'
set -gF  menu-border-style           'fg=#{@thm_accent}'
set -gF  popup-style                 'fg=#{@thm_fg},bg=#{@thm_bg}'
set -gF  popup-border-style          'fg=#{@thm_accent}'

# Read by tmux-pane-flash each time focus moves.
set -gF  @pane_flash_style           'bg=#{@thm_flash}'

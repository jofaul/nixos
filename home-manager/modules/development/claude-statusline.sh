# Claude Code status line (single line, meant for refreshInterval: 1).
export LC_ALL=C.UTF-8

input=$(cat)
now=$EPOCHSECONDS

ESC=$'\e'
BEL=$'\a'
RST="${ESC}[0m"
SEP=" ${ESC}[38;2;102;102;102m│${RST} "

# Dark theme colors taken from Claude Code itself
C_YELLOW="255;193;7"
C_GREEN="78;186;101"
C_LBLUE="177;185;249"
C_PURPLE="175;135;255"
C_PURPLE_SH="208;180;255"
C_RED="255;107;128"
C_FAST="255;120;20"
C_GRAY="153;153;153"
C_WHITE="255;255;255"
C_BAR_EMPTY="48;48;48"
RAINBOW=("235;95;87" "245;139;87" "250;195;95" "145;200;130" "130;170;220" "155;130;200" "200;130;180")

for _c in YELLOW GREEN LBLUE RED FAST GRAY; do
  _v="C_$_c"
  printf -v "F_$_c" "%s" "${ESC}[38;2;${!_v}m"
done

split3() {
  _r=${1%%;*}
  local t=${1#*;}
  _g=${t%%;*}
  _b=${t#*;}
}

# mix <rgb1> <rgb2> <t in 0..1000>  -> MIX
mix() {
  split3 "$1"
  local r1=$_r g1=$_g b1=$_b
  split3 "$2"
  MIX="$((r1 + (_r - r1) * $3 / 1000));$((g1 + (_g - g1) * $3 / 1000));$((b1 + (_b - b1) * $3 / 1000))"
}

# green -> yellow -> red over 0..100  -> MIX
grad() {
  local p=$1
  ((p < 0)) && p=0
  ((p > 100)) && p=100
  if ((p <= 50)); then
    mix "$C_GREEN" "$C_YELLOW" $((p * 20))
  else
    mix "$C_YELLOW" "$C_RED" $(((p - 50) * 20))
  fi
}

# Rounded to the nearest unit: seconds below 120s, minutes below 120m, hours below 24h, else days  -> DUR
fmt_dur() {
  local s=$1
  if ((s < 120)); then
    DUR="${s}s"
  elif ((s < 7200)); then
    DUR="$(((s + 30) / 60))m"
  elif ((s < 86400)); then
    DUR="$(((s + 1800) / 3600))h"
  else
    DUR="$(((s + 43200) / 86400))d"
  fi
}

# Abbreviate every path component except the last one to its first letter (".x" for dot dirs)
shorten() {
  local IFS=/ out="" i
  local -a c
  read -ra c <<<"$1"
  for ((i = 0; i < ${#c[@]}; i++)); do
    if ((i < ${#c[@]} - 1)) && [[ ${c[i]} != "~" ]]; then
      if [[ ${c[i]} == .* ]]; then c[i]=${c[i]:0:2}; else c[i]=${c[i]:0:1}; fi
    fi
    out+="${out:+/}${c[i]}"
  done
  [[ $1 == /* ]] && out="/$out"
  SHORT=$out
}

cache_dir="${XDG_RUNTIME_DIR:-/tmp}/claude-statusline"
[[ -d $cache_dir ]] || mkdir -p "$cache_dir"

# ---------- USD -> EUR rate (refreshed hourly in the background, used only if < 24h old) ----------
rate_file="$cache_dir/usd-eur"
rate_ts=0 rate=""
[[ -f $rate_file ]] && read -r rate_ts rate <"$rate_file"
if ((now - rate_ts >= 3600)); then
  try_ts=0
  [[ -f $rate_file.try ]] && read -r try_ts <"$rate_file.try"
  if ((now - try_ts >= 60)); then
    echo "$now" >"$rate_file.try"
    (
      r=$(curl -fsS --max-time 5 'https://api.coinbase.com/v2/exchange-rates?currency=USD' | jq -r '.data.rates.EUR // empty')
      [[ $r =~ ^[0-9]+(\.[0-9]+)?$ ]] && echo "$EPOCHSECONDS $r" >"$rate_file.$BASHPID" && mv -f "$rate_file.$BASHPID" "$rate_file"
    ) </dev/null >/dev/null 2>&1 &
    disown
  fi
fi
((now - rate_ts > 86400)) && rate=""

IFS=$'\x1f' read -r model effort fast thinking dir tokens ctx_pct ctx_size \
  cache_exp cache_ttl five_pct five_reset week_pct week_reset cost_cents \
  added removed pr_num pr_url pr_state pr_kind session < <(
  jq -r '[
    .model.display_name,
    .effort.level,
    (.fast_mode // false),
    (.thinking.enabled | if . == null then true else . end),
    (.workspace.current_dir // .cwd),
    .context_window.total_input_tokens,
    .context_window.used_percentage,
    .context_window.context_window_size,
    .prompt_cache.expires_at,
    (.prompt_cache.ttl | if . == "1h" then 3600 elif . == "5m" then 300 else null end),
    (.rate_limits.five_hour.used_percentage | if . == null then null else round end),
    .rate_limits.five_hour.resets_at,
    (.rate_limits.seven_day.used_percentage | if . == null then null else round end),
    .rate_limits.seven_day.resets_at,
    (.cost.total_cost_usd | if . == null then null else . * ($rate | tonumber? // 1) * 100 | round end),
    (.cost.total_lines_added // 0),
    (.cost.total_lines_removed // 0),
    .pr.number,
    .pr.url,
    .pr.review_state,
    .pr.kind,
    .session_id
  ] | map(if . == null then "" else tostring end) | join("\u001f")' --arg rate "$rate" <<<"$input"
)

session=${session//[^a-zA-Z0-9_-]/}
: "${session:=nosession}"

# ---------- git (cached for 5s per session) ----------
top="" branch="" dirty=0 ahead=0 behind=0
if [[ -n $dir ]]; then
  gcache="$cache_dir/git-$session"
  if [[ -f $gcache ]]; then
    { read -r c_dir; read -r c_ts; read -r top; read -r branch; read -r dirty; read -r ahead; read -r behind; } <"$gcache"
  fi
  if [[ $c_dir != "$dir" ]] || ((now - ${c_ts:-0} >= 5)); then
    top="" branch="" dirty=0 ahead=0 behind=0
    top=$(git -C "$dir" --no-optional-locks rev-parse --show-toplevel 2>/dev/null)
    if [[ -n $top ]]; then
      oid=""
      while IFS= read -r line; do
        case $line in
          '# branch.oid '*) oid=${line#'# branch.oid '} ;;
          '# branch.head '*) branch=${line#'# branch.head '} ;;
          '# branch.ab '*)
            ab=${line#'# branch.ab +'}
            ahead=${ab%% *}
            behind=${ab##* -}
            ;;
          '#'*) ;;
          *) dirty=1 ;;
        esac
      done < <(git -C "$dir" --no-optional-locks status --porcelain=v2 --branch 2>/dev/null)
      [[ $branch == "(detached)" ]] && branch=${oid:0:7}
    fi
    printf '%s\n' "$dir" "$now" "$top" "$branch" "$dirty" "$ahead" "$behind" >"$gcache.$BASHPID" &&
      mv -f "$gcache.$BASHPID" "$gcache"
  fi
fi

# ---------- directory ----------
# alias letter, its color, and the directory it stands for
ALIASES=(
  "b" "$F_GREEN" "$HOME/source"
)

dir_marker="" dir_marker_color="" dir_path=""
if [[ -n $dir ]]; then
  for ((i = 0; i < ${#ALIASES[@]}; i += 3)); do
    a_dir=${ALIASES[i + 2]}
    if [[ $dir == "$a_dir" || $dir == "$a_dir"/* ]]; then
      dir_marker=${ALIASES[i]} dir_marker_color=${ALIASES[i + 1]}
      dir_path=${dir#"$a_dir"}
      dir_path=${dir_path#/}
      break
    fi
  done
  if [[ -n $dir_marker ]]; then
    :
  elif [[ $dir == "$HOME"/repos/* || $dir == "$HOME/nixos" || $dir == "$HOME"/nixos/* ]] && [[ -n $top ]]; then
    dir_path="${top##*/}${dir#"$top"}"
  elif [[ $dir == "$HOME" || $dir == "$HOME"/* ]]; then
    dir_path="~${dir#"$HOME"}"
  else
    dir_path=$dir
  fi
fi

render_dir() {
  local p=$1
  dir_txt=""
  [[ -z $dir && -z $dir_marker ]] && return
  if [[ -n $dir_marker ]]; then
    dir_txt="${dir_marker_color}${dir_marker}${ESC}[34m/${p}${RST}"
  else
    dir_txt="${ESC}[34m${p}${RST}"
  fi
}
render_dir "$dir_path"

# ---------- git segment ----------
branch_txt=""
if [[ -n $branch ]]; then
  branch_txt="${F_GREEN}$branch"
  ((dirty)) && branch_txt+="${F_YELLOW}*"
  ab_txt=""
  ((ahead > 0)) && ab_txt+="↑$ahead"
  ((behind > 0)) && ab_txt+="↓$behind"
  [[ -n $ab_txt ]] && branch_txt+=" ${F_GRAY}$ab_txt"
  branch_txt+=$RST
fi

lines_txt=""
if ((added > 0 || removed > 0)); then
  lines_txt="${F_GREEN}+$added ${F_RED}−$removed$RST"
fi

pr_txt=""
if [[ -n $pr_num ]]; then
  if [[ $pr_kind == mr ]]; then label="MR!$pr_num"; else label="PR#$pr_num"; fi
  case $pr_state in
    approved) state="${F_GREEN}✓" ;;
    changes_requested) state="${F_RED}✗" ;;
    pending) state="${F_YELLOW}●" ;;
    draft) state="${F_GRAY}◌" ;;
    *) state="" ;;
  esac
  if [[ -n $pr_url ]]; then
    pr_txt="${ESC}]8;;${pr_url}${BEL}${F_LBLUE}${label}${state}${RST}${ESC}]8;;${BEL}"
  else
    pr_txt="${F_LBLUE}${label}${state}${RST}"
  fi
fi

# ---------- model / effort / flags ----------
effort_txt=""
case $effort in
  low) effort_txt="${F_YELLOW}$effort" ;;
  medium) effort_txt="${F_GREEN}$effort" ;;
  high) effort_txt="${F_LBLUE}$effort" ;;
  xhigh)
    # a highlight slowly sweeping across the word, like Claude Code's shimmer
    len=${#effort}
    pos=$((now % (len + 5) - 2))
    for ((i = 0; i < len; i++)); do
      d=$((i - pos))
      ((d < 0)) && d=$((-d))
      if ((d == 0)); then t=800; elif ((d == 1)); then t=300; else t=0; fi
      mix "$C_PURPLE" "$C_PURPLE_SH" "$t"
      effort_txt+="${ESC}[38;2;${MIX}m${effort:i:1}"
    done
    ;;
  max)
    # rainbow drifting by half a color per second, blending between neighbours
    for ((i = 0; i < ${#effort}; i++)); do
      p2=$((2 * i + now))
      idx=$(((p2 / 2) % 7))
      mix "${RAINBOW[idx]}" "${RAINBOW[(idx + 1) % 7]}" $(((p2 % 2) * 500))
      effort_txt+="${ESC}[38;2;${MIX}m${effort:i:1}"
    done
    ;;
  ?*) effort_txt="$effort" ;;
esac

model_txt="${model:-?}"
[[ -n $effort_txt ]] && model_txt+=" ${effort_txt}"
[[ $fast == true ]] && model_txt+=" ${F_FAST}󱐋"
[[ $thinking == false ]] && model_txt+=" ${F_GRAY}󱍌"
model_txt+=$RST

# ---------- context bar ----------
# used_percentage is relative to the auto-compact window, which is not in the JSON.
# Each update narrows the window down to an interval consistent with the rounded percentage.
# A new session starts from the last estimate any session made for the same window size.
# Before the first response and right after /compact there is no token count: show "–" then.
bar_txt=""
if [[ -n $ctx_size ]]; then
  ccache="$cache_dir/ctx-$session"
  wcache="$cache_dir/ctx-window-$ctx_size"
  lo=0 hi=0 c_size=""
  if [[ -f $ccache ]]; then
    read -r c_size lo hi <"$ccache"
  elif [[ -f $wcache ]]; then
    read -r c_size lo hi <"$wcache"
  fi
  [[ $c_size != "$ctx_size" ]] && lo=0 hi=0
  if [[ -n $tokens && -n $ctx_pct ]] && ((tokens > 0 && ctx_pct >= 1 && ctx_pct < 100)); then
    n_lo=$((200 * tokens / (2 * ctx_pct + 1) + 1))
    n_hi=$((200 * tokens / (2 * ctx_pct - 1)))
    [[ -n $ctx_size ]] && ((n_hi > ctx_size)) && n_hi=$ctx_size
    if ((hi > 0 && n_lo <= hi && lo <= n_hi)); then
      ((n_lo < lo)) && n_lo=$lo
      ((n_hi > hi)) && n_hi=$hi
    fi
    lo=$n_lo hi=$n_hi
    printf '%s %s %s\n' "$ctx_size" "$lo" "$hi" >"$ccache.$BASHPID" && mv -f "$ccache.$BASHPID" "$ccache"
    cp -f "$ccache" "$wcache.$BASHPID" && mv -f "$wcache.$BASHPID" "$wcache"
  fi

  if ((${tokens:-0} > 0)); then
    text=" $(((tokens + 500) / 1000))k"
    pct=${ctx_pct:-0}
  else
    text=" –"
    pct=0
  fi
  ((hi > 0)) && text+="/$((((lo + hi) / 2 + 500) / 1000))k"
  text+=" "

  grad "$pct"
  split3 "$MIX"
  fill_bg="$((_r * 45 / 100));$((_g * 45 / 100));$((_b * 45 / 100))"
  n=$(((pct * ${#text} + 50) / 100))
  bar_txt="${ESC}[38;2;${C_WHITE}m${ESC}[48;2;${fill_bg}m${text:0:n}${ESC}[48;2;${C_BAR_EMPTY}m${text:n}${RST}"
fi

# keep the last known expiry per session, so the TTL turns into EXPIRED instead of vanishing
tcache="$cache_dir/ttl-$session"
if [[ -n $cache_exp ]]; then
  c_exp="" c_ttl=""
  [[ -f $tcache ]] && read -r c_exp c_ttl <"$tcache"
  if [[ $c_exp != "$cache_exp" || $c_ttl != "$cache_ttl" ]]; then
    printf '%s %s\n' "$cache_exp" "$cache_ttl" >"$tcache.$BASHPID" && mv -f "$tcache.$BASHPID" "$tcache"
  fi
elif [[ -f $tcache ]]; then
  read -r cache_exp cache_ttl <"$tcache"
fi

ttl_txt=""
if [[ -n $cache_exp ]]; then
  rem=$((cache_exp - now))
  if ((rem <= 0)); then
    ttl_txt="${F_RED}EXPIRED$RST"
  else
    fmt_dur "$rem"
    grad $((100 - rem * 100 / ${cache_ttl:-300}))
    ttl_txt="${ESC}[38;2;${MIX}m$DUR$RST"
  fi
fi

# ---------- usage / cost ----------
usage_seg() { # <label> <pct> <resets_at>  -> SEG
  local pct=$2 txt
  local rem=$(($3 - now))
  ((rem <= 0)) && pct=0
  grad "$pct"
  txt="${F_GRAY}$1 ${ESC}[38;2;${MIX}m$pct%"
  if ((rem > 0)); then
    fmt_dur "$rem"
    txt+=" ${F_GRAY}$DUR"
  fi
  SEG="$txt$RST"
}

# Claude Code omits a window once its resets_at has passed (until the next response), and
# sends none before the first response. So the newest values seen by any session are cached:
# within a window usage only grows, and a later window has a later resets_at.
merge_window() { # <pct> <reset> <cached pct> <cached reset>  -> M_P M_R (reset 0 = unknown)
  local p=${1:-0} r=${2:-0} cp=$3 cr=$4 d
  [[ -z $1 ]] && r=0
  if ((r == 0)); then M_P=$cp M_R=$cr; return; fi
  if ((cr == 0)); then M_P=$p M_R=$r; return; fi
  d=$((r - cr))
  ((d < 0)) && d=$((-d))
  if ((d < 600)); then
    M_P=$((p > cp ? p : cp)) M_R=$((r > cr ? r : cr))
  elif ((r > cr)); then
    M_P=$p M_R=$r
  else
    M_P=$cp M_R=$cr
  fi
}

rl_file="$cache_dir/ratelimits"
c5p=0 c5r=0 c7p=0 c7r=0
[[ -f $rl_file ]] && read -r c5p c5r c7p c7r <"$rl_file"
merge_window "$five_pct" "$five_reset" "$c5p" "$c5r"
five_pct=$M_P five_reset=$M_R
merge_window "$week_pct" "$week_reset" "$c7p" "$c7r"
week_pct=$M_P week_reset=$M_R
if [[ "$five_pct $five_reset $week_pct $week_reset" != "$c5p $c5r $c7p $c7r" ]]; then
  printf '%s %s %s %s\n' "$five_pct" "$five_reset" "$week_pct" "$week_reset" >"$rl_file.$BASHPID" &&
    mv -f "$rl_file.$BASHPID" "$rl_file"
fi

usg_txt="" wusg_txt=""
((five_reset > 0)) && usage_seg usg "$five_pct" "$five_reset" && usg_txt=$SEG
((week_reset > 0)) && usage_seg wusg "$week_pct" "$week_reset" && wusg_txt=$SEG

cost_txt=""
if [[ -n $cost_cents ]]; then
  if [[ -n $rate ]]; then cur="€"; else cur="$"; fi
  printf -v cost_txt '%s%d,%02d%s%s' "${ESC}[2m" $((cost_cents / 100)) $((cost_cents % 100)) "$cur" "$RST"
fi

printf -v dt_txt '%(%Y-%m-%d %H:%M:%S)T' "$now"

# ---------- assemble & fit ----------
build() {
  local git="" ctx="" s
  LINE=""
  for s in "$branch_txt" "$lines_txt" "$pr_txt"; do [[ -n $s ]] && git+="${git:+ }$s"; done
  for s in "$bar_txt" "$ttl_txt"; do [[ -n $s ]] && ctx+="${ctx:+ }$s"; done
  for s in "$dir_txt" "$git" "$model_txt" "$ctx" "$usg_txt" "$wusg_txt" "$cost_txt"; do
    [[ -n $s ]] && LINE+="${LINE:+$SEP}$s"
  done
  # visible width: drop SGR (ESC[...m) and OSC 8 (ESC]8;;...BEL) sequences
  local rest=$LINE plain=""
  while [[ $rest == *"$ESC"* ]]; do
    plain+=${rest%%"$ESC"*}
    rest=${rest#*"$ESC"}
    if [[ $rest == "]"* ]]; then rest=${rest#*"$BEL"}; else rest=${rest#*m}; fi
  done
  plain+=$rest
  WIDTH=${#plain}
}

fits() { ((WIDTH + (${#dt_txt} > 0 ? ${#dt_txt} + 1 : 0) <= max)); }

build
if [[ -n $COLUMNS ]] && ((COLUMNS > 0)); then
  max=$((COLUMNS - 4))
  if ! fits; then
    shorten "$dir_path"
    render_dir "$SHORT"
    build
  fi
  for drop in cost_txt dt_txt lines_txt pr_txt wusg_txt ttl_txt usg_txt; do
    fits && break
    printf -v "$drop" '%s' ""
    build
  done
  # right-align the clock
  [[ -n $dt_txt ]] && printf -v LINE '%s%*s%s' "$LINE" $((max - WIDTH - ${#dt_txt})) "" "${F_GRAY}${dt_txt}${RST}"
else
  LINE+="  ${F_GRAY}${dt_txt}${RST}"
fi

printf '%s\n' "$LINE"

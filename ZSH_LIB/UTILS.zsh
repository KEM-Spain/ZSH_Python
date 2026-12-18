# LIB Dependencies
_DEPS+=(MSG.zsh STR.zsh TPUT.zsh)

# Load modules
zmodload zsh/system 2>/dev/null

# LIB Declarations
typeset -a _DELIMS=('#' '|' ':' ',' '	') # Recognized field delimiters
typeset -a _POS_ARGS=()
typeset -A _KWD_ARGS=()
typeset -a _ACRONYMS=()

# Constants
_ACRONYM_FN=~/.local/share/yts/yts.acronyms
_KDE_DEVICE='Xiaomi 14T'
_SCRUB_UCASE_LIMIT=3
_SCRUB_UCASE_RATIO=0.5

if [[ -e ${_ACRONYM_FN} && -z ${_ACRONYMS} ]];then # Load acronyms
	while read LINE;do
		_ACRONYMS+=${LINE}
	done < ${_ACRONYM_FN}
fi

# LIB Vars
_EXIT_VALUE=0
_FUNC_TRAP=false
_BAREWORD_IS_FILE=false

# LIB Functions
EG_ON () {
	setopt EXTENDED_GLOB
}

EG_OFF () {
	unsetopt EXTENDED_GLOB
}

arg_parse () {
	local KWD=false
	local A
	local NDX
	local KEY

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	NDX=0
	for A in ${@};do
		if [[ ${KWD} == 'true' ]];then
			_KWD_ARGS[${KEY}]=${A}
			KWD=false
			continue
		fi
		if [[ ${A} =~ ^(-|--) ]];then
			KEY=$(sed -e 's/^-*//' <<<${A})
			KWD=true
			continue
		fi
		((NDX++))
		_POS_ARGS[${NDX}]=${A}
	done
}

assign_vars () {
	local FLDS=${1}
	local DATA=${2}
	local DELIM=${3:='|'} # Default to pipe
	local CMD=''
	local FLIST=''
	local IFS_SAVE=${IFS}
	local F

	 
	unsetopt warncreateglobal # Monitor locals

	FLIST=$(
	for F in {1..${FLDS}};do
		typeset -x V${F}
		echo -n "V${F} "
	done
	)

	CMD="IFS='${DELIM}';read -r ${FLIST} <<<${(qqq)DATA}"
	eval "${CMD}"

	# Values are now available in V1, V2, etc...

	IFS=${IFS_SAVE}

	setopt warncreateglobal # Monitor locals
}

assoc_del_key () {
	emulate -LR zsh
	setopt extended_glob

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	if [[ -${(Pt)1}- != *-association-* ]]; then
		return 120 # Fail early if $1 is not the name of an associative array
	fi

	set -- "$1" "${(j:|:)${(@b)@[2,$#]}}"

	# Copy all entries except the specified ones
	: "${(AAP)1::=${(@kv)${(P)1}[(I)^($~2)]}}"
}

boolean_color () {
	local STATE=${1}

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	case ${STATE} in
		0) echo ${GREEN_FG};;
		active) echo -n ${GREEN_FG};;
		connected) echo -n ${GREEN_FG};;
		current) echo -n ${GREEN_FG};;
		stale) echo -n ${RED_FG};;
		on) echo -n ${GREEN_FG};;
		pass) echo -n ${GREEN_FG};;
		running) echo -n ${GREEN_FG};;
		true) echo -n ${GREEN_FG};;
		valid) echo -n ${GREEN_FG};;
		*) echo -n ${RED_FG};;
	esac
}

boolean_color_word () {
	local STATE=${1}
	local ANSI_ECHO=false

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	[[ ${#} -eq 2 ]] && ANSI_ECHO=true
	
	case ${STATE} in
		0) [[ ${ANSI_ECHO} == "false" ]] && echo -n "${GREEN_FG}true${RESET}" || echo -n "${E_GREEN_FG}true${E_RESET}";;
		1) [[ ${ANSI_ECHO} == "false" ]] && echo -n "${RED_FG}false${RESET}" || echo -n "${E_RED_FG}false${E_RESET}";;
		active) [[ ${ANSI_ECHO} == "false" ]] && echo -n "${GREEN_FG}${STATE}${RESET}" || echo -n "${E_GREEN_FG}${STATE}${E_RESET}";;
		current) [[ ${ANSI_ECHO} == "false" ]] && echo -n "${GREEN_FG}${STATE}${RESET}" || echo -n "${E_GREEN_FG}${STATE}${E_RESET}";;
		stale) [[ ${ANSI_ECHO} == "false" ]] && echo -n "${RED_FG}${STATE}${RESET}" || echo -n "${E_RED_FG}${STATE}${E_RESET}";;
		fail) [[ ${ANSI_ECHO} == "false" ]] && echo -n "${RED_FG}${STATE}${RESET}" || echo -n "${E_RED_FG}${STATE}${E_RESET}";;
		pass) [[ ${ANSI_ECHO} == "false" ]] && echo -n "${GREEN_FG}${STATE}${RESET}" || echo -n "${E_GREEN_FG}${STATE}${E_RESET}";;
		true) [[ ${ANSI_ECHO} == "false" ]] && echo -n "${GREEN_FG}${STATE}${RESET}" || echo -n "${E_GREEN_FG}${STATE}${E_RESET}";;
		valid) [[ ${ANSI_ECHO} == "false" ]] && echo -n "${GREEN_FG}${STATE}${RESET}" || echo -n "${E_GREEN_FG}${STATE}${E_RESET}";;
		*) [[ ${ANSI_ECHO} == "false" ]] && echo -n "${RED_FG}${STATE}${RESET}" || echo -n "${E_RED_FG}${STATE}${E_RESET}";;
	esac
}

center_wdw () {
	local WIN_NAME=${1}
	local WIN_PXH=${2}
	local WIN_PXW=${3}
	local DIMS=$(xdpyinfo | grep dimension | perl -pe 's/^(.*:\s+)(.*)( pix.*$)/$2/g')
	local RES_W=${${(s/x/)DIMS}[1]}
	local RES_H=${${(s/x/)DIMS}[2]}
	local NDX WID WIN_W WIN_H PX PY
	local -a WIDS=()
	local MAX_IDS=3 # Testing shows as many as 3 id's generated per execution
	local X

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	logit ${LOG} "${0}: DIMS:${DIMS}"
	logit ${LOG} "${0}: RES_W:${RES_W} RES_H:${RES_H}"

	for (( X=0; X<10; X++ ));do
		[[ ${#WIDS} -eq ${MAX_IDS} ]] && break
		WIDS=("${(f)$(xdotool search --name ${WIN_NAME})}")
		sleep .5
	done

	WID=${WIDS[${#WIDS}]} # Most recent id
	[[ -z ${WID} ]] && echo "${0}:${RED_FG}Unable to locate window${RESET}:${WHITE_FG}${WIN_NAME}${RESET}" && return 1
	logit ${LOG} "${0}: Got WID:${WID}"

	logit ${LOG} "${0}: Calling: xdotool windowsize ${WID} ${WIN_PXH} ${WIN_PXW}"
	xdotool windowsize ${WID} ${WIN_PXH} ${WIN_PXW}

	logit ${LOG} "${0}: Calling: xdotool getwindowgeometry --shell ${WID}"
	WIN_W=$(xdotool getwindowgeometry --shell ${WID} | head -4 | tail -1 | sed 's/[^0-9]*//')
	WIN_H=$(xdotool getwindowgeometry --shell ${WID} | head -5 | tail -1 | sed 's/[^0-9]*//')

	PX=$(( RES_W / 2 - WIN_W / 2 ))
	PY=$(( RES_H / 2 - WIN_H / 2 ))

	logit ${LOG} "${0}: Calling: xdotool windowmove ${WID} $PX $PY"
	xdotool windowmove ${WID} $PX $PY
}

clock () {
	#while true; do
		 # Capture current snapshot to avoid minute/second rollovers mid-calculation
		 local TOTAL_SECONDS=${SECONDS}

		 # Mathematical breakdowns for clock segments
		 local HOURS=$(( TOTAL_SECONDS / 3600 ))
		 local MINUTES=$(( (TOTAL_SECONDS % 3600) / 60 ))
		 local SECONDS=$(( TOTAL_SECONDS % 60 ))

		 # Format the time strings to ensure zero-padded double digits (00:00:00)
		 # \r resets the cursor to the beginning of the line
		 # \e[K clears the line from the cursor forward to prevent artifact trailing characters
		 #printf "\r%02d:%02d:%02d\e[K" ${HOURS} ${MINUTES} ${SECONDS}
		 printf "%02d:%02d:%02d" ${HOURS} ${MINUTES} ${SECONDS}

		 # Sleep exactly 1 second before the next tick
		 #sleep 1
	#done
}

cmd_get_raw () {
	local CMD_LINE

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	fc -R
	CMD_LINE=("${(f)$(fc -lnr | head -1)}") # Parse raw cmdline
	echo ${CMD_LINE}
}

fix_mojibake() {
	local TEXT=""
	local _PY_CODE=""

	TEXT="$*"
	if [[ -z "${TEXT}" ]];then
		return 0
	fi

	_PY_CODE=$(python3 - "${TEXT}" <<'EOF'
import sys, re, html

text = sys.argv[1]

# 1. Decode HTML entities
text = html.unescape(text)

# 2. Attempt latin1 -> utf-8 recovery first for pure mojibake sequences
for _ in range(2):
	try:
		decoded = text.encode("latin1").decode("utf-8")
		if decoded != text:
			text = decoded
		else:
			break
	except Exception:
		break

# 3. Direct replacements for mixed/partial mojibake artifacts
replacements = {
	"â€œ": "\x27",
	"â€\x9d": "\x27",
	"â€™": "\x27",
	"â€˜": "\x27",
	"â€“": "–",
	"â€”": "—",
	"â—": "—",
	"â„¢": "",
	"â€": "\x27",
	"Â£": "£",
	"Â€": "€",
	"Â": "",
}
for k, v in replacements.items():
	text = text.replace(k, v)

# Strip stray 'â' directly before a dash or hyphen
text = re.sub(r"â(?=[—–\-])", "", text)

# 4. Normalize curly/double quotes to single quotes
text = text.replace("“", "\x27").replace("”", "\x27").replace('"', "\x27")

# 5. Clean up trademarks, replacement chars, and extra spaces
text = re.sub(r"(?i)\b[tT][mM]\b", "", text)
text = re.sub(r"[™®©\ufffd]", "", text)
text = re.sub(r"\s{2,}", " ", text)

print(text.strip(), end="")
EOF
)

	printf '%s' "${_PY_CODE}"
}

format_pct () {
	local ARG=${1}
	local -F1 P1
	local -F2 P2
	local -F3 P3
	local -F4 P4
	local -F5 P5
	local -F6 P6
	local -F7 P7
	local -F8 P8
	local PCT

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	# Decrease decimal places based on intensity
	P8=${ARG}
	PCT=${P8}

	if [[ ${P8} -ge .1 ]];then
		P1=${P8} && PCT=${P1}
	elif [[ ${P8} -ge .01 ]];then
		P2=${P8} && PCT=${P2}
	elif [[ ${P8} -ge .001 ]];then
		P3=${P8} && PCT=${P3}
	elif [[ ${P8} -ge .0001 ]];then
		P4=${P8} && PCT=${P4}
	elif [[ ${P8} -ge .00001 ]];then
		P5=${P8} && PCT=${P5}
	elif [[ ${P8} -ge .000001 ]];then
		P6=${P8} && PCT=${P6}
	elif [[ ${P8} -ge .0000001 ]];then
		P7=${P8} && PCT=${P7}
	else
		PCT=0
	fi

	echo ${PCT}
}

func_delete () {
	local FUNC=${1}
	local FN=${2}

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	sed -i "/${FUNC}.*() {/,/^}/d" ${FN}
}

func_list () {
	local FN=${1}

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	grep --color=never -P "^\S.*() {\s*$" < ${FN} | cut -d'(' -f1 | sed -e 's/^[[:space:]]*//'
}

func_normalize () {
	local FN=${1}
	local NEXT_PASS=''

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	perl -pe 's/^(function\s+)(.*) (\{.*)/${2} () ${3}/g' < ${FN} > ${FN}_.pass_1

	perl -pe 's/([a-z])(\(\))/${1} ${2}/g' < ${FN}_.pass_1 > ${FN}_.pass_2

	perl -pe 's/\(\) \(\)/\(\)/g' < ${FN}_.pass_2 > ${FN}_.pass_3

	perl -pe 's/(^})(.*)/${1}/g' < ${FN}_.pass_3 > ${FN}.normalized
}

func_print () {
	local FN=${1}
	local FUNC=$(str_trim ${2})
	
	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	perl -ne "print if /^${FUNC}\s+\(\) {/ .. /^}$/" ${FN} | perl -pe 's/^}$/}\n/g'
}

get_delim_field_cnt () {
	local DELIM_ROW=${@}
	local FCNT=0
	local DELIM=$(parse_find_valid_delim ${DELIM_ROW})

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	if [[ -n ${DELIM} ]];then
		FCNT=$(echo ${DELIM_ROW} | grep -o ${DELIM} | wc -l)
		((FCNT++))
		echo ${FCNT}
		return 0
	else
		return 1
	fi
}

get_inode_fn () {
	local DIR=${1}
	local INODE=${2}
	local FN=$(find ${DIR} -inum ${INODE})
	[[ -n ${FN} ]] && echo ${FN} || echo "filename for INODE:${INODE} not found"
	[[ -n ${FN} ]] && return 0 || return 1
}

get_inode () {
	local INODE=${${(s/ /)$(ls -Ai ${1})}[1]}
	[[ -n ${INODE} ]] && echo ${INODE} || echo "inode for:${1} not found"
	[[ -n ${INODE} ]] && return 0 || return 1
}

get_kde_device () {
	grep -i ${_KDE_DEVICE} < <(kdeconnect-cli -l 2>/dev/null) | tr -d '[:space:]' | cut -d: -f2 | sed 's/(.*//'
	return ${?}
}

get_keys () {
	local PROMPT=${@}
	local -a NUM=()
	local DRAIN=''
	local IDLE_TIME=0
	local K1=''
	local K2=''
	local K3=''
	local KEY=''
	local MY_PPID=${PPID}
	local RESP=?

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	#while read -s -t 0.001 -k 1 DRAIN >/dev/null 2>&1; do :; done # ENTRY DRAIN: Clear any leftover garbage in the buffer

	[[ -n ${PROMPT} ]] && (tcup $(( _MAX_ROWS - 2 )) 0;printf "${PROMPT}")>&2 # Position cursor and display prompt to STDERR

	while true;do
		KEY=''; K1=''; K2=''; K3=''

		while read -sk1 KEY;do
			# Slurp input buffer
			read -sk1 -t 0.0001 K1 >/dev/null 2>&1
			read -sk1 -t 0.0001 K2 >/dev/null 2>&1
			read -sk1 -t 0.0001 K3 >/dev/null 2>&1
			KEY+=${K1}${K2}${K3}

			case "${KEY}" in 
				$'\x0A') RESP=0;;  # Return
				$'\e[A') RESP=1;;  # Up
				$'\e[B') RESP=2;;  # Down
				$'\e[D') RESP=3;;  # Left
				$'\e[C') RESP=4;;  # Right
				$'\e[5~') RESP=5;; # PgUp
				$'\e[6~') RESP=6;; # PgDn
				$'\e[H') RESP=7;;  # Home
				$'\e[F') RESP=8;;  # End
				$'\x7F') if [[ ${#NUM} -gt 0 ]];then # BackSpace
                   NUM[${#NUM}]=()
                   echo -n "   ">&2
                 fi;;
				*) RESP=$(printf '%d' "'${KEY}");; # Ascii letter value
			esac

			if [[ ${RESP} != "?" ]];then
				#while read -s -t 0.001 -k 1 _drain >/dev/null 2>&1; do :; done # EXIT DRAIN: Clear any leftover garbage in the buffer

				if [[ -z ${NUM} ]];then
					case ${RESP} in
						<48-57>) RESP=${KEY};; # Numeric
						<65-122>) RESP=${KEY};; # Alpha
					esac
					echo ${RESP}
				else
					echo "K${(j::)NUM}"
				fi
				[[ -n ${KEY} ]] && break 2 || continue
			fi
		done
	done
}

inline_vi_edit () {
	local PROMPT=${1}
	local CUR_VALUE=${2}
	local ROW=${3}
	local COL=${4}
	local PERL_SCRIPT=''

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	stty echo
	cursor_on

	if [[ -n "${ROW}" && -n "${COL}" ]]; then
		tput cup $((ROW)) $((COL)) >&2
		tput el >&2
	fi

	read -r -d '' PERL_SCRIPT <<'___EOF'
	use warnings;
	use strict;
	use Term::ReadLine;

	$| = 1; # <-- FIX: Enable autoflush to prevent stream buffer collisions with TUI boxes

	my $term = new Term::ReadLine 'inline';
	$term->parse_and_bind("set editing-mode vi");

	my $attribs = $term->Attribs;
	if ($attribs) {
		$attribs->{startup_hook} = sub { $attribs->{point} = 0; };
	}

	while ( defined ($_ = $term->readline($ARGV[0],$ARGV[1])) ) {
		print $_;
		exit;
	}
___EOF

	perl -e "$PERL_SCRIPT" "${PROMPT}:" "${CUR_VALUE}"

	cursor_off
	stty -echo
}

is_bare_word () {
	local TEXT="${@}"

	if [[ ${TEXT} =~ '\*' || ${TEXT} =~ '\~' || ${TEXT} =~ '^/.*' ]];then
		[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: ${TEXT} RC=1"
		return 1
	fi

	if [[ ${_BAREWORD_IS_FILE} == 'false' ]];then # Bare words should be tested as possible file and dir names
		if [[ -f ${TEXT:Q} || -d ${TEXT:Q} ]];then
			[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: ${TEXT} RC=1"
			return 1
		else
			[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: ${TEXT} RC=0"
			return 0
		fi
	fi
}

is_binary () {
	if [[ -f ${1} ]];then
		grep -q -P '[\x7f-\xff]' ${1}
		if [[ ${?} -eq 0 ]];then
			[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: ${1} RC=0"
			return 0
		else
			[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: ${1} RC=1"
			return 1
		fi
	else
		echo "${1} not file" >&2
		return 1
	fi
}

is_dir () {
	local TEXT="${@}"

	TEXT=$(eval "echo ${TEXT}" 2>/dev/null)
	if [[ -d ${TEXT} ]];then
		[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: ${TEXT} RC=1"
		return 0
	else
		[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: ${TEXT} RC=0"
		return 1
	fi
}

is_empty_dir () {
	local DIR=${1}
	local RVAL=0

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	[[ -d ${DIR} ]] && RVAL=$(ls -A ${DIR} | wc -l)

	if [[ ${RVAL} -eq 0 ]];then
		[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: ${DIR} RC=0"
		return 0
	else
		[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: ${DIR} RC=1"
		return ${RVAL}
	fi
}

is_file () {
	local TEXT="${@}"

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	if [[ -f ${TEXT:Q} ]];then
		[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: ${TEXT} RC=0"
		return 0
	else
		[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: ${TEXT} RC=1"
		return 1
	fi
}

is_glob () {
	local TEXT="${@}"

	if [[ ${TEXT:Q} =~ '\*' ]];then
		[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: ${TEXT} RC=0"
		return 0
	else
		[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: ${TEXT} RC=1"
		return 1
	fi
}

is_singleton () {
	local EXEC_NAME=${1}
	local INSTANCES=$(pgrep -fc ${EXEC_NAME})

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	if [[ ${INSTANCES} -eq 0 ]];then
		[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: EXEC:${EXEC_NAME} INSTANCES:${INSTANCES} RC=0"
		return 0 
	else
		[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: EXEC:${EXEC_NAME} INSTANCES:${INSTANCES} RC=1"
		return 1
	fi
}

is_symbol_dir () {
	local ARG=${1}

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	if [[ ${ARG} =~ '^[\.~]$' ]];then
		[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: ${ARG} RC=0"
		return 0
	else
		[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: ${ARG} RC=1"
		return 1
	fi
}

kbd_activate () {
	local KEYBOARD_DEV=''
	local RC=0

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	if [[ ${XDG_SESSION_TYPE:l} != 'x11' ]];then
		[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: NOT X11 RC=1"
		return 1
	fi

	KEYBOARD_DEV=$(kbd_get_keyboard_id)
	RC=${?}

	if [[ ${RC} -eq 0 ]];then
		xinput reattach ${KEYBOARD_DEV} 3
		RC=${?}
		[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: xinput ${KEYBOARD_DEV} RC=${RC}"
	fi

	return ${RC}
}

kbd_get_keyboard_id () {
	local KEYBOARD_DEV=''
	local RC=0

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	if [[ ${XDG_SESSION_TYPE:l} != 'x11' ]];then
		[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: NOT X11 RC=1"
		return 1
	fi

	[[ $(xinput list) =~ 'AT Translated.*id=([0-9]+)' ]] && KEYBOARD_DEV=${match[1]}
	RC=${?}

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: xinput ${KEYBOARD_DEV} RC=${RC}"

	echo ${KEYBOARD_DEV}

	return ${RC}
}

kbd_suspend () {
	local KEYBOARD_DEV=''
	local RC=0

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	if [[ ${XDG_SESSION_TYPE:l} != 'x11' ]];then
		[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: NOT X11 RC=1"
		return 1
	fi

	KEYBOARD_DEV=$(kbd_get_keyboard_id)
	RC=${?}

	if [[ ${RC} -eq 0 ]];then
		xinput float ${KEYBOARD_DEV}
	fi

	return ${RC}
}

key_wait () {
	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	echo -n "Press any key..." && read -sk1
}

logit () {
	local LOG=''
	local MSG=''
	local STAMP=$(date +'%Y-%m-%d_%H:%M:')

	# Collect args
	[[ ${#} -gt 1 ]] && LOG=${1} && shift
	MSG=${@}

	if [[ -z ${LOG} ]];then # No log passed
		if [[ -n ${_LOG} ]];then
			LOG=${_LOG} # Log is defined
		else
			LOG=/tmp/${0}.log # Define default log
		fi
	fi

	echo "${STAMP} ${MSG}" >> ${LOG}
}

ls_color () {
	local FN=${1}
	local -A C_TAB=()
	local CODE=''
	local EXT=''
	local F1=''
	local F2=''
	local OBJ=''

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	# Load LS_COLORS into table
	IFS='='
	while read OBJ CODE;do
		C_TAB[${OBJ}]=${CODE}
	done<<<$(sed -e 's/:/\n/g' -e 's/\*\.//g'<<<${LS_COLORS})
	IFS=''

	EXT=${FN:e}
	if [[ -z ${EXT} ]];then
		[[ -x ${1} ]] && EXT=ex || EXT=fi # Minimal differentiation
	fi

	CODE=${C_TAB[${EXT}]}
	if [[ -n ${CODE} ]];then
		F1=${${(s/;/)CODE}[1]}
		F2=${${(s/;/)CODE}[2]}
		echo "\033[${F1};${F2}m"
	else
		echo "${RESET}"
	fi
}

max () {
	local -a NUMLIST=(${@})
	local MAX=0
	local N

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	for N in ${NUMLIST};do
		[[ ${N} -gt ${MAX} ]] && MAX=${N}
	done

	echo ${MAX}
}

min () {
	local -a NUMLIST=(${@})
	local N
	local MIN=${NUMLIST[1]}

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	for N in ${NUMLIST};do
		[[ ${N} -lt ${MIN} ]] && MIN=${N}
	done

	echo ${MIN}
}

num_byte_conv () {
	local BYTES=${1}
	local WANTED=${2}

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	case ${WANTED} in
		KB) echo $(( ${BYTES} / 1024 ));;
		MB) echo $(( ${BYTES} / 1024^2 ));;
		GB) echo $(( ${BYTES} / 1024^3 ));;
	esac
}

num_human () {
	local BYTES=${1}
	local GIG_D=1073741824
	local MEG_D=1048576
	local KIL_D=1024

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	(
	if [[ ${BYTES} -gt ${GIG_D} ]];then printf "%10.2fGB" $(( ${BYTES}.0 / ${GIG_D}.0 ))
	elif [[ ${BYTES} -gt ${MEG_D} ]];then printf "%10.2fMB" $(( ${BYTES}.0 / ${MEG_D}.0 ))
	elif [[ ${BYTES} -gt ${KIL_D} ]];then printf "%10.2fKB" $(( ${BYTES}.0 / ${KIL_D}.0 ))
	else printf "%10dB" ${BYTES} 
	fi
	) | sed 's/^[ \t]*//g' 
}

has_option() {
    local TARGET=""
    local OPTIND=1
    local OPT=""
    local SPEC=""
    TARGET="${1}"
    shift
    SPEC="${TARGET}"
    while getopts "${SPEC}" OPT 2>/dev/null; do
        if [[ "${OPT}" == "${TARGET}" ]];then
            return 0
        fi
    done
    return 1
}

overwrite_file () {
	local FN=${1}

	if [[ -e ${FN} ]];then
		msg_box -p -PO -H1 "<r>Warning<N>|File:<w>${FN}<N> exists"
		[[ ${_MSG_KEY} == 'y' ]] && return 0 || return 1
	fi
}

parse_find_valid_delim () {
	local LINE=${1}
	local DELIM=''
	local D

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	for D in ${_DELIMS};do
		grep -q ${D} <<<${LINE}
		[[ $? -eq 0 ]] && DELIM=${D} && break
	done

	if [[ -n ${DELIM} ]];then
		[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: ${DELIM} RC=0"
		echo ${DELIM}
		return 0
	else
		[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: ${DELIM} RC=1"
		return 1
	fi
}

parse_get_last_field () {
	local DELIM=${1:=' '} # Optional delim
	local LINE=''

	read -r LINE

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	[[ -n ${LINE} ]] && echo -n ${LINE} | rev | cut -d"${DELIM}" -f1 | rev
}

reset_rate () {
	eval "xset ${_XSET_DEFAULT_RATE}"
}

respond () {
	local PROMPT=${1}
	local TIMEOUT=${2}
	local RESPONSE

	[[ -n ${TIMEOUT} ]] && TIMEOUT="-t ${TIMEOUT}"

	echo -n "${PROMPT}${WHITE_FG}?${RESET} ${WHITE_FG}(${RESET}${BOLD}${ITALIC}y${BOLD}${WHITE_FG}/${RESET}${BOLD}${ITALIC}n${RESET}${WHITE_FG})${RESET}:"
	eval "read -q ${TIMEOUT} RESPONSE" && echo >&2

	if [[ ${RESPONSE} == 'y' ]];then
		[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: ${RESPONSE} RC=0"
		return 0
	else
		[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: ${RESPONSE} RC=1"
		return 1
	fi
}

title_info () { # Shared with fsub and vid_to_lib
	local -a TITLE_ARG=(${@})
	local INFO_TYPE=${1}
	local INFO_TITLE=${2}
	local TITLE_REGEX
	local LONG_INFO
	local YEAR SERIES RES
	local SHORT_TITLE
	local LONG_TITLE
	local NDX

	# Find regexes (posix-basic syntax)
	local _VIDEO_REGEX='.*\(mkv\|mp4\|avi\)$'

	# Perl regexes (extended syntax)
	local _SERIES_REGEX='((?<!^)[Ss]\d{2}[Ee]\d{2}|\d{4}.\d{2}.\d{2})'
	local _YEAR_REGEX='(?<!^)(?<=[(. ])(\d{4})(?=[). ])'
	local _RES_REGEX='(?<!^)(720p|1080p)'
	local _SHORT_TITLE_REGEX='s/^([^.]*[.][^.]*)[.].*$'

	# Sed regexes (posix-basic syntax)
	local _TITLE_JUNK_REGEX='[.(_ ]'

	YEAR=$(perl -p -e "s/(.*)(${_YEAR_REGEX})(.*)/\$2/" <<<${INFO_TITLE})
	[[ ${YEAR} == ${INFO_TITLE} ]] && YEAR=''

	SERIES=$(perl -p -e "s/(.*)(${_SERIES_REGEX})(.*)/\$2/" <<<${INFO_TITLE})
	[[ ${SERIES} == ${INFO_TITLE} ]] && SERIES=''

	RES=$(perl -p -e "s/(.*)(${_RES_REGEX})(.*)/\$2/" <<<${INFO_TITLE})
	[[ ${RES} == ${INFO_TITLE} ]] && RES=''

	LONG_INFO=true
	if [[ -n ${YEAR} ]];then
		TITLE_REGEX=${_YEAR_REGEX}
	elif [[ -n ${SERIES} ]];then
		TITLE_REGEX=${_SERIES_REGEX}
	elif [[ -n ${RES} ]];then
		TITLE_REGEX=${_RES_REGEX}
	else
		TITLE_REGEX='(.*)'
		LONG_INFO=false
	fi

	SHORT_TITLE=$(perl -p -e "s/^(.*)(${TITLE_REGEX})(.*)/\$1/" <<<${INFO_TITLE})

	NDX=0
	while true;do
		((NDX++))
		if [[ ${SHORT_TITLE[-1]} =~ "${_TITLE_JUNK_REGEX}$" ]];then
			SHORT_TITLE=$(sed "s/${_TITLE_JUNK_REGEX}$//" <<<${SHORT_TITLE})
			[[ ${NDX} -ge 5 ]] && break # Safety break
		else
			break
		fi
	done

	[[ ${LONG_INFO} == 'true' ]] && LONG_TITLE=$(echo "${(C)SHORT_TITLE} ${YEAR} ${(U)SERIES} ${RES}" | tr -s '[:space:]')

	[[ -z ${LONG_TITLE} ]] && LONG_TITLE=${SHORT_TITLE} # Don't return an empty string

	case ${INFO_TYPE} in
		short) echo ${SHORT_TITLE:gs/\./ /};;
		long) echo ${LONG_TITLE:gs/\./ /};;
		series) echo ${SERIES:gs/\./ /};;
	esac
}

_clean_title_text () {
	local RAW_TITLE=""
	local CLEANED=""

	RAW_TITLE="${1}"
	CLEANED=""

	[[ ${_DEBUG} -ge ${_LOW_DBG} ]] && dbg "${functrace[1]} called ${0}:${LINENO}: RAW_TITLE:${RAW_TITLE}"

	CLEANED="$(fix_mojibake "${RAW_TITLE}")"
	CLEANED=$(perl -Mutf8 -CSD -pe '
		s/n_t(?=[\W_])/n\x27t/gi;
		s/(?<=[a-zA-Z])_(?=(?:[st]|re|m|ve|ll|d)(?:[\W_]|$))/\x27/gi;
		s/_/ /g;
		s/\-?\[.*//;
		s/\.{2,}$//g;
		s/^\s+|\s+$//g;
		s/\s{2,}/ /g;
	' <<< "${CLEANED}")

	[[ ${_DEBUG} -ge ${_LOW_DBG} ]] && dbg "${0}: _clean_title_text output:${CLEANED}"
	printf '%s\n' "${CLEANED}"
}

_normalize_apostrophes () {
	local INPUT_STR=""
	local NORMALIZED=""

	INPUT_STR="${1}"
	NORMALIZED=""

	NORMALIZED=$(perl -Mutf8 -CSD -pe '
		s/([\x27\x{2018}\x{2019}])(t|s|re|m|ve|ll|d|l)(?![[:alnum:]])/${1}\L${2}/gi;
	' <<< "${INPUT_STR}")

	[[ ${_DEBUG} -ge ${_LOW_DBG} ]] && dbg "${0}: _normalize_apostrophes output:${NORMALIZED}"
	printf '%s\n' "${NORMALIZED}"
}

_apply_case_and_acronyms () {
	local SRC_STR=""
	local WORK_STR=""
	local TOKEN=""
	local UPPER_TOK=""
	local BASE_TOK=""
	local SINGULAR_TOK=""
	local CHECK_TOK=""
	local WORD_ITEM=""
	local LOWER_ITEM=""
	local -a TOKENS=()
	local -a ALL_CAPS_LIST=()
	local -a ALPHA_WORDS=()
	local -A SEEN_ACRONYMS=()
	local -i CAPS_COUNT=0
	local -i ALPHA_COUNT=0
	local -i EXCES_CAPS=0
	local -F CAPS_RATIO=0.0

	SRC_STR="${1}"
	WORK_STR=""
	TOKEN=""
	UPPER_TOK=""
	BASE_TOK=""
	SINGULAR_TOK=""
	CHECK_TOK=""
	WORD_ITEM=""
	LOWER_ITEM=""
	TOKENS=()
	ALL_CAPS_LIST=()
	ALPHA_WORDS=()
	SEEN_ACRONYMS=()
	CAPS_COUNT=0
	ALPHA_COUNT=0
	EXCES_CAPS=0
	CAPS_RATIO=0.0

	ALL_CAPS_LIST=("${(f)$(grep -E -o -- '\b[[:upper:]]{2,}\b' <<< "${SRC_STR}" 2>/dev/null)}")
	ALPHA_WORDS=("${(f)$(grep -E -o -- '\b[[:alpha:]]{2,}\b' <<< "${SRC_STR}" 2>/dev/null)}")
	CAPS_COUNT=${#ALL_CAPS_LIST}
	ALPHA_COUNT=${#ALPHA_WORDS}

	if [[ ${ALPHA_COUNT} -gt 0 ]];then
		CAPS_RATIO=$(( (1.0 * CAPS_COUNT) / ALPHA_COUNT ))
	fi

	if [[ ${CAPS_COUNT} -gt ${_SCRUB_UCASE_LIMIT} && ${CAPS_RATIO} -ge ${_SCRUB_UCASE_RATIO} ]];then
		EXCES_CAPS=1
	fi

	[[ ${_DEBUG} -ge ${_LOW_DBG} ]] && dbg "${0}: CAPS_COUNT:${CAPS_COUNT} ALPHA_COUNT:${ALPHA_COUNT} CAPS_RATIO:${CAPS_RATIO} EXCES_CAPS:${EXCES_CAPS}"

	# Propercase all words first
	WORK_STR=$(perl -Mutf8 -CSD -pe '
		s/(^|[\s\x22\x28\x5b\x7b\x{201c}\x{201e}])([\x27\x{2018}\x{2019}]?)([[:alpha:]])([[:alnum:]]*)/
			my ($pre, $apos, $first, $rest) = ($1, $2, $3, $4);
			$pre . $apos . uc($first) . lc($rest);
		/ge;
	' <<< "${SRC_STR}")

	WORK_STR=$(_normalize_apostrophes "${WORK_STR}")

	if [[ ${EXCES_CAPS} -eq 1 ]];then
		for WORD_ITEM in ${ALL_CAPS_LIST};do
			LOWER_ITEM="${WORD_ITEM:l}"
			WORK_STR=$(SCRUB_SRC="${LOWER_ITEM}" perl -Mutf8 -CSD -pe '
				my $src = $ENV{SCRUB_SRC};
				s/(?<![[:alnum:]])(?i:\Q$src\E)(?![[:alnum:]])/ucfirst($src)/ge;
			' <<< "${WORK_STR}")
		done
		WORK_STR=$(_normalize_apostrophes "${WORK_STR}")
	fi

	# Restore any word present in _ACRONYMS regardless of uppercase count
	TOKENS=("${(f)$(perl -Mutf8 -CSD -ne '
		while (/([[:alnum:]]+(?:[\x27\x{2018}\x{2019}][[:alnum:]]+)*)/g) {
			print "$1\n";
		}
	' <<< "${WORK_STR}")}")

	for TOKEN in ${TOKENS};do
		BASE_TOK=$(perl -Mutf8 -CSD -pe 's/[\x27\x{2018}\x{2019}](?:t|s|re|m|ve|ll|d|l)$//i' <<< "${TOKEN}")
		UPPER_TOK="${BASE_TOK:u}"
		[[ -z ${UPPER_TOK} || -n ${SEEN_ACRONYMS[${UPPER_TOK}]} ]] && continue

		SINGULAR_TOK="${UPPER_TOK%S}"
		if [[ ${UPPER_TOK} == *S && -n ${SINGULAR_TOK} ]];then
			CHECK_TOK="${SINGULAR_TOK}"
		else
			CHECK_TOK="${UPPER_TOK}"
		fi

		if [[ ${_ACRONYMS[(i)${UPPER_TOK}]} -le ${#_ACRONYMS} || ${_ACRONYMS[(i)${CHECK_TOK}]} -le ${#_ACRONYMS} ]];then
			WORK_STR=$(SCRUB_SRC="${BASE_TOK}" SCRUB_DST="${UPPER_TOK}" perl -Mutf8 -CSD -pe '
				my $src = $ENV{SCRUB_SRC};
				my $dst = $ENV{SCRUB_DST};
				s/(?<![[:alnum:]])\Q$src\E(?![[:alnum:]])/$dst/gi;
			' <<< "${WORK_STR}")
			SEEN_ACRONYMS[${UPPER_TOK}]=1
		fi
	done

	WORK_STR=$(_normalize_apostrophes "${WORK_STR}")
	WORK_STR=$(perl -Mutf8 -CSD -pe 's/^\s+|\s+$//g; s/\s{2,}/ /g' <<< "${WORK_STR}")
	printf '%s\n' "${WORK_STR}"
}

title_scrubber () {
	local INPUT_TITLE=""
	local STEP_ONE=""
	local FINAL_TITLE=""

	INPUT_TITLE="${*}"
	STEP_ONE=""
	FINAL_TITLE=""

	[[ ${_DEBUG} -ge ${_LOW_DBG} ]] && dbg "${functrace[1]} called ${0}:${LINENO}: INPUT_TITLE:${INPUT_TITLE}"

	STEP_ONE=$(_clean_title_text "${INPUT_TITLE}")
	FINAL_TITLE=$(_apply_case_and_acronyms "${STEP_ONE}")

	[[ ${_DEBUG} -ge ${_LOW_DBG} ]] && dbg "${0}: FINAL_TITLE:${FINAL_TITLE}"
	printf '%s\n' "${FINAL_TITLE}"
}

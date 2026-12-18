# LIB Dependencies
# LIB Functions
str_center_pad () {
	local SPAN=${1};shift
	local TEXT_IN=${@}
	local -i GAP=0
	local -i L_GAP=0
	local S_LEN
	local TEXT_WIDTH=0

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	(( SPAN -= 2 )) # Minimum 1 space border surrounding text
	TEXT_WIDTH=$(str_clean_len ${TEXT_IN})

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: TEXT_IN:${TEXT_IN} TEXT_WIDTH:${TEXT_WIDTH}"

	GAP=$(( SPAN - TEXT_WIDTH ))
	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: SPAN:${SPAN} GAP:${GAP}"

	if [[ ${GAP} -gt 0 ]];then
		L_GAP=$(( GAP / 2 ))
	fi

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: RETURNING: ${L_GAP}"
	echo ${L_GAP}
}

str_clean_len () {
	local TEXT_IN=${@}
	local LEN

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	LEN=$(echo ${TEXT_IN} | sed -e 's/\x1b\[[0-9;]*m//g' -e 's/ *$//g' | tr -d '\011\012\015') # Ansi/space/newlines/etc
	echo ${#LEN}
}

str_clean_path () {
	local DIR=${1}

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	echo "${DIR}" | perl -pe 's#/+#/# G'
}

str_contains () {
	local -a ARGS=($(rev <<<${@}))
	local TARGET=$(echo ${ARGS[1]} | rev)
	local STR=$(echo ${ARGS[2,-1]} | rev)
	local RC=''

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	perl -ne "if ( /${TARGET}/ ) { exit(0) } else { exit(1) }" <<<${STR}
	RC=${?}

	[[ ${RC} -eq 0 ]] && echo 'true' || echo ''
	return  ${RC}
}

str_delim () {
	local DELIM=''
	local HAS_HEADER=false
	local LINE=''

	local OPTSTR=":hd"
	local OPTION=''

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	while getopts ${OPTSTR} OPTION;do
		case $OPTION in
		  h) HAS_HEADER=true;;
		  d) DELIM=${OPTARG};;
		  :) exit_leave "${0}: ${OPTARG} requires an argument";;
		 \?) exit_leave "${0}: Unknown option:${OPTARG}";;
		esac
	done
	shift $((OPTIND -1))

	DELIM=${DELIM:='|'}

	while read -r LINE;do
		[[ ${HAS_HEADER} == 'true' ]] && continue && HAS_HEADER=false
		
		LINE=$(tr -s '[:space:]' <<<${LINE} | tr " " "${DELIM}")
		echo ${LINE}
	done
}

str_expanded_length () {
	local STR=${@}
	local LEN

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	LEN=$(expand <<<${STR} | wc -m)
	echo $(( --LEN ))
}

str_from_hex () {
	local HEX=${@}

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	[[ -n ${HEX} ]] && printf $HEX
}

str_index () {
	local HAYSTACK=${1}
	local NEEDLE=${2}

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	perl -E 'say index($ARGV[0], $ARGV[1])' "${HAYSTACK}" "${NEEDLE}"
}

str_no_ansi() {
    local LEN_MODE=0
    local LINE_IN=""
    local LINE_OUT=""
    local ESC=""
    local RE_ANSI=""
    local MATCH=""

    ESC=$'\x1b'
    RE_ANSI='\x1b(?:\][^\x07\x1b]*(?:\x07|\x1b\\)|\[[0-9;?]*[ -/]*[@-~]|[@-Z\\-_])'

    setopt local_options rematch_pcre
    if has_option "l" "${@}";then
        LEN_MODE=1
        shift
    fi

    LINE_IN="${1}"
    LINE_OUT="${LINE_IN}"

    # Normalize literal \033 / \x1b text if present in input
    LINE_OUT="${LINE_OUT//\\033/${ESC}}"
    LINE_OUT="${LINE_OUT//\\x1b/${ESC}}"

    while [[ "${LINE_OUT}" =~ "${RE_ANSI}" && -n "${MATCH}" ]];do
        LINE_OUT="${LINE_OUT//${MATCH}/}"
    done

    if (( LEN_MODE ));then
        printf '%d\n' "${#LINE_OUT}"
    else
        printf '%s\n' "${LINE_OUT}"
    fi
}

str_pad_digit () {
	local NDX=${1}

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	[[ ${NDX} -lt 10 ]] && echo "  ${NDX}" && return
	[[ ${NDX} -lt 100 ]] && echo " ${NDX}" && return
	[[ ${NDX} -lt 1000 ]] && echo "${NDX}" && return
}

str_pad_string () {
	local WIDTH
	local STR

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	WIDTH=${1};shift
	STR=${@}
	STR="${STR}$(str_rep_char ' ' $(( WIDTH - ${#STR} )))"

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: Returning with:${WHITE_FG}[${STR}]${RESET}" >&2 

	echo ${STR}
}

str_pluralize () {
	local WORD=${1}
	local CNT=${2}
	local RETURN_BOTH=${3:=false} # Any 3rd arg triggers 
	local VALUE=''

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	if [[ ${CNT} -eq 1 ]];then
		[[ ${RETURN_BOTH} == 'false' ]] && echo "${WORD}" || echo "${CNT} ${WORD}"
		return
	fi

	case ${WORD:l} in
		is) VALUE="are";;
		app) VALUE="apps";;
		candidate) VALUE="candidates";;
		choice) VALUE="choices";;
		command) VALUE="commands";;
		commit) VALUE="commits";;
		config) VALUE="configs";;
		country) VALUE="countries";;
		cup) VALUE="cups";;
		day) VALUE="days";;
		degree) VALUE="degrees";;
		device) VALUE="devices";;
		dir) VALUE="dirs";;
		directory) VALUE="directories";;
		download) VALUE="downloads";;
		duplicate) VALUE="duplicates";;
		entry) VALUE="entries";;
		file) VALUE="files";;
		foot) VALUE="feet";;
		function) VALUE="functions";;
		gram) VALUE="grams";;
		inch) VALUE="inches";;
		inode) VALUE="inodes";;
		item) VALUE="items";;
		kilo) VALUE="kilos";;
		kilometer) VALUE="kilometers";;
		library) VALUE="libraries";;
		link) VALUE="links";;
		line) VALUE="lines";;
		level) VALUE="levels";;
		log) VALUE="logs";;
		match) VALUE="matches";;
		meter) VALUE="meters";;
		mile) VALUE="miles";;
		milliliter) VALUE="milliliters";;
		object) VALUE="objects";;
		option) VALUE="options";;
		ounce) VALUE="ounces";;
		package) VALUE="packages";;
		pound) VALUE="pounds";;
		process) VALUE="processes";;
		reminder) VALUE="reminders";;
		result) VALUE="results";;
		row) VALUE="rows";;
		title) VALUE="titles";;
		torrent) VALUE="torrents";;
		track) VALUE="tracks";;
		video) VALUE="videos";;
		was) VALUE="were";;
		*) VALUE=${WORD};;
	esac

	[[ ${WORD} == ${(C)WORD} ]] && VALUE=${(C)VALUE} || VALUE=${VALUE}

	if [[ ${WORD} == ${WORD:u} ]];then # Assume uppercase
		VALUE=${VALUE:u}
	else # Assume mixed or lowercase
		VALUE=${VALUE}
	fi

	[[ ${RETURN_BOTH} == 'false' ]] && echo "${VALUE}" || echo "${CNT} ${VALUE}"
}

str_proper () {
	local STR=${@}

	[[ ! -t 0 ]] && read -r STR # Input is piped
	
	STR=$(perl -pe 's/(\[.*?\])|([a-zA-Z]+(?:\'\''[a-zA-Z]+)?)/defined $1 ? $1 : ucfirst(lc($2))/ge' <<< "${STR}")

	print -r -- "${STR}"
}

str_rep_char () {
	local CHAR=${1}
	local LEN=${2}

  local CMD="print -r -- \${(pl:${LEN}::${CHAR}:)}"
	eval ${CMD}
}

str_to_ascii() {
	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

  # Process argument if provided, otherwise stream from STDIN
  if (( ${#} > 0 )); then
    iconv -f utf-8 -t ascii//TRANSLIT <<< "${1}"
  else
    iconv -f utf-8 -t ascii//TRANSLIT
  fi
}

str_strip_ansi () {
	local LINE_IN
	local LINE_OUT
	local OPTION
	local OPTSTR=":l"
	local REPLY
	local RETURN_LEN=false

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	OPTIND=0

	while getopts ${OPTSTR} OPTION;do
		case ${OPTION} in
			l) RETURN_LEN=true;;
			:) print -u2 " ${_SCRIPT}: option: -${OPTARG} requires an argument" >&2;read ;;
			\?) print -u2 " ${_SCRIPT}: ${0}: unknown option -${OPTARG}" >&2; read;;
		esac
	done
	shift $(( OPTIND - 1 ))

	IFS='' # Preserve white space
	while read -r LINE_IN;do
		# Strip ansi escape chars
		LINE_OUT+=$(perl -pe 's/\x1B\[+[\d;]*[mK]//g' <<<${LINE_IN})
	done

	[[ ${RETURN_LEN} == 'true' ]] && echo ${#LINE_OUT} || echo ${LINE_OUT}
}

str_to_hex () {
	local TXT=${@}

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	echo $TXT | od -An -tx1 | tr -d '[\n]' | sed 's/ /\\x/g' 
}

str_trim () {
	setopt local_options extended_glob
	local _TEXT=""
	local _TRIMMED=""

	_TEXT="${1}"
	if [[ -z "${_TEXT}" && ! -t 0 ]];then
		IFS= read -r _TEXT
	fi

	_TRIMMED="${_TEXT/#[[:space:]]##/}"
	_TRIMMED="${_TRIMMED/%[[:space:]]##/}"

	print -r -- "${_TRIMMED}"
}

str_unicode_line () {
	local LENGTH=${1}
	local HORIZ_BAR="\\u2500%.0s"

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	do_rmso
	printf "\\u2500%.0s" {1..$(( ${LENGTH} ))}
}

str_unpipe () {
	local FIELD
	local CUT_PARAM
	local PIPE_DATA

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	[[ ${#} -gt 1 ]] && FIELD=${1} && shift
	PIPE_DATA=${@}

	[[ -n ${FIELD} ]] && CUT_PARAM="-f${FIELD}" || CUT_PARAM="-f1-" 
	cut --output-delimiter=' ' -d'|' ${CUT_PARAM} <<<${PIPE_DATA}
}

str_word_clip () {
	local -a STR_IN=(${=1})
  local LIMIT=${2}
  local STR_OUT=''
	local STR_BUFFER=''
	local W

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}:STR_IN:${STR_IN}"

	((LIMIT-=2))
  for W in ${STR_IN};do
    STR_BUFFER+="${W} "
    [[ ${#STR_BUFFER} -lt ${LIMIT} ]] && STR_OUT=${STR_BUFFER} || break
		[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${0}: LIMIT:${LIMIT} LEN:${#STR_OUT} STR_OUT:${STR_OUT}"
  done

	echo "${=STR_OUT}"
}

str_nolf () {
	local STR

	[[ ${_DEBUG} -ge ${_HIGH_DBG} ]] && dbg "${_SCRIPT:t}->${0}: $(dbg_arglist ${@})"

	while read STR;do
		tr '\012' ' ' <<<${STR}
	done
}

str_rpad () {
	local STR=${1}
	local LEN=${2}

	echo ${(r:${LEN}:)STR}
}

str_lpad () {
	local STR=${1}
	local LEN=${2}

	echo ${(l:${LEN}:)STR}
}


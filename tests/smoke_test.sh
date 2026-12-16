#!/usr/bin/env bash
# ==============================================================================  # top banner line
# smoke_test.sh - non-interactive smoke test for bash_tutorial.sh                 # script name and purpose
# Usage : bash tests/smoke_test.sh        (exit status 0 = all checks passed)     # how to run the test
# Needs : bash 4+, GNU coreutils (timeout, mktemp), awk, grep                     # runtime requirements
# ==============================================================================  # bottom banner line

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"                 # folder that holds this test
TUT="$(cd -- "$SCRIPT_DIR/.." && pwd)/bash_tutorial.sh"                           # absolute path of the tutorial under test
ROOT="$(mktemp -d)"                                                               # private sandbox for every run of the tutorial
trap 'rm -rf -- "$ROOT"' EXIT                                                     # always remove the sandbox when the test ends
PASS_N=0                                                                          # number of passed checks
FAIL_N=0                                                                          # number of failed checks
RUNSEQ=0                                                                          # counter used to name output files
RUNDIR=""                                                                         # sandbox folder of the current test
OUTF=""                                                                           # output file of the latest tutorial run
RC=0                                                                              # exit status of the latest tutorial run

# ------------------------------------------------------------------------------  # section banner
# HELPERS                                                                         # section title
# ------------------------------------------------------------------------------  # section banner

pass() {                                                                          # records and prints a passing check; $1 = description
    PASS_N=$((PASS_N + 1))                                                        # count the pass
    printf 'PASS: %s\n' "$1"                                                      # show the pass line
}                                                                                 # end of pass

fail() {                                                                          # records and prints a failing check; $1 = description
    FAIL_N=$((FAIL_N + 1))                                                        # count the failure
    printf 'FAIL: %s\n' "$1"                                                      # show the failure line
}                                                                                 # end of fail

assert() {                                                                        # runs a command quietly; $1 = description, rest = command
    local desc="$1"                                                               # what is being checked
    shift                                                                         # the rest is the command to run
    if "$@" >/dev/null 2>&1; then                                                 # command succeeded
        pass "$desc"                                                              # report success
    else                                                                          # command failed
        fail "$desc"                                                              # report failure
    fi                                                                            # end of result test
}                                                                                 # end of assert

check_eq() {                                                                      # compares two values; $1 = description, $2 = expected, $3 = actual
    if [[ "$2" == "$3" ]]; then                                                   # values match
        pass "$1"                                                                 # report success
    else                                                                          # values differ
        fail "$1 (expected '$2', got '$3')"                                       # report both values
    fi                                                                            # end of comparison
}                                                                                 # end of check_eq

count_in() {                                                                      # prints how many lines of $2 contain the fixed text $1
    grep -cF -- "$1" "$2"                                                         # grep -c prints the number of matching lines
}                                                                                 # end of count_in

new_run() {                                                                       # makes a fresh empty sandbox folder for the next test
    RUNDIR="$(mktemp -d "$ROOT/run.XXXXXX")"                                      # unique folder inside the main sandbox
}                                                                                 # end of new_run

run_tut() {                                                                       # runs the tutorial in $RUNDIR; every argument is one input line
    RUNSEQ=$((RUNSEQ + 1))                                                        # next output file number
    OUTF="$ROOT/out.$RUNSEQ"                                                      # where this run's output goes
    printf '%s\n' "$@" > "$ROOT/in.$RUNSEQ"                                       # write the scripted input, one line per argument
    ( cd -- "$RUNDIR" && timeout 120 bash "$TUT" < "$ROOT/in.$RUNSEQ" > "$OUTF" 2>&1 )  # run inside the sandbox with a time limit
    RC=$?                                                                         # remember how the run ended
}                                                                                 # end of run_tut

has_flag() {                                                                      # succeeds if the command line $1 has an option/flag/mode token
    local tok                                                                     # one word of the command
    local -a toks                                                                 # all words of the command
    read -r -a toks <<< "$1"                                                      # split on whitespace without globbing
    for tok in "${toks[@]}"; do                                                   # inspect every word
        tok="${tok#[\'\"]}"                                                       # drop one leading quote
        if [[ "$tok" =~ ^-[A-Za-z0-9] ]]; then return 0; fi                       # option such as -l, -n, -1, -F,
        if [[ "$tok" =~ ^[ugoa]*[+=-][rwx]+$ ]]; then return 0; fi                # symbolic mode such as u+x
        if [[ "$tok" =~ ^[0-7]{3,4}$ ]]; then return 0; fi                        # numeric chmod or umask mode
    done                                                                          # end of word loop
    return 1                                                                      # no flag found
}                                                                                 # end of has_flag

# ------------------------------------------------------------------------------  # section banner
# CHECK 1: SYNTAX                                                                 # section title
# ------------------------------------------------------------------------------  # section banner

printf '== 1. Syntax check ==\n'                                                   # section heading
assert "bash -n bash_tutorial.sh" bash -n "$TUT"                                  # the script must parse

# ------------------------------------------------------------------------------  # section banner
# CHECK 2: SILENT SET-UP                                                          # section title
# ------------------------------------------------------------------------------  # section banner

printf '== 2. Silent set-up ==\n'                                                  # section heading
new_run                                                                           # fresh sandbox
run_tut "practice" "" "q"                                                         # folder name, Enter at the help screen, then quit
check_eq "setup run exits 0" "0" "$RC"                                            # clean exit
seg="$(awk '/Enter a name for your practice folder/ {f=1; sub(/.*: /, "")} f && /How this tutorial works/ {exit} f {print}' "$OUTF")"  # text between prompt and the help screen
seg="$(printf '%s\n' "$seg" | grep -vE '^=+$|^[[:space:]]*$' || true)"            # drop banner rules and blank lines
check_eq "no stray output between the folder prompt and the help screen" "" "$seg"  # nothing else may be printed
assert "help screen shown after the folder prompt" grep -qF "How this tutorial works" "$OUTF"  # help banner present
assert "help screen asks for Enter" grep -qF "Press Enter to continue... " "$OUTF"  # pause prompt present
assert "main menu reached after set-up" grep -qF "Main menu: choose a topic" "$OUTF"  # menu banner present
P="$RUNDIR/practice"                                                              # the practice folder
assert "practice folder exists" test -d "$P"                                      # folder created
assert "file1.txt exists and is empty" test -f "$P/file1.txt" -a ! -s "$P/file1.txt"  # empty file
check_eq "file2.txt has 10 lines" "10" "$(wc -l < "$P/file2.txt")"                # ten animals
check_eq "file3.txt has 10 lines" "10" "$(wc -l < "$P/file3.txt")"                # ten plants
check_eq "file2.txt has no blank lines" "0" "$(grep -c '^$' "$P/file2.txt")"      # all lines non-empty
check_eq "file3.txt has no blank lines" "0" "$(grep -c '^$' "$P/file3.txt")"      # all lines non-empty
assert "dir1 is an empty directory" test -d "$P/dir1" -a -z "$(ls -A "$P/dir1")"  # empty folder
check_eq "dir2/file3.txt has 10 lines" "10" "$(wc -l < "$P/dir2/file3.txt")"      # copy of the plants

# ------------------------------------------------------------------------------  # section banner
# CHECK 3: IDEMPOTENCY                                                            # section title
# ------------------------------------------------------------------------------  # section banner

printf '== 3. Idempotency ==\n'                                                    # section heading
echo extra >> "$P/file2.txt"                                                      # learner edit that must survive
echo more >> "$P/file1.txt"                                                       # learner edit to the formerly empty file
run_tut "practice" "" "q"                                                         # run again with the same folder name
check_eq "second run exits 0" "0" "$RC"                                           # clean exit
assert "second run reaches the main menu" grep -qF "Main menu: choose a topic" "$OUTF"  # menu shown
check_eq "file2.txt keeps the learner's extra line" "extra" "$(tail -n 1 "$P/file2.txt")"  # not clobbered
check_eq "file2.txt still has 11 lines" "11" "$(wc -l < "$P/file2.txt")"          # nothing rewritten
check_eq "file1.txt keeps the learner's edit" "more" "$(cat "$P/file1.txt")"      # not clobbered
check_eq "file3.txt still has 10 lines" "10" "$(wc -l < "$P/file3.txt")"          # untouched

# ------------------------------------------------------------------------------  # section banner
# CHECK 4: INVALID INPUT                                                          # section title
# ------------------------------------------------------------------------------  # section banner

printf '== 4. Invalid input handling ==\n'                                         # section heading
new_run                                                                           # fresh sandbox
run_tut "" "practice" "" "q"                                                         # empty folder name first
assert "empty folder name gives Oops" grep -qF "Oops: The folder name cannot be empty" "$OUTF"  # error shown
check_eq "empty folder name: prompt shown again" "2" "$(count_in 'Enter a name for your practice folder' "$OUTF")"  # re-prompt
check_eq "empty folder name: exit 0 after q" "0" "$RC"                            # clean exit
assert "empty folder name: main menu reached" grep -qF "Main menu: choose a topic" "$OUTF"  # menu shown

new_run                                                                           # fresh sandbox
run_tut "a/b" "practice" "" "q"                                                      # folder name with a slash
assert "slash in folder name gives Oops" grep -qF "Oops: Please use only letters" "$OUTF"  # error shown
check_eq "slash name: prompt shown again" "2" "$(count_in 'Enter a name for your practice folder' "$OUTF")"  # re-prompt
assert "slash name: nothing was created for a/b" test ! -e "$RUNDIR/a"            # no stray folder
check_eq "slash name: exit 0 after q" "0" "$RC"                                   # clean exit

new_run                                                                           # fresh sandbox
run_tut "practice" "" "" "9" "abc" "q"                                               # three invalid main-menu choices
check_eq "main menu: 3 Oops for '', 9, abc" "3" "$(count_in 'Oops:' "$OUTF")"     # one error each
check_eq "main menu shown again after each error (4 banners)" "4" "$(count_in 'Main menu: choose a topic' "$OUTF")"  # re-prompts
check_eq "main menu invalid input: exit 0 after q" "0" "$RC"                      # clean exit
assert "goodbye message shown" grep -qF "Goodbye and happy scripting." "$OUTF"    # farewell

new_run                                                                           # fresh sandbox
run_tut "practice" "" "1" "0" "99" "x" "" "b" "q"                                    # invalid command-menu choices, then back, then quit
check_eq "command menu: 4 Oops for 0, 99, x, empty" "4" "$(count_in 'Oops:' "$OUTF")"  # one error each
check_eq "command menu shown again after each error (5 banners)" "5" "$(count_in 'Topic: The Linux file system' "$OUTF")"  # re-prompts
check_eq "command menu invalid input: exit 0 after q" "0" "$RC"                   # clean exit

new_run                                                                           # fresh sandbox
run_tut "practice" "" "1" "1" "" "wrongcmd" "quit"                                   # empty and wrong command inside the pwd lesson
assert "lesson: empty input gives Oops" grep -qF "Oops: You did not type anything" "$OUTF"  # error shown
assert "lesson: wrong command gives Oops" grep -qF "Oops: That is not quite the command" "$OUTF"  # error shown
check_eq "lesson: practice prompt shown again after each error (3 prompts)" "3" "$(count_in 'practice$ ' "$OUTF")"  # re-prompts
check_eq "lesson invalid input: exit 0" "0" "$RC"                                 # clean exit

new_run                                                                           # fresh sandbox
run_tut "practice"                                                                # input ends right after the folder name
check_eq "end of input: exit 0" "0" "$RC"                                         # clean exit
assert "end of input: explanatory message shown" grep -qF "No more input was received" "$OUTF"  # message shown

# ------------------------------------------------------------------------------  # section banner
# CHECK 5: NAVIGATION                                                             # section title
# ------------------------------------------------------------------------------  # section banner

printf '== 5. Navigation ==\n'                                                    # section heading
new_run                                                                           # fresh sandbox
run_tut "practice" "" "1" "b" "q"                                                    # topic, back from command menu, quit
check_eq "b from command menu returns to the main menu (2 banners)" "2" "$(count_in 'Main menu: choose a topic' "$OUTF")"  # back works
check_eq "b navigation: exit 0" "0" "$RC"                                         # clean exit

new_run                                                                           # fresh sandbox
run_tut "practice" "" "1" "1" "back" "b" "q"                                         # lesson, back to command menu, back to main, quit
check_eq "back in a lesson returns to the command menu (2 menu banners)" "2" "$(count_in 'Topic: The Linux file system' "$OUTF")"  # back works
assert "back in a lesson does not print the lesson-complete message" test "$(count_in 'Lesson complete' "$OUTF")" = 0  # lesson left early
check_eq "back navigation: exit 0" "0" "$RC"                                      # clean exit

new_run                                                                           # fresh sandbox
run_tut "practice" "" "1" "1" "quit"                                                 # quit from inside a lesson
check_eq "quit in a lesson: exit 0" "0" "$RC"                                     # clean exit
assert "quit in a lesson: goodbye message" grep -qF "Goodbye and happy scripting." "$OUTF"  # farewell

# ------------------------------------------------------------------------------  # section banner
# PARSE THE TUTORIAL SOURCE (menus and examples)                                  # section title
# ------------------------------------------------------------------------------  # section banner

declare -a TOPIC_TITLES=()                                                        # topic titles in menu order
declare -a ITEM_TOPIC=() ITEM_PREFIX=() ITEM_CMD=()                               # one entry per menu command, in order
declare -a EX_FUNC=() EX_CMD=()                                                   # one entry per example, in source order
declare -A EX_COUNT=() EX_FLAG=()                                                 # per lesson function: example count and flag found (1/0)
declare -a QZ_FUNC=() QZ_ANS=()                                                   # one entry per quiz question: owning lesson and correct letter
declare -A QZ_COUNT=() KP_COUNT=()                                                # per lesson function: quiz question count and lesson_keypoints calls
declare -a qargs=()                                                               # arguments of one quiz_question call (filled by eval below)
parsed="$(awk -F'\t' '  # awk program parses the tutorial source
    /^[a-z_]+\(\) \{/ { split($0, a, "("); fn = a[1] }   # remember the current function name
    /^[ \t]*local -a items=\(/ { inlist = 1; n = 0; next }   # start of a menu item list
    inlist && /^[ \t]*\)/ { inlist = 0; next }   # end of the item list
    inlist && /^[ \t]*"/ { match($0, /"[^"]*"/); s = substr($0, RSTART + 1, RLENGTH - 2); sub(/\|.*/, "", s); items[++n] = s; next }   # buffer one command name
    /^[ \t]+command_menu "/ { split($0, q, "\""); for (i = 1; i <= n; i++) print "ITEM\t" q[2] "\t" q[4] "\t" items[i]; next }   # menu call: emit buffered items
    /^[ \t]*run_example [0-9]+ "/ { print "EX\t" fn "\t" $0 }   # emit an example line
    /^[ \t]*quiz_question [0-9]+ "/ { print "QZ\t" fn "\t" $0 }   # emit a quiz question line
    /^[ \t]*lesson_keypoints "/ { print "KP\t" fn "\t" $0 }   # emit a key-points line
' "$TUT")"                                                                        # awk emits ITEM and EX records from the source
while IFS=$'\t' read -r kind f1 f2 f3; do                                         # read each record
    if [[ "$kind" == "ITEM" ]]; then                                              # a menu entry: title, prefix, command
        if [[ "${TOPIC_TITLES[*]}" != *"$f1"* ]]; then TOPIC_TITLES+=("$f1"); fi  # remember each topic title once
        ITEM_TOPIC+=("${#TOPIC_TITLES[@]}")                                       # topic number (1-based) of this command
        ITEM_PREFIX+=("$f2")                                                      # lesson function prefix of the topic
        ITEM_CMD+=("$f3")                                                         # command name
    elif [[ "$kind" == "EX" ]]; then                                              # an example line: function, full source line
        line="${f2#"${f2%%[![:space:]]*}"}"                                       # strip leading indentation
        line="${line%%\" || return*}"                                             # cut off everything from the closing quote of the command
        raw="${line##*\" \"}"                                                     # keep only the last quoted string: the command
        cmd=""                                                                    # declare cmd so shellcheck sees it assigned
        eval "cmd=\"$raw\""                                                       # let bash resolve \\n, \$ and \" escapes (input is our own script)
        EX_FUNC+=("$f1")                                                          # which lesson function owns this example
        EX_CMD+=("$cmd")                                                          # the exact command the learner must type
        EX_COUNT[$f1]=$(( ${EX_COUNT[$f1]:-0} + 1 ))                              # one more example for this lesson
        if has_flag "$cmd"; then EX_FLAG[$f1]=1; fi                               # remember when a flag was seen
    elif [[ "$kind" == "QZ" ]]; then                                              # a quiz line: function, full source line
        line="${f2#"${f2%%[![:space:]]*}"}"                                       # strip leading indentation
        line="${line%% || return*}"                                               # cut off the trailing "|| return 0" and comment
        eval "qargs=(${line#quiz_question })"                                     # let bash split the quoted arguments (our own script)
        QZ_FUNC+=("$f1")                                                          # which lesson owns this question
        QZ_ANS+=("${qargs[5]}")                                                   # the 6th argument is the correct letter
        QZ_COUNT[$f1]=$(( ${QZ_COUNT[$f1]:-0} + 1 ))                              # one more question for this lesson
    elif [[ "$kind" == "KP" ]]; then                                              # a lesson_keypoints call
        KP_COUNT[$f1]=$(( ${KP_COUNT[$f1]:-0} + 1 ))                              # one more key-points call for this lesson
    fi                                                                            # end of record type test
done <<< "$parsed"                                                                # feed the awk output to the loop
TOTAL_EX="${#EX_CMD[@]}"                                                          # total number of examples in the tutorial
TOTAL_QZ="${#QZ_ANS[@]}"                                                          # total number of quiz questions in the tutorial
printf '(parsed %d topics, %d commands, %d examples, %d quiz questions)\n' "${#TOPIC_TITLES[@]}" "${#ITEM_CMD[@]}" "$TOTAL_EX" "$TOTAL_QZ"  # parse summary

# ------------------------------------------------------------------------------  # section banner
# CHECK 6: FULL WALKTHROUGH                                                       # section title
# ------------------------------------------------------------------------------  # section banner

printf '== 6. Full walkthrough ==\n'                                               # section heading
declare -a INPUT=("practice" "")                                                  # first answers: the folder name, then Enter at the help screen
declare -a WANT_CMDS=()                                                           # command names whose banner we expect, in order
prev_topic=0                                                                      # topic currently open in the menus
for i in "${!ITEM_CMD[@]}"; do                                                    # walk through every command of every topic
    t="${ITEM_TOPIC[$i]}"                                                         # topic number of this command
    if [[ "$t" != "$prev_topic" ]]; then                                          # entering a new topic
        if [[ "$prev_topic" != 0 ]]; then INPUT+=("b"); fi                        # leave the previous topic's command menu first
        INPUT+=("$t")                                                             # pick the topic in the main menu
        prev_topic="$t"                                                           # remember the open topic
        idx=0                                                                     # command position inside this topic
    fi                                                                            # end of topic change
    idx=$((idx + 1))                                                              # menu number of this command
    INPUT+=("$idx")                                                               # pick the command in the command menu
    WANT_CMDS+=("${ITEM_CMD[$i]}")                                                # expect its lesson banner
    func="lesson_${ITEM_PREFIX[$i]}_${ITEM_CMD[$i]}"                              # name of its lesson function
    for j in "${!EX_FUNC[@]}"; do                                                 # find the examples of this lesson, in order
        if [[ "${EX_FUNC[$j]}" == "$func" ]]; then INPUT+=("${EX_CMD[$j]}"); fi   # type the example command exactly
    done                                                                          # end of example loop
    for j in "${!QZ_FUNC[@]}"; do                                                 # find the quiz questions of this lesson, in order
        if [[ "${QZ_FUNC[$j]}" == "$func" ]]; then INPUT+=("${QZ_ANS[$j]}"); fi   # answer with the correct letter
    done                                                                          # end of quiz loop
    INPUT+=("")                                                                   # press Enter at the lesson_outro pause
done                                                                              # end of command loop
INPUT+=("b" "q")                                                                  # back to the main menu, then quit
new_run                                                                           # fresh sandbox
run_tut "${INPUT[@]}"                                                             # run the whole tour
check_eq "walkthrough exits 0" "0" "$RC"                                          # clean exit
got_cmds="$(sed -n 's/^ *Command: //p' "$OUTF" | tr '\n' ' ')"                    # lesson banners seen, in order
check_eq "every lesson banner 'Command: <cmd>' appears, in order" "${WANT_CMDS[*]} " "$got_cmds"  # compare with the menu order
ok_n="$(count_in 'Command ran successfully' "$OUTF")"                             # number of successful examples
check_eq "successful example runs equal the number of examples ($TOTAL_EX)" "$TOTAL_EX" "$ok_n"  # all examples worked
if [[ "$ok_n" != "$TOTAL_EX" ]]; then                                             # something failed: show where
    printf 'Failing examples (command typed, then the tutorial verdict):\n'       # explain the listing
    awk '/Type this command exactly:/ {last = $0} /finished with exit status|took too long|not allowed inside/ {print "  " last; print "    -> " $0}' "$OUTF"  # pair each failure with its command
    grep -n -B6 -E 'finished with exit status|took too long' "$OUTF" | head -n 60 # nearby output for diagnosis
fi                                                                                # end of failure report
check_eq "no Oops lines in the walkthrough" "0" "$(count_in 'Oops:' "$OUTF")"    # no errors at all
check_eq "every lesson finished (Lesson complete count)" "${#ITEM_CMD[@]}" "$(count_in 'Lesson complete' "$OUTF")"  # no early exits
check_eq "every quiz answer was Correct! ($TOTAL_QZ questions)" "$TOTAL_QZ" "$(count_in 'Correct!' "$OUTF")"  # all parsed answers right
check_eq "no 'Not quite' feedback in the walkthrough" "0" "$(count_in 'Not quite' "$OUTF")"  # no wrong answers
check_eq "every lesson shows 'Key points to remember' (${#ITEM_CMD[@]})" "${#ITEM_CMD[@]}" "$(count_in 'Key points to remember' "$OUTF")"  # key points shown
check_eq "every lesson shows 'Quick check' (${#ITEM_CMD[@]})" "${#ITEM_CMD[@]}" "$(count_in 'Quick check' "$OUTF")"  # quiz intro shown
want_prog="Progress: ${#ITEM_CMD[@]} of ${#ITEM_CMD[@]} lessons finished | Quiz score: $TOTAL_QZ out of $TOTAL_QZ"  # expected final summary
assert "final Progress line: $want_prog" grep -qF "$want_prog" "$OUTF"           # all lessons and all questions counted
assert "walkthrough ends with the goodbye message" grep -qF "Goodbye and happy scripting." "$OUTF"  # farewell

# ------------------------------------------------------------------------------  # section banner
# CHECK 7: REQUIREMENT AUDIT (COUNTS)                                             # section title
# ------------------------------------------------------------------------------  # section banner

printf '== 7. Requirement audit ==\n'                                              # section heading
printf '%-8s %-10s %-10s %-8s %s\n' "topic" "command" "#examples" "#quiz" "has_flag"  # table header
declare -A TOPIC_SIZE=()                                                          # number of commands per topic
for i in "${!ITEM_CMD[@]}"; do                                                    # one table row per command
    func="lesson_${ITEM_PREFIX[$i]}_${ITEM_CMD[$i]}"                              # lesson function of this command
    n="${EX_COUNT[$func]:-0}"                                                     # its example count
    flag="no"                                                                     # assume no flag until proven
    if [[ "${EX_FLAG[$func]:-0}" == 1 ]]; then flag="yes"; fi                     # a flag was found
    TOPIC_SIZE[${ITEM_TOPIC[$i]}]=$(( ${TOPIC_SIZE[${ITEM_TOPIC[$i]}]:-0} + 1 ))  # count commands per topic
    q="${QZ_COUNT[$func]:-0}"                                                     # its quiz question count
    k="${KP_COUNT[$func]:-0}"                                                     # its lesson_keypoints call count
    printf '%-8s %-10s %-10s %-8s %s\n' "${ITEM_PREFIX[$i]}" "${ITEM_CMD[$i]}" "$n" "$q" "$flag"  # table row
    if [[ "$n" -ge 3 ]]; then pass "$func has >= 3 examples ($n)"; else fail "$func has >= 3 examples ($n)"; fi  # example-count rule
    if [[ "$q" -eq 2 ]]; then pass "$func has exactly 2 quiz questions ($q)"; else fail "$func has exactly 2 quiz questions ($q)"; fi  # quiz rule
    if [[ "$k" -ge 1 ]]; then pass "$func calls lesson_keypoints ($k)"; else fail "$func calls lesson_keypoints ($k)"; fi  # key-points rule
    if [[ "$flag" == "yes" ]]; then pass "$func has an example with an option/flag"; else fail "$func has an example with an option/flag"; fi  # flag rule
done                                                                              # end of table loop
for t in "${!TOPIC_TITLES[@]}"; do                                                # every topic
    size="${TOPIC_SIZE[$((t + 1))]:-0}"                                           # its command count
    if [[ "$size" -ge 3 ]]; then pass "topic '${TOPIC_TITLES[$t]}' has >= 3 commands ($size)"; else fail "topic '${TOPIC_TITLES[$t]}' has >= 3 commands ($size)"; fi  # command-count rule
done                                                                              # end of topic loop
check_eq "every lesson function in the source is reachable from a menu" "${#EX_COUNT[@]}" "${#ITEM_CMD[@]}"  # no orphan lessons

# ------------------------------------------------------------------------------  # section banner
# CHECK 8: QUIZ BEHAVIOUR, [done] MARKER, HELP                                    # section title
# ------------------------------------------------------------------------------  # section banner

printf '== 8. Quiz behaviour, [done] marker and help ==\n'                        # section heading
QF="lesson_${ITEM_PREFIX[0]}_${ITEM_CMD[0]}"                                      # first lesson of the first topic (the one menu entry 1 opens)
declare -a SKIPS=()                                                               # one 'skip' per example of that lesson
for ((j = 0; j < ${EX_COUNT[$QF]:-0}; j++)); do SKIPS+=("skip"); done             # skip all examples quickly
RIGHT=""                                                                          # correct letter of the lesson's first question
for j in "${!QZ_FUNC[@]}"; do                                                     # find the first question of that lesson
    if [[ "${QZ_FUNC[$j]}" == "$QF" ]]; then RIGHT="${QZ_ANS[$j]}"; break; fi     # remember its answer
done                                                                              # end of search
WRONG="a"                                                                         # pick a letter that is surely wrong
if [[ "$RIGHT" == "a" ]]; then WRONG="b"; fi                                      # avoid the correct letter

new_run                                                                           # fresh sandbox
run_tut "practice" "" "1" "1" "${SKIPS[@]}" "x" "" "$WRONG" "skip" "" "b" "q"     # bad input, wrong answer, skip, Enter, back, quit
check_eq "quiz: empty and 'x' answers give Oops (2)" "2" "$(count_in 'Oops:' "$OUTF")"  # two errors only
check_eq "quiz: question 1 re-prompted after errors (3 answer prompts + 1 for question 2)" "4" "$(count_in 'Your answer (a, b or c): ' "$OUTF")"  # re-prompts
assert "quiz: wrong answer says 'Not quite'" grep -qF "Not quite. You chose ($WRONG)." "$OUTF"  # feedback
assert "quiz: answer is revealed" grep -qF "Answer: (" "$OUTF"                    # reveal line
assert "quiz: reason is shown" grep -qF "Why: " "$OUTF"                           # reason line
assert "quiz: skip reveals the answer" grep -qF "Skipped. The answer was (" "$OUTF"  # skip feedback
check_eq "quiz: lesson completes after answering and skipping" "1" "$(count_in 'Lesson complete' "$OUTF")"  # lesson finished
assert "quiz: only the wrong answer was scored (0 right out of 1)" grep -qF "Quiz score: 0 out of 1" "$OUTF"  # skip not counted
check_eq "quiz run: exit 0" "0" "$RC"                                             # clean exit

new_run                                                                           # fresh sandbox
run_tut "practice" "" "1" "1" "${SKIPS[@]}" "b" "back" "b" "q"                    # 'b' answers question 1, 'back' leaves during question 2
assert "quiz: 'b' is an answer, so question 2 follows" grep -qF "Question 2:" "$OUTF"  # b did not leave the lesson
assert "quiz: 'b' is scored as an answer (out of 1)" grep -qE "Quiz score: [01] out of 1$" "$OUTF"  # final progress counts it
check_eq "quiz: back returns to the command menu (2 menu banners)" "2" "$(count_in 'Topic: The Linux file system' "$OUTF")"  # menu shown again
check_eq "quiz: back does not print Lesson complete" "0" "$(count_in 'Lesson complete' "$OUTF")"  # lesson left early
check_eq "quiz: back leaves no [done] marker" "0" "$(grep -cE '^ +[0-9]+\) .*\[done\]' "$OUTF")"  # lesson not finished
check_eq "quiz back run: exit 0" "0" "$RC"                                        # clean exit

new_run                                                                           # fresh sandbox
run_tut "practice" "" "1" "1" "${SKIPS[@]}" "skip" "skip" "" "b" "q"              # finish the first lesson, then return to the menu
check_eq "[done]: marker appears once, in the menu after the lesson" "1" "$(grep -cE '^ +1\) .*\[done\]' "$OUTF")"  # entry 1 ticked
check_eq "[done]: no other entry is ticked" "1" "$(grep -cE '^ +[0-9]+\) .*\[done\]' "$OUTF")"  # only one tick
assert "[done]: progress shows 1 lesson finished" grep -qF "Progress: 1 of ${#ITEM_CMD[@]} lessons finished | Quiz score: 0 out of 0" "$OUTF"  # progress line
assert "[done]: progress starts at 0 lessons" grep -qF "Progress: 0 of ${#ITEM_CMD[@]} lessons finished" "$OUTF"  # first main menu

new_run                                                                           # fresh sandbox
run_tut "practice" "" "h" "" "q"                                                  # ask for help from the main menu
check_eq "help: banner shown twice (start-up and 'h')" "2" "$(grep -c '^  How this tutorial works' "$OUTF")"  # both help screens
check_eq "help: main menu shown after each help screen (2 banners)" "2" "$(count_in 'Main menu: choose a topic' "$OUTF")"  # menu returns
check_eq "help: no Oops" "0" "$(count_in 'Oops:' "$OUTF")"                        # h is a valid choice
check_eq "help run: exit 0" "0" "$RC"                                             # clean exit

# ------------------------------------------------------------------------------  # section banner
# SUMMARY                                                                         # section title
# ------------------------------------------------------------------------------  # section banner

printf '\n== 9. Bash basics screen ==\n'                                          # section heading
new_run                                                                           # fresh sandbox
run_tut "practice" "" "0" "" "q"                                                  # open the basics screen from the main menu, then quit
assert "basics: screen is shown" grep -qF "Bash basics: read this first" "$OUTF"  # heading appears
assert "basics: explains the && symbol" grep -qF "run the next command only if" "$OUTF"  # symbol table appears
check_eq "basics: main menu shown again afterwards" "2" "$(grep -c 'Main menu: choose a topic' "$OUTF")"  # returned to the menu
check_eq "basics: no Oops" "0" "$(count_in "Oops:" "$OUTF")"                      # no errors
check_eq "basics run: exit 0" "0" "$RC"                                           # clean exit

printf '\n== Summary: %d passed, %d failed ==\n' "$PASS_N" "$FAIL_N"               # final totals
if [[ "$FAIL_N" -ne 0 ]]; then                                                    # at least one check failed
    exit 1                                                                        # signal failure to the caller
fi                                                                                # end of failure test
exit 0                                                                            # everything passed

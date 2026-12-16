#!/usr/bin/env bash
# ==============================================================================  # top banner line
# bash_tutorial.sh - an interactive, offline tutorial for bash beginners          # script name and purpose
# Course   : MSB7103 Bio-Unix and Shell Scripting (lecturer: Hakiimu Kawalya)     # course this was written for
# Project  : Bio-Unix and Shell Scripting Group Project                           # project title
# Group    : Group 10                                                             # our group number
# ------------------------------------------------------------------------------  # separator before member list
# Group 10 members:                                                               # member details section
#   1. Name: Echou Joel  Student No: 2600723457  Reg No: 2026/HD07/23457U  Email: echoujoel562@gmail.com  # member 1 details
#   2. Name: Torach Calvin Richie  Student No: 2600723501  Reg No: 2026/HD07/23501U  Email: tora4cr@gmail.com  # member 2 details
#   3. Name: Barasa Polly  Student No: 2600723454  Reg No: 2026/HD07/23454U  Email: barasapolly@gmail.com  # member 3 details
# ------------------------------------------------------------------------------  # separator before usage
# Usage    : bash bash_tutorial.sh   (or ./bash_tutorial.sh after chmod +x)       # how to start the tutorial
# Needs    : bash 4+ and standard coreutils; no internet and no installs         # runtime requirements
# ==============================================================================  # bottom banner line

# ------------------------------------------------------------------------------  # section banner
# SECTION 1: GLOBAL SETTINGS                                                      # section title
# ------------------------------------------------------------------------------  # section banner

WORKDIR=""                                                                        # absolute path of the learner's practice folder (set during setup)
COMMAND_TIMEOUT=15                                                                # seconds a practice command may run before it is stopped
declare -A LESSON_DONE=()                                                         # remembers which lessons the learner has finished (key = lesson function name)
QUIZ_RIGHT=0                                                                      # number of quiz questions answered correctly so far
QUIZ_TOTAL=0                                                                      # number of quiz questions answered so far

if [[ -t 1 ]]; then                                                               # only use colours when printing to a real terminal
    C_RESET=$'\e[0m'                                                              # code that switches colours off again
    C_BOLD=$'\e[1m'                                                               # code for bold text
    C_RED=$'\e[31m'                                                               # code for red text (errors)
    C_GREEN=$'\e[32m'                                                             # code for green text (success)
    C_YELLOW=$'\e[33m'                                                            # code for yellow text (hints)
    C_CYAN=$'\e[36m'                                                              # code for cyan text (headings)
else                                                                              # output is a pipe or file, e.g. in the smoke test
    C_RESET=""; C_BOLD=""; C_RED=""; C_GREEN=""; C_YELLOW=""; C_CYAN=""           # use plain text with no colour codes
fi                                                                                # end of colour set-up

# ------------------------------------------------------------------------------  # section banner
# SECTION 2: STATIC DATA (example file contents)                                  # section title
# ------------------------------------------------------------------------------  # section banner

# Static data: contents of the example files              # (full-line comments are fine)
ANIMALS=(              # ten animal names written into file2.txt
    "lion"             # a big cat
    "monkey"           # a tree-climbing primate
    "zebra"            # a striped horse relative
    "giraffe"          # the tallest land animal
    "hippo"            # a large river mammal
    "elephant"         # the largest land mammal
    "rabbit"           # a small long-eared animal
    "camel"            # a desert animal with a hump
    "otter"            # a playful water mammal
    "parrot"           # a colourful talking bird
)                      # end of ANIMALS
PLANTS=(               # ten plant names written into file3.txt
    "maize"            # corn, a major East African staple
    "cassava"          # a starchy root crop
    "sorghum"          # a drought-tolerant grain
    "millet"           # a small-seeded cereal grain
    "banana"           # a key East African highland crop
    "coffee"           # a major East African cash crop
    "tea"              # a leafy cash crop grown in highlands
    "sugarcane"        # a tall grass used for sugar
    "yam"              # a tropical tuber crop
    "mango"            # a sweet tropical fruit tree
)                      # end of PLANTS

# ------------------------------------------------------------------------------  # section banner
# SECTION 3: OUTPUT AND INPUT HELPERS                                             # section title
# ------------------------------------------------------------------------------  # section banner

banner() {                                                                        # prints a framed heading; $1 = heading text
    local text="$1"                                                               # keep the heading in a local variable
    printf '\n%s%s%s\n' "$C_CYAN" "==============================================================" "$C_RESET"  # top rule
    printf '%s  %s%s\n' "$C_BOLD" "$text" "$C_RESET"                              # heading text in bold
    printf '%s%s%s\n' "$C_CYAN" "==============================================================" "$C_RESET"    # bottom rule
}                                                                                 # end of banner

info() {                                                                          # prints a normal message wrapped to the screen width
    printf '%s\n' "$*" | fold -s -w 78                                            # fold breaks long lines at spaces
}                                                                                 # end of info

success_msg() {                                                                   # prints a green "well done" style message
    printf '%s%s%s\n' "$C_GREEN" "$*" "$C_RESET"                                  # message in green
}                                                                                 # end of success_msg

hint_msg() {                                                                      # prints a yellow hint message
    printf '%s%s%s\n' "$C_YELLOW" "$*" "$C_RESET"                                 # message in yellow
}                                                                                 # end of hint_msg

error_msg() {                                                                     # prints a friendly red error message
    printf '%sOops: %s%s\n' "$C_RED" "$*" "$C_RESET"                              # every error starts with "Oops:"
}                                                                                 # end of error_msg

quit_tutorial() {                                                                 # says goodbye and ends the script cleanly
    printf '\n'                                                                   # blank line for spacing
    show_progress                                                                 # print lessons finished and quiz score before leaving
    success_msg "Thanks for practising! Your files are still in: ${WORKDIR:-$PWD}"  # remind learner where their files are
    success_msg "Goodbye and happy scripting."                                    # farewell line
    exit 0                                                                        # leave with a success status
}                                                                                 # end of quit_tutorial

read_input() {                                                                    # shows a prompt and reads one line; $1 = prompt, $2 = variable name to fill
    local prompt="$1"                                                             # the text to show before the cursor
    local target="$2"                                                             # name of the caller's variable that receives the answer
    local line=""                                                                 # holds the raw line typed by the learner
    printf '%s' "$prompt"                                                         # print the prompt ourselves so it also shows when input is piped
    if ! IFS= read -r line; then                                                  # read fails when input has ended (Ctrl+D or end of a pipe)
        printf '\n'                                                               # finish the prompt line neatly
        info "No more input was received, so the tutorial will close."           # explain why we are stopping
        quit_tutorial                                                             # end cleanly instead of looping forever
    fi                                                                            # end of end-of-input check
    printf -v "$target" '%s' "$line"                                              # copy the answer into the caller's variable
}                                                                                 # end of read_input

squeeze_spaces() {                                                                # trims a string and collapses runs of spaces/tabs to one space
    local text="$1"                                                               # the text to tidy up
    text="${text//$'\t'/ }"                                                       # turn every tab into a space
    while [[ "$text" == *"  "* ]]; do                                             # repeat while two spaces sit side by side
        text="${text//  / }"                                                      # replace double spaces with single ones
    done                                                                          # end of collapse loop
    text="${text# }"                                                              # drop one leading space if present
    text="${text% }"                                                              # drop one trailing space if present
    printf '%s' "$text"                                                           # hand back the tidied text
}                                                                                 # end of squeeze_spaces

pause_for_enter() {                                                               # waits until the learner presses Enter
    # shellcheck disable=SC2034  # "ignored" is filled indirectly by read_input via printf -v
    local ignored=""                                                              # the typed text is not needed
    read_input "Press Enter to continue... " ignored                              # wait for one line of input
}                                                                                 # end of pause_for_enter

# ------------------------------------------------------------------------------  # section banner
# SECTION 4: PRACTICE FOLDER SET-UP (steps 1 and 2 of the brief)                  # section title
# ------------------------------------------------------------------------------  # section banner

create_example_files() {                                                          # silently makes the example files and folders that are missing
    {                                                                             # group all commands so one redirect silences them all
        [[ -e file1.txt ]] || touch file1.txt                                     # file1.txt: an empty file
        [[ -s file2.txt ]] || printf '%s\n' "${ANIMALS[@]}" > file2.txt           # file2.txt: ten animals, one per line
        [[ -s file3.txt ]] || printf '%s\n' "${PLANTS[@]}" > file3.txt            # file3.txt: ten plants, one per line
        mkdir -p dir1                                                             # dir1: an empty sub-folder
        mkdir -p dir2                                                             # dir2: a sub-folder that holds a copy of file3.txt
        [[ -s dir2/file3.txt ]] || printf '%s\n' "${PLANTS[@]}" > dir2/file3.txt  # dir2/file3.txt: the same ten plants
        chmod u+rw file1.txt file2.txt file3.txt dir2/file3.txt                   # undo any permission lessons that locked the owner out
        chmod u+rwx dir1 dir2                                                     # make sure the owner can still enter both folders
    } >/dev/null 2>&1                                                             # hide every message so the set-up is silent
}                                                                                 # end of create_example_files

setup_workdir() {                                                                 # asks for a folder name, creates it if needed and moves into it
    local dir_name=""                                                             # the name typed by the learner
    banner "Welcome to the Bash Beginner Tutorial"                                # greeting heading
    info "This tutorial lets you practise real bash commands safely inside a folder of your own. First, choose a name for that practice folder."  # explain step 1
    while true; do                                                                # keep asking until we get a usable name
        read_input "Enter a name for your practice folder (e.g. my_bash_practice): " dir_name  # ask for the folder name
        dir_name="$(squeeze_spaces "$dir_name")"                                  # ignore stray spaces around the name
        if [[ -z "$dir_name" ]]; then                                             # nothing was typed
            error_msg "The folder name cannot be empty. Please type a name."      # friendly error
            continue                                                              # ask again
        fi                                                                        # end of empty check
        if [[ ! "$dir_name" =~ ^[A-Za-z0-9._-]+$ || "$dir_name" == "." || "$dir_name" == ".." ]]; then  # only simple names are allowed
            error_msg "Please use only letters, numbers, dots, dashes or underscores (no spaces or slashes)."  # explain the rule
            continue                                                              # ask again
        fi                                                                        # end of character check
        if [[ -e "$dir_name" && ! -d "$dir_name" ]]; then                         # a file (not a folder) already has that name
            error_msg "'$dir_name' already exists as a file, not a folder. Please pick another name."  # explain the clash
            continue                                                              # ask again
        fi                                                                        # end of clash check
        if ! mkdir -p -- "$dir_name" >/dev/null 2>&1; then                        # create the folder quietly if it is missing
            error_msg "The folder '$dir_name' could not be created here. Please try another name."  # e.g. no write permission
            continue                                                              # ask again
        fi                                                                        # end of mkdir check
        if ! cd -- "$dir_name" >/dev/null 2>&1; then                              # move into the folder
            error_msg "Could not enter '$dir_name'. Please try another name."     # e.g. folder not executable
            continue                                                              # ask again
        fi                                                                        # end of cd check
        break                                                                     # success: leave the loop
    done                                                                          # end of name loop
    WORKDIR="$PWD"                                                                # remember the absolute path for later
    create_example_files                                                          # build the example files silently
}                                                                                 # end of setup_workdir

# ------------------------------------------------------------------------------  # section banner
# SECTION 5: SAFE COMMAND EXECUTION ENGINE                                        # section title
# ------------------------------------------------------------------------------  # section banner
# How it works: the learner must type the command shown for the example. The     # design note, line 1
# line is tidied and compared with the expected command; only a match is run.     # design note, line 2
# It runs with "bash -c" in a subshell that starts in the practice folder, reads  # design note, line 3
# no keyboard input (stdin is /dev/null) and is stopped after COMMAND_TIMEOUT s.  # design note, line 4
# So a "cd" inside an example cannot move the tutorial itself, and a command      # design note, line 5
# that waits for input can never freeze the lesson.                               # design note, line 6

is_command_blocked() {                                                            # returns success (0) if a command looks dangerous; $1 = command
    local cmd="$1"                                                                # the command to inspect
    local pattern                                                                 # loop variable for the deny-list
    local -a deny=('sudo' 'su ' 'rm -rf /' 'rm -rf ~' 'rm -rf *' 'mkfs' 'dd ' 'shutdown' 'reboot' ':(){' '> /dev/sd' 'chmod -R 000 /' 'curl ' 'wget ')  # risky fragments
    for pattern in "${deny[@]}"; do                                               # check each risky fragment
        if [[ "$cmd" == *"$pattern"* ]]; then                                     # fragment found anywhere in the command
            return 0                                                              # yes, block it
        fi                                                                        # end of fragment test
    done                                                                          # end of deny-list loop
    return 1                                                                      # nothing risky found
}                                                                                 # end of is_command_blocked

execute_command() {                                                               # runs one learner command safely and shows its output; $1 = command
    local cmd="$1"                                                                # the command line to run
    local status=0                                                                # exit status of the command
    if is_command_blocked "$cmd"; then                                            # defence in depth: refuse risky commands
        error_msg "That command is not allowed inside this tutorial, so it was not run."  # explain the refusal
        return 1                                                                  # report failure to the caller
    fi                                                                            # end of safety check
    printf '%s--- output ---------------------------------------------%s\n' "$C_CYAN" "$C_RESET"  # top of the output frame
    if command -v timeout >/dev/null 2>&1; then                                   # coreutils timeout is available
        ( cd -- "$WORKDIR" && timeout "$COMMAND_TIMEOUT" bash -c "$cmd" </dev/null 2>&1 )  # run in practice folder, no stdin, with a time limit
        status=$?                                                                 # remember how the command finished
    else                                                                          # very old systems without timeout
        ( cd -- "$WORKDIR" && bash -c "$cmd" </dev/null 2>&1 )                    # run without a time limit
        status=$?                                                                 # remember how the command finished
    fi                                                                            # end of runner choice
    printf '%s--- end of output --------------------------------------%s\n' "$C_CYAN" "$C_RESET"  # bottom of the output frame
    if [[ "$status" -eq 124 ]]; then                                              # 124 is what timeout returns when it stops a command
        hint_msg "The command took too long and was stopped."                     # explain the timeout
    elif [[ "$status" -ne 0 ]]; then                                              # any other non-zero status means an error
        hint_msg "The command finished with exit status $status (non-zero usually means something went wrong; read any message above)."  # explain exit codes
    else                                                                          # status 0 means success
        success_msg "Command ran successfully (exit status 0)."                   # confirm success
    fi                                                                            # end of status report
    return 0                                                                      # the lesson can continue either way
}                                                                                 # end of execute_command

run_example() {                                                                   # teaches one example: $1 = example number, $2 = explanation, $3 = command to type
    local number="$1"                                                             # which example this is (1, 2, ...)
    local explanation="$2"                                                        # plain-English explanation of the example
    local expected="$3"                                                           # the exact command the learner should type
    local answer=""                                                               # what the learner actually types
    local tidy_answer=""                                                          # the answer with spaces tidied
    local tidy_expected                                                           # the expected command with spaces tidied
    tidy_expected="$(squeeze_spaces "$expected")"                                 # tidy the expected command once
    printf '\n%sExample %s%s\n' "$C_BOLD" "$number" "$C_RESET"                    # example heading
    info "$explanation"                                                           # show the explanation
    printf '\nType this command exactly: %s%s%s\n' "$C_GREEN" "$expected" "$C_RESET"  # show the command to type
    hint_msg "(Other choices: 'hint' shows the command again, 'skip' moves on, 'back' returns to the command menu, 'quit' exits.)"  # list the escape words
    while true; do                                                                # keep asking until a valid action happens
        read_input "practice\$ " answer                                           # shell-like prompt for the command
        tidy_answer="$(squeeze_spaces "$answer")"                                 # tidy spacing before comparing
        case "$tidy_answer" in                                                    # check for empty input and control words first
            "")                                                                   # nothing typed
                error_msg "You did not type anything. Please type the command shown above."  # friendly error
                continue ;;                                                       # ask again
            hint|HINT)                                                            # learner wants to see the command again
                hint_msg "Type exactly: $expected"                                # repeat the command
                continue ;;                                                       # ask again
            skip|SKIP)                                                            # learner wants to skip this example
                hint_msg "Skipping example $number."                              # confirm the skip
                return 0 ;;                                                       # carry on with the next example
            back|BACK|b|B)                                                        # learner wants to leave the lesson
                return 1 ;;                                                       # tell the lesson to stop
            quit|QUIT|q|Q|exit)                                                   # learner wants to leave the tutorial
                quit_tutorial ;;                                                  # exit cleanly
        esac                                                                      # end of control-word check
        if [[ "$tidy_answer" != "$tidy_expected" ]]; then                         # the typed command is different from the example
            error_msg "That is not quite the command for this example."           # friendly error
            hint_msg "Check spelling, spaces, dashes and quotes. Expected: $expected"  # show what to compare against
            continue                                                              # ask again
        fi                                                                        # end of comparison
        execute_command "$answer"                                                 # run the matching command and show its output
        return 0                                                                  # example finished
    done                                                                          # end of input loop
}                                                                                 # end of run_example

lesson_intro() {                                                                  # opens a command lesson; $1 = command name, $2 = short overview
    banner "Command: $1"                                                          # heading with the command name
    info "$2"                                                                     # one-paragraph overview of the command
}                                                                                 # end of lesson_intro

lesson_outro() {                                                                  # closes a command lesson
    LESSON_DONE["${FUNCNAME[1]}"]=1                                               # FUNCNAME[1] is the lesson that called us; mark it finished
    printf '\n'                                                                   # spacing
    success_msg "Lesson complete. Returning to the command menu."                 # tell the learner where they go next
    pause_for_enter                                                               # let them read the output first
}                                                                                 # end of lesson_outro

show_progress() {                                                                 # prints how many lessons are finished and the quiz score
    local total                                                                   # number of lessons that exist in the script
    total="$(compgen -A function lesson_ | grep -c -v -E '^lesson_(intro|outro|keypoints)$')"  # count lesson_<prefix>_<cmd> functions, ignoring the helpers
    info "Progress: ${#LESSON_DONE[@]} of $total lessons finished | Quiz score: $QUIZ_RIGHT out of $QUIZ_TOTAL"  # one summary line
}                                                                                 # end of show_progress

show_help() {                                                                     # explains how to use the tutorial
    banner "How this tutorial works"                                              # heading
    info "1. New to bash? Start with 0 (Bash basics) in the main menu. Then pick a topic, then a command to learn."      # step 1
    info "2. Each lesson starts with a short overview, then walks you through several examples."  # step 2
    info "3. For every example, read the explanation, type the command exactly as shown and press Enter. You will see the real output."  # step 3
    info "4. After the examples, a quick check asks a few questions. Type a, b or c. The right answer and the reason are shown after you reply."  # step 4
    info "5. Each lesson ends with key points to remember. Finished lessons are marked [done] in the menu."  # step 5
    hint_msg "Inside an example you can type: hint, skip, back or quit. In menus: a number, b (back) or q (quit)."  # control words
    pause_for_enter                                                               # let the learner read before the menu appears
}                                                                                 # end of show_help

quiz_intro() {                                                                    # announces the quick check at the end of a lesson
    printf '\n%sQuick check%s\n' "$C_BOLD" "$C_RESET"                             # section heading
    info "Answer each question with a, b or c. The answer is revealed after you reply."  # instructions
}                                                                                 # end of quiz_intro

quiz_question() {                                                                 # asks one multiple-choice question; $1 = number, $2 = question, $3-$5 = choices a-c, $6 = correct letter, $7 = reason
    local number="$1" question="$2" opt_a="$3" opt_b="$4" opt_c="$5" correct="$6" why="$7"  # name the arguments
    local answer="" correct_text=""                                               # learner answer and text of the right choice
    printf '\n%sQuestion %s:%s ' "$C_BOLD" "$number" "$C_RESET"                   # question label
    info "$question"                                                              # the question itself
    printf '   a) %s\n   b) %s\n   c) %s\n' "$opt_a" "$opt_b" "$opt_c"            # the three choices
    while true; do                                                                # keep asking until a valid answer arrives
        read_input "Your answer (a, b or c): " answer                             # read the answer
        answer="$(squeeze_spaces "$answer")"                                      # ignore stray spaces
        answer="${answer,,}"                                                      # accept capital letters too
        case "$answer" in                                                         # check the answer
            a|b|c) break ;;                                                       # a real answer: leave the loop
            skip) hint_msg "Skipped. The answer was ($correct)."; return 0 ;;     # skip but still reveal the answer
            back) return 1 ;;                                                     # leave the lesson
            quit|exit|q) quit_tutorial ;;                                         # leave the tutorial
            "") error_msg "You did not type an answer. Please type a, b or c." ;; # empty input
            *) error_msg "'$answer' is not one of the choices. Please type a, b or c." ;;  # anything else
        esac                                                                      # end of answer check
    done                                                                          # end of input loop
    case "$correct" in                                                            # look up the text of the right choice
        a) correct_text="$opt_a" ;;                                               # choice a
        b) correct_text="$opt_b" ;;                                               # choice b
        *) correct_text="$opt_c" ;;                                               # choice c
    esac                                                                          # end of lookup
    QUIZ_TOTAL=$((QUIZ_TOTAL + 1))                                                # count this question
    if [[ "$answer" == "$correct" ]]; then                                        # the learner was right
        QUIZ_RIGHT=$((QUIZ_RIGHT + 1))                                            # add a point
        success_msg "Correct!"                                                    # praise
    else                                                                          # the learner was wrong
        hint_msg "Not quite. You chose ($answer)."                                # gentle feedback
    fi                                                                            # end of marking
    info "Answer: ($correct) $correct_text"                                       # reveal the right answer
    info "Why: $why"                                                              # explain the reason
    return 0                                                                      # question finished
}                                                                                 # end of quiz_question

lesson_keypoints() {                                                              # prints a short list of things to remember; each argument is one point
    local point                                                                   # loop variable
    printf '\n%sKey points to remember%s\n' "$C_BOLD" "$C_RESET"                  # section heading
    for point in "$@"; do                                                         # walk through the points
        printf '  - %s\n' "$point" | fold -s -w 78                                # print one bullet, wrapped
    done                                                                          # end of loop
}                                                                                 # end of lesson_keypoints

prepare_copy() {                                                                  # silently makes a fresh copy of a file for a lesson; $1 = source, $2 = copy name
    ( cd -- "$WORKDIR" && rm -f -- "$2" && cp -- "$1" "$2" && chmod 644 -- "$2" ) >/dev/null 2>&1  # start from a known rw-r--r-- copy
    hint_msg "Prepared for you: $2 (a fresh copy of $1, so your original stays safe)."  # tell the learner what appeared
}                                                                                 # end of prepare_copy

prepare_lines() {                                                                 # silently writes a small practice file; $1 = file name, the rest = its lines
    local dest="$1"                                                               # name of the file to write
    shift                                                                         # the remaining arguments are the lines
    ( cd -- "$WORKDIR" && printf '%s\n' "$@" > "$dest" ) >/dev/null 2>&1          # write the lines into the file quietly
    hint_msg "Prepared for you: $dest, which contains:"                           # announce the file
    printf '    %s\n' "$@"                                                        # show its contents, indented
}                                                                                 # end of prepare_lines

prepare_remove() {                                                                # silently deletes leftover practice files so examples start fresh; arguments = file names
    ( cd -- "$WORKDIR" && rm -f -- "$@" ) >/dev/null 2>&1                         # remove them quietly if they exist
    hint_msg "Tidied up: any old $* from an earlier try was removed so the examples start fresh."  # tell the learner
}                                                                                 # end of prepare_remove

show_basics() {                                                                   # explains how a bash command is built and what the common symbols mean
    banner "Bash basics: read this first"                                         # heading
    info "A command line has three parts: the command, its options and its arguments. In  ls -l dir2  the command is ls (what to do), -l is an option (how to do it) and dir2 is an argument (what to do it to)."  # command structure
    info "Options usually start with a dash. Short ones can be combined, so  ls -l -a  and  ls -la  mean the same thing."  # options
    info "Paths: / is the root of the whole system, ~ is your home folder, . is the folder you are in and .. is the folder above it."  # path shortcuts
    printf '\n%sSymbols you will meet in the examples%s\n' "$C_BOLD" "$C_RESET"   # sub-heading
    printf '  %-4s %s\n' '&&' 'run the next command only if the first one worked (cd dir1 && pwd)'  # and-and
    printf '  %-4s %s\n' '|' 'pipe: send the output of one command into the next (sort file2.txt | head -n 2)'  # pipe
    printf '  %-4s %s\n' '>' 'save the output in a file, replacing what was there (ls > list.txt)'  # redirect
    printf '  %-4s %s\n' '>>' 'add the output to the end of a file, keeping what was there'  # append
    printf '  %-4s %s\n' '<' 'feed a file into a command as its input (tr a-z A-Z < file2.txt)'  # input redirect
    printf '  %-4s %s\n' "' '" 'quotes keep text together as one argument and stop the shell changing it'  # quotes
    printf '  %-4s %s\n' '*' 'wildcard: matches any characters in a file name (*.txt)'  # wildcard
    info ""                                                                       # blank line
    hint_msg "Tip: bash is case-sensitive, so File2.txt and file2.txt are different names."  # case tip
    pause_for_enter                                                               # let the learner read before returning
}                                                                                 # end of show_basics

# ------------------------------------------------------------------------------  # section banner
# SECTION 6: MENUS                                                                # section title
# ------------------------------------------------------------------------------  # section banner

command_menu() {                                                                  # shows a topic's commands and runs the chosen lesson; $1 = title, $2 = prefix, rest = "cmd|description"
    local title="$1"                                                              # topic title shown in the heading
    local prefix="$2"                                                             # lesson function prefix, e.g. fs gives lesson_fs_pwd
    shift 2                                                                       # the remaining arguments are the menu entries
    local -a entries=("$@")                                                       # store the menu entries in an array
    local count="${#entries[@]}"                                                  # how many commands this topic offers
    local choice=""                                                               # the learner's menu choice
    local i name desc func mark                                                   # loop index, command name, description, function name, [done] marker
    while true; do                                                                # show the menu until the learner goes back or quits
        create_example_files                                                      # silently restore any example file a lesson removed
        banner "Topic: $title"                                                    # topic heading
        info "Pick a command to learn:"                                           # instruction line
        for i in "${!entries[@]}"; do                                             # walk through every menu entry
            name="${entries[$i]%%|*}"                                             # text before the | is the command name
            desc="${entries[$i]#*|}"                                              # text after the | is its description
            mark=""                                                               # no tick unless the lesson is finished
            if [[ -n "${LESSON_DONE["lesson_${prefix}_${name}"]:-}" ]]; then mark="  [done]"; fi  # tick finished lessons
            printf '  %2d) %-9s - %s%s\n' "$((i + 1))" "$name" "$desc" "$mark"    # print a numbered menu line
        done                                                                      # end of menu loop
        printf '   b) Back to the topic menu\n   q) Quit the tutorial\n'          # navigation choices
        read_input "Type a number from 1 to $count, or b / q: " choice            # ask for a choice
        choice="$(squeeze_spaces "$choice")"                                      # ignore stray spaces
        case "$choice" in                                                         # decide what to do with the choice
            b|B|back) return 0 ;;                                                 # go back to the topic menu
            q|Q|quit) quit_tutorial ;;                                            # leave the tutorial
            "") error_msg "You did not choose anything. Please type a number, b or q."; continue ;;  # empty input
        esac                                                                      # end of navigation check
        if [[ ! "$choice" =~ ^[0-9]+$ ]] || (( 10#$choice < 1 || 10#$choice > count )); then  # not a number in range
            error_msg "'$choice' is not on the menu. Please type a number from 1 to $count, b or q."  # friendly error
            continue                                                              # show the menu again
        fi                                                                        # end of range check
        name="${entries[$((10#$choice - 1))]%%|*}"                                # look up the chosen command name
        func="lesson_${prefix}_${name}"                                           # build the lesson function name
        if declare -F "$func" >/dev/null; then                                    # make sure the lesson exists
            "$func"                                                               # run the lesson
        else                                                                      # should never happen, but stay friendly
            error_msg "Sorry, the lesson for '$name' is missing."                 # report the gap
        fi                                                                        # end of lesson call
    done                                                                          # end of command menu loop
}                                                                                 # end of command_menu

main_menu() {                                                                     # the top-level topic menu
    local choice=""                                                               # the learner's topic choice
    while true; do                                                                # loop until the learner quits
        banner "Main menu: choose a topic"                                        # heading
        info "Your practice folder is: $WORKDIR"                                  # remind them where commands run
        show_progress                                                             # show lessons finished and quiz score
        printf '  0) Bash basics: how commands are built (start here)\n'          # basics screen
        printf '  1) The Linux file system and file paths\n'                      # topic A
        printf '  2) Manipulating files and directories\n'                        # topic B
        printf '  3) Text processing\n'                                           # topic C
        printf '  4) File permissions\n'                                          # topic D
        printf '  h) How this tutorial works\n'                                   # help option
        printf '  q) Quit the tutorial\n'                                         # quit option
        read_input "Type 0 to 4 to pick a topic, h for help, or q to quit: " choice  # ask for a topic
        choice="$(squeeze_spaces "$choice")"                                      # ignore stray spaces
        case "$choice" in                                                         # act on the choice
            0) show_basics ;;                                                     # open the basics screen
            1) topic_filesystem ;;                                                # open topic A
            2) topic_manipulation ;;                                              # open topic B
            3) topic_text ;;                                                      # open topic C
            4) topic_permissions ;;                                               # open topic D
            h|H|help) show_help ;;                                                # explain how the tutorial works
            q|Q|quit|exit) quit_tutorial ;;                                       # leave the tutorial
            "") error_msg "You did not choose anything. Please type a number from 0 to 4, h or q." ;;  # empty input
            *) error_msg "'$choice' is not a valid choice. Please type a number from 0 to 4, h or q." ;;  # anything else
        esac                                                                      # end of topic dispatch
    done                                                                          # end of main menu loop
}                                                                                 # end of main_menu

# ------------------------------------------------------------------------------  # section banner
# SECTION 7: TOPIC MODULES                                                        # section title
# ------------------------------------------------------------------------------  # section banner

topic_filesystem() {                                                              # entry point for the file system and paths topic
    local -a items=(                                                              # list of "command|description" entries for the menu
        "pwd|Shows the folder you are standing in right now"                      # menu entry 1
        "ls|Lists the files and folders inside a folder"                          # menu entry 2
        "cd|Moves you into another folder"                                        # menu entry 3
        "find|Searches folders for files by name or type"                         # menu entry 4
        "realpath|Turns a short path into a full absolute path"                   # menu entry 5
    )                                                                             # end of the list
    command_menu "The Linux file system and file paths" "fs" "${items[@]}"        # show the command menu for this topic
}                                                                                 # end of topic_filesystem

lesson_fs_pwd() {                                                                 # lesson: pwd
    lesson_intro "pwd" "Linux keeps you inside one folder at a time, called the current working directory. The pwd command prints the full address of that folder, starting from the root (/). It is the quickest way to answer the question: where am I?"  # overview
    run_example 1 "Type pwd on its own. The output is an absolute path: it starts with / and lists every folder from the root down to your practice folder." "pwd" || return 0  # plain form
    run_example 2 "Now move into dir2 and ask again. The && means run the second command only if the first one worked. Notice the path has grown by /dir2." "cd dir2 && pwd" || return 0  # cd then pwd
    run_example 3 "The -P option prints the true physical location, with any shortcut links (symlinks) resolved. Here it will normally match plain pwd." "pwd -P" || return 0  # flag example
    run_example 4 "Jump to the root with cd / and ask again. The answer is just a single slash, because the root is the very top of the file system." "cd / && pwd" || return 0  # extra example
    quiz_intro                                                                    # start the quick check
    quiz_question 1 "Which kind of path does pwd print?" "A relative path from your home folder" "An absolute path that starts with /" "A path that starts with .." "b" "pwd always shows the full address from the root (/) down, which is what makes it an absolute path." || return 0  # quiz question 1
    quiz_question 2 "After running cd dir2 && pwd, what changes in the output compared with plain pwd?" "The path becomes shorter" "pwd prints only the word dir2" "The path ends with /dir2" "c" "cd moved you one level down, so the full path simply grows by /dir2 at the end." || return 0  # quiz question 2
    lesson_keypoints "pwd prints your current working directory as an absolute path" "An absolute path always starts at the root (/)"  # what to remember
    lesson_outro                                                                  # closing message
}                                                                                 # end of lesson_fs_pwd

lesson_fs_ls() {                                                                  # lesson: ls
    lesson_intro "ls" "ls shows what is inside a folder. With no argument it looks at the current folder, but you can give it a path to peek into another one. Options such as -l, -a and -h change how much detail you get."  # overview
    run_example 1 "Plain ls lists the names in your current folder. You should see file1.txt, file2.txt, file3.txt, dir1 and dir2." "ls" || return 0  # plain form
    run_example 2 "The -l option gives the long format: permissions, owner, group, size and date for each item. The first letter of each line is d for a folder and - for a file." "ls -l" || return 0  # long format
    run_example 3 "Files whose names start with a dot are hidden. Add -a to show all of them, including the special entries . (here) and .. (the parent folder)." "ls -a" || return 0  # hidden files
    run_example 4 "You can give ls a relative path. This lists what is inside dir2 without moving there, and -1 prints one name per line." "ls -1 dir2" || return 0  # relative path
    run_example 5 "An absolute path works from anywhere. Here you peek at the root directory / and see top-level folders such as bin, etc and home." "ls /" || return 0  # absolute path
    quiz_intro                                                                    # start the quick check
    quiz_question 1 "In ls -a output, what do the entries . and .. stand for?" "Here (this folder) and the parent folder" "Two hidden files you created" "The home folder and the root folder" "a" ". means the current folder and .. means the folder above it. ls -a reveals them along with any hidden names." || return 0  # quiz question 1
    quiz_question 2 "In ls -l output, a line starting with d means what?" "The item is a deleted file" "The item is a hidden file" "The item is a folder" "c" "The first character shows the type: d is a directory (folder) and - is a regular file." || return 0  # quiz question 2
    lesson_keypoints "ls -a also shows hidden names that start with a dot" "In ls -l a leading d marks a folder, - marks a file" "ls takes a path, so you can look elsewhere without cd"  # what to remember
    lesson_outro                                                                  # closing message
}                                                                                 # end of lesson_fs_ls

lesson_fs_cd() {                                                                  # lesson: cd
    lesson_intro "cd" "cd changes your current working directory. Give it a relative path (from where you are) or an absolute path (from the root). Special shortcuts help: .. is the parent directory, ~ is your home directory, and cd on its own also goes home. cd prints nothing by itself, so each example adds pwd or ls to prove it worked."  # overview
    run_example 1 "A relative path starts from where you are. This enters dir1, then pwd shows the new location." "cd dir1 && pwd" || return 0  # relative cd
    run_example 2 "Two dots mean the parent directory. Go into dir2 and straight back up, and pwd confirms you are back in the practice folder." "cd dir2 && cd .. && pwd" || return 0  # parent shortcut
    run_example 3 "The tilde ~ is a shortcut for your home directory, wherever you currently are." "cd ~ && pwd" || return 0  # home shortcut
    run_example 4 "An absolute path starts with / and works from any folder. After jumping to the root, ls -1 lists its top-level folders (head keeps the first five)." "cd / && ls -1 | head -5" || return 0  # absolute path with flag
    run_example 5 "Move into dir2 and list it in long format to see the file inside." "cd dir2 && ls -l" || return 0  # cd with ls flag
    quiz_intro                                                                    # start the quick check
    quiz_question 1 "You are in the practice folder. What does cd .. do?" "Moves you to your home folder" "Moves you one level up to the parent folder" "Stays in the same folder" "b" "Two dots always mean the parent directory, so cd .. climbs up exactly one level." || return 0  # quiz question 1
    quiz_question 2 "Which of these is an absolute path?" "dir1/dir2" "../dir1" "/home/user" "c" "An absolute path begins with / and works from anywhere. The others depend on where you currently are." || return 0  # quiz question 2
    lesson_keypoints "cd .. goes up one level, cd ~ goes home, cd - returns to the last folder" "Absolute paths start with /, relative paths start from where you are"  # what to remember
    lesson_outro                                                                  # closing message
}                                                                                 # end of lesson_fs_cd

lesson_fs_find() {                                                                # lesson: find
    lesson_intro "find" "find walks through a folder and every folder below it, printing the paths that match your tests. You tell it where to start, then add tests such as -name or -type. It is great when you forget where a file is stored."  # overview
    run_example 1 "Start at . (the current folder) and list everything below it. Each line is a relative path." "find ." || return 0  # plain form
    run_example 2 "-name matches file names. Quote the pattern so the shell does not expand it first. This finds every .txt file, including the one inside dir2." "find . -name '*.txt'" || return 0  # name test
    run_example 3 "-type d keeps only directories (folders). Use -type f instead to see only regular files." "find . -type d" || return 0  # type test
    run_example 4 "-iname ignores upper and lower case, so FILE2 still matches file2.txt." "find . -iname 'FILE2*'" || return 0  # case-insensitive
    run_example 5 "-empty finds files or folders with nothing in them. You should see file1.txt and dir1." "find . -empty" || return 0  # empty test
    quiz_intro                                                                    # start the quick check
    quiz_question 1 "What does find . -type d print?" "Only the folders at or below the current folder" "Only the files that were deleted" "Every file ending in .d" "a" "-type d keeps only directories. The starting point . itself is listed too, because it is a folder." || return 0  # quiz question 1
    quiz_question 2 "Why is the pattern quoted in find . -name '*.txt'?" "Quotes make find faster" "So the shell passes the * to find instead of expanding it first" "Quotes make the search case-insensitive" "b" "Without quotes the shell may expand the * itself. Quoting lets find do the matching in every folder." || return 0  # quiz question 2
    lesson_keypoints "find starts at a folder and searches everything below it" "-name matches names, -iname ignores case, -type d or f picks the kind"  # what to remember
    lesson_outro                                                                  # closing message
}                                                                                 # end of lesson_fs_find

lesson_fs_realpath() {                                                            # lesson: realpath
    lesson_intro "realpath" "realpath takes a path and prints its full absolute form, with shortcuts like . and .. tidied away. It is handy for seeing exactly where a relative path really points."  # overview
    run_example 1 "Give it a relative path. It prints the absolute path, starting from / and ending in file2.txt." "realpath file2.txt" || return 0  # relative to absolute
    run_example 2 "Going into dir1 and back out with .. cancels out, so the result is just your practice folder as an absolute path." "realpath dir1/.." || return 0  # dotdot cleaned
    run_example 3 "The -e option makes realpath complain if the path does not exist, which doubles as a quick existence check." "realpath -e dir2/file3.txt" || return 0  # flag example
    run_example 4 "Dots in the middle of a path are tidied away too. A single . means here, so this still ends in file3.txt inside your practice folder." "realpath ./dir1/../file3.txt" || return 0  # extra example
    quiz_intro                                                                    # start the quick check
    quiz_question 1 "What does realpath turn a relative path into?" "A hidden path" "A shorter relative path" "A full absolute path" "c" "It resolves . and .. and prints the complete path starting from the root (/)." || return 0  # quiz question 1
    quiz_question 2 "What does realpath dir1/.. print?" "The practice folder as an absolute path" "The word dir1" "An error because .. is not allowed" "a" "Going into dir1 and back up with .. cancels out, leaving the folder you started in." || return 0  # quiz question 2
    lesson_keypoints "realpath prints the absolute form of any path" "It cleans up . and .. so you see where a path really points"  # what to remember
    lesson_outro                                                                  # closing message
}                                                                                 # end of lesson_fs_realpath

topic_manipulation() {                                                            # menu for the "Manipulating files and directories" topic
    local -a items=(                                                              # list of "command|description" entries shown in the menu
        "mkdir|Makes new folders, even several levels at once"                    # folder creation
        "touch|Creates empty files (or refreshes their time stamp)"               # file creation
        "cp|Copies files and folders"                                             # copying
        "mv|Moves or renames files and folders"                                   # moving and renaming
        "rm|Deletes files and folders (there is no undo!)"                        # deleting
        "cat|Prints the contents of files on the screen"                          # viewing and joining files
    )                                                                             # end of the item list
    command_menu "Manipulating files and directories" "mf" "${items[@]}"          # show the menu and run the chosen lesson
}                                                                                 # end of topic_manipulation

lesson_mf_mkdir() {                                                               # lesson: mkdir
    lesson_intro "mkdir" "mkdir (make directory) creates a new, empty folder. You give it the name of the folder as an argument. The -p option is handy because it also builds any missing parent folders and does not complain if the folder is already there."  # overview
    run_example 1 "This makes a folder called reports inside your current working directory. The -p option keeps it quiet if the folder exists, and -v prints a line for each folder it creates." "mkdir -pv reports" || return 0  # plain use with flags
    run_example 2 "Here we ask for a folder inside a folder inside a folder. Thanks to -p, mkdir builds projects, then week1 inside it, then data inside that, in one go." "mkdir -pv projects/week1/data" || return 0  # nested folders
    run_example 3 "ls -R lists a folder and everything below it. You should see the nested folders you just made appear as a small family tree." "ls -R projects" || return 0  # check the result
    run_example 4 "Running the same -p command again is harmless: the folders already exist, so mkdir stays silent and ls just shows the same tree. Without -p you would get an error." "mkdir -p projects/week1/data && ls -R projects" || return 0  # re-run safely
    quiz_intro                                                                    # quick check
    quiz_question 1 "What does the -p option do for mkdir?" "It asks you before making the folder" "It makes missing parent folders and stays quiet if the folder exists" "It prints the folder contents" "b" "With -p, mkdir builds the whole path in one go and does not complain when something is already there." || return 0   # question 1
    quiz_question 2 "What would mkdir -p a/b/c do if none of a, b or c exist?" "Fail with an error" "Create only the folder a" "Create a, then b inside it, then c inside b" "c" "-p creates every missing level of the path, from the outside in." || return 0   # question 2
    lesson_keypoints "mkdir makes empty folders; give it the name as an argument." "Use -p for nested folders; it never complains if they exist." "Add -v to see what was created."   # things to remember
    lesson_outro                                                                  # closing message
}                                                                                 # end of lesson_mf_mkdir

lesson_mf_touch() {                                                               # lesson: touch
    lesson_intro "touch" "touch creates a new empty file when the name does not exist yet. If the file already exists, it only updates the time stamp and leaves the contents alone. You can name many files in one command."  # overview
    run_example 1 "This creates an empty file called notes.txt and then shows it in long format. Look at the size column: it says 0 because the file has nothing in it yet." "touch notes.txt && ls -l notes.txt" || return 0  # create one file
    run_example 2 "Several names after touch means several files at once. The wildcard draft* in the ls part matches every name that starts with draft." "touch draft1.txt draft2.txt && ls draft*" || return 0  # create two files
    run_example 3 "Brace expansion {1..3} is turned into 1 2 3 by bash before touch runs, so this makes log1.txt, log2.txt and log3.txt with very little typing." "touch log{1..3}.txt && ls log*.txt" || return 0  # brace expansion
    run_example 4 "Because notes.txt already exists, touch only changes its time. The --time-style=full-iso option makes ls -l show the full date and time so you can see it update. Run the lesson again and the time moves forward." "touch notes.txt && ls -l --time-style=full-iso notes.txt" || return 0  # touch an existing file
    quiz_intro                                                                    # quick check
    quiz_question 1 "What does touch do to a file that already exists?" "Updates its time stamp and keeps the contents" "Empties the file" "Deletes and recreates it" "a" "touch only refreshes the modification time, so nothing inside the file is lost." || return 0   # question 1
    quiz_question 2 "What does the command touch log{1..3}.txt create?" "One file named log{1..3}.txt" "Three files: log1.txt, log2.txt, log3.txt" "Only log3.txt" "b" "Bash expands {1..3} to 1 2 3 before touch runs, so touch receives three names." || return 0   # question 2
    lesson_keypoints "touch creates empty files, or refreshes the time of existing ones." "Several names, or brace expansion like {1..3}, make many files at once."   # things to remember
    lesson_outro                                                                  # closing message
}                                                                                 # end of lesson_mf_touch

lesson_mf_cp() {                                                                  # lesson: cp
    lesson_intro "cp" "cp (copy) makes a duplicate of a file. The first argument is the source and the last one is the destination. The original stays exactly where it was. To copy a whole folder you need the -r (recursive) option."  # overview
    run_example 1 "This copies file2.txt to a new file named animals_copy.txt. The -v option makes cp print an arrow line telling you what it did." "cp -v file2.txt animals_copy.txt" || return 0  # copy and rename
    run_example 2 "First we make a folder called copies, then we copy every file whose name matches file*.txt into it. When the last argument is a folder, cp puts the copies inside it." "mkdir -p copies && cp -v file*.txt copies" || return 0  # copy many files into a folder
    run_example 3 "With -r, cp walks through a folder and copies what is inside it. dir2/. means everything inside dir2, so its contents land in copies. Then ls shows the result." "cp -rv dir2/. copies && ls copies" || return 0  # recursive copy
    run_example 4 "Wildcards work with cp as well. The ? matches exactly one character, so file?.txt matches file1.txt, file2.txt and file3.txt. Here they are copied into a new folder, and ls shows the result." "mkdir -p backup && cp -v file?.txt backup && ls backup" || return 0  # wildcard copy
    quiz_intro                                                                    # quick check
    quiz_question 1 "After cp file2.txt animals_copy.txt, what happens to file2.txt?" "It is deleted" "It is renamed" "It stays exactly as it was" "c" "cp makes a duplicate and leaves the source untouched; that is the difference from mv." || return 0   # question 1
    quiz_question 2 "Why do you need -r to copy a folder with cp?" "So cp goes inside the folder and copies everything in it" "So the copy is read-only" "So the copy is faster" "a" "-r means recursive: cp must walk through the folder and its contents, otherwise it refuses." || return 0   # question 2
    lesson_keypoints "cp source destination makes a copy; the original stays." "Wildcards like file*.txt copy many files; a folder as last argument holds them." "Use -r to copy folders."   # things to remember
    lesson_outro                                                                  # closing message
}                                                                                 # end of lesson_mf_cp

lesson_mf_mv() {                                                                  # lesson: mv
    lesson_intro "mv" "mv (move) takes a file or folder away from one place and puts it in another. When the destination is in the same folder, the result is simply a rename. Unlike cp, no duplicate is left behind."  # overview
    run_example 1 "We first create a scratch file, then rename it with mv. The -v option prints the rename as old name -> new name, and old_name.txt no longer exists afterwards." "touch old_name.txt && mv -v old_name.txt new_name.txt" || return 0  # rename a file
    run_example 2 "Now we move a file into a folder. Notice that mv with a folder as the last argument keeps the file name. The -v option reports where it went." "mkdir -p archive && mv -v new_name.txt archive" || return 0  # move into a folder
    run_example 3 "A quick look inside the archive folder confirms that the file arrived there. Your original file1.txt, file2.txt and file3.txt were never touched." "ls -l archive" || return 0  # check the move
    quiz_intro                                                                    # quick check
    quiz_question 1 "What is the difference between cp and mv?" "mv leaves a copy behind, cp does not" "mv moves or renames so the original is gone, cp keeps it" "There is no difference" "b" "After mv the file exists only at the new place or name, while cp leaves the original where it was." || return 0   # question 1
    quiz_question 2 "What does mv a.txt b.txt do when both are in the same folder?" "Renames a.txt to b.txt" "Copies a.txt to b.txt" "Joins the two files" "a" "Moving within the same folder just changes the name." || return 0   # question 2
    lesson_keypoints "mv moves a file or folder; no copy is left behind." "Moving inside one folder is the same as renaming." "mv needs no -r for folders."   # things to remember
    lesson_outro                                                                  # closing message
}                                                                                 # end of lesson_mf_mv

lesson_mf_rm() {                                                                  # lesson: rm
    lesson_intro "rm" "rm (remove) deletes files for good: there is no recycle bin and no undo, so always double-check the name first. To delete a folder together with its contents you need -r (recursive). Here we only delete things we create ourselves."  # overview
    run_example 1 "First we create a throw-away file so we have something safe to delete. The ls command proves that it exists." "touch old_notes.txt && ls old_notes.txt" || return 0  # make a victim file
    run_example 2 "Now we delete it. The -v option makes rm say that it removed the file, which is a nice way to be sure of what happened." "rm -v old_notes.txt" || return 0  # delete the file
    run_example 3 "We build a small folder with a file inside, and ls -R shows both. This is a safe folder to practise deleting." "mkdir -p junk && touch junk/a.txt && ls -R junk" || return 0  # make a victim folder
    run_example 4 "A folder is not empty, so plain rm refuses. The -r option tells rm to go into the folder and delete everything, then the folder itself. -v lists each item removed." "rm -rv junk" || return 0  # delete the folder
    quiz_intro                                                                    # quick check
    quiz_question 1 "Where do files go after rm deletes them?" "To a recycle bin you can open later" "Nowhere you can get them back from; they are gone" "To the dir1 folder" "b" "rm has no undo and no bin, so check the name carefully before you press Enter." || return 0   # question 1
    quiz_question 2 "Why does rm need -r to delete a folder?" "Because -r asks for confirmation" "Because folders are read-only" "Because it must go inside and delete the contents first" "c" "-r (recursive) makes rm remove everything inside the folder, then the folder itself." || return 0   # question 2
    lesson_keypoints "rm deletes for good: no recycle bin, no undo." "Folders need rm -r; use -v to see what was removed." "Double-check names before pressing Enter."   # things to remember
    lesson_outro                                                                  # closing message
}                                                                                 # end of lesson_mf_rm

lesson_mf_cat() {                                                                 # lesson: cat
    lesson_intro "cat" "cat (concatenate) prints the contents of one or more files on the screen. Its output goes to stdout, so you can also redirect it into a new file with the > symbol. It is best for short files."  # overview
    run_example 1 "This prints the whole of file3.txt, one plant name per line. Nothing is changed in the file; you just get to read it." "cat file3.txt" || return 0  # plain cat
    run_example 2 "The -n option adds a line number in front of every line. This is useful when you want to talk about a particular line." "cat -n file2.txt" || return 0  # numbered lines
    run_example 3 "Give cat two files and it prints them one after the other. Here the > redirect sends that joined text into a new file called both.txt instead of the screen, and wc -l counts its lines." "cat file2.txt file3.txt > both.txt && wc -l both.txt" || return 0  # join and redirect
    run_example 4 "The > symbol overwrites a file, but >> appends to the end of it. We start a file with >, add a second line with >>, and cat shows both lines. Run it again and you get the same two lines, because > starts fresh." "echo first > extra.txt && echo second >> extra.txt && cat -n extra.txt" || return 0  # overwrite vs append
    quiz_intro                                                                    # quick check
    quiz_question 1 "What does the > symbol do in cat file2.txt file3.txt > both.txt?" "Sends the joined text into both.txt, replacing what was there" "Appends the text to the end of both.txt" "Prints the text twice" "a" "> redirects the output into a file and overwrites it; >> would add to the end instead." || return 0   # question 1
    quiz_question 2 "What does cat -n add to the output?" "A count of words" "Line numbers in front of each line" "A blank line between lines" "b" "-n numbers every output line, which helps you point to a particular line." || return 0   # question 2
    lesson_keypoints "cat prints files; give several and it joins them in order." "-n numbers the lines." "> overwrites a file, >> adds to the end."   # things to remember
    lesson_outro                                                                  # closing message
}                                                                                 # end of lesson_mf_cat

topic_text() {                                                                    # entry function for the "Text processing" topic
    local -a items=(                                                              # list of "command|description" entries
        "grep|Finds lines that contain a pattern"                                 # menu entry 1
        "head|Shows only the first lines of a file"                               # menu entry: head
        "tail|Shows only the last lines of a file"                                # menu entry: tail
        "wc|Counts lines, words and characters"                                   # menu entry 2
        "sort|Puts lines in order and counts repeats"                             # menu entry 3
        "cut|Pulls chosen columns out of each line"                               # menu entry 4
        "tr|Swaps or deletes single characters"                                   # menu entry 5
        "sed|Edits text as it flows past"                                         # menu entry 6
        "awk|Handles columns, line numbers and totals"                            # menu entry 7
    )                                                                             # end of the list
    command_menu "Text processing" "tp" "${items[@]}"                             # show the menu and run the chosen lesson
}                                                                                 # end of topic_text

lesson_tp_grep() {                                                                # lesson for grep
    lesson_intro "grep" "grep reads a file and prints only the lines that contain the text you are looking for. It is the quickest way to search through a long list. Options change how it matches or what it shows."  # overview
    run_example 1 "Search file2.txt for every line containing the letter a. Only the matching animal names are printed." "grep a file2.txt" || return 0  # plain form
    run_example 2 "Add -n to show line numbers and -i to ignore capital or small letters. Each result starts with its line number and a colon." "grep -n -i e file3.txt" || return 0  # options
    run_example 3 "Use -c to print only how many lines matched, instead of the lines themselves. You will see a single number." "grep -c a file2.txt" || return 0  # count option
    run_example 4 "Use -v to flip the search: it prints the lines that do NOT contain the pattern. Think of it as the opposite of a normal search." "grep -v a file2.txt" || return 0  # invert option
    run_example 5 "The ^ symbol means 'at the start of the line'. This lists only the plants whose name begins with a letter from a to m, and -n adds line numbers." "grep -n '^[a-m]' file3.txt" || return 0  # anchor
    quiz_intro                                                                    # announce the quick check
    quiz_question 1 "What does grep -v a file2.txt print?" "Only the lines that contain the letter a" "Only the lines that do not contain the letter a" "The number of lines containing a" "b" "-v inverts the match, so you get every line that lacks the pattern." || return 0   # quiz question 1
    quiz_question 2 "What would grep -c a file2.txt show on screen?" "A single number: how many lines contain a" "All lines containing a, with line numbers" "All lines that do not contain a" "a" "-c counts matching lines and prints just that count instead of the lines." || return 0   # quiz question 2
    lesson_keypoints "grep PATTERN FILE prints matching lines" "-i ignores case, -v inverts, -c counts, -n numbers" "^ anchors a pattern to the start of a line"                 # things to remember
    lesson_outro                                                                  # closing message
}                                                                                 # end of lesson_tp_grep

lesson_tp_wc() {                                                                  # lesson for wc
    lesson_intro "wc" "wc stands for word count. It reports how many lines, words and characters a file holds. You can ask for just one of those numbers with an option."  # overview
    run_example 1 "Run wc on its own to get three numbers (lines, words, bytes) followed by the file name." "wc file2.txt" || return 0  # plain form
    run_example 2 "The -l option counts only lines. Since each animal sits on its own line, this tells you how many animals there are." "wc -l file2.txt" || return 0  # lines option
    run_example 3 "Pipe (|) the output of grep into wc -l to count matches. The pipe hands grep's output straight to wc as its input." "grep a file3.txt | wc -l" || return 0  # pipe
    quiz_intro                                                                    # announce the quick check
    quiz_question 1 "What does wc -l file2.txt tell you?" "How many words the file has" "How many lines the file has" "How many characters the file has" "b" "-l counts lines only; words use -w and characters use -m or -c." || return 0   # quiz question 1
    quiz_question 2 "In grep a file3.txt | wc -l, what does the pipe do?" "Saves grep's output into a file named wc" "Sends grep's output to wc as its input" "Runs wc first and grep second on the file" "b" "A pipe connects the output of the left command to the input of the right one, so wc counts the lines grep found." || return 0   # quiz question 2
    lesson_keypoints "wc shows lines, words and bytes; -l gives lines only" "Pipe a command into wc -l to count its output lines"                 # things to remember
    lesson_outro                                                                  # closing message
}                                                                                 # end of lesson_tp_wc

lesson_tp_sort() {                                                                # lesson for sort and uniq
    lesson_intro "sort" "sort prints the lines of a file in alphabetical order. Options reverse the order or sort numbers properly. Its partner uniq collapses repeated lines, but only when they sit next to each other, so we sort first."  # overview
    run_example 1 "Sort the plant list alphabetically. The file itself is not changed, only the screen output is." "sort file3.txt" || return 0  # plain form
    run_example 2 "Add -r to reverse the order, so the list runs from Z back to A." "sort -r file3.txt" || return 0  # reverse option
    run_example 3 "Build a list with a repeat, sort it, then let uniq -c count each distinct line. The number in front is how often it appeared." "printf 'b\\na\\nb\\n' | sort | uniq -c" || return 0  # sort plus uniq
    run_example 4 "Sorting words and sorting numbers differ. With -n the numbers are compared by value, so 9 comes before 10 and 100. Without -n, sort would put 10 and 100 before 9." "printf '10\\n9\\n100\\n' | sort -n" || return 0  # numeric sort
    quiz_intro                                                                    # announce the quick check
    quiz_question 1 "Why do we run sort before uniq -c?" "uniq only collapses repeated lines that are next to each other" "uniq cannot read text without sort" "sort makes the counts bigger" "a" "uniq compares each line with the one before it, so equal lines must be neighbours, which sorting guarantees." || return 0   # quiz question 1
    quiz_question 2 "What does sort -n do that plain sort does not?" "It removes duplicate lines" "It numbers every output line" "It sorts numbers by their value" "c" "-n compares lines as numbers, so 9 sorts before 10 instead of after it as text." || return 0   # quiz question 2
    lesson_keypoints "sort orders lines; -r reverses, -n sorts numbers by value" "sort | uniq -c counts how often each line appears"                 # things to remember
    lesson_outro                                                                  # closing message
}                                                                                 # end of lesson_tp_sort

lesson_tp_cut() {                                                                 # lesson for cut
    lesson_intro "cut" "cut slices a column out of every line. You tell it the character that separates the columns (the delimiter) and which field number you want. A tiny comma-separated file called pets.csv is prepared for you to work on."  # overview
    prepare_lines pets.csv "lion,cat" "duck,bird"                                 # make the small comma-separated file used below
    run_example 1 "pets.csv has two columns separated by commas. -d, tells cut that the comma is the separator, and -f1 keeps field 1, so you should see lion and duck." "cut -d, -f1 pets.csv" || return 0  # field option
    run_example 2 "Ask for -f2 to get the second column instead. You should see cat and bird." "cut -d, -f2 pets.csv" || return 0  # second field
    run_example 3 "With -c you pick characters by position instead. Here -c1-3 keeps the first three letters of each animal." "cut -c1-3 file2.txt" || return 0  # character option
    quiz_intro                                                                    # announce the quick check
    quiz_question 1 "In cut -d, -f2 pets.csv, what does -d, mean?" "Delete the commas" "The columns are separated by commas" "Display two columns" "b" "-d sets the delimiter, the character that separates columns; here it is a comma." || return 0   # quiz question 1
    quiz_question 2 "What does -f2 select?" "The first two lines of the file" "The second character of each line" "The second column (field) of each line" "c" "-f picks fields by number, so -f2 keeps the second column." || return 0   # quiz question 2
    lesson_keypoints "cut -d SEP -f N takes column N split by SEP" "cut -c picks characters by position"                 # things to remember
    lesson_outro                                                                  # closing message
}                                                                                 # end of lesson_tp_cut

lesson_tp_tr() {                                                                  # lesson for tr
    lesson_intro "tr" "tr translates or deletes single characters. It only reads from standard input, never from a file name, so you feed it with < or with a pipe."  # overview
    run_example 1 "Turn every small letter into a capital. The < sends file2.txt into tr as its input." "tr a-z A-Z < file2.txt" || return 0  # translate
    run_example 2 "Use -d to delete characters. Here every vowel is removed from the plant names." "tr -d aeiou < file3.txt" || return 0  # delete option
    run_example 3 "Use -s to squeeze a run of repeated letters into a single one. The pipe feeds a word with doubled letters into tr, and every run of e or o shrinks to one letter." "printf 'heeelloooo\n' | tr -s eo" || return 0  # squeeze option
    quiz_intro                                                                    # announce the quick check
    quiz_question 1 "Why does tr a-z A-Z file2.txt not work?" "tr cannot change letters" "The range a-z is not allowed" "tr only reads standard input, not file names" "c" "tr never opens files itself, so you must feed it with < file or a pipe." || return 0   # quiz question 1
    quiz_question 2 "What does tr -d aeiou do to its input?" "Replaces vowels with spaces" "Deletes every vowel" "Deletes every line with a vowel" "b" "-d removes each listed character from the text, leaving the rest." || return 0   # quiz question 2
    lesson_keypoints "tr works on single characters and reads only stdin" "-d deletes characters, -s squeezes repeats"                 # things to remember
    lesson_outro                                                                  # closing message
}                                                                                 # end of lesson_tp_tr

lesson_tp_sed() {                                                                 # lesson for sed
    lesson_intro "sed" "sed is a stream editor: it reads text, changes it by rules and prints the result. Its most famous rule is s/old/new/ which substitutes text. The original file stays untouched unless you use -i."  # overview
    prepare_copy file2.txt copy.txt                                               # fresh copy for the in-place edit example
    run_example 1 "Replace the letter a with a capital A. Without the g flag only the first a on each line changes." "sed 's/a/A/' file2.txt" || return 0  # basic substitution
    run_example 2 "Add the g flag to change every a on a line, not just the first." "sed 's/a/A/g' file2.txt" || return 0  # global flag
    run_example 3 "The -n option hides normal output, and 2,4p prints only lines 2 to 4. You see exactly three lines." "sed -n '2,4p' file3.txt" || return 0  # line range
    run_example 4 "The -i option edits a file in place, and 1d deletes its line 1. We use copy.txt so file2.txt stays safe. wc -l then shows 9 lines instead of 10." "sed -i 1d copy.txt && wc -l copy.txt" || return 0  # in-place edit
    quiz_intro                                                                    # announce the quick check
    quiz_question 1 "What is the difference between s/a/A/ and s/a/A/g?" "The g version changes every a on a line, not just the first" "The g version also edits the file itself" "The g version ignores capital letters" "a" "g means global: without it sed replaces only the first match on each line." || return 0   # quiz question 1
    quiz_question 2 "What does sed -n '2,4p' file3.txt print?" "Everything except lines 2 to 4" "Only lines 2 to 4" "The whole file, with lines 2 to 4 twice" "b" "-n turns off automatic printing and p prints only the chosen lines, here 2 to 4." || return 0   # quiz question 2
    lesson_keypoints "s/old/new/ replaces text; add g for all matches on a line" "-n with p prints chosen lines; d deletes; -i edits the file"                 # things to remember
    lesson_outro                                                                  # closing message
}                                                                                 # end of lesson_tp_sed

lesson_tp_awk() {                                                                 # lesson for awk
    lesson_intro "awk" "awk is a small programming language for text that is split into columns. Inside the curly braces you say what to do with each line, and it keeps track of line numbers (NR) and column counts (NF) for you."  # overview
    prepare_lines pets.csv "lion,cat" "duck,bird"                                 # make the small comma-separated file used below
    run_example 1 "Print the line number NR next to the first column of each line. You get a numbered list of animals." "awk '{print NR, \$1}' file2.txt" || return 0  # NR and field
    run_example 2 "Use -F, to tell awk that columns are separated by commas, then print column 2. Here \$2 means the second column, so you should see cat and bird." "awk -F, '{print \$2}' pets.csv" || return 0  # custom separator
    run_example 3 "An END block runs after the last line. Here NR holds the total line count, so it prints one number." "awk 'END{print NR}' file3.txt" || return 0  # END block
    run_example 4 "An awk program can start with a condition. Only lines whose second column equals bird run the print, so you should see just duck." "awk -F, '\$2==\"bird\" {print \$1}' pets.csv" || return 0  # condition
    quiz_intro                                                                    # announce the quick check
    quiz_question 1 "In awk, what does \$1 stand for?" "The first line of the file" "The first column of the current line" "The number 1" "b" "\$1 is the first field (column) of whichever line awk is working on; \$0 would be the whole line." || return 0   # quiz question 1
    quiz_question 2 "What does awk 'END{print NR}' file3.txt print?" "Nothing, END is not allowed" "The first line number" "The total number of lines" "c" "NR counts lines as they are read, so after the last line it holds the total." || return 0   # quiz question 2
    lesson_keypoints "\$1, \$2 ... are columns; NR is the line number, NF the column count" "-F sets the separator; a condition before { } filters lines"                 # things to remember
    lesson_outro                                                                  # closing message
}                                                                                 # end of lesson_tp_awk

lesson_tp_head() {                                                                # lesson for the head command
    lesson_intro "head" "head prints the top of a file and then stops. By default you get the first 10 lines, which makes it a handy way to peek at a big data file without flooding the screen."  # overview
    run_example 1 "With no options head shows up to 10 lines. Our animal list has exactly 10, so here you see all of them." "head file2.txt" || return 0  # plain form
    run_example 2 "The -n option chooses how many lines you want. This shows just the first 3 plants." "head -n 3 file3.txt" || return 0  # line count option
    run_example 3 "head also works at the end of a pipe. Here sort puts the animals in order first, and head keeps only the first 2 of the sorted list." "sort file2.txt | head -n 2" || return 0  # pipe into head
    quiz_intro                                                                    # announce the quick check
    quiz_question 1 "How many lines does head show when you give it no options?" "Up to 10 lines" "Only 1 line" "The whole file" "a" "By default head prints the first 10 lines and then stops, even if the file is longer." || return 0   # quiz question 1
    quiz_question 2 "What does sort file2.txt | head -n 2 print?" "The first two lines of the unsorted file" "The last two lines of the sorted list" "The first two lines of the sorted list" "c" "sort runs first and hands the ordered list to head, which keeps only the top two lines." || return 0   # quiz question 2
    lesson_keypoints "head shows the top of a file, 10 lines by default" "head -n N chooses how many lines; it also works after a pipe"                 # things to remember
    lesson_outro                                                                  # wrap up the lesson
}                                                                                 # end of lesson_tp_head

lesson_tp_tail() {                                                                # lesson for the tail command
    lesson_intro "tail" "tail is the mirror image of head: it prints the bottom of a file. It is often used to check the newest lines at the end of a log or results file."  # overview
    run_example 1 "The -n 2 option prints only the last two animals in the file." "tail -n 2 file2.txt" || return 0  # last lines
    run_example 2 "A plus sign changes the meaning: -n +8 means start at line 8 and print everything from there to the end, so you get lines 8, 9 and 10." "tail -n +8 file3.txt" || return 0  # start from a line
    run_example 3 "tail also works at the end of a pipe. Sort the plants alphabetically, then tail -n 1 keeps only the very last one, the plant that comes last in the alphabet." "sort file3.txt | tail -n 1" || return 0  # pipe into tail
    quiz_intro                                                                    # announce the quick check
    quiz_question 1 "What does tail -n 2 file2.txt print?" "The first two lines" "The last two lines" "Line number 2 only" "b" "tail shows the end of a file, and -n 2 asks for two lines." || return 0   # quiz question 1
    quiz_question 2 "What does tail -n +8 file3.txt mean?" "Print the last 8 lines" "Start at line 8 and print to the end" "Skip the last 8 lines" "b" "With a plus sign the number is a starting line, not a count." || return 0   # quiz question 2
    lesson_keypoints "tail shows the end of a file; -n sets how many lines" "tail -n +N starts printing at line N"                 # things to remember
    lesson_outro                                                                  # wrap up the lesson
}                                                                                 # end of lesson_tp_tail

# ---------------------------------------------------------------------------   # section divider
# Topic D: File permissions                                                     # topic name
# ---------------------------------------------------------------------------   # section divider

topic_permissions() {                                                           # entry function for the permissions topic
    local -a items=(                                                            # list of "command|description" menu entries
        "ls|Shows the permission letters of files and folders"                  # reading permissions
        "chmod|Changes who may read, write or run a file"                       # changing permissions
        "umask|Shows the default permissions of new files"                      # default permissions
        "stat|Shows detailed information about one file"                        # detailed info
        "id|Shows your user name and the groups you belong to"                  # users and groups
    )                                                                           # end of the items list
    command_menu "File permissions" "perm" "${items[@]}"                        # show the menu and run the chosen lesson
}                                                                               # end of topic_permissions

lesson_perm_ls() {                                                              # lesson: reading permissions with ls
    lesson_intro "ls" "Every file has three sets of permissions: for its owner (user), for its group and for everybody else (others). Each set can allow r (read), w (write) and x (execute). The long listing ls -l prints them as ten characters at the start of each line. Note that changing owners with chown, or adding users with useradd and groupadd, needs administrator (root) rights, so we do not practise those here."   # overview
    run_example 1 "The long format shows the permissions first. Read the line from the left: a dash means a normal file, then come three letters each for owner, group and others, followed by the owner and group names." "ls -l file2.txt" || return 0   # plain long listing
    run_example 2 "For a folder, a plain ls -l would list its contents. Adding the d option (-ld) shows the folder itself instead, and its first character will be d for directory." "ls -ld dir1" || return 0   # directory itself
    run_example 3 "Here we list both a file and a folder in one go. Compare their first characters and see how the folder usually has an x for owner, group and others." "ls -ld file2.txt dir2" || return 0   # compare file and folder
    run_example 4 "Listing a folder shows the permissions of every item inside it, so you can check a whole folder at a glance. Here we look inside dir2." "ls -l dir2" || return 0   # permissions inside a folder
    quiz_intro                                                                  # start the quick check
    quiz_question 1 "A listing starts with -rwxr-x---. Who may run (execute) this file?" "Only the owner" "The owner and the group" "Everybody" "b" "The first dash means a normal file, then rwx is the owner, r-x the group (x = execute) and --- others, so owner and group can run it." || return 0   # quiz question 1
    quiz_question 2 "What does the first character d in drwxr-xr-x tell you?" "The item is a directory (folder)" "The item is deleted" "The item is a data file" "a" "The first character gives the type: a dash is a normal file and d is a directory." || return 0   # quiz question 2
    lesson_keypoints "Ten characters: type, then rwx for owner, group, others" "The first character is - for a file and d for a directory" "Use ls -ld to see a folder itself, not its contents"   # things to remember
    lesson_outro                                                                # close the lesson
}                                                                               # end of lesson_perm_ls

lesson_perm_chmod() {                                                           # lesson: chmod
    lesson_intro "chmod" "The chmod command changes the permissions of a file. You can describe the change with letters (who: u, g, o or a; operator: +, - or =; permission: r, w, x) or with an octal number where r is 4, w is 2 and x is 1, added up for owner, group and others. The examples work on a practice copy called secret.txt, prepared for you, so your real files stay untouched."   # overview
    prepare_copy file2.txt secret.txt                                             # fresh practice copy whose permissions we will change
    run_example 1 "The symbolic form u=rw,go= gives the owner read and write, and gives the group and others nothing. The listing afterwards should show rw------- at the start." "chmod u=rw,go= secret.txt && ls -l secret.txt" || return 0   # symbolic with =
    run_example 2 "Here the plus sign adds a permission. The letters g and o together add read-only access for the group and others, so you should see rw-r--r-- afterwards." "chmod go+r secret.txt && ls -l secret.txt" || return 0   # symbolic with +
    run_example 3 "Octal notation does the same job with three digits. 7 means 4+2+1 (rwx) and 5 means 4+1 (r-x), so 755 gives the owner everything and the others read and execute." "chmod 755 secret.txt && ls -l secret.txt" || return 0   # octal 755
    run_example 4 "The minus sign removes a permission. go-r takes read away from the group and others. After the 755 above, rwxr-xr-x becomes rwx--x--x: only the r letters for group and others disappear." "chmod go-r secret.txt && ls -l secret.txt" || return 0   # remove with go-r
    run_example 5 "A script needs the execute permission before you can run it. This creates a one-line script, adds x for the owner with u+x, then runs it with ./ in front of its name." "printf 'echo hello\n' > hi.sh && chmod u+x hi.sh && ./hi.sh" || return 0   # make a script executable
    quiz_intro                                                                  # start the quick check
    quiz_question 1 "Which command gives rw-r--r-- as the permissions of a file?" "chmod 755 file" "chmod 644 file" "chmod 600 file" "b" "6 is 4+2 (rw), and 4 is r only, so 644 means owner rw, group r and others r." || return 0   # quiz question 1
    quiz_question 2 "What does chmod go-w notes.txt do?" "Adds write permission for group and others" "Removes write permission from the owner" "Removes write permission from group and others" "c" "The letters g and o name group and others, and the minus sign takes the listed permission (w) away from them." || return 0   # quiz question 2
    lesson_keypoints "Octal: r is 4, w is 2, x is 1, added up for owner, group, others" "Symbolic: who (u g o a), operator (+ - =), then the letters" "A script needs x before ./script will run"   # things to remember
    lesson_outro                                                                # close the lesson
}                                                                               # end of lesson_perm_chmod

lesson_perm_umask() {                                                           # lesson: umask
    lesson_intro "umask" "When you create a new file, the system decides its starting permissions using a setting called the umask. It works as a mask that takes permissions away from the defaults. You can look at it without changing anything."   # overview
    prepare_remove mine.txt theirs.txt                                            # new files only get the umask when they are created fresh
    run_example 1 "Typing umask alone prints your current mask as a number, often 0022 or 0002. Those digits are the permissions that will be removed from new files." "umask" || return 0   # show the mask
    run_example 2 "The -S option prints the same setting in readable letters, showing which permissions new files and folders may receive for user, group and other." "umask -S" || return 0   # symbolic umask
    run_example 3 "A umask only lasts inside the shell where you set it, so this is safe to try. With 077 a new file is private, which you should see as rw------- in the listing." "umask 077 && touch mine.txt && ls -l mine.txt" || return 0   # new file with strict mask
    run_example 4 "With the usual 022 mask a new file is readable by everybody but writable only by you. This creates a file under that mask so you can compare it with the 077 result." "umask 022 && touch theirs.txt && ls -l theirs.txt" || return 0   # new file with 022
    quiz_intro                                                                  # start the quick check
    quiz_question 1 "With a umask of 022, what happens to the permissions of new files?" "Group and others lose write permission" "Everybody loses read permission" "The owner loses write permission" "a" "The 2 in the group and others digits removes w, so a new file normally becomes rw-r--r--." || return 0   # quiz question 1
    quiz_question 2 "Why does a new file not get the x permission automatically?" "Because umask adds x to every file" "Because files start without x, and the umask only takes permissions away" "Because x only exists for folders" "b" "New files start from rw-rw-rw- and the mask can only remove permissions, so you must add x yourself with chmod." || return 0   # quiz question 2
    lesson_keypoints "The umask lists permissions that are taken away from new items" "umask 022 gives new files rw-r--r--" "umask -S shows the setting in letters"   # things to remember
    lesson_outro                                                                # close the lesson
}                                                                               # end of lesson_perm_umask

lesson_perm_stat() {                                                            # lesson: stat
    lesson_intro "stat" "The stat command prints everything the system knows about a file, including its size, owner, group and permissions. With the -c option you choose exactly which details to print, which is handy for checking permissions in both letter and number form."   # overview
    prepare_copy file2.txt copy.txt                                               # fresh copy for the chmod plus stat example
    run_example 1 "Plain stat gives a full report. Look for the Access line, which shows the permissions as an octal number and as letters, followed by the owner and group." "stat file2.txt" || return 0   # full report
    run_example 2 "The -c option takes a format. Here %A is the permissions in letters, %a is the octal number and %n is the file name, so you get one tidy line." "stat -c '%A %a %n' file2.txt" || return 0   # permissions letters and octal
    run_example 3 "Other format codes show who owns the file: %U is the owner name and %G is the group name." "stat -c '%U %G %n' file2.txt" || return 0   # owner and group
    run_example 4 "Combine chmod and stat to see the letters and the number change together. This sets copy.txt to 640 and prints both forms: rw-r----- and 640." "chmod 640 copy.txt && stat -c '%A %a %n' copy.txt" || return 0   # chmod then stat
    quiz_intro                                                                  # start the quick check
    quiz_question 1 "In the output of stat -c '%a' file, what does a result of 640 mean?" "Owner rw, group r, others nothing" "Owner r, group rw, others nothing" "Owner rwx, group r, others nothing" "a" "6 is rw for the owner, 4 is r for the group and 0 means no access for others." || return 0   # quiz question 1
    quiz_question 2 "Which stat format code prints the permissions as letters like -rw-r--r--?" "%a" "%U" "%A" "c" "%A prints the letter form, while %a is the octal number and %U is the owner name." || return 0   # quiz question 2
    lesson_keypoints "stat -c lets you pick exactly which details to print" "%A is permission letters, %a is the octal number" "%U and %G show the owner and group names"   # things to remember
    lesson_outro                                                                # close the lesson
}                                                                               # end of lesson_perm_stat

lesson_perm_id() {                                                              # lesson: id
    lesson_intro "id" "Permissions are given to the owner, to a group and to others, so it helps to know who you are. The id command shows your user name and the groups you belong to. Creating users and groups (useradd, groupadd) needs administrator rights, so here we only look at your own account."   # overview
    run_example 1 "Plain id prints your user number and name, your main group, and every group you are a member of." "id" || return 0   # full identity
    run_example 2 "With the -gn options, id prints just the name of your main group, which is the group given to files you create." "id -gn" || return 0   # group name only
    run_example 3 "The groups command lists the names of all groups you belong to. Any of them can be the group in the middle set of permission letters." "groups" || return 0   # list groups
    run_example 4 "Using -un prints just your user name, the name that appears as owner when you create files." "id -un" || return 0   # user name only
    quiz_intro                                                                  # start the quick check
    quiz_question 1 "Which command prints only the name of your main group?" "id -gn" "id -un" "groups -a" "a" "In id, -g selects the main group and -n shows its name instead of a number, while -un would show the user name." || return 0   # quiz question 1
    quiz_question 2 "Why is it useful to know your groups when reading permissions?" "Groups decide how fast files open" "Groups are only used for folders" "Groups decide the middle rwx set that may apply to you" "c" "If you are in a file's group, the group set of letters (the middle three) controls what you may do." || return 0   # quiz question 2
    lesson_keypoints "id shows your user name and groups" "The group of a file is matched against the groups you belong to"   # things to remember
    lesson_outro                                                                # close the lesson
}                                                                               # end of lesson_perm_id

# ------------------------------------------------------------------------------  # section banner
# SECTION 8: PROGRAM START                                                        # section title
# ------------------------------------------------------------------------------  # section banner

trap 'printf "\n"; quit_tutorial' INT                                             # Ctrl+C ends the tutorial politely instead of crashing
setup_workdir                                                                     # steps 1 and 2: practice folder and example files
show_help                                                                         # explain how the tutorial works before the first menu
main_menu                                                                         # steps 3 to 6: menus and lessons

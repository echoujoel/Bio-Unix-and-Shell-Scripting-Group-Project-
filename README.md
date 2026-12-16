# Bio-Unix-and-Shell-Scripting-Group-Project

## Overview

`bash_tutorial.sh` is an interactive tutorial that teaches beginners the basics of the bash command line. It runs completely offline in a terminal. You pick a topic, pick a command, read a short explanation, type the exact command you are shown, and see its real output. The script was written for the group project of MSB7103 Bio-Unix and Shell Scripting (lecturer: Hakiimu Kawalya).

## Group members (Group 10)

| Name           | Student No.    | Registration No. | Email          |
|----------------|----------------|------------------|----------------|
| Echou Joel | 2600723457 | 2026/HD07/23457U | echoujoel562@gmail.com |
| Torach Calvin Richie | 2600723501 | 2026/HD07/23501U | tora4cr@gmail.com |
| Barasa Polly | 2600723454 | 2026/HD07/23454U | barasapolly@gmail.com |

The same details must also be filled in the header comment at the top of `bash_tutorial.sh`.

## Requirements

- bash 4 or newer and the usual GNU coreutils (`ls`, `cp`, `timeout`, `stat` and so on).
- Linux, macOS with bash 4+ installed (the bash that ships with macOS is too old), or Windows through WSL or Git Bash.
- No internet connection and nothing to install.

Note for Windows users: the `chmod` lessons may not show any permission changes on Windows-mounted drives (for example `/mnt/c` in WSL). Run the tutorial from your Linux home folder instead.

## How to run

```bash
chmod +x bash_tutorial.sh
./bash_tutorial.sh
```

or, without changing permissions:

```bash
bash bash_tutorial.sh
```

## Learning flow

1. The tutorial asks for a name for your practice folder. It creates the folder if needed and moves into it.
2. It silently creates the example files (the script prints nothing here; the tree below is just for reference):
   ```
   file1.txt   (empty)
   file2.txt   (ten animal names)
   file3.txt   (ten plant names)
   dir1/       (empty)
   dir2/
   └── file3.txt
   ```
3. The main menu offers four topics.
4. Choosing a topic opens a command menu with the commands for that topic.
5. Choosing a command starts a lesson made of several examples. For each example you read the explanation, type the exact command shown, and see the real output.

Words you can type at each level:

| Level         | You can type                                   |
|---------------|------------------------------------------------|
| Main menu     | `1`-`4`, `q` / `quit`                          |
| Command menu  | a command number, `b` / `back`, `q` / `quit`   |
| Inside a lesson | `hint`, `skip`, `back`, `quit`               |

Anything else (an empty line, a wrong number, a command that does not match the example) shows a message starting with `Oops:` and asks again. The tutorial never crashes on bad input.

## Topics and commands

| Topic                                  | Commands                                                  | Examples |
|----------------------------------------|-----------------------------------------------------------|---------:|
| 1. The Linux file system and file paths | `pwd`, `ls`, `cd`, `find`, `realpath`                    | 21       |
| 2. Manipulating files and directories  | `mkdir`, `touch`, `cp`, `mv`, `rm`, `cat`                 | 19       |
| 3. Text processing                     | `grep`, `head`, `tail`, `wc`, `sort`, `cut`, `tr`, `sed`, `awk` | 27 |
| 4. File permissions                    | `ls`, `chmod`, `umask`, `stat`, `id`                      | 17       |

That is 25 commands in total and 84 examples (each `run_example` call is one example).

## Safety notes

- A command is only run if what you type matches the example shown. Nothing else is ever executed.
- Commands run in a subshell inside the practice folder, with no standard input and a 15 second timeout. A `cd` in an example cannot move the tutorial itself, and a command that waits for input cannot freeze it.
- A deny-list blocks risky commands (for example `sudo`, `mkfs`, `dd`, `curl`, `wget`, and `rm -rf` on `/`, `~` or `*`).
- Lessons only create, change or delete files that they make themselves. The original example files are left alone.
- Each time a command menu is shown, the script silently re-creates any example file or folder that is missing and gives the owner back read/write access to them.

## Testing

A non-interactive smoke test feeds scripted input to the tutorial and checks the menus, the silent set-up, the handling of invalid input and a full walkthrough of the lessons:

```bash
bash tests/smoke_test.sh
```

You can also check the syntax and style of the script:

```bash
bash -n bash_tutorial.sh
shellcheck bash_tutorial.sh
```

## Project layout

```
.
├── bash_tutorial.sh      the tutorial script
├── README.md             this file
├── .gitignore
└── tests/
    └── smoke_test.sh     non-interactive smoke test
```

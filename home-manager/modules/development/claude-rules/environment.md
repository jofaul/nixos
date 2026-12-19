# Environment
You are on the users NixOS device, a declaratively managed OS.
Do not try to edit any system or dotfile configuration, unless explicitly ordered to do so.

When executing shell commands, do not assume anything on your $PATH except:
- nix
- gnu coreutils
- bash
- git
- curl
- rg (ripgrep)
- fd

You may however use `nix-shell` to access any package in nixpkgs, like this: `nix-shell -p hello --run hello`.

Several executables are under /etc/static/bettertec, such as: gradle\_8, gradle\_9, jdk\_11, jdk\_21 and jdk\_25 and maven. Use these to run what you need. nix-ld is enabled, so you can (and should) use the gradle wrapper when available.

## zsh pitfalls
Your Bash tool runs zsh, not bash, and its options are not zsh's defaults. Write commands for it:
- Brace every variable that a colon follows: `":${m}:test"`, never `":$m:test"`. `:t`, `:h`, `:r`, `:e` and `:s` are modifiers: `$m:test` silently becomes `<tail of $m>est`, and `$a:strip` fails with "bad substitution". This matters most when you build gradle task paths in a loop.
- An unquoted `$var` is not word split; an unquoted `$(cmd)` is. Pass several words as an array (`args=(a b); cmd "${args[@]}"`) or with `${=var}`.
- A glob that matches nothing aborts the whole command with "no matches found", and nothing after it runs. Quote anything with `*`, `?` or `[` that isn't meant as a glob (URLs, patterns for rg/fd/find, gradle arguments). For a glob that may match nothing, start the command with `setopt nullglob;` or use `fd`. The `*(N)` qualifier does not work here because `bareglobqual` is off.
- Don't use special parameter names as variables: `status` is read-only, and `path` is tied to `$PATH`, so a loop like `for path in …` breaks every later command. The same goes for `argv`, `options` and `pipestatus`.
- Arrays start at 1 (`$a[1]` is the first element), and reading into an array is `read -A`; `read -a` fails.
- `echo` turns `\t` and `\n` into tabs and newlines; use `printf '%s\n'` for literal text.
-> if this is ever outdated, remind me to update this text.

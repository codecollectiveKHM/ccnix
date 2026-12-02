# Students: projects on the lab computers

Log in as `alle`, open a terminal, run `lab`. Nothing gets installed on the computer: every project
brings its own tools, and they load when you `cd` into its folder.

| You want to                         | Run                                                                                                        |
| ----------------------------------- | ---------------------------------------------------------------------------------------------------------- |
| Follow a tutorial                   | `lab clone <git link>` (GitHub, GitLab, Codeberg...), then skip its `git clone`, `cd` and venv/conda steps |
| Start from scratch                  | `lab new` (Python, R/C++/CUDA, conda-style, or blank)                                                      |
| Get back to your work               | `lab open`                                                                                                 |
| Run something that needs `sudo apt` | `lab box`: your own Ubuntu, kept between sessions, `~/projects` inside                                     |
| See who holds the GPU               | `lab gpu`                                                                                                  |
| Leave                               | `lab logout`, then log out of the desktop                                                                  |

What works as written in tutorials: `pip install`, `uv`, `npm`, `docker`/`docker compose`
(GPU: `--device nvidia.com/gpu=all`). Rust, Go and R projects get their compiler
automatically. dnf/pacman/brew steps: use the apt equivalent in `lab box`.

Know conda? Pick "conda-style": the project's environment is `./env`, `cd` activates it (skip
`conda activate`), and `conda install`, `conda env export`, `pip install` work as usual. Avoid
`conda create -n`: named environments are shared by everyone on the account.

Editor: VSCodium (`codium .` inside a project) picks up the project's tools through direnv.

The account is shared: your projects live in `~/projects/<your name>/`, and logins (GitHub, Google,
VSCodium, browsers) are cleared at every reboot and by `lab logout`, so sign in again each session.

## Admin

- Module: `modules/nixos/features/student-env.nix` (`myModules.system.studentEnv`); script: `static/lab/lab.sh`.
- Tutorial asks for `apt install libfoo`: add the library to the module's `programs.nix-ld.libraries`.
- New login to clear between students: add its path to `wipe` in the module.
- The desktop cheatsheet is `static/labguide/nix-commands.json` (old Nix-oriented one: `.bak`).
- Under the hood: uv (Python), pixi (conda-forge, Rust/Go/R), micromamba (conda-style). Boxes keep what students install and grow on disk: `distrobox list`, `distrobox rm <name>` each semester.

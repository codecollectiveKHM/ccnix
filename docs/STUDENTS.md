# Students: projects on the lab computers

Log in as `alle`, open a terminal, run `lab`. Nothing gets installed on the computer: every project
brings its own tools, and they load when you `cd` into its folder.

| You want to | Run |
|---|---|
| Follow a tutorial | `lab clone <git link>` (GitHub, GitLab, Codeberg...), then skip its `git clone`, `cd` and venv/conda steps |
| Start from scratch | `lab new` (Python with uv, pixi for R/C++/CUDA, or blank) |
| Get back to your work | `lab open` |
| Run something that needs `sudo apt` | `lab box`: your own Ubuntu, kept between sessions, `~/projects` inside |
| See who holds the GPU | `lab gpu` |
| Leave | `lab logout`, then log out of the desktop |

What works as written in tutorials: `pip install`, `uv`, `pixi`, `npm`, `docker`/`docker compose`
(GPU: `--device nvidia.com/gpu=all`). Rust, Go and R projects get their compiler through pixi
(`pixi add <package>` for more). dnf/pacman/brew steps: use the apt equivalent in `lab box`.

The account is shared: your projects live in `~/projects/<your name>/`, and logins (GitHub, Claude,
browsers) are cleared at every reboot and by `lab logout`, so sign in again each session.

## Admin

- Module: `modules/nixos/features/student-env.nix` (`myModules.system.studentEnv`); script: `static/lab/lab.sh`.
- Tutorial asks for `apt install libfoo`: add the library to the module's `programs.nix-ld.libraries`.
- New login to clear between students: add its path to `wipe` in the module.
- Boxes keep what students install and grow on disk: `distrobox list`, `distrobox rm <name>` each semester.

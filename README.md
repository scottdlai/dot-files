# Backup for configuration (start with .) files

Currently included `init.vim`, `.zshrc`, and `Gruvbox` themes for MacOS Terminal.app

## New machine

For Apple silicon Macs:

```sh
git clone https://github.com/scottdlai/dot-files.git ~/workspace/dot-files
cd ~/workspace/dot-files
./setup.sh
```

This installs the packages in `Brewfile`, symlinks the configs, and sets up node, python, ruby, nvim and the
coding agents. It is safe to re-run. Run a single step with e.g. `./setup.sh links`; `./setup.sh --help` lists them.

# awake

**Close your MacBook, and let it keep working.** One word to keep a Mac awake, even with the lid closed. One word to let it sleep again.

```bash
awake on       # stays awake, lid open or closed
awake off      # sleeps as usual
awake          # which one is it?
```

macOS has `caffeinate`, but a MacBook still sleeps when you close it. `awake` also turns that off, and remembers to put it back. Useful for long builds, downloads, or an agent that works while you are out.

## Install

```bash
mkdir -p ~/.local/bin
curl -fsSL https://github.com/rayanhanader/awake/releases/latest/download/awake -o ~/.local/bin/awake
chmod +x ~/.local/bin/awake
```

`command not found`? Run `echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc`, then open a new terminal.

It is one short bash script, with nothing to install around it: [read it](awake) first.

## Updates

Nothing to do: once a day at most, when you use it, `awake` looks for a new version in the background and installs it. `awake update` does it now. To decide yourself, put `export AWAKE_NO_UPDATE=1` in your `~/.zshrc`.

## Good to know

- **Heat and battery.** A closed Mac that works gets warm. Plug it in, and do not leave it running hard in a bag.
- **Anyone near an open Mac can use it.** The screen no longer turns off by itself, so it may not lock by itself either. Lock it when you leave: Control-Command-Q.
- **It asks for your password**, because changing this setting (`pmset disablesleep`) needs an administrator.
- **Remember `awake off`.** Until then, the Mac does not sleep by itself, even on battery.

## Contribute

`./test.sh` uses stand-ins for the system commands, and never touches the sleep settings of your Mac. To release, change `VERSION` in `awake`, then push a tag such as `v1.1.0`.

[MIT](LICENSE)

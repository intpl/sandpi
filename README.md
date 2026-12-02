# sandpi

Motivation and blogpost here: [https://gladecki.pl/technical/sandpi/](https://gladecki.pl/technical/sandpi/)

Run the [Pi](https://github.com/earendil-works/pi) coding agent in a Podman
sandbox that lives for one session, so it can edit a repo without reaching the
rest of the machine.

## Install & usage

Clone the repo to `~/.sandpi`, link the launcher, build the image once:

```sh
git clone https://github.com/intpl/sandpi ~/.sandpi
mkdir -p ~/.local/bin
ln -sfn ~/.sandpi/sandpi ~/.local/bin/sandpi
sandpi --sandpi-build
```

`~/.local/bin` has to be on your `PATH`.

Then start it in whatever directory Pi should work in. Arguments go to Pi:

```sh
cd ~/code/some-project
sandpi
sandpi -p "summarise this repo"
sandpi --model deepseek-v4.1-flash:high

```

Two sandpi-only flags:

- `--sandpi-build` rebuilds the image instead of running it.
- `--sandpi-throwaway` overlays the workspace and adds `--no-session`, so a run
  writes nothing to the host workspace or session store. It refuses to start
  inside `~/.sandpi`, because the overlay would shadow the shared `pi-agent/`
  directory.

Pi's state (auth, sessions, settings) lives in `~/.sandpi/pi-agent/` and is
reused on the next run. Set `SANDPI_HOME` to keep it elsewhere. Inside the
container Pi sees the current directory at the same path, its own state
read-write, `~/.agents` read-only, 2 CPUs, 4 GB of RAM, and no capabilities.
A few provider keys (Anthropic, OpenAI, OpenRouter, OpenCode Zen and Go, Z.AI,
DeepSeek, Gemini, xAI) plus proxy variables are passed in; for anything else,
run `/login` inside Pi.

## What is this???

I don't trust the harness and I don't trust the model. An agent can delete
files, rewrite `~/.bashrc`, or `rm -rf` the wrong path, and models are not
deterministic, so one bad turn is a matter of when. sandpi puts the whole
agentic workflow (harness, model, shell, and whatever it runs) in a container
that sees the working directory and Pi's state, and nothing else. When Pi
exits, the container is gone.

## Security limitations

The point is containing the agent's filesystem reach, not surviving an
attacker who is already inside the sandbox.

- The workspace is mounted read-write, and anything Pi writes there outlives
  the run: git hooks, `package.json` scripts, `Makefile` targets, `.envrc`.
  Those execute outside the sandbox the next time you run `git` or `npm` on
  the host.
- `~/.sandpi/pi-agent/` is mounted read-write so Pi can keep auth and
  sessions. A bad run can read or rewrite both. `~/.agents` is mounted
  read-only, but the agent can still read it.
- With `krun` the container runs in a KVM microVM, so an escape has to get
  through the guest kernel and the hypervisor. Without it, sandpi falls back
  to Podman's default namespace isolation, which shares one kernel with the
  host. libkrun proxies the mounts and the network as your user, so the VMM
  is the soft spot, not the guest.
- Networking is unrestricted and provider keys sit in the environment, so
  anything readable in the mounts can leave the machine.
- Rootless Podman maps container root to your user, so an escape lands as
  your user. If you run Podman as root, an escape lands as root.

## Requirements

- Podman, with `krun` installed if you want the VM boundary.
- A terminal for the TUI, or `-p` and piped input for one-shot runs.

## Layout

```
~/.sandpi/
    sandpi          the launcher script (linked from ~/.local/bin/sandpi)
    Containerfile   the image (Pi, Node, and a small toolchain)
    pi-agent/       Pi's agent directory, gitignored
```

# terminal-bench-nix

External Nix flake for running `terminal-bench` from the current GitHub HEAD of
`harbor-framework/terminal-bench`.

## Usage

```bash
nix run .#tb -- --help
```

Or enter a shell with the CLI plus useful runtime tools:

```bash
nix develop
```

Then:

```bash
tb --help
```

## Example with local llama.cpp OpenAI server

```bash
export OPENAI_API_KEY=dummy

tb run \
  --dataset terminal-bench-core==head \
  --task-id hello-world \
  --agent terminus-2 \
  --model openai/local-model \
  --agent-kwarg api_base=http://localhost:8080/v1 \
  --n-concurrent 1
```

Docker must be installed/running on the host for actual Terminal-Bench task runs.

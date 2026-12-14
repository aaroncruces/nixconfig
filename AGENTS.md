# Repository instructions

## Documentation standard

- Document every change as part of the work. Update the comments and any operator instructions that describe the affected behavior, and summarize what changed, where it applies, and how it was verified in the final report.
- Give each new source or configuration file a header that explains its purpose, who imports or runs it, when it applies, and the prerequisites or external dependencies needed to use it.
- Document every logical section and nontrivial code block. Explain the intent, configuration choices, defaults, expected inputs, outputs, side effects, and failure or fallback behavior where applicable. Apply the same standard to embedded shell scripts, generated configuration, systemd units, and package derivations.
- Document functions and reusable helpers at their definition. Include the caller contract, units or accepted formats, return values, and how errors are handled. For host-specific code, identify the host guard and which settings belong to the local machine.
- Make operational details easy to find. State which deployments receive a change, when it takes effect, which commands or logs verify it, and how it can be rolled back when the procedure has distinct steps. State the limits of the verification and identify unresolved causes explicitly.
- Keep comments next to the behavior they explain. Include enough context for another maintainer to safely change the code. Prefer precise explanations of decisions and interactions over translations of individual lines.
- Preserve the distinction between active settings, commented examples, and generated or local files. Record the source template for generated configuration. Keep secret values out of documentation and example commands.

## Repository layout

- `configuration.nix` is the NixOS entry point. `system/static/` provides shared modules and local package recipes. `system/static/desktops/` contains graphical session configuration.
- `system/dynamic/` contains host policy. The `nixdev.nix` and `whitetower.nix` modules match `networking.hostName`. Local `hostname.nix`, `partitions.nix`, and `hardware-configuration.nix` are Git-ignored and supply each machine’s identity, mounts, and detected hardware.
- `system/lib/` contains reusable configuration and the NetworkManager dispatcher template used by both host modules. `user/` configures accounts, console login, shells, and the Home Manager CLI.
- Shared changes reach a machine when the revision it deploys contains the change. `master`, `nixdev`, and `whitetower` are separate Git branches. `nixos-rebuild switch` activates the configuration from the selected revision and that machine’s local files.
- `setup-nixos-configs.sh` prepares a fresh install and erases the selected disk. `initial_commands.sh` is a historical command sequence with destructive steps. `merge-branches.sh` can commit the entire working tree and push to multiple branches. Their file headers explain their scope and side effects.

## Verification

- Parse changed Nix modules with `nix-instantiate --parse` and check Bash syntax with `bash -n`. For an embedded template, validate the expanded form where substitutions affect syntax.
- When changing a module’s behavior, verify the evaluated NixOS configuration or build. Exercise the affected entry point when practical and record the checks that ran.

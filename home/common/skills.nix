{
  lib,
  pkgs,
  ...
}:

let
  # Unlike add, update --discover has no --agent flag.
  skillsConfig = pkgs.writeText "skills.config.yaml" ''
    agents:
      include: [pi]
  '';
in
{
  home.activation.agentSkills = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    (
      export PATH="${
        lib.makeBinPath [
          pkgs.nodejs_22
          pkgs.git
          pkgs.gh
          pkgs.jq
          pkgs.gnugrep
        ]
      }:$PATH"
      export SKILLS_CONFIG=${skillsConfig}
      export DISABLE_TELEMETRY=1

      if [[ -n "$DRY_RUN_CMD" ]]; then
        echo "Would list and sync global Pi skills"
        exit 0
      fi

      skills() {
        npx --yes skills@1.12.1 "$@" --global
      }

      inventory="$(skills list --json)"

      install_skills() {
        local source="$1" skill present
        local -a missing=() installed=()
        shift

        present="$(jq -er --arg source "$source" '
          [.[] | select(.source == $source and .status != "missing") | .name] | join("\n")
        ' <<< "$inventory")"

        if [[ -z "$present" ]]; then
          skills add "$source" --agent pi --skill "$@" --yes
          return
        fi

        # Discovery also restores missing tracked skills unless they were removed upstream.
        if [[ "$1" == '*' ]]; then
          skills update --source "$source" --discover --yes
          return
        fi

        for skill in "$@"; do
          if grep -Fxq -- "$skill" <<< "$present"; then
            installed+=("$skill")
          else
            missing+=("$skill")
          fi
        done

        if (( ''${#missing[@]} )); then
          skills add "$source" --agent pi --skill "''${missing[@]}" --yes
        fi
        if (( ''${#installed[@]} )); then
          skills update --source "$source" "''${installed[@]}" --yes
        fi
      }

      install_skills xavierandueza/agents '*'
      install_skills xavierandueza/loops '*'
      install_skills herdrdev/herdr herdr
      install_skills langfuse/skills '*'
      install_skills microsoft/playwright-cli playwright-cli
      install_skills readmeio/skills thermo-nuclear-code-quality-review isolated-stack
      install_skills cursor/plugins \
        create-verification-skill \
        maintain-verification-skill
      install_skills mattpocock/skills \
        diagnosing-bugs \
        domain-modeling \
        grill-with-docs \
        implement \
        prototype \
        research \
        tdd \
        to-spec \
        to-tickets \
        wayfinder \
        grilling \
        writing-for-agents
      install_skills cloudflare/security-audit-skill '*'
    )
  '';
}

{
  pkgs,
  lib,
  config,
  inputs,
  ...
}:
let
  piBolt = pkgs.callPackage ../../packages/pi-bolt.nix { inherit inputs; };

  piPackages = [
    "npm:@narumitw/pi-stamp"
    "npm:opensec-pi-subagents@0.24.2"
    "npm:pi-claude-bridge@0.13.4"
  ];

  # Hard per-response output cap. Reserve covers it, pi's 4096-token request
  # safety margin, and slack for pi's token estimate running low.
  outputLimits = rec {
    maxTokens = 32000;
    reserveTokens = maxTokens + 4096 + 8192;
  };

  mainLimits = outputLimits // {
    contextWindow = 320000;
  };

  workerLimits = outputLimits // {
    contextWindow = 175000;
  };

  # Cap model context windows for models I use
  contextLimits = {
    claude-bridge = {
      claude-opus-5-6 = mainLimits;
      claude-sonnet-5-6 = mainLimits;
      claude-haiku-5-5 = workerLimits;
    };
    openai = {
      "gpt-6.3-astra" = mainLimits;
    };
  };

  modelOverrides = lib.mapAttrs (
    _: models: lib.mapAttrs (_: limits: removeAttrs limits [ "reserveTokens" ]) models
  ) contextLimits;

  compactionOverrides = lib.concatMapAttrs (
    provider: models:
    lib.mapAttrs' (
      model: limits:
      lib.nameValuePair "${provider}/${model}" {
        inherit (limits) reserveTokens;
      }
    ) (lib.filterAttrs (_: limits: limits ? reserveTokens) models)
  ) contextLimits;

  # Pi-Bolt keeps its Bun-only extensions in a separate package overlay.
  packageSources = ''
    [.packages[]?, .piBolt.packages[]? | if type == "object" then .source else . end]
  '';
in
{
  home.packages = [ piBolt ];

  # The bridge ignores Pi's maxTokens; enforce the cap in Claude Code instead.
  home.file.".pi/agent/bin/claude-bridge" = {
    executable = true;
    text = ''
      #!${pkgs.runtimeShell}
      set -eu
      export CLAUDE_CODE_MAX_OUTPUT_TOKENS=${toString outputLimits.maxTokens}
      exec ${lib.escapeShellArg "${config.home.homeDirectory}/.local/bin/claude"} "$@"
    '';
  };

  home.file.".pi/agent/pi-stamp.json".text = builtins.toJSON {
    hourCycle = "24h";
    timeZone = "Australia/Melbourne";
    toolStamps = true;
  };

  home.file.".pi/agent/keybindings.json".text = builtins.toJSON {
    "tui.input.submit" = "ctrl+enter";
    "tui.input.newLine" = [
      "enter"
      "shift+enter"
      "ctrl+j"
    ];
  };

  home.file.".pi/agent/subagents.json".text = builtins.toJSON {
    maxConcurrent = 25;
    disableDefaultAgents = true;
    allowModelOverride = true;
  };

  # OpenSec excludes MCP from "*" because each child starts its own servers.
  home.file.".pi/agent/agents/general-purpose.md".text = ''
    ---
    description: General-purpose agent for delegated work
    extensions: ["*", "builtin:mcp"]
    prompt_mode: append
    inherit_context: false
    allowed_subagents: true
    ---
    You are a subagent working on a task delegated by your parent.
    Follow the applicable AGENTS.md instructions and your parent's brief.
    Report your findings, changes and any blockers to your parent.
    If you need clarification, return a specific question so your parent can resume you.
  '';

  # Remove the former native-provider credential. Subscription auth now belongs
  # exclusively to Claude Code; preserve OpenAI and other local credentials.
  home.activation.removePiAnthropicAuth = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${pkgs.writeShellScript "remove-pi-anthropic-auth" ''
      set -eu
      umask 077
      authFile="$HOME/.pi/agent/auth.json"
      [ -f "$authFile" ] || exit 0
      tempFile="$(${pkgs.coreutils}/bin/mktemp "$authFile.XXXXXX")"
      trap '${pkgs.coreutils}/bin/rm -f "$tempFile"' EXIT

      authJson="$(${pkgs.jq}/bin/jq \
        'if type != "object" then error("pi auth must be an object") else . end
         | del(.anthropic)' "$authFile")"
      printf '%s\n' "$authJson" > "$tempFile"
      ${pkgs.coreutils}/bin/chmod 0600 "$tempFile"
      ${pkgs.coreutils}/bin/mv -f "$tempFile" "$authFile"
    ''}
  '';

  home.activation.configurePiModel = lib.hm.dag.entryAfter [ "installPiPackages" ] ''
    settingsFile="''${HOME}/.pi/agent/settings.json"
    tempFile="$(${pkgs.coreutils}/bin/mktemp "$settingsFile.XXXXXX")"

    if ${pkgs.jq}/bin/jq \
      --argjson overrides '${builtins.toJSON compactionOverrides}' \
      '.defaultProvider = "claude-bridge"
        | .defaultModel = "claude-opus-5-6"
        | .defaultThinkingLevel = "xhigh"
        | .defaultTools = ((.defaultTools // []) - ["-codemode"])
        | if .defaultTools | any(. == "codemode" or . == "+codemode") then .
          else .defaultTools += ["+codemode"] end
        | .compaction.modelOverrides = $overrides' \
      "$settingsFile" > "$tempFile"; then
      ${pkgs.coreutils}/bin/mv "$tempFile" "$settingsFile"
    else
      ${pkgs.coreutils}/bin/rm "$tempFile"
      exit 1
    fi
  '';

  home.activation.configurePiClaudeBridge = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    bridgeFile="''${HOME}/.pi/agent/claude-bridge.json"
    mkdir -p "''${HOME}/.pi/agent"
    if [ ! -f "$bridgeFile" ]; then
      echo '{}' > "$bridgeFile"
    fi
    tempFile="$(${pkgs.coreutils}/bin/mktemp "$bridgeFile.XXXXXX")"

    if ${pkgs.jq}/bin/jq \
      --arg executable "''${HOME}/.pi/agent/bin/claude-bridge" \
      '.provider.plan = "pro"
        | .provider.longContextExtraUsage = false
        | .provider.pathToClaudeCodeExecutable = $executable
        | .askClaude.enabled = false' \
      "$bridgeFile" > "$tempFile"; then
      ${pkgs.coreutils}/bin/mv "$tempFile" "$bridgeFile"
    else
      ${pkgs.coreutils}/bin/rm "$tempFile"
      exit 1
    fi
  '';

  # models.json also holds hand-added custom models, so merge rather than own it.
  home.activation.configurePiModelLimits = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    modelsFile="''${HOME}/.pi/agent/models.json"
    mkdir -p "''${HOME}/.pi/agent"
    if [ ! -f "$modelsFile" ]; then
      echo '{}' > "$modelsFile"
    fi
    tempFile="$(${pkgs.coreutils}/bin/mktemp "$modelsFile.XXXXXX")"

    if ${pkgs.jq}/bin/jq \
      --argjson overrides '${builtins.toJSON modelOverrides}' \
      'reduce ($overrides | to_entries[]) as $p (.;
        .providers[$p.key].modelOverrides = $p.value)' \
      "$modelsFile" > "$tempFile"; then
      ${pkgs.coreutils}/bin/mv "$tempFile" "$modelsFile"
    else
      ${pkgs.coreutils}/bin/rm "$tempFile"
      exit 1
    fi
  '';

  home.activation.configurePiMcp = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    mcpFile="''${HOME}/.pi/agent/mcp.json"
    mkdir -p "''${HOME}/.pi/agent"
    if [ ! -f "$mcpFile" ]; then
      echo '{}' > "$mcpFile"
    fi
    tempFile="$(${pkgs.coreutils}/bin/mktemp "$mcpFile.XXXXXX")"

    if ${pkgs.jq}/bin/jq \
      --argjson notion '${
        builtins.toJSON {
          url = "https://mcp.notion.com/mcp";
          description = "Search, read, and update Notion workspace content";
        }
      }' \
      '.mcpServers.notion = ((.mcpServers.notion // {}) + $notion)' \
      "$mcpFile" > "$tempFile"; then
      ${pkgs.coreutils}/bin/mv "$tempFile" "$mcpFile"
    else
      ${pkgs.coreutils}/bin/rm "$tempFile"
      exit 1
    fi
  '';

  home.activation.installPiPackages = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    $VERBOSE_ARG echo "Ensuring pi packages are declared in settings.json"
    # `pi install` spawns npm, which isn't on PATH during activation.
    export PATH="${pkgs.nodejs_22}/bin:$PATH"
    mkdir -p "''${HOME}/.pi/agent/extensions"
    if [ ! -f "''${HOME}/.pi/agent/settings.json" ]; then
      echo '{}' > "''${HOME}/.pi/agent/settings.json"
    fi

    settingsFile="$HOME/.pi/agent/settings.json"
    for pkg in npm:context-mode npm:@gotgenes/pi-subagents; do
      if ${pkgs.jq}/bin/jq -e --arg pkg "$pkg" \
        '${packageSources} | any(. == $pkg or startswith($pkg + "@"))' "$settingsFile" >/dev/null; then
        ${lib.getExe piBolt} remove "$pkg"
      fi
    done

    for pkg in ${lib.escapeShellArgs piPackages}; do
      if ! ${pkgs.jq}/bin/jq -e --arg pkg "$pkg" \
        '${packageSources} | any(. == $pkg)' "$settingsFile" >/dev/null; then
        ${lib.getExe piBolt} install "$pkg" || \
          echo "WARN: pi install $pkg failed — retry on next switch" >&2
      fi
    done
  '';
}

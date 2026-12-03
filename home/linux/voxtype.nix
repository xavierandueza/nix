{ pkgs, ... }:

let
  # nixpkgs' ONNX build leaves out the Cohere Transcribe engine.
  voxtype = pkgs.voxtype-onnx.overrideAttrs (old: {
    cargoBuildFeatures = old.cargoBuildFeatures ++ [ "cohere" ];
    cargoCheckFeatures = old.cargoCheckFeatures ++ [ "cohere" ];
  });
in
{
  # Settings are left unset so `voxtype configure` owns ~/.config/voxtype/config.toml.
  services.voxtype = {
    enable = true;
    package = voxtype;
  };

  # Bound by keycode so Caps Lock (BackSpace keysym via colemak) stays a normal backspace.
  # Virtual keyboards are excluded because they map BackSpace to keycode 22: wtype for typed
  # text, wayvnc for remote keystrokes. Hyprland matches exact names and suffixes duplicates.
  wayland.windowManager.hyprland.extraConfig = ''
    -- Push-to-talk on the physical Backspace key
    local not_virtual = {
      inclusive = false,
      list = {
        "hl-virtual-keyboard-wtype",
        "hl-virtual-keyboard-wayvnc",
        "hl-virtual-keyboard-wayvnc-1",
      },
    }
    hl.bind("code:22", hl.dsp.exec_cmd("voxtype record start"), { device = not_virtual });
    hl.bind("code:22", hl.dsp.exec_cmd("voxtype record stop"), { release = true, device = not_virtual });
  '';
}

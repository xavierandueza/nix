{ pkgs, inputs, ... }:

let
  containers = {
    personal = {
      id = 1;
      color = "blue";
      icon = "fingerprint";
    };
    work = {
      id = 2;
      color = "purple";
      icon = "briefcase";
    };
  };
in
{
  imports = [
    inputs.zen-browser.homeModules.beta
  ];

  programs = {
    zen-browser = {
      enable = true;
      setAsDefaultBrowser = true;
      profiles = {
        default = {
          mods = [
            "c01d3e22-1cee-45c1-a25e-53c0f180eea8" # Ghost Tabs
            "e122b5d9-d385-4bf8-9971-e137809097d0" # No top sites
            "4ab93b88-151c-451b-a1b7-a1e0e28fa7f8" # No Sidebar Scroll
          ];
          extensionButtons = {
            nav-bar = [ "nordpassStandalone@nordsecurity.com" ];
            unified-extensions-area = [
              "uBlock0@raymondhill.net"
              "{d7742d87-e61d-4b78-b8a1-b469842139fa}" # Vimium
            ];
          };
          settings = {
            # Keeps extension buttons inside the URL bar instead of spilling into a row below it
            "zen.view.overflow-webext-toolbar-threshold" = 100;
            # Extensions panel opens from the URL bar's site controls icon instead
            "zen.theme.hide-unified-extensions-button" = true;
          };
          search = {
            force = true; # Enforce declared search engines on each rebuild
            default = "ddg";
            engines = {
              mynixos = {
                name = "My NixOS";
                urls = [
                  {
                    template = "https://mynixos.com/search?q={searchTerms}";
                    params = [
                      {
                        name = "query";
                        value = "searchTerms";
                      }
                    ];
                  }
                ];
                icon = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg";
                definedAliases = [ "@nx" ];
              };
              github = {
                name = "GitHub Search";
                urls = [
                  {
                    template = "https://github.com/search?q={searchTerms}";
                  }
                ];
                definedAliases = [ "@gh" ];
              };
            };
          };
          containersForce = true;
          inherit containers;
          pinsForce = true;
          pinsForceAction = "remove";
          spacesForce = true;
          spaces = {
            "Personal" = {
              position = 1000;
              container = containers.personal.id;
              icon = "🟦";
              theme = {
                type = "gradient";

                colors = [
                  {
                    red = 42;
                    green = 100;
                    blue = 155;
                    algorithm = "floating";
                    type = "explicit-lightness";
                    lightness = 50;
                  }
                  {
                    red = 87;
                    green = 154;
                    blue = 199;
                    algorithm = "floating";
                    type = "explicit-lightness";
                    lightness = 50;
                  }
                  {
                    red = 79;
                    green = 176;
                    blue = 213;
                    algorithm = "floating";
                    type = "explicit-lightness";
                    lightness = 50;
                  }
                ];
              };
              # Zen hides essentials whose container differs from their space's
              pins = builtins.mapAttrs (_: pin: pin // { container = containers.personal.id; }) {
                "Claude" = {
                  url = "https://claude.ai/";
                  position = 100;
                  isEssential = true;
                };
                "Email" = {
                  url = "https://mail.google.com";
                  position = 200;
                  isEssential = true;
                };
                "Calendar" = {
                  url = "https://calendar.notion.so/";
                  position = 300;
                  isEssential = true;
                };
                "Github" = {
                  url = "https://github.com/";
                  position = 400;
                  isEssential = true;
                };
              };
            };
            "Work" = {
              position = 2000;
              container = containers.work.id;
              icon = "🟪";
              theme = {
                type = "gradient";

                colors = [
                  {
                    red = 100;
                    green = 42;
                    blue = 155;
                    algorithm = "floating";
                    type = "explicit-lightness";
                    lightness = 50;
                  }
                  {
                    red = 126;
                    green = 87;
                    blue = 199;
                    algorithm = "floating";
                    type = "explicit-lightness";
                    lightness = 50;
                  }
                  {
                    red = 114;
                    green = 83;
                    blue = 237;
                    algorithm = "floating";
                    type = "explicit-lightness";
                    lightness = 50;
                  }
                ];
              };
              pins = builtins.mapAttrs (_: pin: pin // { container = containers.work.id; }) {
                "Linear" = {
                  url = "https://linear.app/";
                  position = 100;
                  isEssential = true;
                };
                "Email" = {
                  url = "https://mail.google.com";
                  position = 200;
                  isEssential = true;
                };
                "Calendar" = {
                  url = "https://calendar.notion.so/";
                  position = 300;
                  isEssential = true;
                };
                "Github" = {
                  url = "https://github.com/";
                  position = 400;
                  isEssential = true;
                };
                "Claude" = {
                  url = "https://claude.ai/";
                  position = 500;
                  isEssential = true;
                };
              };
            };
          };
        };
      };
      policies =
        let
          mkExtensionSettings = builtins.mapAttrs (
            _: pluginId: {
              install_url = "https://addons.mozilla.org/firefox/downloads/latest/${pluginId}/latest.xpi";
              installation_mode = "force_installed";
            }
          );
        in
        {
          AutofillAddressEnabled = true;
          AutofillCreditCardEnabled = false;
          DisableAppUpdate = true;
          DisableFeedbackCommands = true;
          DisableFirefoxStudies = true;
          DisablePocket = true;
          DisableTelemetry = true;
          DontCheckDefaultBrowser = true;
          NoDefaultBookmarks = true;
          OfferToSaveLogins = false;
          EnableTrackingProtection = {
            Value = true;
            Locked = true;
            Cryptomining = true;
            Fingerprinting = true;
          };
          ExtensionSettings = mkExtensionSettings {
            "uBlock0@raymondhill.net" = "ublock-origin";
            "nordpassStandalone@nordsecurity.com" = "nordpass-password-management";
            "{d7742d87-e61d-4b78-b8a1-b469842139fa}" = "vimium-ff";
          };
        };
    };
  };
}

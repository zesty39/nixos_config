{ inputs, ... }:

let
  # Preserve native Zen IDs so activation updates existing essentials in place.
  essential =
    zenSyncId: url: title:
    let
      entry = { inherit url title; };
    in
    {
      inherit zenSyncId;
      entries = [ entry ];
      index = 1;
      pinned = true;
      hidden = false;
      zenWorkspace = null;
      zenEssential = true;
      userContextId = 0;
      lastAccessed = 0;
      _zenPinnedInitialState = { inherit entry; };
    };
in
{
  home-manager.users.zesty = {
    imports = [ inputs.zen-browser.homeModules.default ];

    xdg.mimeApps = {
      enable = true;
      defaultApplications."application/pdf" = [ "zen-beta.desktop" ];
    };

    programs.zen-browser = {
      enable = true;
      setAsDefaultBrowser = true;
      policies = import ./policies.nix;

      profiles.default = {
        spaceRouting.defaultExternalRoute = "most-recent-space";

        sessionStore.tabs = [
          (essential "1791690217885-3493abbc-a1b8-4ad7-a395-363b6d2d2630" "https://chatgpt.com/" "ChatGPT")
          (essential "1791702171770-317654a7-d4dc-40d0-9e14-c15069a27a70" "https://www.bilibili.com/"
            "bilibili"
          )
        ];

        keyboardShortcuts = [
          {
            id = "key_newNavigatorTab";
            key = "/";
            modifiers.alt = true;
          }
          {
            id = "zen-split-view-grid";
            key = "g";
            modifiers.alt = true;
          }
          {
            id = "zen-split-view-vertical";
            key = "\\";
            modifiers = {
              alt = true;
              shift = true;
            };
          }
          {
            id = "zen-split-view-horizontal";
            key = "\\";
            modifiers.alt = true;
          }
        ];

        settings = {
          "browser.startup.page" = 0;
          "browser.startup.homepage" = "about:blank";
          "browser.sessionstore.resume_from_crash" = false;
          "intl.locale.requested" = "zh-CN,en-US";
          "zen.view.compact.enable-at-startup" = false;
          "zen.view.sidebar-expanded" = false;
          "zen.view.use-single-toolbar" = false;
          "zen.welcome-screen.seen" = true;
          "browser.theme.content-theme" = 0;
          "browser.theme.toolbar-theme" = 0;
          "layout.css.prefers-color-scheme.content-override" = 0;
        };

        presets.catppuccin.enable = true;
        userContent = ''
          @import "catppuccin/userContent.css";

          @media (prefers-color-scheme: dark) {
            @-moz-document url("about:blank") {
              :root {
                background-color: #30303b !important;
              }
            }
          }
        '';
      };
    };
  };
}

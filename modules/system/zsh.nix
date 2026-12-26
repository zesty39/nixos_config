{ lib, pkgs, ... }:

{
  programs.zsh = {
    enable = true;
    # Home Manager initializes completion after extending fpath.
    enableGlobalCompInit = false;
  };
  users.users.zesty.shell = pkgs.zsh;

  home-manager.users.zesty.programs = {
    direnv = {
      enable = true;
      enableZshIntegration = true;
    };

    zsh = {
      enable = true;
      defaultKeymap = "emacs";
      history.ignoreAllDups = true;
      autosuggestion.enable = true;
      syntaxHighlighting = {
        enable = true;
        highlighters = lib.mkAfter [ "brackets" ];
      };
      historySubstringSearch = {
        enable = true;
        searchUpKey = [ "^[[A" "^P" ];
        searchDownKey = [ "^[[B" "^N" ];
      };
      plugins = [
        {
          name = "zsh-autopair";
          src = "${pkgs.zsh-autopair}/share/zsh/zsh-autopair";
          file = "autopair.zsh";
        }
      ];
      initContent = lib.mkMerge [
        (lib.mkBefore ''
          typeset -U path PATH
          path=("$HOME/.local/bin" $path)
          fpath=(${pkgs.zsh-completions}/share/zsh/site-functions $fpath)
          WORDCHARS=''${WORDCHARS//\//}
        '')
        (lib.mkAfter ''
          fpath=(${pkgs.pure-prompt}/share/zsh/site-functions $fpath)
          autoload -Uz promptinit
          promptinit
          prompt pure
          [[ ! -v functions[command_not_found_handler] ]] || unfunction command_not_found_handler
          bindkey '\ef' emacs-forward-word
          bindkey '^ ' autosuggest-accept
          bindkey '^l' forward-word
        '')
      ];
    };
    fzf.enable = true;
    zoxide = {
      enable = true;
      options = [ "--cmd" "j" ];
    };
  };
}

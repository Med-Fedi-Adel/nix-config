{ pkgs, ... }:

let
  # Not packaged in nixpkgs — pinned by revision so it stays reproducible.
  better-indent-php = pkgs.vimUtils.buildVimPlugin {
    pname = "better-indent-support-for-php-with-html";
    version = "2019-05-08";
    src = pkgs.fetchFromGitHub {
      owner = "captbaritone";
      repo = "better-indent-support-for-php-with-html";
      rev = "e907f07b53dd6d6b7b2f6956cd18202ef3f26c24";
      hash = "sha256-aBSIDnypjP9g/l67N5QNrAy62hRJPkJCA5B46qAB3yc=";
    };
  };

  # Languages we want built-in treesitter (plugin/tonysitter.lua) to handle.
  # c and lua are omitted: the neovim package already ships both the parser
  # and the queries for them.
  languages = [ "go" "javascript" "nix" "php" "php_only" "rust" "zig" ];

  grammars = pkgs.symlinkJoin {
    name = "nvim-treesitter-grammars";
    paths = map (lang: pkgs.vimPlugins.nvim-treesitter.grammarPlugins.${lang}) languages;
  };

  # Highlights/locals/folds/injections come from nvim-treesitter so they always
  # match the grammar versions above. Vendoring them in config/nvim/queries/
  # meant a nixpkgs bump could silently break a query (it already had: the php
  # queries referenced node types this grammar no longer has).
  #
  # Only the languages listed above are copied, so these never shadow the
  # queries neovim ships for c, lua, markdown, vim and friends -- pack/ sits
  # ahead of $VIMRUNTIME on the runtimepath.
  #
  # textobjects.scm is deliberately NOT taken from here; upstream dropped those
  # into a separate plugin, so config/nvim/queries/*/textobjects.scm are ours
  # and keep driving the af/if keymaps in plugin/tonysitter.lua.
  treesitter-queries = pkgs.runCommand "nvim-treesitter-queries" { } ''
    mkdir -p $out/queries
    ${builtins.concatStringsSep "\n" (map
      (lang: ''
        if [ -d ${pkgs.vimPlugins.nvim-treesitter}/runtime/queries/${lang} ]; then
          mkdir -p $out/queries/${lang}
          for q in ${pkgs.vimPlugins.nvim-treesitter}/runtime/queries/${lang}/*.scm; do
            [ "$(basename "$q")" = textobjects.scm ] && continue
            cp "$q" $out/queries/${lang}/
          done
        fi
      '')
      (languages ++ [ "ecma" "jsx" ]))}
  '';

  plugins = with pkgs.vimPlugins; [
    plenary-nvim
    nvim-web-devicons
    neo-tree-nvim
    nui-nvim
    nvim-cmp
    cmp-nvim-lsp
    cmp-path
    cmp-buffer
    telescope-nvim
    harpoon2
    tokyonight-nvim
    lualine-nvim
    nvim-highlight-colors
    vim-fugitive
    undotree
    vim-oscyank
    gitsigns-nvim
    nvim-autopairs
    nvim-dap
    nvim-nio
    nvim-dap-ui
    smear-cursor-nvim
  ] ++ [
    better-indent-php
    grammars
    treesitter-queries
  ];
in
{
  # Plugins land on neovim's native packpath instead of being git-cloned at
  # startup, so the editor is pinned by flake.lock and needs no network.
  # Kept out of programs.neovim on purpose: that module writes
  # ~/.config/nvim/init.lua, which collides with the whole-directory symlink
  # in dotfiles.nix.
  xdg.dataFile = builtins.listToAttrs (map
    (plugin: {
      name = "nvim/site/pack/nix/start/${plugin.pname or plugin.name}";
      value = { source = plugin; };
    })
    plugins);
}

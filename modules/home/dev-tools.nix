{pkgs, ...}: {
  home.packages = with pkgs; [
    # editor & shell tools
    neovim
    ripgrep
    lazygit
    btop
    rofi
    openssl
    code-cursor
    ollama

    # nix / rust toolchain
    nil
    nixpkgs-fmt
    alejandra
    nodejs
    gcc
    rustup

    # debugging
    lldb

    # language servers (see config/nvim/plugin/lsp.lua)
    lua-language-server
    clang-tools
    gopls
    zls
    typescript-language-server
    vscode-langservers-extracted
    intelephense

    # formatters / fixers used by editor keybinds or LSP
    phpPackages.php-cs-fixer

    awscli2
    obs-studio
    kdePackages.isoimagewriter
    codecrafters-cli
    claude-code

    # browsers
    google-chrome
  ];
}

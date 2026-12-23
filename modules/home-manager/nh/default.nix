{details, ...}: {
  # nh os switch
  programs.nh = {
    enable = true;
    flake = details.flakePath;
  };

  programs.bash.shellAliases = {
    gc = "_gc() { nh clean all --ask --keep \${1:-1}; }; _gc";
  };
}

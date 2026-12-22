{details, ...}: {
  # nh os switch
  programs.nh = {
    enable = true;
    flake = details.flakePath;
  };

  programs.bash.shellAliases = {
    gc = "f() { if [[ -n $1 ]]; then nh clean all --ask --keep $1; else nh clean all --ask; fi }; f";
  };
}

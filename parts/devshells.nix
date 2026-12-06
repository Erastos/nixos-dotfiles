{ inputs, ... }: {
  perSystem = { pkgs, system, ... }:
    let
      inherit (pkgs) lib;
      shells = import ../shells { inherit system inputs; };
      sourceNode = input: { key = input.outPath; inherit input; };
      sources = builtins.genericClosure {
        startSet = [ (sourceNode inputs.self) ];
        operator = node: map sourceNode (builtins.attrValues (node.input.inputs or {}));
      };
    in {
      devShells = shells;
      packages.devshell-offline = pkgs.linkFarm "devshell-offline" (
        lib.mapAttrsToList (name: shell: {
          name = "shells/${name}";
          path = shell.inputDerivation;
        }) shells
        ++ [ { name = "support/bash"; path = pkgs.bashInteractive; } ]
        ++ lib.imap0 (i: node: {
          name = "inputs/${toString i}";
          path = node.input.sourceInfo.outPath or node.input.outPath;
        }) sources
      );
    };
}

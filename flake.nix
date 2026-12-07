{
  description = "leon-bernath.de, a Hugo site";

  inputs = {
    # Same channel as nixos-config, so the server build and `nix develop` use the same Hugo.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    # The theme, pinned to one commit in flake.lock like any other dependency; `nix flake update papermod` moves it forward.
    # flake = false: PaperMod is a plain git repo without a flake.nix, Nix just fetches its files.
    papermod = {
      url = "github:adityatelange/hugo-PaperMod";
      flake = false;
    };
  };

  outputs = { self, nixpkgs, papermod }:
  let
    system = "x86_64-linux";
    pkgs = nixpkgs.legacyPackages.${system};
  in {
    # `nix build` produces the finished site: the contents of Hugo's public/ folder, which nginx serves as its root.
    packages.${system}.default = pkgs.stdenv.mkDerivation {
      pname = "leon-bernath-de";
      # The git commit the site was built from, so you can tell which version is deployed; "dirty" for uncommitted changes.
      version = self.shortRev or "dirty";

      # Only files tracked by git end up here; that is why themes/PaperMod (gitignored) is not part of the source.
      src = self;

      nativeBuildInputs = [ pkgs.hugo ];

      buildPhase = ''
        runHook preBuild
        mkdir -p themes
        cp -r ${papermod} themes/PaperMod
        hugo build --minify
        runHook postBuild
      '';

      installPhase = ''
        runHook preInstall
        cp -r public $out
        runHook postInstall
      '';
    };

    # `nix develop` gives a shell with Hugo for `hugo server`; the local theme clone in themes/PaperMod is used there.
    devShells.${system}.default = pkgs.mkShell {
      packages = [ pkgs.hugo ];
    };
  };
}

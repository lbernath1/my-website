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

    # A themes folder in the Nix store holding only the pinned PaperMod. The build and `nix develop` both point Hugo here, so local previews and the server use the exact same theme version.
    themes = pkgs.runCommand "hugo-themes" { } ''
      mkdir -p $out
      cp -r ${papermod} $out/PaperMod
    '';
  in {
    # `nix build` produces the finished site: the contents of Hugo's public/ folder, which nginx serves as its root.
    packages.${system}.default = pkgs.stdenv.mkDerivation {
      pname = "leon-bernath-de";
      # The git commit the site was built from, so you can tell which version is deployed; "dirty" for uncommitted changes.
      version = self.shortRev or "dirty";

      # Only files tracked by git end up here.
      src = self;

      # librsvg provides rsvg-convert, for the PNG icons below.
      nativeBuildInputs = [ pkgs.hugo pkgs.librsvg ];

      buildPhase = ''
        runHook preBuild
        hugo build --minify --themesDir ${themes}

        # PNG icons rendered from static/favicon.svg, so only the SVG lives in git and the PNGs can never drift from it.
        # 16 and 32 px for browsers without SVG favicon support; 180 px is the iOS home-screen icon. iOS rounds the corners itself and fills transparent ones with black, so that one is rendered as a plain square.
        rsvg-convert -w 16 -h 16 static/favicon.svg -o public/favicon-16x16.png
        rsvg-convert -w 32 -h 32 static/favicon.svg -o public/favicon-32x32.png
        sed 's/rx="12"/rx="0"/' static/favicon.svg | rsvg-convert -w 180 -h 180 -o public/apple-touch-icon.png

        runHook postBuild
      '';

      installPhase = ''
        runHook preInstall
        cp -r public $out
        runHook postInstall
      '';
    };

    # `nix develop` gives a shell with Hugo for `hugo server`. Hugo reads any config key from an environment variable named HUGO_<KEY>, so HUGO_THEMESDIR makes it use the pinned theme instead of a themes/ folder in the repo.
    devShells.${system}.default = pkgs.mkShell {
      packages = [ pkgs.hugo ];
      HUGO_THEMESDIR = "${themes}";
    };
  };
}

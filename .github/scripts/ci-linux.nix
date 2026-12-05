let
  # Match the nixpkgs revision used to build the pinned Toolchain image.
  nixpkgs = builtins.getFlake "github:NixOS/nixpkgs/a5cc6f2c37bf518436dc8d1c288ccd0c43c2f4c4";
  pkgs = import nixpkgs { };
  # The KDE transport tests start a private session bus. The Nix daemon looks
  # for its default config under /etc, so use the package's session config.
  dbusForTests = pkgs.writeShellScriptBin "dbus-daemon" ''
    if [[ "$1" == --session ]]; then
      shift
      set -- --config-file=${pkgs.dbus}/share/dbus-1/session.conf "$@"
    fi
    exec ${pkgs.dbus}/bin/dbus-daemon "$@"
  '';
in
{
  native = pkgs.mkShell {
    nativeBuildInputs = [ pkgs.pkg-config ];
    packages = [ pkgs.perl ];
    buildInputs = [ pkgs.libsecret.dev ];
  };

  browser = pkgs.mkShellNoCC {
    packages = [ pkgs.xvfb-run ];
    FONTCONFIG_FILE = pkgs.makeFontsConf { fontDirectories = [ pkgs.dejavu_fonts ]; };
    # The npm Electron and Playwright binaries use the image's ELF interpreter.
    # Supply their shared libraries from Nix for launches in the container.
    CI_BROWSER_LIBRARY_PATH = pkgs.lib.makeLibraryPath (
      with pkgs;
      [
        alsa-lib
        at-spi2-atk
        cairo
        cups
        dbus
        expat
        glib
        gtk3
        libdrm
        libgbm
        libx11
        libxcb
        libxcomposite
        libxdamage
        libxext
        libxfixes
        libxkbcommon
        libxrandr
        libxrender
        libxshmfence
        libxscrnsaver
        libxtst
        nspr
        nss
        pango
        systemdMinimal
      ]
    );
  };

  mobileLint = pkgs.mkShellNoCC {
    packages = with pkgs; [
      detekt
      ktlint
      swiftlint
    ];
  };

  rust = pkgs.mkShell {
    packages = with pkgs; [
      cargo
      dbusForTests
      rustc
      rustfmt
    ];
  };
}

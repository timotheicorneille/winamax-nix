{ lib
, stdenv
, fetchurl
, dpkg
, autoPatchelfHook
, makeWrapper
, wrapGAppsHook3
, alsa-lib
, at-spi2-atk
, at-spi2-core
, atk
, cairo
, cups
, dbus
, expat
, gdk-pixbuf
, glib
, gtk3
, libappindicator-gtk3
, libdrm
, libgbm
, libGL
, libnotify
, libpulseaudio
, libuuid
, libx11
, libxcb
, libxcomposite
, libxcursor
, libxdamage
, libxext
, libxfixes
, libxi
, libxkbcommon
, libxrandr
, libxrender
, libxscrnsaver
, libxshmfence
, libxtst
, nspr
, nss
, pango
, systemd
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "winamax";
  version = "3.15.1";

  src = fetchurl {
    url = "https://dl.winamax.fr/client/electron/linux/all/winamax-${finalAttrs.version}.deb";
    hash = "sha256-H8KU54GYKGJSJK6T0c3CHVTfaPM9Ps4CjmvCjK8DLsk=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeWrapper
    wrapGAppsHook3
  ];

  buildInputs = [
    alsa-lib
    at-spi2-atk
    at-spi2-core
    atk
    cairo
    cups
    dbus
    expat
    gdk-pixbuf
    glib
    gtk3
    libappindicator-gtk3
    libdrm
    libgbm
    libGL
    libnotify
    libpulseaudio
    libuuid
    libx11
    libxcb
    libxcomposite
    libxcursor
    libxdamage
    libxext
    libxfixes
    libxi
    libxkbcommon
    libxrandr
    libxrender
    libxscrnsaver
    libxshmfence
    libxtst
    nspr
    nss
    pango
    (lib.getLib systemd)
    stdenv.cc.cc.lib
  ];

  dontWrapGApps = true;

  unpackPhase = ''
    runHook preUnpack
    dpkg-deb -x "$src" .
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/opt
    cp -r opt/Winamax $out/opt/Winamax

    install -Dm644 usr/share/applications/winamax.desktop \
      $out/share/applications/winamax.desktop
    install -Dm644 usr/share/icons/hicolor/0x0/apps/winamax.png \
      $out/share/pixmaps/winamax.png
    substituteInPlace $out/share/applications/winamax.desktop \
      --replace-fail "/opt/Winamax/winamax" "winamax"

    runHook postInstall
  '';

  # nss/nspr reach the binary through RPATH, so keep them out of LD_LIBRARY_PATH
  # to avoid leaking them to programs opened via xdg-open (e.g. the browser).
  preFixup = ''
    makeWrapper $out/opt/Winamax/winamax $out/bin/winamax \
      "''${gappsWrapperArgs[@]}" \
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath (lib.subtractLists [ nss nspr ] finalAttrs.buildInputs)}:/run/opengl-driver/lib"
  '';

  meta = {
    description = "Winamax Poker client (Electron application)";
    homepage = "https://www.winamax.fr";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "winamax";
  };
})

{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  wrapGAppsHook3,
  glib,
  gtk3,
  libsecret,
  libglvnd,
  jre_headless,
  gsettings-desktop-schemas,
  xdg-utils,
  jq,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "flclash-oixcloud";
  version = "0.9.5";

  src = fetchurl {
    url = "https://github.com/pickrui/FlClash/releases/download/v${finalAttrs.version}/flclash-linux-amd64.deb";
    hash = "sha256-i+PLWEOnV5501TXnMofyXnbrhxVuszD5GatnJhItTxM=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    wrapGAppsHook3
    jq
  ];
  buildInputs = [
    stdenv.cc.cc.lib
    glib
    gtk3
    libsecret
    gsettings-desktop-schemas
  ];

  # Helper 启动特权内核前会核对 SHA-256，必须原样保留 FlClashCore。
  dontStrip = true;
  dontPatchELF = true;
  dontAutoPatchelf = true;
  dontWrapGApps = true;
  dontUnpack = true;
  installPhase = ''
    runHook preInstall
    dpkg-deb -x "$src" unpacked
    mkdir -p "$out/bin" "$out/share" "$out/libexec"
    mv unpacked/usr/share/{applications,icons} "$out/share/"
    bundle="$out/libexec/flclash-oixcloud"
    mv unpacked/usr/share/flclash-oixcloud "$bundle"
    chmod u-s "$bundle/FlClashCore"
    runHook postInstall
  '';

  postFixup = ''
    # 随包的 libdartjni.so 链接 libjvm.so，后者不在普通 lib 目录下。
    addAutoPatchelfSearchPath "${jre_headless.home}/lib/server"
    autoPatchelf "$bundle/flclash-oixcloud" "$bundle/FlClashHelperService" "$bundle/lib"
    makeWrapper "$bundle/flclash-oixcloud" "$out/bin/flclash-oixcloud" \
      "''${gappsWrapperArgs[@]}" \
      --prefix LD_LIBRARY_PATH : "$bundle/lib:${lib.makeLibraryPath [ libglvnd ]}" \
      --prefix PATH : "${
        lib.makeBinPath [
          glib
          xdg-utils
        ]
      }"
    cd "$bundle"
    coreSha=$(jq -er .coreSha256 manifest.json)
    echo "$coreSha  FlClashCore" | sha256sum -c -

    # 与官方安装器一致，按内核摘要分目录；硬链接复用已修正的同一套文件。
    helperDir="$out/libexec/helper/$coreSha"
    mkdir -p "$helperDir"
    ln FlClashHelperService FlClashCore "$helperDir/"
  '';

  meta = {
    description = "FlClash desktop client with oixCloud account integration";
    homepage = "https://github.com/pickrui/FlClash";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "flclash-oixcloud";
    platforms = [ "x86_64-linux" ];
  };
})

{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "alma-desktop";
  version = "0.4.2167";
  src = fetchurl {
    url = "https://github.com/yetone/alma-releases/releases/download/v${finalAttrs.version}/alma-${finalAttrs.version}-linux-x64.zip";
    hash = "sha256-jtZcqShDQmPhuWyaqBihS/AagfUHVulhFLXpnMTs9rQ=";
  };
  nativeBuildInputs = [ unzip ];
  sourceRoot = "Alma";
  dontBuild = true;
  # 发布包使用系统 nix-ld，保留内嵌 runtime、符号链接和相对资源路径。
  dontFixup = true;
  installPhase = ''
    runHook preInstall
    root="$out/libexec/alma"
    mkdir -p "$root" "$out/bin"
    cp -a ./. "$root/"
    ln -s "$root/alma" "$out/bin/alma"
    install -Dm644 alma.desktop "$out/share/applications/alma.desktop"
    substituteInPlace "$out/share/applications/alma.desktop" \
      --replace-fail 'Exec=alma %U' "Exec=$out/bin/alma %U"
    for size in 256x256 512x512; do
      install -Dm644 "alma-$size.png" "$out/share/icons/hicolor/$size/apps/alma.png"
    done
    runHook postInstall
  '';
  meta = {
    description = "Alma desktop application with its bundled server";
    homepage = "https://github.com/yetone/alma-releases";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "alma";
  };
})
